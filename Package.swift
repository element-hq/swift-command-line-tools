// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "swift-command-line-tools",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "CommandLineTools", targets: ["CommandLineTools"]),
    ],
    targets: [
        .target(
            name: "CommandLineTools",
            swiftSettings: [
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
                .enableUpcomingFeature("InferIsolatedConformances"),
            ]
        )
    ]
)
