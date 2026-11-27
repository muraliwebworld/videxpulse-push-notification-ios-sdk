# Videxpulse iOS Push Notification SDK

Official Swift SDK for [Videxpulse](https://videxpulse.cloud) Push Notifications supporting **both** delivery modes:
1. **Firebase iOS Mode (default when Firebase is enabled in Videxpulse)** — uses Firebase Messaging (`GoogleService-Info.plist`) and registers FCM tokens (`provider: "fcm"`).
2. **Direct APNs Mode (without Firebase)** — enable **Use Direct APNs for iOS (without Firebase)** in **Videxpulse App Settings → iOS Notifications (APNs)** and register raw Apple APNs device tokens (`provider: "apns"`).

[![GitHub](https://img.shields.io/badge/GitHub-videxpulse--push--notification--ios--sdk-blue)](https://github.com/muraliwebworld/videxpulse-push-notification-ios-sdk)

---

## Prerequisites

1. **Videxpulse App & iOS Settings:**
   - Sign up at [https://videxpulse.cloud/register](https://videxpulse.cloud/register) and create an app.
   - **Option A (Firebase iOS):** Enable **Firebase Push** in **App Settings → Firebase**, upload your Firebase Service Account JSON, and upload your APNs `.p8` key inside Firebase Console → Project Settings → Cloud Messaging → Apple app configuration.
   - **Option B (Direct APNs without Firebase):** Open **App Settings → iOS Notifications (APNs)**, toggle **Use Direct APNs for iOS (without Firebase)**, and enter your Apple **Team ID**, **Key ID**, **Bundle ID**, and **`.p8` Private Key**.
2. **Xcode Capabilities:**
   - Enable **Push Notifications** and **Background Modes → Remote notifications** in your app target's **Signing & Capabilities**.
3. **Backend Token Endpoint:**
   - Never embed your Videxpulse **Secret Key** (`vpsec_...`) in your iOS app.
   - Expose an endpoint on your backend (Node.js/Express example below) that calls `POST https://videxpulse.cloud/api/apps/:appId/sdk-token` with `platform: "ios"`.

---

## Installation

### Swift Package Manager (SPM)
In Xcode: **File → Add Package Dependencies…** and enter:
```text
https://github.com/muraliwebworld/videxpulse-push-notification-ios-sdk.git
```

### CocoaPods
Add to your `Podfile`:
```ruby
pod 'VidexpulseSDK', :git => 'https://github.com/muraliwebworld/videxpulse-push-notification-ios-sdk.git', :tag => '1.0.0'
```

---

## Quick Start

### 1. Backend Endpoint (Node.js / Express)

```js
app.get('/api/videxpulse/ios-token', async (req, res) => {
  const response = await fetch(
    `https://videxpulse.cloud/api/apps/${process.env.VIDEXPULSE_APP_ID}/sdk-token`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-videxpulse-api-key': process.env.VIDEXPULSE_API_KEY,
        'x-videxpulse-secret-key': process.env.VIDEXPULSE_SECRET_KEY,
      },
      body: JSON.stringify({ platform: 'ios' }),
    }
  );
  const data = await response.json();
  res.status(response.status).json(data);
});
```

### 2. Configure in `AppDelegate`

```swift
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
                mode: .apns, // or .fcm if using Firebase iOS
                publishTokenProvider: {
                    return try await YourBackend.fetchVidexpulseIosToken()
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
```

See [`ExampleApp/AppDelegate.swift`](ExampleApp/AppDelegate.swift) for a complete example including Firebase iOS (`MessagingDelegate`) support.

---

## Features & API Reference

### Multi-Device User Linking (`deviceUserId`)
```swift
VidexpulseClient.shared.setUserId("user_12345")
```

### Unregister Device
```swift
VidexpulseClient.shared.unregisterDevice()
```

### Automatic Click Tracking
Calling `VidexpulseClient.shared.handleNotificationResponse(response)` extracts `notificationId`, `appId`, `deviceId`, `trackingClickUrl`, and `clickUrl` from `userInfo`, sends `POST /api/sdk/events/click`, and invokes your optional `onNotificationClick` handler or opens `clickUrl`.

---

## License
MIT
