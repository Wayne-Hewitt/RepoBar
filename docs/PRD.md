RepoBar Windows Porting Guide & PRD
1. Project Overview
RepoBar is a macOS-native menu bar app. This PRD focuses on extracting the RepoBarCore and CLI components to run on Windows, bypassing the macOS-specific SwiftUI components.

2. Technical Roadmap
Phase 1: Environment Setup
To build this on Windows, you must have the following installed:

Swift 6.0+ for Windows: Download here

Visual Studio 2022: Include the "Desktop development with C++" workload.

Git for Windows: Ensure it is in your System PATH.

3. Modified Package.swift
The original manifest restricts the project to macOS. Replace your Package.swift content with the following logic to allow Windows builds.

Swift
// swift-tools-version: 6.0
import PackageDescription
import Foundation

let isWindows = {
    #if os(Windows)
    return true
    #else
    return false
    #endif
}()

let package = Package(
    name: "RepoBar",
    // Remove or comment out the strict macOS platform requirement
    // platforms: [.macOS(.v15)], 
    products: [
        .executable(name: "repobar", targets: ["repobar"]),
        .library(name: "RepoBarCore", targets: ["RepoBarCore"])
    ],
    dependencies: [
        // Core dependencies that work cross-platform
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.2.0"),
        .package(url: "https://github.com/apple/swift-log", from: "1.5.0"),
    ] + (isWindows ? [] : [
        // macOS-only dependencies
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.0.0"),
        .package(url: "https://github.com/sidneyreznick/MenuBarExtraAccess", from: "1.0.0")
    ]),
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
            ],
            // Ensure macOS-specific files are excluded on Windows
            exclude: isWindows ? ["Keychain/macOSKeychainProvider.swift"] : []
        ),
        .testTarget(
            name: "RepoBarTests",
            dependencies: ["RepoBarCore"]
        ),
    ]
)
4. Code Adjustments (The "Bridges")
A. Authentication (The Keychain Problem)
In Sources/RepoBarCore, locate any files referencing Security or Keychain.

Action: Create a new file Sources/RepoBarCore/Auth/WindowsTokenProvider.swift.

Strategy: Use an environment variable for the first test:

Swift
#if os(Windows)
public func getToken() -> String? {
    return ProcessInfo.processInfo.environment["GITHUB_TOKEN"]
}
#endif
B. Removing UI Dependencies
The CLI target (repobar) must not import SwiftUI or AppKit. Ensure all shared logic is moved to RepoBarCore and that RepoBarCore uses #if canImport(AppKit) guards around any menu-bar-specific code.

5. Build Instructions (Windows)
Open Developer PowerShell for VS 2022.

Clone and Navigate:

PowerShell
git clone https://github.com/steipete/RepoBar
cd RepoBar
Set your GitHub Token (for testing):

PowerShell
$env:GITHUB_TOKEN = "your_personal_access_token_here"
Build the CLI:

PowerShell
swift build -c release --product repobar
Run:

PowerShell
.build\release\repobar.exe repos
6. Next Steps
Once the CLI returns JSON data on your Windows machine:

UI wrapper: Use Tauri to build a small Windows System Tray icon that executes this .exe and shows the status.

Storage: Transition from environment variables to the Windows Credential Manager API.

Would you like me to generate a C# "System Tray" wrapper template that can launch this compiled Swift CLI?