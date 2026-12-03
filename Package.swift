// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MiniChatSDK",
    platforms: [
        .iOS(.v12),
        // NWPathMonitor needs macOS 10.14 so MiniChatCore tests can run via `swift test`.
        .macOS(.v10_14)
    ],
    products: [
        .library(name: "MiniChatSDK", targets: ["MiniChatSDK"])
    ],
    dependencies: [
        // 4.0.8 declares no platform minimum, so it supports iOS 12.
        .package(url: "https://github.com/daltoniam/Starscream.git", exact: "4.0.8")
    ],
    targets: [
        .target(
            name: "MiniChatCore",
            dependencies: [.product(name: "Starscream", package: "Starscream")]
        ),
        .target(
            name: "MiniChatSDK",
            dependencies: ["MiniChatCore"]
        ),
        .testTarget(
            name: "MiniChatCoreTests",
            dependencies: ["MiniChatCore"]
        )
    ]
)
