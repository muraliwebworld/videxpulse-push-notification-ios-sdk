import XCTest
@testable import VidexpulseSDK

final class VidexpulseConfigTests: XCTestCase {
    func testNormalizedBaseUrlStripsTrailingSlashes() {
        let cfg = VidexpulseConfig(
            baseUrl: "https://videxpulse.cloud///",
            appId: "app_123",
            mode: .apns,
            publishTokenProvider: { "token" }
        )
        XCTAssertEqual(cfg.normalizedBaseUrl, "https://videxpulse.cloud")
    }
}
