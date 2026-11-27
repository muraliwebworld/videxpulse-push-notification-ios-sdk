import UIKit
import UserNotifications
import VidexpulseSDK

@main
class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        VidexpulseClient.shared.configure(
            VidexpulseConfig(
                baseUrl: "https://videxpulse.cloud",
                appId: "app_your_app_id",
                mode: .apns, // Use .fcm if routing iOS through Firebase Console
                publishTokenProvider: {
                    // Replace with a real async call to your backend endpoint
                    return "replace_with_backend_publish_token"
                }
            )
        )

        UNUserNotificationCenter.current().delegate = self
        VidexpulseClient.shared.requestPermissionAndRegister()
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        VidexpulseClient.shared.registerApnsDeviceToken(deviceToken, deviceUserId: "user_12345")
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        VidexpulseClient.shared.handleNotificationResponse(response)
        completionHandler()
    }
}
