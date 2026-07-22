// swift-tools-version: 6.0
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "uToken",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "uTokenCore",
            targets: ["uTokenCore"]
        ),
        .executable(
            name: "uTokenApp",
            targets: ["uTokenApp"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.9.4")
    ],
    targets: [
        .target(
            name: "uTokenCore",
            dependencies: [],
            path: "Sources/uTokenCore"
        ),
        .executableTarget(
            name: "uTokenApp",
            dependencies: [
                "uTokenCore",
                .product(name: "Sparkle", package: "Sparkle")
            ],
            path: "Sources/uTokenApp"
        ),
        .testTarget(
            name: "uTokenTests",
            dependencies: ["uTokenCore"],
            path: "Tests/uTokenTests"
        )
    ]
)
