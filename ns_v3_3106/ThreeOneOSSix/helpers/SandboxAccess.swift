import Foundation

/// The container-access backend selected for the running OS.
///
/// - `kernel`: iOS 17/18 kernel exploit chain (unchanged from 3105).
/// - `badQuery`: the original bad_query grant for iOS 26.0–26.6.1.
/// - `worseQuery`: worse_query sandbox escape for iOS 26.6.2+ and 27.x.
/// - `hotd0g`: app-container sandbox escape for patched iOS 18.7.2–18.7.10.
enum SandboxBackend: String {
    case kernel
    case badQuery
    case worseQuery
    case hotd0g
    case unsupported

    var displayName: String {
        switch self {
        case .kernel: return "kernel"
        case .badQuery: return "bad_query"
        case .worseQuery: return "worse_query"
        case .hotd0g: return "hotd0g"
        case .unsupported: return "unsupported"
        }
    }
}

/// C entry point used by WQHotdog's `wq_log` shim. Keeping the bridge's
/// messages in the in-app Log tab is essential on iOS 18: the carrier and
/// VoiceShortcuts failures otherwise only appear in the device console.
@_cdecl("nsv3_hotdog_log")
func nsv3_hotdog_log(_ message: UnsafePointer<CChar>) {
    let text = String(cString: message)
        .replacingOccurrences(of: "WQ Files", with: "NS V3")
    log(text)
}

/// One place for every sandbox grant. Callers keep treating the return value as
/// an opaque `Int64` handle, so the rest of the app did not need to change.
enum SandboxAccess {
    static var backend: SandboxBackend {
        let v = AppInfo.versionTuple
        if ExploitSupportPolicy.supportsKernelExploit(
            major: v.major,
            minor: v.minor,
            patch: v.patch,
            isA10: DeviceCPU.isA10
        ) {
            return .kernel
        }
        if ExploitSupportPolicy.supportsWorseQuery(major: v.major, minor: v.minor, patch: v.patch, build: AppInfo.cachedOSBuild) {
            return .worseQuery
        }
        if ExploitSupportPolicy.supportsBadQuery(major: v.major, minor: v.minor, patch: v.patch) {
            return .badQuery
        }
        if ExploitSupportPolicy.supportsHotd0g(major: v.major, minor: v.minor, patch: v.patch) {
            return .hotd0g
        }
        return .unsupported
    }

    static var appGroup: String? {
        worse_query_app_group()
    }

    static var hasAppGroup: Bool { appGroup != nil }

    static var needsWorseQuery: Bool { backend == .worseQuery }

    /// System Data and System Groups are only reachable through worse_query on
    /// iOS 27; iOS 26 (either backend) and the kernel path keep their old
    /// visibility rules.
    static var systemAreasReachable: Bool {
        switch backend {
        case .kernel, .badQuery:
            return true
        case .worseQuery:
            return AppInfo.versionTuple.major >= 27
        case .hotd0g:
            // App containers (and Media/Library) are reachable; MobileGestalt
            // and system-group paths under /private/var/containers are not.
            return false
        case .unsupported:
            return false
        }
    }

    /// True when the current backend can reach Shared/SystemGroup containers
    /// (MobileGestalt cache, ConfigurationProfiles → Supervised Mode, …).
    /// Only worse_query grants those on iOS 26.6.2+; the bad_query backend
    /// (iOS 26.0–26.6.1) covers app/daemon/group containers only, and the
    /// kernel backend reaches whatever the kernel permits but historically
    /// the 3105 lineage used it without SystemGroup writes.
    static var systemGroupWritable: Bool {
        // kernel (iOS 17/18) escapes the sandbox entirely and reaches system
        // groups; worse_query grants them on 26.6.2+/27. Only bad_query
        // (26.0-26.6.1) and hotd0g (18.7.2-18.7.10) cannot.
        backend == .worseQuery || backend == .kernel
    }

    /// True when worse_query's App-Group technique is REQUIRED but the
    /// device cannot run it (e.g. iOS 26.0–26.6.1 on bad_query, or a
    /// missing App Group entitlement).
    static var systemGroupFeaturesUnavailable: Bool {
        !systemGroupWritable
    }

    /// System Groups' parent cannot be listed on 27.0.1; callers fall back to
    /// probing known container names.
    static var systemGroupParentListable: Bool {
        let v = AppInfo.versionTuple
        return !(v.major == 27 && v.minor == 0 && v.patch == 1)
    }

    /// Heals an interrupted Caches swap. Called once at launch.
    static func prepare() {
        guard backend == .worseQuery else { return }
        if worse_query_recover() {
            invalidateProbeCache()
        } else {
            log("sandbox: worse_query recovery failed even after reset — "
                + "open Settings → Reset Access Cache")
        }
    }

    /// A lightweight activation probe used by the UI. It verifies the App Group
    /// exists for worse_query, and that the previous grant path is usable for
    /// bad_query.
    static func probe() -> Bool {
        switch backend {
        case .kernel:
            return KernelExploit.hasKernelSandboxAccess()
        case .badQuery:
            let handle = grant(path: ContainerStore.appDataRoot)
            if handle >= 0 {
                release(handle)
                return true
            }
            return false
        case .hotd0g:
            // This also bootstraps hotd0g's XPC connection and, on iOS 18,
            // its FileProvider carrier. Patch operations never run against an
            // unverified handle.
            _ = prepareHotd0gCarrier()
            let handle = grant(path: ContainerStore.appDataRoot, writable: true)
            if handle >= 0 {
                release(handle)
                return true
            }
            log("sandbox: hotd0g probe failed — check the carrier and access logs")
            return false
        case .worseQuery:
            guard let group = appGroup,
                  let groupURL = FileManager.default.containerURL(
                    forSecurityApplicationGroupIdentifier: group
                  ) else {
                log("sandbox: no App Group entitlement — worse_query cannot run")
                return false
            }
            // Exercise the real query path on our own group container first;
            // the parent container root is not grantable on every iOS 26 build.
            // The writable grant runs the T-005 write probe, so a read-only
            // token no longer passes activation (spec D-04).
            if grant(path: groupURL.path, writable: true) >= 0 {
                return true
            }
            let handle = grant(path: ContainerStore.appDataRoot, writable: true)
            if handle >= 0 {
                return true
            }
            log("sandbox: worse_query probe failed on the App Group and app-data root")
            return false
        case .unsupported:
            return false
        }
    }

    // MARK: - Cached probe (T-006)

    private static let probeCacheLock = NSLock()
    private static var probeCache: (value: Bool, at: Date)?
    private static let probeCacheTTL: TimeInterval = 30

    /// `probe()` with a 30-second TTL cache. `hasSandboxAccess()` runs on
    /// every listFiles refresh (ContainerStore), so the real grant chain must
    /// not re-run per refresh. `invalidateWorseQueryCache()` clears this so a
    /// retry never trusts a stale probe result.
    static func probeCached() -> Bool {
        if backend == .hotd0g {
            _ = prepareHotd0gCarrier()
        }
        probeCacheLock.lock()
        if let cached = probeCache, Date().timeIntervalSince(cached.at) < probeCacheTTL {
            probeCacheLock.unlock()
            return cached.value
        }
        probeCacheLock.unlock()

        let value = probe()
        probeCacheLock.lock()
        probeCache = (value, Date())
        probeCacheLock.unlock()
        return value
    }

    /// Drops the 30s probe result. Must run after a repair, otherwise probe
    /// keeps reporting the pre-repair failure and every caller stays blocked.
    static func invalidateProbeCache() {
        clearProbeCacheOnly()
        switch backend {
        case .worseQuery:
            worse_query_invalidate_caches()
        case .hotd0g:
            dropHotd0gGrants()
        default:
            break
        }
    }

    private static func clearProbeCacheOnly() {
        probeCacheLock.lock()
        probeCache = nil
        probeCacheLock.unlock()
    }

    private static let repairLock = NSLock()
    private static var lastRepairAt: Date = .distantPast
    private static let repairInterval: TimeInterval = 60

    /// Repairs the App Group's access cache at most once a minute. Returns
    /// true when it was reset, so the caller can retry the grant immediately.
    @discardableResult
    static func repairAccessCacheIfNeeded() -> Bool {
        repairLock.lock()
        defer { repairLock.unlock() }
        guard Date().timeIntervalSince(lastRepairAt) >= repairInterval else { return false }
        lastRepairAt = Date()
        let ok = worse_query_reset_access_cache()
        if ok {
            invalidateProbeCache()
            log("sandbox: access cache reset — retrying the grant chain")
        } else {
            log("sandbox: access cache reset failed — Settings → Reset Access Cache")
        }
        return ok
    }

    static func grant(path: String, writable: Bool = false) -> Int64 {
        let clean = path.hasSuffix("/") && path.count > 1 ? String(path.dropLast()) : path
        var handle: Int64
        switch backend {
        case .kernel:
            handle = -1
        case .badQuery:
            var pathC = clean.utf8CString.map { Int8($0) }
            handle = bad_query(&pathC, true, nil, false)
        case .worseQuery:
            var pathC = clean.utf8CString.map { Int8($0) }
            // writable=true routes through grant_ex so a read-only token can
            // no longer fake a successful grant (spec D-03.3/D-04).
            handle = writable ? worse_query_grant_ex(&pathC, 1) : worse_query_grant(&pathC)
            // -5 = the App Group's Library/Caches is in a state the swap
            // cannot start from. Repair once (throttled) and ask again.
            if handle == -5, repairAccessCacheIfNeeded() {
                pathC = clean.utf8CString.map { Int8($0) }
                handle = writable ? worse_query_grant_ex(&pathC, 1) : worse_query_grant(&pathC)
            }
        case .hotd0g:
            _ = prepareHotd0gCarrier()
            handle = wq_hotdog_token(clean)
            if handle >= 0 {
                hotd0gCarrierLock.lock()
                hotd0gCarrierConfirmed = true
                hotd0gCarrierLock.unlock()
            }
        case .unsupported:
            handle = -1
        }
        // Diagnostics-only side effect (spec 02-00-ios27-grant-hardening):
        // the ~20 call sites keep treating the return value as opaque, so
        // failures surface here instead of being swallowed upstream.
        SandboxDiagnostics.record(code: handle, path: clean, backend: backend.displayName)
        return handle
    }

    private static let persistentGrantLock = NSLock()
    private static var persistentGrants: [String: Int64] = [:]

    /// Releases the extension handles cached for hotd0g and drops its XPC and
    /// carrier caches. The next grant reconnects and re-runs carrier discovery.
    private static func dropHotd0gGrants() {
        persistentGrantLock.lock()
        let handles = persistentGrants.values.filter { $0 >= 0 }
        persistentGrants.removeAll()
        persistentGrantLock.unlock()
        for handle in handles {
            _ = releaseSandboxExtension(handle)
        }
        wq_hotdog_reset()
        hotd0gCarrierLock.lock()
        hotd0gCarrierConfirmed = false
        lastHotd0gCarrierAttempt = .distantPast
        hotd0gCarrierLock.unlock()
    }

    private static let hotd0gCarrierLock = NSLock()
    private static var hotd0gCarrierConfirmed = false
    private static var lastHotd0gCarrierAttempt: Date = .distantPast
    /// Minimum gap between local-carrier attempts when none is ready.
    private static let hotd0gCarrierRetryInterval: TimeInterval = 30

    /// On iOS 18 hotd0g needs a FileProvider carrier. The app's own shared
    /// Documents folder is exposed through LocalStorage; a small file in it
    /// makes a real carrier bookmark even when iCloud Drive is off. A carrier
    /// already present in UserDefaults (picked folder or automatic source)
    /// always wins because wq_hotdog_has_carrier() checks it first.
    @discardableResult
    static func prepareHotd0gCarrier(force: Bool = false) -> Bool {
        guard backend == .hotd0g else { return false }
        hotd0gCarrierLock.lock()
        defer { hotd0gCarrierLock.unlock() }
        if hotd0gCarrierConfirmed { return true }
        if wq_hotdog_has_carrier() {
            hotd0gCarrierConfirmed = true
            return true
        }
        if !force,
           Date().timeIntervalSince(lastHotd0gCarrierAttempt) < hotd0gCarrierRetryInterval {
            return false
        }
        lastHotd0gCarrierAttempt = Date()
        guard let documents = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else {
            log("sandbox: hotd0g no pudo localizar Documents para el carrier")
            return false
        }
        let carrier = documents.appendingPathComponent(".carrier")
        if !FileManager.default.fileExists(atPath: carrier.path) {
            do {
                try Data("NSV3 hotd0g carrier".utf8).write(to: carrier, options: .atomic)
            } catch {
                log("sandbox: hotd0g no pudo crear el carrier local: \(error.localizedDescription)")
                return false
            }
        }
        // Start from a clean connection/carrier-search state. A saved picker
        // carrier lives in UserDefaults and survives this reset.
        wq_hotdog_reset()
        let ok = wq_hotdog_set_carrier_url(carrier)
        if ok {
            hotd0gCarrierConfirmed = true
            clearProbeCacheOnly()
            log("sandbox: hotd0g local carrier ready en Documents/.carrier")
            return true
        }
        log("sandbox: hotd0g local carrier rechazado — \(hotd0gDiagnosticSummary())")
        return false
    }

    private static var hotd0gIdentityProblem: String? {
        guard backend == .hotd0g,
              let pointer = nsv3_hotdog_identity_problem() else {
            return nil
        }
        return String(cString: pointer)
            .replacingOccurrences(of: "WQ Files", with: "NS V3")
    }

    /// One line for the Log tab, the compatibility sheet and the patch
    /// error. Status comes from the bridge, carrier is the actual validated
    /// state and the signature flags explain a refused VoiceShortcuts XPC.
    static func hotd0gDiagnosticSummary() -> String {
        guard backend == .hotd0g else { return backend.displayName }
        var parts = [wq_hotdog_status().replacingOccurrences(of: "WQ Files", with: "NS V3")]
        parts.append(wq_hotdog_has_carrier() ? "carrier listo" : "carrier ausente")
        parts.append(wq_hotdog_entitled() ? "firma Siri/dev presente" : "firma sin Siri/dev")
        if let problem = hotd0gIdentityProblem {
            parts.append("firma: \(problem)")
        }
        return parts.joined(separator: " · ")
    }

    /// Real hotd0g test from the diagnostics screen: forget rejected-path and
    /// probe caches, make sure a carrier exists, then grant and list the app
    /// data root. Runs off the main thread.
    static func runHotd0gCheck() -> (ok: Bool, message: String) {
        guard backend == .hotd0g else {
            return (false, "hotd0g no es el backend activo (\(backend.displayName))")
        }
        invalidateWorseQueryCache()
        _ = prepareHotd0gCarrier(force: true)
        let path = ContainerStore.appDataRoot
        let handle = wq_hotdog_token(path)
        guard handle >= 0 else {
            let message = "No se pudo abrir la raíz de apps (token \(handle)). \(hotd0gDiagnosticSummary())"
            log("sandbox: hotd0g check FAILED — \(message)")
            return (false, message)
        }
        let entries = wq_hotdog_list_dir(path) ?? []
        _ = releaseSandboxExtension(handle)
        let ok = !entries.isEmpty
        let message = ok
            ? "hotd0g puede listar \(entries.count) contenedores de apps."
            : "hotd0g dio permiso a la raíz pero no devolvió contenedores. \(hotd0gDiagnosticSummary())"
        log("sandbox: hotd0g check \(ok ? "OK" : "FAILED") — \(message)")
        return (ok, message)
    }

    /// Save a folder the user picked under "On My iPhone" as the FileProvider
    /// carrier. The bridge only keeps the bookmark; the folder is not read.
    static func setHotd0gCarrier(url: URL) -> (ok: Bool, message: String) {
        guard backend == .hotd0g else {
            return (false, "hotd0g no es el backend activo")
        }
        guard wq_hotdog_set_carrier_url(url) else {
            let message = "La carpeta elegida no tiene un identificador FileProvider utilizable. \(hotd0gDiagnosticSummary())"
            log("sandbox: \(message)")
            return (false, message)
        }
        dropHotd0gGrants()
        clearProbeCacheOnly()
        log("sandbox: hotd0g carrier elegido: \(url.lastPathComponent)")
        return (true, "Carpeta carrier guardada. Ahora pulsa «Probar acceso a contenedores».")
    }

    /// Reuses a sandbox extension for the lifetime of the process. On iOS 26
    /// bad_query every fresh grant is a full XPC round trip; patch folders do
    /// not change between injections, so asking again only adds delay.
    static func grantCached(path: String) -> Int64 {
        let clean = path.hasSuffix("/") && path.count > 1 ? String(path.dropLast()) : path
        guard backend == .badQuery || backend == .worseQuery || backend == .hotd0g else {
            return grant(path: clean)
        }
        persistentGrantLock.lock()
        defer { persistentGrantLock.unlock() }
        if let existing = persistentGrants[clean], existing >= 0 {
            return existing
        }
        let handle = grant(path: clean)
        if handle >= 0 { persistentGrants[clean] = handle }
        return handle
    }

    /// Throwing variant for services that surface grant failures to the user
    /// instead of letting a negative handle cascade into a generic write error.
    static func grantOrThrow(path: String, writable: Bool = false) throws -> Int64 {
        let handle = grant(path: path, writable: writable)
        guard handle >= 0 else {
            throw GrantFailure.denied(
                code: handle,
                path: path,
                backend: backend.displayName
            )
        }
        return handle
    }

    /// Drops every cached worse_query token. Used by the retry path when a
    /// write hits EPERM/EACCES despite a successful grant — a stale token in
    /// the LRU cache is the usual suspect.
    static func invalidateWorseQueryCache() {
        switch backend {
        case .worseQuery:
            worse_query_forget_all()
        case .hotd0g:
            dropHotd0gGrants()
        default:
            return
        }
        probeCacheLock.lock()
        probeCache = nil
        probeCacheLock.unlock()
        log("sandbox: \(backend.displayName) token cache invalidated")
    }

    /// Grant → body → on EPERM/EACCES drop the token cache, re-grant and
    /// retry the body exactly once (spec D-05). Backend split:
    /// - kernel (iOS 17/18): grants do not exist here (-1 = "not needed"),
    ///   the body runs bare, exactly like the pre-hardening call sites that
    ///   ignored the handle.
    /// - badQuery (26.0–26.6.1): legacy grant-then-run semantics, no retry
    ///   (that backend has its own, already-verified behavior).
    /// - worseQuery (26.6.2+/27): the full retry chain via GrantRetry.withRetry.
    ///
    /// macOS harness note: on macOS the backend resolves to worseQuery
    /// (Darwin 27) but grants are meaningless — grant returns -1 and the
    /// verify_* harnesses rely on that being non-fatal — so the retry chain
    /// is iOS-only.
    static func withGrant<T>(
        directory: String,
        writable: Bool = false,
        body: () throws -> T
    ) throws -> T {
        switch backend {
        case .kernel:
            return try body()
        case .badQuery:
            _ = grant(path: directory)
            return try body()
        case .worseQuery, .hotd0g:
#if os(iOS)
            return try GrantRetry.withRetry(
                directory: directory,
                backend: backend.displayName,
                grant: { grant(path: $0, writable: writable) },
                invalidate: { invalidateWorseQueryCache() },
                body: body
            )
#else
            _ = grant(path: directory, writable: writable)
            return try body()
#endif
        case .unsupported:
            throw GrantFailure.denied(
                code: -1,
                path: directory,
                backend: backend.displayName
            )
        }
    }

    static func release(_ handle: Int64) {
        guard handle >= 0 else { return }
        switch backend {
        case .kernel:
            break
        case .badQuery:
            bad_query_release(handle)
        case .worseQuery:
            worse_query_release(handle)
        case .hotd0g:
            _ = releaseSandboxExtension(handle)
        case .unsupported:
            break
        }
    }
}
