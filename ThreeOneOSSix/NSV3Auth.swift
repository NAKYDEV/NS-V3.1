import Foundation
import Security
import SwiftUI
import CryptoKit
import UIKit
import CoreLocation
import Darwin

struct NSV3PatchInfo {
    let title: String
    let game: Int
    let uuid: String
    let fileId: String
    let sha256: String
}

struct NSV3Session: Codable, Equatable {
    let token: String
    let hwid: String
    let licenseExpiry: Date?
}

private struct NSV3Error: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

@MainActor
final class NSV3LocationPermission: NSObject, CLLocationManagerDelegate {
    static let shared = NSV3LocationPermission()

    private let manager = CLLocationManager()
    private var continuations: [CheckedContinuation<Bool, Never>] = []

    private override init() {
        super.init()
        manager.delegate = self
    }

    var authorizationStatus: CLAuthorizationStatus {
        manager.authorizationStatus
    }

    /// Requests "while using the app" access once and returns whether precise
    /// location is available. The SDK's GPS probe is only started after this
    /// callback, so granting the prompt on the first login can already produce
    /// exact coordinates for activation and telemetry.
    func requestIfNeeded() async -> Bool {
        let status = manager.authorizationStatus
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            return true
        case .denied, .restricted:
            return false
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                continuations.append(continuation)
                if continuations.count == 1 {
                    manager.requestWhenInUseAuthorization()
                }
            }
        @unknown default:
            return false
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        guard status != .notDetermined else { return }
        let granted = status == .authorizedWhenInUse || status == .authorizedAlways
        Task { @MainActor [weak self] in
            guard let self, !self.continuations.isEmpty else { return }
            let pending = self.continuations
            self.continuations.removeAll()
            for continuation in pending {
                continuation.resume(returning: granted)
            }
        }
    }
}

@MainActor
final class NSV3AuthSession: ObservableObject {
    @Published private(set) var isAuthenticated = false
    @Published private(set) var isBusy = false
    @Published var statusMessage = ""
    @Published var errorMessage: String?
    @Published private(set) var rememberedKey = ""
    private(set) var session: NSV3Session?

    private static let service = "com.nssoftware.nsv3.session.v1"
    private static let sessionAccount = "session"
    private static let rememberedKeyAccount = "remembered-license-key-v1"
    private var telemetryToken = ""
    private var telemetryInFlight = false

    init() {
        rememberedKey = Self.readRememberedKey() ?? ""
        let autoLogin = UserDefaults.standard.bool(forKey: "nsv3.autoLogin")
        if autoLogin, let stored = Self.readSession(), Self.isUsable(stored) {
            session = stored
            NSV3ZyronSDK.adopt(stored)
            isAuthenticated = true
        }
    }

    static func isUsable(_ session: NSV3Session) -> Bool {
        guard !session.token.isEmpty else { return false }
        guard let expiry = session.licenseExpiry else { return true }
        return expiry > Date()
    }

    func submit(_ rawKey: String) async {
        guard !isBusy else { return }
        let key = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            errorMessage = "Escribe tu licencia NS V3."
            return
        }
        // Ask for location when the user starts a login. This also covers a
        // saved SDK session that is resumed, so the next telemetry post can
        // include the exact GPS fix.
        let gpsAuthorized = await NSV3LocationPermission.shared.requestIfNeeded()
        // A stored, still-valid session can be resumed without calling
        // /login again. This keeps manual login from re-activating/resetting
        // the same license on every app open.
        if key == rememberedKey, let stored = Self.readSession(), Self.isUsable(stored) {
            session = stored
            NSV3ZyronSDK.adopt(stored)
            errorMessage = nil
            statusMessage = ""
            isAuthenticated = true
            return
        }
        isBusy = true
        errorMessage = nil
        statusMessage = "Validando licencia con Zyron..."
        defer {
            isBusy = false
            if !isAuthenticated { statusMessage = "" }
        }
        do {
            // License activation, RSA-3072 response verification, HWID and the
            // initial telemetry payload are handled by ZyronAuth's official
            // native iOS SDK. When location was granted, the activation also
            // carries the exact GPS fix.
            let result = await NSV3ZyronSDK.client.activate(license: key, includeGps: gpsAuthorized)
            let newSession: NSV3Session
            if result.success, !result.sessionToken.isEmpty {
                let expiry = NSV3Client.parseDate(result.raw["expiresAtIso"])
                    ?? NSV3Client.parseDate(result.expiresAt)
                newSession = NSV3Session(
                    token: result.sessionToken,
                    hwid: NSV3ZyronSDK.hwid,
                    licenseExpiry: expiry
                )
            } else if result.status == .hwidMismatch,
                      let legacyHWID = UIDevice.current.identifierForVendor?.uuidString,
                      let legacySession = try? await NSV3Client.login(key: key, hwid: legacyHWID) {
                // Licenses activated by NS V3 <= 3.27 are bound to the old
                // identifierForVendor HWID. Zyron requires an admin HWID reset
                // before they can move to the SDK's Keychain-persistent HWID;
                // keep those users signed in through the signed legacy client
                // instead of locking them out after this update.
                newSession = legacySession
            } else {
                throw NSV3Error(message: Self.loginErrorMessage(for: result))
            }
            NSV3ZyronSDK.adopt(newSession)
            Self.writeRememberedKey(key)
            rememberedKey = key
            statusMessage = "Descargando archivos de NS V3..."
            let count = await NSV3Patches.sync(newSession)
            Self.writeSession(newSession)
            session = newSession
            statusMessage = "Parches instalados: \(count) de \(NSV3Patches.entries.count)."
            isAuthenticated = true
            Task { await self.sendTelemetryIfNeeded() }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    /// Sends the richer native iOS telemetry (device, storage, battery,
    /// network/VPN and integrity signals, plus Zyron geolocation) once per
    /// license session. Exact GPS is included when the user grants location.
    func sendTelemetryIfNeeded() async {
        guard let session, NSV3ZyronSDK.isSDKSession(session),
              telemetryToken != session.token, !telemetryInFlight else { return }
        telemetryInFlight = true
        defer { telemetryInFlight = false }
        let gpsAuthorized = await NSV3LocationPermission.shared.requestIfNeeded()
        let result = await NSV3ZyronSDK.client.sendTelemetry(includeGps: gpsAuthorized)
        if result.success {
            telemetryToken = session.token
        }
    }

    private static func loginErrorMessage(for result: ZyronIOSResult) -> String {
        switch result.status {
        case .invalidKey: return "La licencia no existe o no es válida."
        case .expired: return "La licencia ha vencido."
        case .banned: return "La licencia está bloqueada."
        case .hwidMismatch: return "Esta licencia está vinculada a otro dispositivo."
        case .versionBlocked: return "Zyron bloqueó esta versión de la aplicación."
        case .tamperDetected: return "La respuesta de Zyron no pasó la verificación de seguridad."
        case .networkError:
            return result.message.isEmpty
                ? "No se pudo conectar con Zyron. Revisa tu conexión."
                : "No se pudo conectar con Zyron: \(result.message)"
        case .error, .ok:
            return result.message.isEmpty ? "Zyron no autorizó la licencia." : result.message
        }
    }

    func logout() {
        NSV3ZyronSDK.adopt(nil)
        telemetryToken = ""
        telemetryInFlight = false
        Self.deleteSession()
        session = nil
        isAuthenticated = false
        errorMessage = nil
        statusMessage = ""
    }

    private static func keychainQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    private static func readSession() -> NSV3Session? {
        var query = keychainQuery(account: sessionAccount)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(NSV3Session.self, from: data)
    }

    private static func writeSession(_ session: NSV3Session) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        SecItemDelete(keychainQuery(account: sessionAccount) as CFDictionary)
        var item = keychainQuery(account: sessionAccount)
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    private static func deleteSession() {
        SecItemDelete(keychainQuery(account: sessionAccount) as CFDictionary)
    }

    private static func readRememberedKey() -> String? {
        var query = keychainQuery(account: rememberedKeyAccount)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func writeRememberedKey(_ key: String) {
        let data = Data(key.utf8)
        SecItemDelete(keychainQuery(account: rememberedKeyAccount) as CFDictionary)
        var item = keychainQuery(account: rememberedKeyAccount)
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }
}

private enum NSV3Client {
    static let appKey = "d31dwhlu82ucmwpajgz37vdgvbd9gc1q"
    static let baseURL = "https://zyronauth.com"
    static let publicKeyBase64 = "MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAurxamaiK1QrlYkKFjaRGvXYnc2ZS2uMp/JwbrJq8f8hH7xBeVRCk8fRqRL1c2VkjIDZ6MNty6JKsUjay+6q47XNfgcrj23XjCl5zAkOPCZ+61VljHlmVqwyct9N2RaL2cCCPs/EiTvjeH6NM41sNipZsxN5jvUV0EqOUk0ODDaMeXB8l2l7oVZlLzYUKRwB0kWuwnMdgUs5HBaSGJxak651eqMRHmC5aJB3ibcBca4PH/MsfssEtY7BL5pxfEBQ0RzaAzzlaOM5GczMlAf5gFRqouKNtTB5sfna5FjXGAdm2aLakmzSCIVpuZ9GhG31V9SA8AMSj9t41+qZ8DcwdGm3L3Pw6KFEdKCdHcQaefK/6KK2tmAdI9ENktAb5FdGzeHLv+gzMbhnoumpkE3Fzzho4bpMU8GYz4RDHYb3vzogGvCqeP9m7Kguq/jNhbe/7nOPbM7PEBy/6YKd+xtkYqFMk+uOI9QrWpspwZaHgqTIzHXjuK49Xl0ifdRtNMQ9rAgMBAAE="

    static func login(key: String, hwid: String) async throws -> NSV3Session {
        let initFields: [String: Any] = [
            "version": "2.0.1", "hwid": hwid, "hwidV2": hwid
        ]
        let initResponse = try await post("/api/v1/init", fields: initFields)
        _ = try verify(initResponse.json, nonce: initResponse.nonce)

        let fields: [String: Any] = [
            "license": key, "version": "2.0.1", "hwid": hwid, "hwidV2": hwid
        ]
        let licenseResponse = try await post("/api/v1/license", fields: fields)
        let signed = try verify(licenseResponse.json, nonce: licenseResponse.nonce)
        guard let token = (signed["sessionToken"] as? String)
                ?? (signed["token"] as? String)
                ?? (signed["session_token"] as? String),
              !token.isEmpty else {
            throw NSV3Error(message: "Zyron no devolvió una sesión válida.")
        }
        let expiry = Self.parseDate(signed["expiresAtIso"]) ?? Self.parseDate(signed["expiresAt"])
        return NSV3Session(token: token, hwid: hwid, licenseExpiry: expiry)
    }

    static func fetchFileLegacy(fileId: String, session: NSV3Session) async throws -> Data {
        let fields: [String: Any] = [
            "fileId": fileId,
            "hwid": session.hwid,
            "hwidV2": session.hwid,
            "sessionToken": session.token
        ]
        let response = try await post("/api/v1/file", fields: fields, timeout: 90)
        let signed = try verify(response.json, nonce: response.nonce)
        guard let value = signed["contentB64"] as? String,
              let data = Data(base64Encoded: value) else {
            throw NSV3Error(message: "El Cloud Loader no devolvió el archivo.")
        }
        return data
    }

    static func fetchFile(fileId: String, session: NSV3Session) async throws -> Data {
        try await NSV3ZyronSDK.fetchFile(fileId: fileId, session: session)
    }

    static func onlineCheck(session: NSV3Session) async -> Bool {
        do {
            let fields: [String: Any] = [
                "version": "2.0.1", "hwid": session.hwid, "hwidV2": session.hwid
            ]
            let response = try await post("/api/v1/init", fields: fields)
            _ = try verify(response.json, nonce: response.nonce)
            return true
        } catch {
            return false
        }
    }

    static func fetchVariable(name: String, session: NSV3Session) async throws -> String {
        let fields: [String: Any] = [
            "name": name,
            "hwid": session.hwid,
            "hwidV2": session.hwid,
            "sessionToken": session.token
        ]
        let response = try await post("/api/v1/variable", fields: fields)
        let signed = try verify(response.json, nonce: response.nonce)
        guard let value = signed["value"] as? String else {
            throw NSV3Error(message: "Zyron no devolvió el aviso de actualización.")
        }
        return value
    }

    private static func post(_ path: String, fields: [String: Any], timeout: TimeInterval = 15) async throws -> (json: [String: Any], nonce: String) {
        let nonce = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        var body = fields
        body["requestNonce"] = nonce
        guard let url = URL(string: baseURL + path) else {
            throw NSV3Error(message: "URL de Zyron inválida.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(appKey, forHTTPHeaderField: "X-App-Key")
        request.setValue("3.1", forHTTPHeaderField: "X-Zyron-SDK-Version")
        request.setValue("NSV3/1.0", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        let http = response as? HTTPURLResponse
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NSV3Error(message: "Respuesta no válida de Zyron (HTTP \(http?.statusCode ?? 0)).")
        }
        if let ok = json["success"] as? Bool, !ok {
            throw NSV3Error(message: (json["message"] as? String) ?? "Zyron no autorizó la licencia.")
        }
        guard let status = http?.statusCode, (200..<300).contains(status) else {
            throw NSV3Error(message: (json["message"] as? String) ?? "Zyron rechazó la petición (HTTP \(http?.statusCode ?? 0)).")
        }
        return (json, nonce)
    }

    private static func verify(_ json: [String: Any], nonce: String) throws -> [String: Any] {
        guard let payload = json["asymmetricPayload"] as? String,
              let signatureText = json["asymmetricSignature"] as? String,
              let signature = Data(base64Encoded: signatureText),
              let message = payload.data(using: .utf8),
              let der = Data(base64Encoded: publicKeyBase64) else {
            throw NSV3Error(message: "Falta la firma de seguridad de Zyron.")
        }
        let attributes: [CFString: Any] = [
            kSecAttrKeyType: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass: kSecAttrKeyClassPublic
        ]
        guard let key = SecKeyCreateWithData(der as CFData, attributes as CFDictionary, nil) else {
            throw NSV3Error(message: "No se pudo preparar la clave RSA de Zyron.")
        }
        let valid = SecKeyVerifySignature(
            key, .rsaSignatureMessagePKCS1v15SHA256,
            message as CFData, signature as CFData, nil
        )
        guard valid,
              let signed = try JSONSerialization.jsonObject(with: message) as? [String: Any],
              (signed["success"] as? Bool) == true,
              let remoteNonce = signed["requestNonce"] as? String,
              remoteNonce == nonce else {
            throw NSV3Error(message: "La respuesta de Zyron no pasó la verificación de seguridad.")
        }
        let now = Date().timeIntervalSince1970
        let timestamp = (signed["timestamp"] as? NSNumber)?.doubleValue ?? now
        guard abs(timestamp - now) <= 120 else {
            throw NSV3Error(message: "La respuesta de Zyron está fuera de tiempo.")
        }
        return signed
    }

    static func parseDate(_ value: Any?) -> Date? {
        guard let text = value as? String, !text.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        if let date = iso.date(from: text) { return date }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: text)
    }
}

/// Small bridge between NS V3's persisted license session and ZyronAuth's
/// official native iOS SDK. New sessions are activated with the SDK and use
/// its streaming endpoint; legacy sessions keep working through the existing
/// signed /api/v1/file endpoint until the license is activated again.
enum NSV3ZyronSDK {
    static let client = ZyronAuthIOS()

    static var hwid: String { client.hwid }

    static func isSDKSession(_ session: NSV3Session) -> Bool {
        session.hwid == client.hwid && !session.token.isEmpty
    }

    static func adopt(_ session: NSV3Session?) {
        guard let session, isSDKSession(session) else {
            client.restoreSession("")
            return
        }
        client.restoreSession(session.token)
    }

    /// Downloads through the official SDK's streaming Cloud Loader directly to
    /// a destination file. If a legacy session is active, or the streaming
    /// endpoint is temporarily unavailable, the signed legacy loader is used.
    static func downloadCloudFile(fileId: String, session: NSV3Session, destination: URL) async throws {
        let fileManager = FileManager.default
        let directory = destination.deletingLastPathComponent()
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

        if isSDKSession(session) {
            client.restoreSession(session.token)
            let temporary = directory.appendingPathComponent(
                ".\(destination.lastPathComponent).\(UUID().uuidString).download"
            )
            try? fileManager.removeItem(at: temporary)
            do {
                try await client.downloadCloudFile(fileId: fileId, destinationURL: temporary)
                try? fileManager.removeItem(at: destination)
                try fileManager.moveItem(at: temporary, to: destination)
                return
            } catch {
                try? fileManager.removeItem(at: temporary)
            }
        }

        let data = try await NSV3Client.fetchFileLegacy(fileId: fileId, session: session)
        try? fileManager.removeItem(at: destination)
        try data.write(to: destination, options: .atomic)
    }

    /// In-memory variant used by patch parsing, audio playback and image
    /// decoding. The transfer itself is streamed by the SDK to a temporary file
    /// and only then loaded, avoiding the old base64 payload overhead.
    static func fetchFile(fileId: String, session: NSV3Session) async throws -> Data {
        guard isSDKSession(session) else {
            return try await NSV3Client.fetchFileLegacy(fileId: fileId, session: session)
        }
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("NSV3Downloads", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let temporary = directory.appendingPathComponent("\(fileId)-\(UUID().uuidString).bin")
        defer { try? FileManager.default.removeItem(at: temporary) }
        do {
            try await downloadCloudFile(fileId: fileId, session: session, destination: temporary)
            return try Data(contentsOf: temporary)
        } catch {
            return try await NSV3Client.fetchFileLegacy(fileId: fileId, session: session)
        }
    }
}

enum NSV3Patches {
    static let entries: [NSV3PatchInfo] = [
        NSV3PatchInfo(title: "Drag sin antena", game: 0, uuid: "107E5D27-1230-40F5-AE78-0B0A51EC66C5", fileId: "fil_87f0e6d0", sha256: "3818b4ce06c50d08f31aec4e55e509a8da7ec6766a2f7e2f49467be7b4744486"),
        NSV3PatchInfo(title: "Cabeza sin antena", game: 0, uuid: "D7C7CCF9-20A0-46A4-897C-BFF859FD5E33", fileId: "fil_66790ab2", sha256: "bd000a29b42ac5c5f055248946733a8d1db22929361678401edbe37577a66903"),
        NSV3PatchInfo(title: "Cuello sin antena", game: 0, uuid: "B6794D1A-1550-44E8-8BEF-CF38866035DB", fileId: "fil_e7bdb69d", sha256: "7995cad6dbaa79b4294bcb6e3b465701a735c7ae70c772c3dd28b93da7a0f4d2"),
        NSV3PatchInfo(title: "Pecho sin antena", game: 0, uuid: "9D8A9E05-24AA-419C-BC4A-0254529C38D4", fileId: "fil_56eb30d5", sha256: "7377efe72218491ba2018826ab8c70e09bc6e996456529e1585f84147ea8a018"),
        NSV3PatchInfo(title: "Bala Magica", game: 0, uuid: "E75308D9-2385-4C8A-BF66-F804BA1029D1", fileId: "fil_4eb86ab2", sha256: "6c0a4ff5720b560c6fe16bfdfb57fee9ad8e428b17420ce060036c3d3aaa629e"),
        NSV3PatchInfo(title: "Drag con antena", game: 0, uuid: "E28B2356-8CFB-4F49-B5B9-1989FB1A87F1", fileId: "fil_086cb989", sha256: "88957d65a05ded53bd02743ec87f7d51ca09ea297dbb15559e86837eba9c901e"),
        NSV3PatchInfo(title: "Cabeza con antena", game: 0, uuid: "303A328C-D3DD-480C-90D5-F3FA6EEE6B64", fileId: "fil_5bad0c0c", sha256: "88610afbda6fdfe5c3ca0c1faf7c4edb538ef77b9a0fc0b8fd5a81d2cc2efd99"),
        NSV3PatchInfo(title: "Cuello V2", game: 0, uuid: "769F654A-05D8-4A1E-8B17-70EC6C69BB4C", fileId: "fil_aa1e5e32", sha256: "195e5dab16035254f9a06b99ab6ef4995a9e2df4dad9d905506545b5bbd3cbf5"),
        NSV3PatchInfo(title: "Drag sin antena", game: 1, uuid: "7C6F1EF2-32B1-4780-9223-827C7C35E344", fileId: "fil_5ff0f5e7", sha256: "be13100b4a916229fe419eb5db1bf13ad14667d2d498276dc1099b311f2ea3f7"),
        NSV3PatchInfo(title: "Cabeza sin antena", game: 1, uuid: "C97CFD3B-329E-4A24-8973-9942E22E6658", fileId: "fil_875371e5", sha256: "98547b303429668727310bba8351df51ac85e9e2f26a4dd6d2a20b4e7d088b6c"),
        NSV3PatchInfo(title: "Cuello sin antena", game: 1, uuid: "0BBF5FB8-E6A0-41D1-9A51-C553A54649A6", fileId: "fil_0c978c1f", sha256: "4274086f55ef274a2c6bc6a9401d5f5c6dde0354eaaf82fde8ecfbeac74b563f"),
        NSV3PatchInfo(title: "Pecho sin antena", game: 1, uuid: "1E9A374D-5015-4211-A7C8-A2C7C124C517", fileId: "fil_3b1aee44", sha256: "91d13bc29623b5da9268defdde450abc6e7275e3686439c7e9efbe7dd60ed48e"),
        NSV3PatchInfo(title: "Bala Magica sin antena", game: 1, uuid: "7B984C6C-31CC-4A9B-8BF6-673CA9F5E182", fileId: "fil_16e1f77c", sha256: "c871883f81b8fd4f8623edb3ad85ab0b277121e6bf407aa51766a93a1f928854"),
        NSV3PatchInfo(title: "Drag con antena", game: 1, uuid: "CD22ED06-CB85-413D-95E7-151E104F5A9A", fileId: "fil_133e1659", sha256: "ccf69f8c0e8883e77c951468bb30d65471f6d4a37306741d83a2fee6d0183661"),
        NSV3PatchInfo(title: "Cabeza con antena", game: 1, uuid: "BF2A3A72-9C56-4408-8E2C-A1609D733547", fileId: "fil_5753460f", sha256: "859c8d02208f02f1f46df4e56409649e5918e6c1943874514b3d99e434aa0c7f"),
        NSV3PatchInfo(title: "Pecho con antena", game: 1, uuid: "5207431F-27DE-4872-8010-FB4C1A7C85EF", fileId: "fil_9782f150", sha256: "b900651e5b3245de2d8e2596d02854396e84c6afa696305a224d9ea4984d77c1"),
        NSV3PatchInfo(title: "Holo armas", game: 0, uuid: "9C7A9E85-47A2-4DFE-908C-DBE8C1EC7DBA", fileId: "fil_320e2593", sha256: "fdea172abb8d44752ad91dbd50c2636c84b2b338cf6e4f3f2e873bf23ac3e908"),
        NSV3PatchInfo(title: "Holo personaje verde", game: 0, uuid: "3BA84120-1131-4404-B75F-6D7E4777AE26", fileId: "fil_d827b641", sha256: "88ccb340578ea804f100d32400cbe9595f660b6336be0514c031c472f4a4415b")
    ]

    static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    static func sha256Hex(fileAt url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            guard let chunk = try? handle.read(upToCount: 1_048_576), !chunk.isEmpty else { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    static func installedCount() -> Int {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return 0 }
        let directory = base.appendingPathComponent("PatchProjects", isDirectory: true)
        return entries.reduce(into: 0) { count, patch in
            let file = directory.appendingPathComponent("\(patch.uuid).3105")
            if sha256Hex(fileAt: file) == patch.sha256 {
                count += 1
            }
        }
    }

    @MainActor
    static func sync(_ session: NSV3Session) async -> Int {
        let fm = FileManager.default
        guard let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return 0 }
        let dir = base.appendingPathComponent("PatchProjects", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        var installed = 0
        for patch in entries {
            let target = dir.appendingPathComponent("\(patch.uuid).3105")
            if sha256Hex(fileAt: target) == patch.sha256 {
                installed += 1
                continue
            }
            let temporary = dir.appendingPathComponent(".\(patch.uuid).\(UUID().uuidString).download")
            do {
                try await NSV3ZyronSDK.downloadCloudFile(
                    fileId: patch.fileId,
                    session: session,
                    destination: temporary
                )
                guard sha256Hex(fileAt: temporary) == patch.sha256 else {
                    try? fm.removeItem(at: temporary)
                    continue
                }
                try? fm.removeItem(at: target)
                try fm.moveItem(at: temporary, to: target)
                installed += 1
            } catch {
                try? fm.removeItem(at: temporary)
                log("nsv3: patch download failed \(patch.uuid): \(error.localizedDescription)")
            }
        }
        return installed
    }
}

enum NSV3Online {
    static func ping(session: NSV3Session) async -> Bool {
        if NSV3ZyronSDK.isSDKSession(session) {
            NSV3ZyronSDK.client.restoreSession(session.token)
            let result = await NSV3ZyronSDK.client.initSession(includeGps: false)
            return result.success
        }
        return await NSV3Client.onlineCheck(session: session)
    }
}

enum NSV3UpdateFeed {
    static func fetchNotice(session: NSV3Session) async throws -> String {
        try await NSV3Client.fetchVariable(name: "nsv3_update_notice", session: session)
    }
}

enum NSV3MusicFeed {
    static func fetchManifest(session: NSV3Session) async throws -> String {
        try await NSV3Client.fetchVariable(name: "nsv3_music_manifest", session: session)
    }

    static func fetchTrack(fileId: String, session: NSV3Session) async throws -> Data {
        try await NSV3Client.fetchFile(fileId: fileId, session: session)
    }
}

enum NSV3SecurityTerms {
    static let currentVersion = 1
}

struct NSV3SecurityConsentView: View {
    let alreadyAccepted: Bool
    let onAccept: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var declined = false
    @State private var requestingLocation = false
    @State private var logoPulse = false
    @AppStorage("nsv3.accent") private var accentIndex = 0
    @AppStorage("nsv3.customAccentHex") private var customAccentHex = ""
    @AppStorage("nsv3.animations") private var animations = true

    private var accent: Color {
        NSV3Theme.accent(accentIndex, customHex: customAccentHex)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.03, blue: 0.16),
                    Color(red: 0.02, green: 0.02, blue: 0.06),
                    Color.black
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            Circle()
                .fill(accent.opacity(logoPulse ? 0.42 : 0.22))
                .frame(width: 320, height: 320)
                .blur(radius: 85)
                .offset(x: 150, y: -310)
                .scaleEffect(logoPulse ? 1.10 : 0.90)
                .animation(
                    animations ? .easeInOut(duration: 2.8).repeatForever(autoreverses: true) : nil,
                    value: logoPulse
                )
                .allowsHitTesting(false)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 10) {
                        Image("NSV3Logo")
                            .resizable()
                            .interpolation(.high)
                            .scaledToFit()
                            .frame(width: 50, height: 35)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 6)
                            .nsv3Glass(radius: 16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(
                                        LinearGradient(
                                            colors: [Color.white.opacity(0.55), accent.opacity(0.35)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 0.7
                                    )
                            )
                            .shadow(
                                color: accent.opacity(logoPulse ? 0.65 : 0.20),
                                radius: logoPulse ? 16 : 6
                            )
                            .scaleEffect(logoPulse ? 1.035 : 0.985)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("NS V3")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("NS SOFTWARE")
                                .font(.system(size: 9, weight: .semibold))
                                .tracking(2.2)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Spacer(minLength: 4)
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white.opacity(0.75))
                                .frame(width: 34, height: 34)
                                .background(.white.opacity(0.08), in: Circle())
                        }
                        .buttonStyle(NSV3PressStyle())
                        .accessibilityLabel("Cerrar términos")
                    }
                    if alreadyAccepted {
                        acceptedContent
                    } else if declined {
                        blockedContent
                    } else {
                        consentContent
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 28)
                .padding(.bottom, 34)
            }
            .scrollIndicators(.hidden)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            guard animations else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                logoPulse = true
            }
        }
    }

    private var consentContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Aviso de seguridad")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("Lee y acepta antes de usar NS V3.")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.62))
            termsRows
            .padding(15)
            .nsv3Glass(radius: 24)
            Text("Al aceptar, se solicitará de inmediato la ubicación a iOS. Si la rechazas, la app se cerrará y este aviso volverá a salir cuando entres. Si ya la habías rechazado antes, se abrirán los Ajustes de iOS para activarla. El aviso solo queda aceptado cuando concedes la ubicación.")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
            Button {
                guard !requestingLocation else { return }
                NSV3Haptics.light()
                requestingLocation = true
                Task { @MainActor in
                    let permission = NSV3LocationPermission.shared
                    let previousStatus = permission.authorizationStatus
                    let wasDenied = previousStatus == .denied || previousStatus == .restricted
                    let authorized = await permission.requestIfNeeded()
                    requestingLocation = false
                    if authorized {
                        onAccept()
                        dismiss()
                    } else if wasDenied {
                        // iOS never shows the location prompt again after a
                        // denial. Send the user to the app's Settings page so
                        // they can enable it; the notice will continue here.
                        if let settings = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(settings, options: [:], completionHandler: nil)
                        }
                    } else {
                        // The user rejected the system location prompt.
                        // Do not save the consent, close the app, and show the
                        // notice again on the next launch.
                        exit(0)
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    if requestingLocation {
                        NSV3GlassSpinner(size: 16, lineWidth: 2.0, tint: .white)
                    } else {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.system(size: 15, weight: .bold))
                    }
                    Text(requestingLocation ? "SOLICITANDO UBICACIÓN..." : "ACEPTO Y CONTINÚO")
                        .font(.system(size: 15, weight: .bold))
                        .tracking(1.2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [accent, accent.opacity(0.58)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                        )
                        .shadow(color: accent.opacity(0.35), radius: 16, y: 8)
                )
            }
            .buttonStyle(NSV3PressStyle())
            .disabled(requestingLocation)
            Button {
                declined = true
            } label: {
                Text("NO ACEPTO")
                    .font(.system(size: 13, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.68))
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(NSV3PressStyle())
            Text("La seguridad y la confianza son primero.")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(accent.opacity(0.88))
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private var termsRows: some View {
        VStack(alignment: .leading, spacing: 15) {
            consentRow(
                icon: "checkmark.shield.fill",
                title: "Verificación del dispositivo",
                body: "Al aceptar y usar NS V3, autorizas a NS Software a solicitar y usar los permisos necesarios para verificar tu dispositivo y la integridad de la licencia, incluida la ubicación y los identificadores del dispositivo."
            )
            consentRow(
                icon: "exclamationmark.triangle.fill",
                title: "Protección de NS Software",
                body: "Si se detecta crack, manipulación, vulneración, robo de licencia o cualquier acto que afecte la integridad de NS Software o de NS Store, podremos bloquear temporal o permanentemente el uso de cualquier producto relacionado con NS Store y adoptar las medidas técnicas y contractuales que correspondan, incluida la suspensión o revocación de tu licencia."
            )
            consentRow(
                icon: "lock.shield.fill",
                title: "Acceso al dashboard",
                body: "Para acceder al dashboard debes aceptar este aviso y conceder la ubicación. Al pulsar Acepto, iOS mostrará su propio diálogo de permiso; debes confirmarlo una vez."
            )
        }
    }

    private var acceptedContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Términos aceptados")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("Tu aceptación está guardada. Puedes volver a leer el aviso cuando quieras desde este botón del login.")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.62))
                .fixedSize(horizontal: false, vertical: true)
            termsRows
                .padding(15)
                .nsv3Glass(radius: 24)
            Text("La seguridad y la confianza son primero.")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(accent.opacity(0.88))
                .frame(maxWidth: .infinity, alignment: .center)
            Button {
                dismiss()
            } label: {
                Text("CERRAR")
                    .font(.system(size: 14, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(accent.opacity(0.7))
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(NSV3PressStyle())
        }
    }

    private var blockedContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Acceso bloqueado")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            VStack(spacing: 14) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(accent)
                    .padding(18)
                    .background(accent.opacity(0.12), in: Circle())
                Text("Si no aceptas este aviso, no podrás acceder al dashboard de NS V3.")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                Text("Puedes volver a leer el aviso y aceptarlo cuando quieras.")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.58))
                    .multilineTextAlignment(.center)
                Text("La seguridad y la confianza son primero.")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(accent)
            }
            .frame(maxWidth: .infinity)
            .padding(20)
            .nsv3Glass(radius: 26)
            Button {
                declined = false
            } label: {
                Text("VOLVER A LEER EL AVISO")
                    .font(.system(size: 14, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(accent.opacity(0.7))
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(NSV3PressStyle())
        }
    }

    private func consentRow(icon: String, title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(.white)
                Text(body)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.64))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct NSV3DiscordProfile: Codable, Equatable {
    let id: String
    let username: String
    let globalName: String
    let avatar: String
    let banner: String?
    let bio: String?

    var displayName: String {
        globalName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? username : globalName
    }

    var avatarURL: URL? {
        if avatar.hasPrefix("a_") {
            return URL(string: "https://cdn.discordapp.com/avatars/\(id)/\(avatar).gif?size=256")
        }
        if !avatar.isEmpty {
            return URL(string: "https://cdn.discordapp.com/avatars/\(id)/\(avatar).png?size=256")
        }
        guard let numericID = UInt64(id) else { return nil }
        return URL(string: "https://cdn.discordapp.com/embed/avatars/\((numericID >> 22) % 6).png")
    }

    var bannerURL: URL? {
        guard let banner, !banner.isEmpty else { return nil }
        let animated = banner.hasPrefix("a_")
        let ext = animated ? "gif" : "png"
        return URL(string: "https://cdn.discordapp.com/banners/\(id)/\(banner).\(ext)?size=600")
    }
}

@MainActor
final class NSV3DiscordAuth: ObservableObject {
    static let shared = NSV3DiscordAuth()
    let clientID = "1532581930393014442"
    let redirectURI = "discord-1532581930393014442:/authorize/callback"
    let ownerDiscordID = "932762773404934214"
    private let profileKey = "nsv3.discord.profile"
    private let tokenKey = "nsv3.discord.oauth.token"
    private let stateKey = "nsv3.discord.oauth.state"

    @Published private(set) var profile: NSV3DiscordProfile?
    @Published private(set) var isBusy = false
    @Published var errorMessage: String?
    private var isAutoSyncing = false
    private var lastAutoSyncAt: Date?

    var isVerified: Bool { profile?.id == ownerDiscordID }

    init() {
        if let data = UserDefaults.standard.data(forKey: profileKey),
           let saved = try? JSONDecoder().decode(NSV3DiscordProfile.self, from: data) {
            profile = saved
        }
    }

    private func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func makeCodeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return base64URL(Data(bytes))
    }

    func startConnect() {
        let state = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        let verifier = makeCodeVerifier()
        let challenge = base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))
        UserDefaults.standard.set(state, forKey: stateKey)
        UserDefaults.standard.set(verifier, forKey: "nsv3.discord.oauth.verifier")
        errorMessage = nil
        var components = URLComponents(string: "https://discord.com/oauth2/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "identify"),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256")
        ]
        guard let url = components.url else {
            errorMessage = "No se pudo preparar la conexión con Discord."
            return
        }
        UIApplication.shared.open(url)
    }

    @discardableResult
    func handle(_ url: URL) -> Bool {
        let discordScheme = "discord-\(clientID)".lowercased()
        let isDiscordCallback = url.scheme?.lowercased() == discordScheme
            && url.path.lowercased() == "/authorize/callback"
        let isLegacyCallback = url.scheme?.lowercased() == "nsv3"
            && url.host?.lowercased() == "discord-callback"
        guard isDiscordCallback || isLegacyCallback else { return false }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        var values: [String: String] = [:]
        for item in items where item.value != nil { values[item.name] = item.value }
        guard values["state"] == UserDefaults.standard.string(forKey: stateKey) else {
            errorMessage = "La respuesta de Discord no se pudo validar. Inténtalo otra vez."
            return true
        }
        guard let code = values["code"], !code.isEmpty else {
            errorMessage = "Discord no devolvió el código de autorización."
            return true
        }
        Task { await exchangeCode(code) }
        return true
    }

    private func exchangeCode(_ code: String) async {
        isBusy = true
        defer { isBusy = false }
        guard let verifier = UserDefaults.standard.string(forKey: "nsv3.discord.oauth.verifier"),
              !verifier.isEmpty, let url = URL(string: "https://discord.com/api/v10/oauth2/token") else {
            errorMessage = "No se pudo completar la autorización de Discord."
            return
        }
        do {
            var query = URLComponents()
            query.queryItems = [
                URLQueryItem(name: "client_id", value: clientID),
                URLQueryItem(name: "grant_type", value: "authorization_code"),
                URLQueryItem(name: "code", value: code),
                URLQueryItem(name: "redirect_uri", value: redirectURI),
                URLQueryItem(name: "code_verifier", value: verifier)
            ]
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.httpBody = query.percentEncodedQuery?.data(using: .utf8)
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let token = json["access_token"] as? String, !token.isEmpty else {
                errorMessage = "Discord rechazó la autorización. Inténtalo otra vez."
                return
            }
            UserDefaults.standard.set(token, forKey: tokenKey)
            UserDefaults.standard.removeObject(forKey: "nsv3.discord.oauth.verifier")
            await fetchProfile(token: token)
        } catch {
            errorMessage = "No se pudo completar la autorización de Discord: \(error.localizedDescription)"
        }
    }

    private func fetchProfile(token: String) async {
        isBusy = true
        defer { isBusy = false }
        do {
            guard let url = URL(string: "https://discord.com/api/v10/users/@me") else { return }
            var request = URLRequest(url: url)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let id = json["id"] as? String,
                  let username = json["username"] as? String else {
                errorMessage = "No se pudo leer tu cuenta de Discord."
                return
            }
            let profile = NSV3DiscordProfile(
                id: id,
                username: username,
                globalName: json["global_name"] as? String ?? "",
                avatar: json["avatar"] as? String ?? "",
                banner: json["banner"] as? String,
                bio: json["bio"] as? String
            )
            self.profile = profile
            if let encoded = try? JSONEncoder().encode(profile) {
                UserDefaults.standard.set(encoded, forKey: profileKey)
            }
            UserDefaults.standard.set(id, forKey: "nsv3.discord.id")
            UserDefaults.standard.set(profile.displayName, forKey: "nsv3.discord.name")
            UserDefaults.standard.set(username, forKey: "nsv3.discord.handle")
            UserDefaults.standard.set(isVerified, forKey: "nsv3.discord.verified")
            UserDefaults.standard.set(profile.displayName, forKey: "nsv3.profileName")
            errorMessage = nil

            if let avatarURL = profile.avatarURL {
                let result = try? await URLSession.shared.data(from: avatarURL)
                if let imageData = result?.0, !imageData.isEmpty {
                    do {
                        try NSV3ProfileStore.saveAvatar(imageData)
                        NSV3ProfileStore.markAvatarFromDiscord(tag: avatarTag(profile))
                    } catch {
                        // Keep the current avatar if the new one cannot be written.
                    }
                    UserDefaults.standard.set(0, forKey: "nsv3.avatar.offsetX")
                    UserDefaults.standard.set(0, forKey: "nsv3.avatar.offsetY")
                    UserDefaults.standard.set(1.0, forKey: "nsv3.avatar.zoom")
                    UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "nsv3.avatarRevision")
                }
            }
        } catch {
            errorMessage = "No se pudo conectar Discord: \(error.localizedDescription)"
        }
    }

    /// Re-reads the linked Discord profile with the stored OAuth token so a
    /// newer avatar or animated banner is picked up without forcing the user
    /// to reconnect. Falls back to the cached profile when Discord cannot be
    /// reached.
    private func refreshProfileFromDiscord() async -> NSV3DiscordProfile? {
        guard let token = UserDefaults.standard.string(forKey: tokenKey), !token.isEmpty else {
            return profile
        }
        do {
            guard let url = URL(string: "https://discord.com/api/v10/users/@me") else {
                return profile
            }
            var request = URLRequest(url: url)
            request.timeoutInterval = 15
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let id = json["id"] as? String,
                  let username = json["username"] as? String else {
                return profile
            }
            let fresh = NSV3DiscordProfile(
                id: id,
                username: username,
                globalName: json["global_name"] as? String ?? "",
                avatar: json["avatar"] as? String ?? "",
                banner: json["banner"] as? String,
                bio: json["bio"] as? String
            )
            profile = fresh
            if let encoded = try? JSONEncoder().encode(fresh) {
                UserDefaults.standard.set(encoded, forKey: profileKey)
            }
            UserDefaults.standard.set(id, forKey: "nsv3.discord.id")
            UserDefaults.standard.set(fresh.displayName, forKey: "nsv3.discord.name")
            UserDefaults.standard.set(username, forKey: "nsv3.discord.handle")
            UserDefaults.standard.set(isVerified, forKey: "nsv3.discord.verified")
            return fresh
        } catch {
            return profile
        }
    }

    func disconnect() {
        profile = nil
        errorMessage = nil
        UserDefaults.standard.removeObject(forKey: profileKey)
        UserDefaults.standard.removeObject(forKey: tokenKey)
        UserDefaults.standard.removeObject(forKey: stateKey)
        UserDefaults.standard.set("", forKey: "nsv3.discord.id")
        UserDefaults.standard.set("", forKey: "nsv3.discord.name")
        UserDefaults.standard.set("", forKey: "nsv3.discord.handle")
        UserDefaults.standard.set(false, forKey: "nsv3.discord.verified")
    }

    private func avatarTag(_ profile: NSV3DiscordProfile) -> String {
        profile.avatar.isEmpty ? "default-\(profile.id)" : profile.avatar
    }

    private func bannerTag(_ profile: NSV3DiscordProfile) -> String {
        profile.banner ?? ""
    }

    private func matchesDiscordAsset(local: Data?, remoteURL: URL?) async -> Bool {
        guard let local, !local.isEmpty, let remoteURL else { return false }
        guard let (data, response) = try? await URLSession.shared.data(from: remoteURL),
              (response as? HTTPURLResponse)?.statusCode == 200,
              !data.isEmpty else { return false }
        return data == local
    }

    /// Refreshes the linked Discord profile when the app becomes active. Only
    /// photos and banners that came from Discord are replaced, so a manually
    /// chosen image stays untouched.
    @discardableResult
    func syncDiscordMediaAutomatically() async -> Bool {
        guard !isAutoSyncing else { return false }
        guard let token = UserDefaults.standard.string(forKey: tokenKey), !token.isEmpty else {
            return false
        }
        if let lastAutoSyncAt, Date().timeIntervalSince(lastAutoSyncAt) < 15 {
            return false
        }
        isAutoSyncing = true
        lastAutoSyncAt = Date()
        defer { isAutoSyncing = false }
        let defaults = UserDefaults.standard

        // One-time adoption for installations that already used the Discord
        // buttons before source tracking existed. Byte-identical local assets
        // (including animated GIF banners) can be recognized safely.
        if let previous = profile {
            if defaults.string(forKey: NSV3ProfileStore.discordAvatarSourceKey) == nil,
               await matchesDiscordAsset(
                   local: NSV3ProfileStore.avatarData(),
                   remoteURL: previous.avatarURL
               ) {
                NSV3ProfileStore.markAvatarFromDiscord(tag: avatarTag(previous))
            }
            if defaults.string(forKey: NSV3ProfileStore.discordBannerSourceKey) == nil,
               await matchesDiscordAsset(
                   local: NSV3ProfileStore.bannerAnimatedData() ?? NSV3ProfileStore.bannerData(),
                   remoteURL: previous.bannerURL
               ) {
                NSV3ProfileStore.markBannerFromDiscord(tag: bannerTag(previous))
            }
        }

        guard let fresh = await refreshProfileFromDiscord() else { return false }
        var changed = false

        if defaults.string(forKey: NSV3ProfileStore.discordAvatarSourceKey) == "discord" {
            let applied = defaults.string(forKey: NSV3ProfileStore.discordAvatarAppliedKey) ?? ""
            let current = avatarTag(fresh)
            if current != applied || NSV3ProfileStore.avatarData() == nil,
               let url = fresh.avatarURL,
               let (data, response) = try? await URLSession.shared.data(from: url),
               (response as? HTTPURLResponse)?.statusCode == 200,
               !data.isEmpty,
               UIImage(data: data) != nil {
                do {
                    try NSV3ProfileStore.saveAvatar(data)
                    NSV3ProfileStore.markAvatarFromDiscord(tag: current)
                    changed = true
                } catch {
                    // Keep the current photo and try again on the next launch.
                }
            }
        }

        if defaults.string(forKey: NSV3ProfileStore.discordBannerSourceKey) == "discord" {
            let applied = defaults.string(forKey: NSV3ProfileStore.discordBannerAppliedKey) ?? ""
            let current = bannerTag(fresh)
            if fresh.bannerURL == nil {
                if !applied.isEmpty || NSV3ProfileStore.hasBanner() {
                    NSV3ProfileStore.resetBanner()
                    NSV3ProfileStore.markBannerFromDiscord(tag: current)
                    changed = true
                }
            } else if current != applied || !NSV3ProfileStore.hasBanner(),
                      let url = fresh.bannerURL,
                      let (data, response) = try? await URLSession.shared.data(from: url),
                      (response as? HTTPURLResponse)?.statusCode == 200,
                      !data.isEmpty,
                      UIImage(data: data) != nil {
                do {
                    try NSV3ProfileStore.saveBanner(data)
                    NSV3ProfileStore.markBannerFromDiscord(tag: current)
                    changed = true
                } catch {
                    // Keep the current banner and try again on the next launch.
                }
            }
        }
        return changed
    }

    /// Re-downloads the connected account's Discord avatar and stores it as
    /// the full, uncropped profile picture. Useful when an older build kept a
    /// zoomed login/avatar image or when the CDN avatar changed after linking.
    @discardableResult
    func reapplyAvatar() async -> Bool {
        isBusy = true
        defer { isBusy = false }
        let activeProfile = await refreshProfileFromDiscord()
        guard let activeProfile, let avatarURL = activeProfile.avatarURL else {
            errorMessage = "No hay una foto de Discord disponible para tu cuenta."
            return false
        }
        do {
            let (data, response) = try await URLSession.shared.data(from: avatarURL)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  !data.isEmpty, UIImage(data: data) != nil else {
                errorMessage = "No se pudo descargar tu foto de Discord."
                return false
            }
            try NSV3ProfileStore.saveAvatar(data)
            NSV3ProfileStore.markAvatarFromDiscord(tag: avatarTag(activeProfile))
            errorMessage = nil
            return true
        } catch {
            errorMessage = "No se pudo descargar tu foto de Discord: \(error.localizedDescription)"
            return false
        }
    }

    /// Copies the connected account's Discord banner into the local profile
    /// banner. This is opt-in: syncing Discord never replaces a banner the
    /// person already chose unless they tap the button.
    @discardableResult
    func reapplyBanner() async -> Bool {
        isBusy = true
        defer { isBusy = false }
        let activeProfile = await refreshProfileFromDiscord()
        guard let activeProfile, let bannerURL = activeProfile.bannerURL else {
            errorMessage = "No hay un banner de Discord disponible para esta cuenta."
            return false
        }
        do {
            let (data, response) = try await URLSession.shared.data(from: bannerURL)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  !data.isEmpty, UIImage(data: data) != nil else {
                errorMessage = "No se pudo descargar tu banner de Discord."
                return false
            }
            try NSV3ProfileStore.saveBanner(data)
            NSV3ProfileStore.markBannerFromDiscord(tag: bannerTag(activeProfile))
            errorMessage = nil
            return true
        } catch {
            errorMessage = "No se pudo descargar tu banner de Discord: \(error.localizedDescription)"
            return false
        }
    }
}

struct NSV3BackgroundInfo: Identifiable, Decodable {
    let id: String
    let label: String
    let fileId: String
    let sha256: String
    let byteCount: Int

    init(id: String, label: String, fileId: String, sha256: String, byteCount: Int) {
        self.id = id
        self.label = label
        self.fileId = fileId
        self.sha256 = sha256
        self.byteCount = byteCount
    }

    private enum CodingKeys: String, CodingKey {
        case id, label, fileId, sha256, bytes
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(String.self, forKey: .id)
        label = try values.decode(String.self, forKey: .label)
        fileId = try values.decode(String.self, forKey: .fileId)
        sha256 = try values.decode(String.self, forKey: .sha256)
        byteCount = try values.decode(Int.self, forKey: .bytes)
    }
}

private struct NSV3BackgroundManifest: Decodable {
    let backgrounds: [NSV3BackgroundInfo]
}

private struct NSV3BannerManifest: Decodable {
    let banners: [NSV3BackgroundInfo]
}

enum NSV3Backgrounds {
    static let fallbackEntries: [NSV3BackgroundInfo] = [
        NSV3BackgroundInfo(id: "TreeBanner", label: "Árbol blanco", fileId: "fil_87a8775d", sha256: "bcf854365d936cc92d534f4c0addc3d47cae7f7da54683a25ed73fbc4d992997", byteCount: 585535),
        NSV3BackgroundInfo(id: "eyesbanner", label: "Mirada", fileId: "fil_ed0485fe", sha256: "21ff902307a383fb85d142d9259409e909ab07f1483e8ed076844d4433a23e39", byteCount: 748774),
        NSV3BackgroundInfo(id: "cryingbanner", label: "Lágrimas", fileId: "fil_cc120e4e", sha256: "4f90f729d579845d9712b62dac159b1aea07ccf0f06f8a6d1ae14d6541b08fae", byteCount: 1197846),
        NSV3BackgroundInfo(id: "Banner1", label: "Lluvia oscura", fileId: "fil_1c60609e", sha256: "e5d6288a8888ee1512bbe5167d6e563106715893a76ad952fcf0df19d37b96a0", byteCount: 1459485),
        NSV3BackgroundInfo(id: "Banner2", label: "Rojo", fileId: "fil_60919ef3", sha256: "6709504b8709ea083bfab59549627675838e0c15f8defaf594dab1a8e15a617c", byteCount: 1031446),
        NSV3BackgroundInfo(id: "Banner3", label: "Manos oscuras", fileId: "fil_e58603ec", sha256: "3c48ae2bb3dd1fab51ec3534e98227bce15e06c59fb7101f32d71fc2d32b6102", byteCount: 1017372),
        NSV3BackgroundInfo(id: "Banner4", label: "Flores azules", fileId: "fil_b805cab9", sha256: "83731aa037f781f203351092c97f7415fe8002fe26e7c957063fdbdd22318a92", byteCount: 2748830),
        NSV3BackgroundInfo(id: "Banner5", label: "Flores rojas", fileId: "fil_1dce4dc3", sha256: "5a0312d57e829404af78c8023cdfbfc96d27a502548be3c9240744b82b9e3427", byteCount: 6750684),
        NSV3BackgroundInfo(id: "Banner6", label: "Manos blancas", fileId: "fil_b78994e7", sha256: "4cb1a3f46d5d19896c18e0aa636353a278d8d2382e33e79b6b654cc0f726126d", byteCount: 511143),
        NSV3BackgroundInfo(id: "Banner7", label: "Ojos azules", fileId: "fil_78b7f790", sha256: "6f45e9e4a95c1739220d217a042ed91f791c263d8ab9e2a3daa9a241f75b6243", byteCount: 13911928),
        NSV3BackgroundInfo(id: "Banner8", label: "Árbol blanco II", fileId: "fil_bf3d4369", sha256: "bcf854365d936cc92d534f4c0addc3d47cae7f7da54683a25ed73fbc4d992997", byteCount: 585535),
        NSV3BackgroundInfo(id: "Banner9", label: "Lágrimas blancas", fileId: "fil_e3af0e69", sha256: "37b9717e1605f71168e74c7c2414b0a77ce9bc6353c43d4250f1c0cb4f427b9e", byteCount: 1022366)
    ]

    static func directoryURL() -> URL? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        return base.appendingPathComponent("NSV3Backgrounds", isDirectory: true)
    }

    static func fileURL(for info: NSV3BackgroundInfo) -> URL? {
        fileURL(forID: info.id)
    }

    static func fileURL(forID id: String) -> URL? {
        directoryURL()?.appendingPathComponent("\(id).gif")
    }

    static func isAvailable(_ info: NSV3BackgroundInfo) -> Bool {
        guard let url = fileURL(for: info),
              let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attributes[.size] as? NSNumber else { return false }
        return size.intValue == info.byteCount
    }

    @MainActor
    static func download(_ info: NSV3BackgroundInfo, session: NSV3Session) async throws -> URL {
        guard let directory = directoryURL(), let target = fileURL(for: info) else {
            throw NSV3Error(message: "No se pudo preparar la carpeta de fondos.")
        }
        if isAvailable(info) { return target }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let temporary = directory.appendingPathComponent(".\(info.id).\(UUID().uuidString).download")
        defer { try? FileManager.default.removeItem(at: temporary) }
        try await NSV3ZyronSDK.downloadCloudFile(
            fileId: info.fileId,
            session: session,
            destination: temporary
        )
        guard NSV3Patches.sha256Hex(fileAt: temporary) == info.sha256 else {
            throw NSV3Error(message: "El fondo descargado no pasó la verificación.")
        }
        try? FileManager.default.removeItem(at: target)
        try FileManager.default.moveItem(at: temporary, to: target)
        return target
    }

}

enum NSV3Banners {
    private static let catalogKey = "nsv3.catalog.banners.raw"

    static var entries: [NSV3BackgroundInfo] {
        guard let raw = UserDefaults.standard.string(forKey: catalogKey),
              let data = raw.data(using: .utf8),
              let manifest = try? JSONDecoder().decode(NSV3BannerManifest.self, from: data),
              !manifest.banners.isEmpty else {
            return NSV3Backgrounds.fallbackEntries
        }
        return manifest.banners
    }

    static func fileURL(for info: NSV3BackgroundInfo) -> URL? {
        NSV3Backgrounds.fileURL(for: info)
    }

    @MainActor
    static func refreshCatalog(session: NSV3Session?) async {
        guard let session else { return }
        do {
            let raw = try await NSV3Client.fetchVariable(name: "nsv3_banners_manifest", session: session)
            guard let data = raw.data(using: .utf8),
                  let manifest = try? JSONDecoder().decode(NSV3BannerManifest.self, from: data),
                  !manifest.banners.isEmpty else { return }
            UserDefaults.standard.set(raw, forKey: catalogKey)
            UserDefaults.standard.set(
                Date().timeIntervalSince1970,
                forKey: "nsv3.bannerCatalogRevision"
            )
        } catch {
            // Si el manifiesto de banners falla se usan los fondos animados.
        }
    }
}

/// Catálogo propio de fondos de la app. Está separado de los banners: los GIF
/// de `nsv3_banners_manifest` nunca se ofrecen como fondo.
enum NSV3AppBackgrounds {
    private static let catalogKey = "nsv3.catalog.appBackgrounds.raw"

    static var entries: [NSV3BackgroundInfo] {
        guard let raw = UserDefaults.standard.string(forKey: catalogKey),
              let data = raw.data(using: .utf8),
              let manifest = try? JSONDecoder().decode(NSV3BackgroundManifest.self, from: data) else {
            return []
        }
        return manifest.backgrounds
    }

    @MainActor
    static func refreshCatalog(session: NSV3Session?) async {
        guard let session else { return }
        do {
            let raw = try await NSV3Client.fetchVariable(name: "nsv3_app_backgrounds_manifest", session: session)
            guard let data = raw.data(using: .utf8),
                  (try? JSONDecoder().decode(NSV3BackgroundManifest.self, from: data)) != nil else { return }
            UserDefaults.standard.set(raw, forKey: catalogKey)
            UserDefaults.standard.set(
                Date().timeIntervalSince1970,
                forKey: "nsv3.backgroundCatalogRevision"
            )
        } catch {
            // Se conserva el catálogo anterior.
        }
    }
}

struct NSV3LoginView: View {
    @ObservedObject var auth: NSV3AuthSession
    @AppStorage("nsv3.accent") private var accentIndex = 0
    @AppStorage("nsv3.customAccentHex") private var customAccentHex = ""
    @AppStorage("nsv3.animations") private var animations = true
    @AppStorage("nsv3.securityConsentVersion") private var acceptedSecurityConsentVersion = 0
    @State private var key = ""
    @State private var heroFloat = false
    @State private var showTerms = false

    private var accent: Color { NSV3Theme.accent(accentIndex, customHex: customAccentHex) }
    private var termsAccepted: Bool {
        acceptedSecurityConsentVersion >= NSV3SecurityTerms.currentVersion
    }
    private var canSubmit: Bool {
        !auth.isBusy
            && !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && termsAccepted
    }

    var body: some View {
        ZStack {
            NSV3AmbientBackground(accent: accent, animated: animations)
            ScrollView {
                VStack(spacing: 18) {
                    hero
                    VStack(spacing: 5) {
                        Text("NS SOFTWARE")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(2.4)
                            .foregroundStyle(.white.opacity(0.55))
                        Text("Acceso con licencia")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.78))
                    }
                    loginCard
                    termsButton
                    if !termsAccepted {
                        Text("Debes aceptar los términos de seguridad para poder ingresar.")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(NSV3Theme.warm)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text("NS SOFTWARE  ·  discord.gg/nssoftware")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.42))
                        .padding(.top, 10)
                }
                .padding(.horizontal, 24)
                .padding(.top, 18)
                .padding(.bottom, 24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            if auth.isBusy {
                NSV3LoadingOverlay(message: auth.statusMessage, accent: accent)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showTerms) {
            NSV3SecurityConsentView(alreadyAccepted: termsAccepted) {
                acceptedSecurityConsentVersion = NSV3SecurityTerms.currentVersion
            }
            .preferredColorScheme(.dark)
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .onAppear {
            heroFloat = true
            if key.isEmpty { key = auth.rememberedKey }
        }
    }

    private var termsButton: some View {
        Button {
            showTerms = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: termsAccepted ? "checkmark.shield.fill" : "doc.text.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(termsAccepted ? NSV3Theme.activeGreen : accent)
                    .frame(width: 32, height: 32)
                    .background(
                        (termsAccepted ? NSV3Theme.activeGreen : accent).opacity(0.14),
                        in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text("Términos de seguridad")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(termsAccepted ? "Aceptados · toca para verlos otra vez" : "Toca para leerlos y aceptarlos")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.54))
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.45))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(NSV3PressStyle())
        .nsv3Glass(radius: 20)
        .accessibilityLabel(termsAccepted ? "Términos de seguridad aceptados. Toca para verlos otra vez." : "Términos de seguridad. Toca para leerlos y aceptarlos.")
    }

    private var hero: some View {
        ZStack {
            Circle()
                .stroke(
                    AngularGradient(
                        colors: [accent, accent.opacity(0.15), Color.white.opacity(0.45), accent],
                        center: .center
                    ),
                    lineWidth: 1.5
                )
                .frame(width: 223, height: 223)
                .rotationEffect(.degrees(heroFloat ? 360 : 0))
                .opacity(0.58)
                .animation(
                    animations ? .linear(duration: 18).repeatForever(autoreverses: false) : nil,
                    value: heroFloat
                )
            Circle()
                .fill(accent.opacity(0.32))
                .frame(width: 180, height: 180)
                .blur(radius: 34)
                .scaleEffect(heroFloat ? 1.10 : 0.88)
                .opacity(heroFloat ? 0.95 : 0.55)
                .animation(
                    animations ? .easeInOut(duration: 2.6).repeatForever(autoreverses: true) : nil,
                    value: heroFloat
                )
            Group {
                if NSV3MediaStore.data(for: "login") != nil {
                    NSV3StoredMediaView(key: "login", fallbackName: "NSV3Hero", fit: true)
                } else {
                    Image("NSV3Hero")
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                }
            }
                .frame(width: 164, height: 164)
                .clipShape(RoundedRectangle(cornerRadius: 38, style: .continuous))
                .overlay {
                    if NSV3MediaStore.data(for: "login") == nil {
                        GeometryReader { geo in
                            LinearGradient(
                                colors: [Color.clear, Color.white.opacity(0.24), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(width: 36, height: geo.size.height * 1.5)
                            .rotationEffect(.degrees(18))
                            .offset(
                                x: heroFloat ? geo.size.width + 50 : -70,
                                y: -geo.size.height * 0.25
                            )
                            .blendMode(.plusLighter)
                            .animation(
                                animations ? .easeInOut(duration: 2.8).repeatForever(autoreverses: false) : nil,
                                value: heroFloat
                            )
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 38, style: .continuous))
                        .allowsHitTesting(false)
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 38, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.44), lineWidth: 1)
                )
                .shadow(
                    color: accent.opacity(heroFloat ? 0.60 : 0.24),
                    radius: heroFloat ? 32 : 16,
                    x: 0,
                    y: heroFloat ? 15 : 7
                )
                .scaleEffect(heroFloat ? 1.03 : 0.98)
                .offset(y: heroFloat ? -4 : 4)
                .animation(
                    animations ? .easeInOut(duration: 2.9).repeatForever(autoreverses: true) : nil,
                    value: heroFloat
                )
        }
        .frame(height: 232)
        .accessibilityLabel("NS V3")
    }

    private var loginCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("LICENCIA NS V3")
                .font(.system(size: 9, weight: .semibold))
                .tracking(1.5)
                .foregroundStyle(.white.opacity(0.58))
            ZStack(alignment: .trailing) {
                TextField("Pega tu key", text: $key)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .textContentType(.password)
                    .submitLabel(.go)
                    .onSubmit { if canSubmit { Task { await auth.submit(key) } } }
                    .foregroundStyle(.white)
                    .padding(.leading, 16)
                    .padding(.trailing, 82)
                    .frame(height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 19, style: .continuous)
                            .fill(Color.black.opacity(0.22))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 19, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.19), lineWidth: 1)
                    )
                Button {
                    if let pasted = UIPasteboard.general.string {
                        let cleaned = pasted.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !cleaned.isEmpty { key = cleaned }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.on.clipboard")
                            .font(.system(size: 10, weight: .semibold))
                        Text("PEGAR")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.5)
                    }
                    .foregroundStyle(.white.opacity(0.90))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.white.opacity(0.14)))
                }
                .buttonStyle(NSV3PressStyle())
                .padding(.trailing, 10)
                .accessibilityLabel("Pegar key")
            }
            Button {
                if canSubmit { NSV3Haptics.light() }
                Task { await auth.submit(key) }
            } label: {
                HStack(spacing: 8) {
                    if auth.isBusy {
                        NSV3GlassSpinner(size: 17, lineWidth: 2.0)
                    }
                    Text(auth.isBusy ? "VERIFICANDO..." : "INGRESAR")
                        .font(.system(size: 16, weight: .bold))
                        .tracking(1.5)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [accent.opacity(0.95), Color(red: 0.25, green: 0.55, blue: 1.0)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.42), lineWidth: 1)
                        )
                        .shadow(color: accent.opacity(0.35), radius: 16, x: 0, y: 9)
                )
            }
            .buttonStyle(NSV3PressStyle())
            .disabled(!canSubmit)
            .opacity(canSubmit ? 1 : 0.55)
            if !auth.rememberedKey.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 11))
                    Text("Key guardada en este dispositivo")
                        .font(.system(size: 10.5))
                }
                .foregroundStyle(.white.opacity(0.50))
                .frame(maxWidth: .infinity, alignment: .center)
            }
            if let error = auth.errorMessage {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(Color(red: 1.0, green: 0.65, blue: 0.72))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(22)
        .nsv3Glass(radius: 31)
    }
}

struct NSV3LoadingOverlay: View {
    let message: String
    let accent: Color
    @State private var spinning = false

    private var title: String {
        if message.localizedCaseInsensitiveContains("descargando") {
            return "Descargando archivos..."
        }
        return "Verificando licencia..."
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.46).ignoresSafeArea()
            VStack(spacing: 15) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.12), lineWidth: 4)
                        .frame(width: 66, height: 66)
                    Circle()
                        .trim(from: 0, to: 0.68)
                        .stroke(
                            AngularGradient(
                                colors: [accent, accent.opacity(0.84), Color.white.opacity(0.95), accent],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 4, lineCap: .round)
                        )
                        .frame(width: 66, height: 66)
                        .rotationEffect(.degrees(spinning ? 360 : 0))
                    Image("NSV3Hero")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 38, height: 38)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Conectando con NS SOFTWARE")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.55))
                HStack(spacing: 5) {
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .fill(accent.opacity(spinning ? 0.9 : 0.28))
                            .frame(width: 5, height: 5)
                            .animation(
                                .easeInOut(duration: 0.7)
                                    .repeatForever(autoreverses: true)
                                    .delay(Double(index) * 0.16),
                                value: spinning
                            )
                    }
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 26)
            .frame(maxWidth: 280)
            .nsv3Glass(radius: 32)
            .padding(24)
        }
        .onAppear { spinning = true }
        .accessibilityElement(children: .combine)
    }
}
