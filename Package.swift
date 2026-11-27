// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "VidexpulseSDK",
    platforms: [
        .iOS(.v14),
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "VidexpulseSDK",
            targets: ["VidexpulseSDK"]
        )
    ],
    targets: [
        .target(
            name: "VidexpulseSDK",
            path: "Sources/VidexpulseSDK"
        ),
        .testTarget(
            name: "VidexpulseSDKTests",
            dependencies: ["VidexpulseSDK"],
            path: "Tests/VidexpulseSDKTests"
        )
    ]
)
