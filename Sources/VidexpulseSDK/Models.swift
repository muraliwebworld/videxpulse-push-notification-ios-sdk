import Foundation

public enum VidexpulseDeliveryMode: String, Sendable {
    case apns
    case fcm
}

public struct VidexpulseConfig {
    public let baseUrl: String
    public let appId: String
    public let mode: VidexpulseDeliveryMode
    public let publishTokenProvider: () async throws -> String

    public var normalizedBaseUrl: String {
        baseUrl.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/+$", with: "", options: .regularExpression)
    }

    public init(
        baseUrl: String,
        appId: String,
        mode: VidexpulseDeliveryMode = .apns,
        publishTokenProvider: @escaping () async throws -> String
    ) {
        self.baseUrl = baseUrl
        self.appId = appId
        self.mode = mode
        self.publishTokenProvider = publishTokenProvider
    }
}

public struct VidexpulseDevice: Codable, Sendable {
    public let id: String
    public let appId: String
    public let platform: String
    public let provider: String
    public let status: String
    public let deviceUserId: String?
}
