import Foundation
import Darwin
import UIKit

/// Diagnostic layer for the sandbox grant chain (iOS 27 hardening, spec
/// 02-00-ios27-grant-hardening).
///
/// `SandboxAccess.grant` records every result here — the ~20 call sites keep
/// treating the return value as an opaque handle, so nothing else had to
/// change. When writes fail on iOS 27 the failure is no longer silent: the
/// UI banner and the settings-page diagnostics view read the last grant code
/// and the recent-record ring, and `exportText()` produces a paste-ready
/// report for remote attribution (spec decision: diagnostics before fixes).
enum SandboxDiagnostics {

    struct GrantRecord: Identifiable, Equatable {
        let id = UUID()
        let code: Int64
        let path: String
        let backend: String
        let at: Date
    }

    struct PatchFailure: Identifiable, Equatable {
        let id = UUID()
        let at: Date
        let project: String
        let stage: String
        let detail: String
    }

    private static let lock = NSLock()
    private static let ringLimit = 50
    private static var ring: [GrantRecord] = []
    private static var last: GrantRecord?
    private static var latestPatchFailure: PatchFailure?

    // MARK: - Recording

    /// Records one grant result. Called from `SandboxAccess.grant` before it
    /// returns; never changes the grant's return-value semantics.
    static func record(code: Int64, path: String, backend: String) {
        lock.lock()
        defer { lock.unlock() }
        let entry = GrantRecord(code: code, path: path, backend: backend, at: Date())
        last = entry
        ring.append(entry)
        if ring.count > ringLimit {
            ring.removeFirst(ring.count - ringLimit)
        }
    }

    /// The most recent grant result, or nil when no grant has run yet.
    static var lastGrant: GrantRecord? {
        lock.lock()
        defer { lock.unlock() }
        return last
    }

    /// A snapshot of the most recent records, oldest first.
    static var recentGrants: [GrantRecord] {
        lock.lock()
        defer { lock.unlock() }
        return ring
    }

    /// Forgets all recorded grants (used by tests and the diagnostics view's
    /// clear action).
    static func reset() {
        lock.lock()
        defer { lock.unlock() }
        ring.removeAll()
        last = nil
        latestPatchFailure = nil
    }

    /// Remembers why the last patch operation failed so the universal report
    /// can show the real stage/error instead of only `patch.error.apply`.
    static func recordPatchFailure(project: String, stage: String, detail: String) {
        lock.lock()
        defer { lock.unlock() }
        latestPatchFailure = PatchFailure(
            at: Date(),
            project: project,
            stage: stage,
            detail: detail
        )
    }

    static var lastPatchFailure: PatchFailure? {
        lock.lock()
        defer { lock.unlock() }
        return latestPatchFailure
    }

    // MARK: - Export

    /// Which flags candidate the C layer learned for this OS major, surfaced
    /// for remote attribution (the preference key is versioned per design
    /// D-03.2; before T-004 lands, the legacy key is what exists).
    private static var flagsPreferenceSummary: String {
        let defaults = UserDefaults.standard
        if let versioned = defaults.object(forKey: "wq.preferredQueryFlags.v\(AppInfo.versionTuple.major)") as? Int {
            return "v\(AppInfo.versionTuple.major)=candidate \(versioned)"
        }
        if let legacy = defaults.object(forKey: "wq.preferredQueryFlags") as? Int {
            return "legacy=\(legacy == 1 ? "alt" : "standard")"
        }
        return "not learned"
    }

    /// Paste-ready diagnostic report (modeled after LogView.shareText).
    /// Includes OS/build, machine, app version, backend, App Group, probe
    /// result, LS layout hit, and the recent grant ring.
    private static func signingApplicationIdentifier() -> String {
        let value = nsv3_signature_application_identifier()
        return (value?.isEmpty == false) ? value! : "(unavailable)"
    }

    private static func signingIdentifier() -> String {
        let value = nsv3_signature_identifier()
        return (value?.isEmpty == false) ? value! : "(unavailable)"
    }

    private static func redactedLogLine(_ line: String) -> String {
        var value = line
        let patterns: [(String, String)] = [
            (
                #"(?i)\b(sessionToken|session_token|license[_-]?key|password|passwd|hwid|authorization)\b\s*[:=]\s*[^\s,;]+"#,
                "$1=••••"
            ),
            (
                #"(?i)\bBearer\s+[A-Za-z0-9._~+/=-]+"#,
                "Bearer ••••"
            )
        ]
        for (pattern, replacement) in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            value = regex.stringByReplacingMatches(
                in: value,
                range: NSRange(value.startIndex..., in: value),
                withTemplate: replacement
            )
        }
        return value
    }

    static func exportText(
        probeResult: Bool? = nil,
        lsLayoutHit: String? = nil,
        logLines: [String] = []
    ) -> String {
        var lines: [String] = []
        let infoBuild = Bundle.main.object(
            forInfoDictionaryKey: "CFBundleVersion"
        ) as? String ?? "?"
        let dateFormatter = ISO8601DateFormatter()
        lines.append("NS V3 Diagnostics")
        lines.append("NS V3 \(NSV3Release.version) (build \(NSV3Release.build)) — Info \(AppInfo.appVersion) (\(infoBuild))")
        lines.append("Generated: \(dateFormatter.string(from: Date()))")
        lines.append("iOS \(AppInfo.osVersion) (\(AppInfo.osBuild)) — \(AppInfo.machineName)")
        lines.append("Device: \(UIDevice.current.model) · \(AppInfo.machineName)")
        lines.append("Installed bundle: \(Bundle.main.bundleIdentifier ?? "(unknown)")")
        lines.append("Signing application-identifier: \(signingApplicationIdentifier())")
        lines.append("Signing identifier: \(signingIdentifier())")
        lines.append("Backend: \(SandboxAccess.backend.displayName)")
        lines.append("App Group: \(SandboxAccess.appGroup ?? "(none)")")
        if SandboxAccess.backend == .hotd0g {
            lines.append("hotd0g: \(SandboxAccess.hotd0gDiagnosticSummary())")
        }
        if let probeResult {
            lines.append("Probe: \(probeResult ? "ok" : "FAILED")")
        } else {
            lines.append("Probe: not run")
        }
        if let lsLayoutHit {
            lines.append("LS layout hit: \(lsLayoutHit)")
        }
        lines.append("Flags preference: \(Self.flagsPreferenceSummary)")
        lines.append("")
        lines.append("Recent grants (oldest first, max \(ringLimit)):")
        let snapshot = recentGrants
        if snapshot.isEmpty {
            lines.append("  (none recorded)")
        } else {
            let df = DateFormatter()
            df.dateFormat = "HH:mm:ss"
            for entry in snapshot {
                let verdict = entry.code >= 0
                    ? "ok"
                    : "FAIL(\(entry.code) = \(GrantRetry.failureKey(for: entry.code)))"
                lines.append("  [\(df.string(from: entry.at))] \(entry.backend) \(verdict) path=\(entry.path)")
            }
        }
        if let failure = lastPatchFailure {
            let df = DateFormatter()
            df.dateFormat = "yyyy-MM-dd HH:mm:ss"
            lines.append("")
            lines.append("Last patch failure:")
            lines.append("  [\(df.string(from: failure.at))] \(failure.project) · \(failure.stage)")
            lines.append("  \(failure.detail)")
        }
        if !logLines.isEmpty {
            lines.append("")
            lines.append("Recent log (last \(logLines.count) lines):")
            lines.append(contentsOf: logLines.map { redactedLogLine($0) })
        }
        return lines.joined(separator: "\n")
    }
}
