// ZyronAuth Native iOS SDK v1.0 (Swift 5.9+ · iOS 14+ · Zero third-party dependencies)
// Collects hardware/OS/network/VPN/security telemetry, persistent Keychain HWID,
// optional CoreLocation GPS (when authorized), RSA-3072 signature verification,
// and zero-OOM streaming Cloud Loader downloads.

import Foundation
import UIKit
import Security
import Network
import CoreLocation
import CFNetwork

public enum ZyronIOSStatus: String, Sendable {
    case ok = "OK"
    case invalidKey = "LICENSE_NOT_FOUND"
    case expired = "LICENSE_EXPIRED"
    case banned = "LICENSE_BANNED"
    case hwidMismatch = "HWID_MISMATCH"
    case versionBlocked = "VERSION_BLOCKED"
    case tamperDetected = "TAMPER_DETECTED"
    case networkError = "NETWORK_ERROR"
    case error = "ERROR"
}

public struct ZyronIOSGeo: Sendable {
    public let exactIp: String
    public let country: String
    public let countryCode: String
    public let region: String
    public let city: String
    public let isp: String
    public let lat: Double?
    public let lon: Double?
    public let timezone: String
}

public struct ZyronIOSResult: Sendable {
    public let status: ZyronIOSStatus
    public let success: Bool
    public let message: String
    public let errorCode: String
    public let sessionToken: String
    public let username: String
    public let expiresAt: String
    public let level: Int
    public let exactIp: String
    public let geo: ZyronIOSGeo?
    public let marketingName: String
    public let raw: [String: Any]
}

public final class ZyronAuthIOS: NSObject, CLLocationManagerDelegate {
    private let baseUrl: String
    private let appKey: String
    private let appVersion: String
    private let rsaPublicKeyPem: String
    private let requireSignedResponses: Bool
    private let session: URLSession
    private let downloadSession: URLSession

    public private(set) var sessionToken: String = ""
    public private(set) var lastExactIp: String = ""
    public private(set) var lastGeo: ZyronIOSGeo?

    private var locationManager: CLLocationManager?
    private var locationContinuation: CheckedContinuation<CLLocation?, Never>?

    public init(
        baseUrl: String = ZyronConfig.baseUrl,
        appKey: String = ZyronConfig.appKey,
        version: String = ZyronConfig.version,
        rsaPublicKeyPem: String = ZyronConfig.rsaPublicKeyPem,
        requireSignedResponses: Bool = ZyronConfig.requireSignedResponses
    ) {
        self.baseUrl = baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        self.appKey = appKey
        self.appVersion = version
        self.rsaPublicKeyPem = rsaPublicKeyPem
        self.requireSignedResponses = requireSignedResponses
        let cfg = URLSessionConfiguration.ephemeral
        // Login, activation and telemetry are small JSON requests. Keep their
        // total wait short so a dead Zyron endpoint cannot freeze the login
        // for two minutes. Cloud Loader downloads use downloadSession below.
        cfg.timeoutIntervalForRequest = 10
        cfg.timeoutIntervalForResource = 30
        self.session = URLSession(configuration: cfg)
        let downloadCfg = URLSessionConfiguration.ephemeral
        downloadCfg.timeoutIntervalForRequest = 20
        downloadCfg.timeoutIntervalForResource = 300
        self.downloadSession = URLSession(configuration: downloadCfg)
        super.init()
    }

    // MARK: - Persistent Keychain HWID (survives reinstalls on the same iPhone)

    public func persistentDeviceId() -> String {
        let service = "com.zyronauth.sdk.hwid.\(appKey.prefix(12))"
        let account = "persistent_device_uuid"
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
           let data = item as? Data,
           let saved = String(data: data, encoding: .utf8),
           !saved.isEmpty {
            return saved
        }
        let fresh = UUID().uuidString.lowercased()
        if let data = fresh.data(using: .utf8) {
            let addQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: service,
                kSecAttrAccount as String: account,
                kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
                kSecValueData as String: data,
            ]
            SecItemAdd(addQuery as CFDictionary, nil)
        }
        return fresh
    }

    public var hwid: String {
        "ios:\(persistentDeviceId())"
    }

    // MARK: - NS V3 session restore

    /// Restores the in-memory license token for a session already validated by
    /// NS V3 and persisted in its Keychain. The official SDK only sets the token
    /// from activate()/login()/register()/init() responses, so this small bridge
    /// lets NS V3 keep using its saved session for telemetry and Cloud Loader
    /// streaming without reactivating the same license on every launch.
    public func restoreSession(_ token: String) {
        self.sessionToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Native iOS Hardware, OS, Network & Security Telemetry

    private static func sysctlString(_ name: String) -> String {
        var size: size_t = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return "" }
        var buf = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buf, &size, nil, 0) == 0 else { return "" }
        return String(cString: buf)
    }

    private static func utsMachineAndKernel() -> (machine: String, kernel: String) {
        var sys = utsname()
        uname(&sys)
        let machine = withUnsafePointer(to: &sys.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: Int(_SYS_NAMELEN)) { String(cString: $0) }
        }
        let release = withUnsafePointer(to: &sys.release) {
            $0.withMemoryRebound(to: CChar.self, capacity: Int(_SYS_NAMELEN)) { String(cString: $0) }
        }
        return (machine, release)
    }

    private static func localIpAndVpn() -> (localIp: String, vpnActive: Bool, interfaceType: String) {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return ("", false, "unknown") }
        defer { freeifaddrs(ifaddr) }

        var wifiIp = ""
        var cellIp = ""
        var vpnActive = false
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let cur = ptr {
            let flags = Int32(cur.pointee.ifa_flags)
            let isUp = (flags & IFF_UP) != 0 && (flags & IFF_RUNNING) != 0
            let name = String(cString: cur.pointee.ifa_name)
            if isUp && (name.hasPrefix("utun") || name.hasPrefix("ppp") || name.hasPrefix("ipsec") || name.hasPrefix("tun") || name.hasPrefix("tap")) {
                if let addr = cur.pointee.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) || addr.pointee.sa_family == UInt8(AF_INET6) {
                    vpnActive = true
                }
            }
            if isUp, let addr = cur.pointee.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) {
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                if getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                    let ip = String(cString: host)
                    if name == "en0" { wifiIp = ip }
                    else if name == "pdp_ip0" { cellIp = ip }
                }
            }
            ptr = cur.pointee.ifa_next
        }
        if !wifiIp.isEmpty { return (wifiIp, vpnActive, "wifi") }
        if !cellIp.isEmpty { return (cellIp, vpnActive, "cellular") }
        return ("", vpnActive, "other")
    }

    private static func isProxyConfigured() -> Bool {
        guard let settings = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any] else {
            return false
        }
        if let httpEnable = settings["HTTPEnable"] as? Int, httpEnable == 1 { return true }
        if let httpsEnable = settings["HTTPSEnable"] as? Int, httpsEnable == 1 { return true }
        if let socksEnable = settings["SOCKSEnable"] as? Int, socksEnable == 1 { return true }
        if let pac = settings["ProxyAutoConfigEnable"] as? Int, pac == 1 { return true }
        return false
    }

    private static func isDebuggerAttached() -> Bool {
        var info = kinfo_proc()
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        var size = MemoryLayout<kinfo_proc>.stride
        let ok = sysctl(&mib, UInt32(mib.count), &info, &size, nil, 0)
        return ok == 0 && (info.kp_proc.p_flag & P_TRACED) != 0
    }

    private static func jailbreakSignals() -> [String] {
        #if targetEnvironment(simulator)
        return []
        #else
        var hits: [String] = []
        let paths = [
            "/Applications/Cydia.app",
            "/Applications/Sileo.app",
            "/Applications/Zebra.app",
            "/Library/MobileSubstrate/MobileSubstrate.dylib",
            "/var/jb",
            "/var/jb/usr/bin/ssh",
            "/usr/sbin/sshd",
            "/bin/bash",
            "/etc/apt",
        ]
        for p in paths where FileManager.default.fileExists(atPath: p) {
            hits.append(p)
        }
        let probe = "/private/zyron_jb_\(UUID().uuidString)"
        if (try? "1".write(toFile: probe, atomically: true, encoding: .utf8)) != nil {
            try? FileManager.default.removeItem(atPath: probe)
            hits.append("writable_private")
        }
        return hits
        #endif
    }

    private static func diskStats() -> (total: Int64, free: Int64) {
        guard let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()) else {
            return (0, 0)
        }
        let total = (attrs[.systemSize] as? NSNumber)?.int64Value ?? 0
        let free = (attrs[.systemFreeSize] as? NSNumber)?.int64Value ?? 0
        return (total, free)
    }

    @MainActor
    private func collectDevicePayload(gpsLocation: CLLocation?) -> [String: Any] {
        let dev = UIDevice.current
        let prevBatMon = dev.isBatteryMonitoringEnabled
        dev.isBatteryMonitoringEnabled = true
        let batLevel = dev.batteryLevel
        let batState: String
        switch dev.batteryState {
        case .unplugged: batState = "unplugged"
        case .charging: batState = "charging"
        case .full: batState = "full"
        default: batState = "unknown"
        }
        dev.isBatteryMonitoringEnabled = prevBatMon

        let uts = Self.utsMachineAndKernel()
        let net = Self.localIpAndVpn()
        let disk = Self.diskStats()
        let jb = Self.jailbreakSignals()
        let screen = UIScreen.main
        let proc = ProcessInfo.processInfo

        let thermal: String
        switch proc.thermalState {
        case .nominal: thermal = "nominal"
        case .fair: thermal = "fair"
        case .serious: thermal = "serious"
        case .critical: thermal = "critical"
        @unknown default: thermal = "unknown"
        }

        #if targetEnvironment(simulator)
        let isSim = true
        #else
        let isSim = false
        #endif

        let arch: String
        #if arch(arm64)
        arch = "arm64"
        #elseif arch(x86_64)
        arch = "x86_64"
        #else
        arch = "unknown"
        #endif

        var payload: [String: Any] = [
            "hwid": hwid,
            "version": appVersion,
            "sdkVersion": "ios-swift-1.0",
            "device": [
                "persistentId": persistentDeviceId(),
                "idfv": dev.identifierForVendor?.uuidString ?? "",
                "name": dev.name,
                "model": dev.model,
                "machineId": uts.machine,
                "systemName": dev.systemName,
                "systemVersion": dev.systemVersion,
                "osBuild": Self.sysctlString("kern.osversion"),
                "kernelVersion": uts.kernel,
                "architecture": arch,
                "cpuCount": proc.processorCount,
                "physicalMemoryBytes": proc.physicalMemory,
                "diskTotalBytes": disk.total,
                "diskFreeBytes": disk.free,
                "screenWidth": Int(screen.nativeBounds.width),
                "screenHeight": Int(screen.nativeBounds.height),
                "screenScale": Double(screen.scale),
                "batteryLevel": Double(batLevel),
                "batteryState": batState,
                "isLowPowerMode": proc.isLowPowerModeEnabled,
                "thermalState": thermal,
                "uptimeSeconds": Int64(proc.systemUptime),
                "locale": Locale.current.identifier,
                "languageCode": Locale.current.language.languageCode?.identifier ?? Locale.preferredLanguages.first ?? "",
                "regionCode": Locale.current.region?.identifier ?? "",
                "timezone": TimeZone.current.identifier,
            ],
            "network": [
                "interface": net.interfaceType,
                "localIp": net.localIp,
                "vpnActive": net.vpnActive,
                "proxyEnabled": Self.isProxyConfigured(),
            ],
            "security": [
                "jailbreakDetected": !jb.isEmpty,
                "jailbreakIndicators": jb,
                "isSimulator": isSim,
                "isDebuggerAttached": Self.isDebuggerAttached(),
            ],
            "appMeta": [
                "bundleId": Bundle.main.bundleIdentifier ?? "",
                "version": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? appVersion,
                "build": Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "",
            ],
        ]

        if let loc = gpsLocation {
            let iso = ISO8601DateFormatter().string(from: loc.timestamp)
            payload["location"] = [
                "lat": loc.coordinate.latitude,
                "lon": loc.coordinate.longitude,
                "accuracyMeters": loc.horizontalAccuracy,
                "altitudeMeters": loc.altitude,
                "timestamp": iso,
            ]
        }
        return payload
    }

    // MARK: - Optional Exact GPS (requires NSLocationWhenInUseUsageDescription in Info.plist)

    @MainActor
    public func fetchOneShotGps(timeoutSeconds: Double = 6.0) async -> CLLocation? {
        let mgr = CLLocationManager()
        let status = mgr.authorizationStatus
        if status == .denied || status == .restricted { return nil }
        if status == .notDetermined {
            mgr.requestWhenInUseAuthorization()
        }
        self.locationManager = mgr
        mgr.delegate = self
        mgr.desiredAccuracy = kCLLocationAccuracyBest

        return await withCheckedContinuation { cont in
            self.locationContinuation = cont
            mgr.requestLocation()
            DispatchQueue.main.asyncAfter(deadline: .now() + timeoutSeconds) { [weak self] in
                guard let self, let pending = self.locationContinuation else { return }
                self.locationContinuation = nil
                self.locationManager?.stopUpdatingLocation()
                pending.resume(returning: nil)
            }
        }
    }

    public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let pending = locationContinuation else { return }
        locationContinuation = nil
        pending.resume(returning: locations.last)
    }

    public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard let pending = locationContinuation else { return }
        locationContinuation = nil
        pending.resume(returning: nil)
    }

    // MARK: - RSA-3072 Response Verification (Anti-Crack / Anti-MITM)

    private func verifyAsymmetricSignature(_ json: [String: Any], expectedNonce: String) -> Bool {
        if !requireSignedResponses || rsaPublicKeyPem.isEmpty { return true }
        guard let payloadStr = json["asymmetricPayload"] as? String,
              let sigB64 = json["asymmetricSignature"] as? String,
              let payloadData = payloadStr.data(using: .utf8),
              let sigData = Data(base64Encoded: sigB64) else {
            return false
        }
        let cleaned = rsaPublicKeyPem
            .replacingOccurrences(of: "-----BEGIN PUBLIC KEY-----", with: "")
            .replacingOccurrences(of: "-----END PUBLIC KEY-----", with: "")
            .components(separatedBy: .whitespacesAndNewlines)
            .joined()
        guard let der = Data(base64Encoded: cleaned) else { return false }
        let attrs: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass as String: kSecAttrKeyClassPublic,
        ]
        var err: Unmanaged<CFError>?
        guard let secKey = SecKeyCreateWithData(der as CFData, attrs as CFDictionary, &err) else {
            return false
        }
        guard SecKeyVerifySignature(secKey, .rsaSignatureMessagePKCS1v15SHA256, payloadData as CFData, sigData as CFData, &err) else {
            return false
        }
        if let signedObj = try? JSONSerialization.jsonObject(with: payloadData) as? [String: Any] {
            if let rn = signedObj["requestNonce"] as? String, rn != expectedNonce {
                return false
            }
            if let ts = signedObj["timestamp"] as? TimeInterval, abs(Date().timeIntervalSince1970 - ts) > 300 {
                return false
            }
        }
        return true
    }

    // MARK: - Core HTTP Request Helper

    private func randomNonce() -> String {
        var bytes = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    private func postIOS(endpoint: String, extraFields: [String: Any], includeGps: Bool) async -> ZyronIOSResult {
        let gps = includeGps ? await fetchOneShotGps() : nil
        var body = await collectDevicePayload(gpsLocation: gps)
        for (k, v) in extraFields { body[k] = v }
        let nonce = randomNonce()
        body["requestNonce"] = nonce

        guard let url = URL(string: "\(baseUrl)/ios/\(endpoint)"),
              let rawBody = try? JSONSerialization.data(withJSONObject: body) else {
            return ZyronIOSResult(status: .error, success: false, message: "Invalid request URL or payload.", errorCode: "BAD_REQUEST", sessionToken: "", username: "", expiresAt: "", level: 0, exactIp: "", geo: nil, marketingName: "", raw: [:])
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(appKey, forHTTPHeaderField: "X-App-Key")
        req.httpBody = rawBody

        do {
            let (data, _) = try await session.data(for: req)
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return ZyronIOSResult(status: .networkError, success: false, message: "Invalid JSON response.", errorCode: "BAD_JSON", sessionToken: "", username: "", expiresAt: "", level: 0, exactIp: "", geo: nil, marketingName: "", raw: [:])
            }
            let ok = (json["success"] as? Bool) == true
            if ok && !verifyAsymmetricSignature(json, expectedNonce: nonce) {
                return ZyronIOSResult(status: .tamperDetected, success: false, message: "RSA-3072 signature verification failed.", errorCode: "TAMPER_DETECTED", sessionToken: "", username: "", expiresAt: "", level: 0, exactIp: "", geo: nil, marketingName: "", raw: json)
            }
            let errCode = json["errorCode"] as? String ?? ""
            let msg = json["message"] as? String ?? ""
            let tok = json["sessionToken"] as? String ?? ""
            if !tok.isEmpty { self.sessionToken = tok }
            let exactIp = json["exactIp"] as? String ?? ""
            if !exactIp.isEmpty { self.lastExactIp = exactIp }

            var geoObj: ZyronIOSGeo? = nil
            if let g = json["geo"] as? [String: Any] {
                geoObj = ZyronIOSGeo(
                    exactIp: exactIp,
                    country: g["country"] as? String ?? "",
                    countryCode: g["countryCode"] as? String ?? "",
                    region: g["region"] as? String ?? "",
                    city: g["city"] as? String ?? "",
                    isp: g["isp"] as? String ?? "",
                    lat: g["lat"] as? Double,
                    lon: g["lon"] as? Double,
                    timezone: g["timezone"] as? String ?? ""
                )
                self.lastGeo = geoObj
            }
            let iosDev = json["iosDevice"] as? [String: Any]
            let marketing = iosDev?["marketingName"] as? String ?? ""
            let status: ZyronIOSStatus = ok ? .ok : (ZyronIOSStatus(rawValue: errCode) ?? .error)
            return ZyronIOSResult(
                status: status,
                success: ok,
                message: msg,
                errorCode: errCode,
                sessionToken: tok,
                username: json["username"] as? String ?? "",
                expiresAt: json["expiresAt"] as? String ?? "",
                level: json["level"] as? Int ?? 1,
                exactIp: exactIp,
                geo: geoObj,
                marketingName: marketing,
                raw: json
            )
        } catch {
            return ZyronIOSResult(status: .networkError, success: false, message: error.localizedDescription, errorCode: "NETWORK_ERROR", sessionToken: "", username: "", expiresAt: "", level: 0, exactIp: "", geo: nil, marketingName: "", raw: [:])
        }
    }

    // MARK: - Public Native iOS API Methods

    public func initSession(includeGps: Bool = false) async -> ZyronIOSResult {
        await postIOS(endpoint: "init", extraFields: [:], includeGps: includeGps)
    }

    public func activate(license: String, includeGps: Bool = false) async -> ZyronIOSResult {
        await postIOS(endpoint: "activate", extraFields: ["license": license], includeGps: includeGps)
    }

    public func login(username: String, password: String, includeGps: Bool = false) async -> ZyronIOSResult {
        await postIOS(endpoint: "login", extraFields: ["username": username, "password": password], includeGps: includeGps)
    }

    public func register(username: String, password: String, license: String, includeGps: Bool = false) async -> ZyronIOSResult {
        await postIOS(endpoint: "register", extraFields: ["username": username, "password": password, "license": license], includeGps: includeGps)
    }

    public func sendTelemetry(includeGps: Bool = false) async -> ZyronIOSResult {
        await postIOS(endpoint: "telemetry", extraFields: ["sessionToken": sessionToken], includeGps: includeGps)
    }

    /// Streams a Cloud Loader file (up to 100 MB) directly to disk with minimal RAM usage.
    public func downloadCloudFile(fileId: String, destinationURL: URL) async throws {
        guard let url = URL(string: "\(baseUrl)/ios/file/stream") else {
            throw URLError(.badURL)
        }
        let body: [String: Any] = [
            "fileId": fileId,
            "sessionToken": sessionToken,
            "hwid": hwid,
            "requestNonce": randomNonce(),
        ]
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(appKey, forHTTPHeaderField: "X-App-Key")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (tempUrl, response) = try await downloadSession.download(for: req)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        try? FileManager.default.removeItem(at: destinationURL)
        try FileManager.default.moveItem(at: tempUrl, to: destinationURL)
    }
}
