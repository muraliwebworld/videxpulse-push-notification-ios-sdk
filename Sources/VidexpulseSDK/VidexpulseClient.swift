import Foundation
import UserNotifications
#if canImport(UIKit)
import UIKit
#endif

public final class VidexpulseClient {
    public static let shared = VidexpulseClient()

    private let defaults = UserDefaults.standard
    private let keyDeviceId = "videxpulse_device_id"
    private let keyDeviceUserId = "videxpulse_device_user_id"
    private let keyPushToken = "videxpulse_push_token"

    private var config: VidexpulseConfig?
    public var onNotificationClick: ((_ clickUrl: String, _ userInfo: [AnyHashable: Any]) -> Void)?

    private init() {}

    public func configure(_ config: VidexpulseConfig) {
        self.config = config
    }

    public func currentDeviceId() -> String {
        defaults.string(forKey: keyDeviceId) ?? ""
    }

    public func requestPermissionAndRegister(options: UNAuthorizationOptions = [.alert, .badge, .sound]) {
        UNUserNotificationCenter.current().requestAuthorization(options: options) { granted, _ in
            guard granted else { return }
            DispatchQueue.main.async {
                #if canImport(UIKit)
                UIApplication.shared.registerForRemoteNotifications()
                #endif
            }
        }
    }

    public func setUserId(_ userId: String, completion: ((Result<VidexpulseDevice, Error>) -> Void)? = nil) {
        let trimmed = userId.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(trimmed, forKey: keyDeviceUserId)
        let savedToken = defaults.string(forKey: keyPushToken) ?? ""
        if !savedToken.isEmpty {
            registerToken(savedToken, deviceUserId: trimmed, completion: completion)
        }
    }

    public func registerApnsDeviceToken(
        _ deviceToken: Data,
        deviceUserId: String? = nil,
        completion: ((Result<VidexpulseDevice, Error>) -> Void)? = nil
    ) {
        let hexToken = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        registerToken(hexToken, deviceUserId: deviceUserId, providerOverride: .apns, completion: completion)
    }

    public func registerFcmToken(
        _ fcmToken: String,
        deviceUserId: String? = nil,
        completion: ((Result<VidexpulseDevice, Error>) -> Void)? = nil
    ) {
        registerToken(fcmToken, deviceUserId: deviceUserId, providerOverride: .fcm, completion: completion)
    }

    public func registerToken(
        _ token: String,
        deviceUserId: String? = nil,
        providerOverride: VidexpulseDeliveryMode? = nil,
        completion: ((Result<VidexpulseDevice, Error>) -> Void)? = nil
    ) {
        guard let cfg = config else {
            completion?(.failure(NSError(domain: "VidexpulseSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "VidexpulseClient.configure() must be called first."])))
            return
        }

        let resolvedUserId = (deviceUserId ?? defaults.string(forKey: keyDeviceUserId) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let savedDeviceId = defaults.string(forKey: keyDeviceId) ?? ""
        let provider = (providerOverride ?? cfg.mode).rawValue

        #if canImport(UIKit)
        let osVersion = "iOS \(UIDevice.current.systemVersion)"
        let deviceModel = UIDevice.current.model
        #else
        let osVersion = "macOS"
        let deviceModel = "Apple"
        #endif

        Task {
            do {
                let publishToken = try await cfg.publishTokenProvider()
                let payload: [String: Any] = [
                    "appId": cfg.appId,
                    "platform": "ios",
                    "provider": provider,
                    "deviceId": savedDeviceId,
                    "userId": resolvedUserId,
                    "deviceUserId": resolvedUserId,
                    "endpointOrToken": token,
                    "deviceOs": osVersion,
                    "browserName": deviceModel
                ]

                let data = try await postJson(
                    urlString: "\(cfg.normalizedBaseUrl)/api/devices/register",
                    bearerToken: publishToken,
                    payload: payload
                )

                let wrapper = try JSONDecoder().decode(RegisterDeviceResponse.self, from: data)
                defaults.set(wrapper.device.id, forKey: keyDeviceId)
                defaults.set(token, forKey: keyPushToken)
                defaults.set(resolvedUserId, forKey: keyDeviceUserId)

                DispatchQueue.main.async {
                    completion?(.success(wrapper.device))
                }
            } catch {
                DispatchQueue.main.async {
                    completion?(.failure(error))
                }
            }
        }
    }

    public func unregisterDevice(completion: ((Result<Void, Error>) -> Void)? = nil) {
        guard let cfg = config else { return }
        let deviceId = currentDeviceId()
        let token = defaults.string(forKey: keyPushToken) ?? ""

        Task {
            do {
                let publishToken = try await cfg.publishTokenProvider()
                let payload: [String: Any] = [
                    "appId": cfg.appId,
                    "deviceId": deviceId,
                    "endpointOrToken": token,
                    "status": "unsubscribed"
                ]
                _ = try await postJson(
                    urlString: "\(cfg.normalizedBaseUrl)/api/devices/unregister",
                    bearerToken: publishToken,
                    payload: payload
                )
                DispatchQueue.main.async {
                    completion?(.success(()))
                }
            } catch {
                DispatchQueue.main.async {
                    completion?(.failure(error))
                }
            }
        }
    }

    public func handleNotificationResponse(_ response: UNNotificationResponse) {
        let userInfo = response.notification.request.content.userInfo
        let data = (userInfo["data"] as? [AnyHashable: Any]) ?? userInfo

        let notificationId = (data["notificationId"] as? String) ?? ""
        let appId = (data["appId"] as? String) ?? config?.appId ?? ""
        let deviceId = (data["deviceId"] as? String) ?? currentDeviceId()
        let clickUrl = (data["clickUrl"] as? String) ?? ""
        let trackingClickUrl = (data["trackingClickUrl"] as? String) ?? ""

        if !notificationId.isEmpty, let base = config?.normalizedBaseUrl {
            let endpoint = trackingClickUrl.isEmpty ? "\(base)/api/sdk/events/click" : trackingClickUrl
            Task {
                _ = try? await postJson(
                    urlString: endpoint,
                    bearerToken: nil,
                    payload: [
                        "appId": appId,
                        "notificationId": notificationId,
                        "deviceId": deviceId,
                        "platform": "ios",
                        "provider": config?.mode.rawValue ?? "apns",
                        "clickUrl": clickUrl
                    ]
                )
            }
        }

        if let handler = onNotificationClick {
            DispatchQueue.main.async {
                handler(clickUrl, userInfo)
            }
        } else if !clickUrl.isEmpty, let url = URL(string: clickUrl) {
            DispatchQueue.main.async {
                #if canImport(UIKit)
                UIApplication.shared.open(url)
                #endif
            }
        }
    }

    private func postJson(urlString: String, bearerToken: String?, payload: [String: Any]) async throws -> Data {
        guard let url = URL(string: urlString) else {
            throw NSError(domain: "VidexpulseSDK", code: -2, userInfo: [NSLocalizedDescriptionKey: "Invalid URL: \(urlString)"])
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = bearerToken, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [])

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw NSError(domain: "VidexpulseSDK", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Videxpulse HTTP \(http.statusCode): \(text)"])
        }
        return data
    }
}

private struct RegisterDeviceResponse: Codable {
    let device: VidexpulseDevice
}
