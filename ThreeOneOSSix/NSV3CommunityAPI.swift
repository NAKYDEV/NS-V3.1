import Foundation

struct NSV3CommunityAPIError: LocalizedError {
    let code: String
    let message: String

    var errorDescription: String? { message }
}

struct NSV3CommunityRemoteProfile: Codable {
    let id: String
    let displayName: String
    let username: String?
    let role: String
    let bio: String
    let messagesCount: Int
    let guidesCount: Int
    let discordId: String?
    let createdAt: String
}

struct NSV3CommunityRemoteChannel: Codable {
    let id: String
    let titleEs: String
    let titleEn: String
    let descriptionEs: String
    let descriptionEn: String
    let readOnly: Bool
    let sortOrder: Int
}

struct NSV3CommunityRemoteMessage: Codable {
    let id: String
    let channelId: String
    let authorId: String?
    let authorName: String
    let body: String
    let createdAt: String
    let clientNonce: String?
}

struct NSV3CommunityRemoteProgress: Codable {
    let tutorialId: String
    let completedAt: String
}

struct NSV3CommunityBootstrapResponse: Codable {
    let ok: Bool
    let profile: NSV3CommunityRemoteProfile
    let channels: [NSV3CommunityRemoteChannel]
    let messages: [NSV3CommunityRemoteMessage]
    let profiles: [NSV3CommunityRemoteProfile]
    let progress: [NSV3CommunityRemoteProgress]
}

struct NSV3CommunitySendMessageResponse: Decodable {
    let ok: Bool
    let message: NSV3CommunityRemoteMessage
    let duplicate: Bool?
}

struct NSV3CommunityProgressResponse: Decodable {
    let ok: Bool
    let profile: NSV3CommunityRemoteProfile
    let progress: [NSV3CommunityRemoteProgress]
}

struct NSV3CommunityProfileResponse: Decodable {
    let ok: Bool
    let profile: NSV3CommunityRemoteProfile
}

struct NSV3CommunitySimpleResponse: Decodable {
    let ok: Bool
}

private struct NSV3CommunityErrorEnvelope: Decodable {
    struct ErrorBody: Decodable {
        let code: String
        let message: String
    }
    let error: ErrorBody?
}

enum NSV3CommunityAPI {
    private static let endpoint = URL(string: "https://bggdumvhjtwlvakuksnh.supabase.co/functions/v1/nsv3-community")!
    private static let publishableKey = "sb_publishable_xQLwEGvsLJsFUkZz1HCN0Q__ZHtxdNo"

    static func bootstrap(session: NSV3Session, displayName: String) async throws -> NSV3CommunityBootstrapResponse {
        try await perform(action: "bootstrap", session: session, extra: ["displayName": displayName])
    }

    static func sendMessage(
        session: NSV3Session,
        channelID: String,
        message: String,
        clientNonce: String
    ) async throws -> NSV3CommunitySendMessageResponse {
        try await perform(
            action: "send_message",
            session: session,
            extra: [
                "channelId": channelID,
                "message": message,
                "clientNonce": clientNonce
            ]
        )
    }

    static func completeTutorial(
        session: NSV3Session,
        tutorialID: String,
        completed: Bool
    ) async throws -> NSV3CommunityProgressResponse {
        try await perform(
            action: "complete_tutorial",
            session: session,
            extra: ["tutorialId": tutorialID, "completed": completed]
        )
    }

    static func updateProfile(
        session: NSV3Session,
        displayName: String? = nil,
        username: String? = nil,
        bio: String? = nil
    ) async throws -> NSV3CommunityProfileResponse {
        var extra: [String: Any] = [:]
        if let displayName { extra["displayName"] = displayName }
        if let username { extra["username"] = username }
        if let bio { extra["bio"] = bio }
        return try await perform(action: "update_profile", session: session, extra: extra)
    }

    static func reportMessage(
        session: NSV3Session,
        messageID: String,
        reason: String
    ) async throws -> NSV3CommunitySimpleResponse {
        try await perform(
            action: "report_message",
            session: session,
            extra: ["messageId": messageID, "reason": reason]
        )
    }

    static func blockUser(
        session: NSV3Session,
        profileID: String,
        blocked: Bool
    ) async throws -> NSV3CommunitySimpleResponse {
        try await perform(
            action: blocked ? "block_user" : "unblock_user",
            session: session,
            extra: ["profileId": profileID]
        )
    }

    static func setRole(
        session: NSV3Session,
        profileID: String,
        role: String
    ) async throws -> NSV3CommunityProfileResponse {
        try await perform(
            action: "set_role",
            session: session,
            extra: ["profileId": profileID, "role": role]
        )
    }

    private static func perform<T: Decodable>(
        action: String,
        session: NSV3Session,
        extra: [String: Any] = [:]
    ) async throws -> T {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 18
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(publishableKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        var payload: [String: Any] = [
            "action": action,
            "sessionToken": session.token,
            "hwid": session.hwid
        ]
        for (key, value) in extra {
            payload[key] = value
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw NSV3CommunityAPIError(
                code: "network",
                message: NSV3CommunityText.s(
                    "No se pudo conectar con Comunidad. Comprueba tu conexión e inténtalo de nuevo.",
                    "Could not connect to Community. Check your connection and try again."
                )
            )
        }

        guard let http = response as? HTTPURLResponse else {
            throw NSV3CommunityAPIError(
                code: "invalid_response",
                message: NSV3CommunityText.s(
                    "La respuesta de Comunidad no es válida.",
                    "The Community response is invalid."
                )
            )
        }

        if !(200..<300).contains(http.statusCode) {
            let envelope = try? JSONDecoder().decode(NSV3CommunityErrorEnvelope.self, from: data)
            let code = envelope?.error?.code ?? "http_\(http.statusCode)"
            let message = envelope?.error?.message ?? NSV3CommunityText.s(
                "No se pudo completar la operación.",
                "The operation could not be completed."
            )
            throw NSV3CommunityAPIError(code: code, message: message)
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw NSV3CommunityAPIError(
                code: "invalid_response",
                message: NSV3CommunityText.s(
                    "No se pudo leer la respuesta de Comunidad.",
                    "Could not read the Community response."
                )
            )
        }
    }
}
