import Foundation

enum DevicePatchService {
    static func apply(project: PatchProject, fast: Bool = false) throws -> PatchTransactionReceipt {
        let bundleIDs = orderedBundleIdentifiers(in: project)
        return try withResolvedContainers(bundleIDs: bundleIDs) { roots in
            try PatchTransaction.apply(
                project: project,
                backupRoot: try PatchProjectLibrary.backupRootURL(),
                containerResolver: { bundleID in
                    guard let root = roots[bundleID] else {
                        throw targetAppError(bundleID: bundleID)
                    }
                    return root
                },
                // PatchTransaction already keeps its own verified backup and
                // journal. The NS V3 fast path skips the second BackupCenter
                // snapshot, which was copying and hashing the same target
                // twice during every injection.
                backupCenter: fast ? nil : .shared
            )
        }
    }

    static func inspectRestore(receipt: PatchTransactionReceipt) throws -> PatchRestoreInspection {
        let bundleIDs = try PatchTransaction.requiredBundleIdentifiers(for: receipt)
        return try withResolvedContainers(bundleIDs: bundleIDs) { roots in
            try PatchTransaction.inspectRestore(
                receipt: receipt,
                containerResolver: { bundleID in
                    guard let root = roots[bundleID] else {
                        throw targetAppError(bundleID: bundleID)
                    }
                    return root
                }
            )
        }
    }

    static func restore(
        receipt: PatchTransactionReceipt,
        allowChangedTargets: Bool = false
    ) throws {
        let bundleIDs = try PatchTransaction.requiredBundleIdentifiers(for: receipt)
        try withResolvedContainers(bundleIDs: bundleIDs) { roots in
            try PatchTransaction.restore(
                receipt: receipt,
                allowChangedTargets: allowChangedTargets,
                containerResolver: { bundleID in
                    guard let root = roots[bundleID] else {
                        throw targetAppError(bundleID: bundleID)
                    }
                    return root
                }
            )
        }
    }

    /// Restores any active patch of the same game and applies the new one
    /// inside ONE container-grant scope. On bad_query each granted folder is
    /// an XPC round trip to containermanagerd; doing restore and apply as two
    /// separate transactions paid for the container root twice.
    static func restoreAndApply(
        receipts: [PatchTransactionReceipt],
        project: PatchProject,
        fast: Bool = true
    ) throws -> PatchTransactionReceipt {
        var bundleIDs = orderedBundleIdentifiers(in: project)
        var seen = Set(bundleIDs)
        for receipt in receipts {
            for bundleID in try PatchTransaction.requiredBundleIdentifiers(for: receipt)
                where seen.insert(bundleID).inserted {
                bundleIDs.append(bundleID)
            }
        }
        return try withResolvedContainers(bundleIDs: bundleIDs) { roots in
            let resolver: (String) throws -> URL = { bundleID in
                guard let root = roots[bundleID] else {
                    throw targetAppError(bundleID: bundleID)
                }
                return root
            }
            for receipt in receipts {
                try PatchTransaction.restore(
                    receipt: receipt,
                    allowChangedTargets: true,
                    containerResolver: resolver
                )
            }
            return try PatchTransaction.apply(
                project: project,
                backupRoot: try PatchProjectLibrary.backupRootURL(),
                containerResolver: resolver,
                backupCenter: fast ? nil : .shared
            )
        }
    }

    static func resetToAppliedState(
        receipt: PatchTransactionReceipt,
        project: PatchProject
    ) throws {
        let bundleIDs = try PatchTransaction.requiredBundleIdentifiers(for: receipt)
        try withResolvedContainers(bundleIDs: bundleIDs) { roots in
            try PatchTransaction.resetToAppliedState(
                receipt: receipt,
                fallbackProject: project,
                containerResolver: { bundleID in
                    guard let root = roots[bundleID] else {
                        throw targetAppError(bundleID: bundleID)
                    }
                    return root
                }
            )
        }
    }

    static func latestReceipt(projectID: UUID) -> PatchTransactionReceipt? {
        guard let backupRoot = try? PatchProjectLibrary.backupRootURL() else { return nil }
        return PatchTransaction.latestReceipt(projectID: projectID, backupRoot: backupRoot)
    }

    /// Force-delete fallback: remove only the active receipt, journal and
    /// backups for a project. Game files are not changed; a reinstall or
    /// update of the game is the way back to its original files.
    static func discardRecovery(projectID: UUID) throws {
        try PatchProjectLibrary.discardRecovery(projectID: projectID)
        log("patch: forced recovery cleanup project=\(projectID.uuidString)")
    }

    private static func orderedBundleIdentifiers(in project: PatchProject) -> [String] {
        project.allBundleIdentifiers
    }

    /// Keep the historic "not installed" error for the kernel/bad_query/
    /// worse_query routes. On hotd0g that message hid the real failure: the
    /// app was installed, but the sandbox token, carrier or metadata read was
    /// missing. Include the stage and the bridge state so the next test run
    /// tells us exactly where to look.
    private static func targetAppError(bundleID: String) -> PatchPackageError {
        guard SandboxAccess.backend == .hotd0g else {
            return .targetAppUnavailable(bundleID)
        }
        let stage = ContainerStore.resolutionFailureSummary(for: bundleID)
            ?? "contenedor no localizado"
        let detail = "\(bundleID) · \(stage) · \(SandboxAccess.hotd0gDiagnosticSummary())"
        log("patch: target unavailable \(detail)")
        return .targetAppUnavailableWithReason(detail)
    }

    private static let containerPathLock = NSLock()
    private static var containerPaths: [String: String] = [:]

    /// The data-container UUID does not change during an app session. Avoid
    /// repeating container discovery (which can fall back to a slow inode scan
    /// on iOS 26) every time a patch is activated or removed.
    private static func cachedContainerPath(for bundleID: String) -> String? {
        containerPathLock.lock()
        let cached = containerPaths[bundleID]
        containerPathLock.unlock()
        if let cached, ContainerStore.isApplicationContainerPath(cached) {
            // On hotd0g (iOS 18.7.2–18.7.10) and the iOS 26 backends the
            // data container is unreadable without a grant. Validate the
            // cached path only after re-acquiring it, otherwise every apply
            // after the first looks like an uninstalled app.
            _ = SandboxAccess.grantCached(path: cached)
            if ContainerStore.isLiveApplicationContainerPath(cached) {
                return cached
            }
        }
        guard let path = ContainerStore.resolveAppContainerPath(bundleID: bundleID),
              ContainerStore.isLiveApplicationContainerPath(path) else { return nil }
        containerPathLock.lock()
        containerPaths[bundleID] = path
        containerPathLock.unlock()
        return path
    }

    private static func withResolvedContainers<T>(
        bundleIDs: [String],
        operation: ([String: URL]) throws -> T
    ) throws -> T {
        var roots: [String: URL] = [:]

        for bundleID in bundleIDs {
            guard let path = cachedContainerPath(for: bundleID) else {
                throw targetAppError(bundleID: bundleID)
            }
            // Reuse the extension handle across operations. On bad_query a
            // fresh grant is an XPC round trip; releasing it after each apply
            // made the next apply/restore pay that cost again.
            _ = SandboxAccess.grantCached(path: path)
            roots[bundleID] = PatchPathValidator.canonicalFileURL(URL(fileURLWithPath: path, isDirectory: true))
        }
        return try operation(roots)
    }
}
