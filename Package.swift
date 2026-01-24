// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RepoBar",
    platforms: [
        .macOS(.v12),
    ],
    products: [
        .executable(name: "repobar", targets: ["repobar"]),
        .library(name: "RepoBarCore", targets: ["RepoBarCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0"),
        .package(url: "https://github.com/apple/swift-log", from: "1.6.0"),
    ],
    targets: [
        .executableTarget(
            name: "repobar",
            dependencies: [
                "RepoBarCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .target(
            name: "RepoBarCore",
            dependencies: [
                .product(name: "Logging", package: "swift-log"),
            ]
        ),
        .testTarget(
            name: "RepoBarTests",
            dependencies: ["RepoBarCore"]
        ),
    ]
)
