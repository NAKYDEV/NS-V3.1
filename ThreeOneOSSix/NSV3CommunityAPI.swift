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
    let avatarURL: String?
    let bannerURL: String?
    let bannerAssetId: String?
    let bannerHeight: Double?
    let bannerZoom: Double?
    let bannerOffsetX: Double?
    let bannerOffsetY: Double?
    let bubbleTheme: String?
    let bubbleGlass: Double?
    let bubbleGlow: Bool?
    let bubbleStyle: String?
    let verified: Bool?
    let createdAt: String
}

struct NSV3CommunityMediaTicketResponse: Decodable {
    let ok: Bool
    let kind: String
    let path: String
    let uploadURL: String
    let token: String?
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
    let attachments: [NSV3CommunityRemoteAttachment]?
    let ideaStatus: String?
    let likesCount: Int?
    let likedByMe: Bool?
    let replyTo: String?
}

struct NSV3CommunityRemoteAttachment: Codable, Identifiable {
    let id: String
    let kind: String
    let url: String?
    let name: String
    let mime: String
    let bytes: Int
    let width: Int?
    let height: Int?
}

struct NSV3CommunityChatTicketResponse: Decodable {
    let ok: Bool
    let kind: String
    let path: String
    let uploadURL: String
    let fileName: String
    let contentType: String
}

struct NSV3CommunityIdeaLikeResponse: Decodable {
    let ok: Bool
    let liked: Bool
    let likesCount: Int
}

struct NSV3CommunityIdeaStatusResponse: Decodable {
    let ok: Bool
    let status: String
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
        clientNonce: String,
        attachments: [[String: Any]] = [],
        replyTo: String? = nil
    ) async throws -> NSV3CommunitySendMessageResponse {
        var extra: [String: Any] = [
            "channelId": channelID,
            "message": message,
            "clientNonce": clientNonce
        ]
        if !attachments.isEmpty { extra["attachments"] = attachments }
        if let replyTo, !replyTo.isEmpty { extra["replyTo"] = replyTo }
        return try await perform(
            action: "send_message",
            session: session,
            extra: extra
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
        bio: String? = nil,
        clearBanner: Bool? = nil,
        bannerAssetId: String? = nil,
        bannerHeight: Double? = nil,
        bannerZoom: Double? = nil,
        bannerOffsetX: Double? = nil,
        bannerOffsetY: Double? = nil,
        bubbleTheme: String? = nil,
        bubbleGlass: Double? = nil,
        bubbleGlow: Bool? = nil,
        bubbleStyle: String? = nil
    ) async throws -> NSV3CommunityProfileResponse {
        var extra: [String: Any] = [:]
        if let displayName { extra["displayName"] = displayName }
        if let username { extra["username"] = username }
        if let bio { extra["bio"] = bio }
        if let clearBanner { extra["clearBanner"] = clearBanner }
        if let bannerAssetId { extra["bannerAssetId"] = bannerAssetId }
        if let bannerHeight { extra["bannerHeight"] = bannerHeight }
        if let bannerZoom { extra["bannerZoom"] = bannerZoom }
        if let bannerOffsetX { extra["bannerOffsetX"] = bannerOffsetX }
        if let bannerOffsetY { extra["bannerOffsetY"] = bannerOffsetY }
        if let bubbleTheme { extra["bubbleTheme"] = bubbleTheme }
        if let bubbleGlass { extra["bubbleGlass"] = bubbleGlass }
        if let bubbleGlow { extra["bubbleGlow"] = bubbleGlow }
        if let bubbleStyle { extra["bubbleStyle"] = bubbleStyle }
        return try await perform(action: "update_profile", session: session, extra: extra)
    }

    static func uploadProfileMedia(
        session: NSV3Session,
        kind: String,
        fileData: Data,
        contentType: String = "image/jpeg",
        bannerHeight: Double? = nil,
        bannerZoom: Double? = nil,
        bannerOffsetX: Double? = nil,
        bannerOffsetY: Double? = nil
    ) async throws -> NSV3CommunityProfileResponse {
        let ticket: NSV3CommunityMediaTicketResponse = try await perform(
            action: "media_upload_url",
            session: session,
            extra: ["kind": kind, "byteCount": fileData.count, "contentType": contentType]
        )
        guard let url = URL(string: ticket.uploadURL) else {
            throw NSV3CommunityAPIError(
                code: "invalid_upload_url",
                message: NSV3CommunityText.s(
                    "No se pudo preparar la subida de la imagen.",
                    "The image upload could not be prepared."
                )
            )
        }
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.timeoutInterval = 30
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        request.setValue("true", forHTTPHeaderField: "x-upsert")
        request.httpBody = fileData
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw NSV3CommunityAPIError(
                code: "media_upload_failed",
                message: NSV3CommunityText.s(
                    "No se pudo subir la imagen. Comprueba tu conexión.",
                    "The image could not be uploaded. Check your connection."
                )
            )
        }
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSV3CommunityAPIError(
                code: "media_upload_failed",
                message: NSV3CommunityText.s(
                    "No se pudo subir la imagen.",
                    "The image could not be uploaded."
                )
            )
        }
        _ = data
        var extra: [String: Any] = ["kind": kind, "contentType": contentType]
        if kind == "banner" {
            if let bannerHeight { extra["bannerHeight"] = bannerHeight }
            if let bannerZoom { extra["bannerZoom"] = bannerZoom }
            if let bannerOffsetX { extra["bannerOffsetX"] = bannerOffsetX }
            if let bannerOffsetY { extra["bannerOffsetY"] = bannerOffsetY }
        }
        return try await perform(action: "commit_media", session: session, extra: extra)
    }

    static func toggleIdeaLike(
        session: NSV3Session,
        messageID: String
    ) async throws -> NSV3CommunityIdeaLikeResponse {
        try await perform(
            action: "toggle_idea_like",
            session: session,
            extra: ["messageId": messageID]
        )
    }

    static func setIdeaStatus(
        session: NSV3Session,
        messageID: String,
        status: String
    ) async throws -> NSV3CommunityIdeaStatusResponse {
        try await perform(
            action: "set_idea_status",
            session: session,
            extra: ["messageId": messageID, "status": status]
        )
    }

    static func uploadChatAttachment(
        session: NSV3Session,
        kind: String,
        fileName: String,
        contentType: String,
        bytes: Data,
        width: Int? = nil,
        height: Int? = nil
    ) async throws -> [String: Any] {
        let ticket: NSV3CommunityChatTicketResponse = try await perform(
            action: "chat_upload_url",
            session: session,
            extra: [
                "kind": kind,
                "fileName": fileName,
                "contentType": contentType,
                "bytes": bytes.count
            ]
        )
        guard let url = URL(string: ticket.uploadURL) else {
            throw NSV3CommunityAPIError(
                code: "invalid_upload_url",
                message: NSV3CommunityText.s(
                    "No se pudo preparar la subida del archivo.",
                    "The file upload could not be prepared."
                )
            )
        }
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.timeoutInterval = 60
        request.setValue(ticket.contentType, forHTTPHeaderField: "Content-Type")
        request.setValue("false", forHTTPHeaderField: "x-upsert")
        request.httpBody = bytes
        guard let (_, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw NSV3CommunityAPIError(
                code: "attachment_upload_failed",
                message: NSV3CommunityText.s(
                    "No se pudo subir el archivo.",
                    "The file could not be uploaded."
                )
            )
        }
        var attachment: [String: Any] = [
            "kind": ticket.kind,
            "path": ticket.path,
            "fileName": ticket.fileName,
            "contentType": ticket.contentType,
            "bytes": bytes.count
        ]
        if let width, width > 0 { attachment["width"] = width }
        if let height, height > 0 { attachment["height"] = height }
        return attachment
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
