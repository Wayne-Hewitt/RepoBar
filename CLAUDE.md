# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

RepoBar is a Windows port of a macOS menu bar application. The project extracts RepoBarCore and CLI components to run on Windows, bypassing macOS-specific SwiftUI components.

## Build Commands

**Prerequisites:**
- Swift 6.0+ for Windows
- Visual Studio 2022 with "Desktop development with C++" workload
- Git for Windows (in System PATH)

**Build the CLI (use Developer PowerShell for VS 2022):**
```powershell
swift build -c release --product repobar
```

**Run the CLI:**
```powershell
.build\release\repobar.exe repos
```

**Run tests:**
```powershell
swift test
```

**Set GitHub token for testing:**
```powershell
$env:GITHUB_TOKEN = "your_token"
```

## Architecture

The project uses a cross-platform Swift Package structure:

- **repobar** - CLI executable target using ArgumentParser
- **RepoBarCore** - Core library with platform-abstracted logic
- **RepoBarTests** - Test target for RepoBarCore

### Platform Abstraction Strategy

- Authentication: Uses `GITHUB_TOKEN` environment variable on Windows (vs macOS Keychain)
- UI dependencies: All SwiftUI/AppKit code stays in macOS-only targets; shared logic lives in RepoBarCore
- Conditional compilation: Use `#if os(Windows)` and `#if canImport(AppKit)` guards for platform-specific code

### Dependencies

Cross-platform:
- swift-argument-parser (CLI parsing)
- swift-log (logging)

macOS-only (excluded on Windows):
- Sparkle (auto-updates)
- MenuBarExtraAccess (menu bar UI)

### Windows Deployment Notes

When distributing the application on Windows, Swift runtime DLLs must be bundled alongside the executable. The following DLLs are required:

**Swift Runtime DLLs:**
- `swiftCore.dll` - Core Swift runtime
- `swift_Concurrency.dll` - Swift concurrency support
- `swiftWinSDK.dll` - Windows SDK bindings
- `swiftCRT.dll` - C runtime bindings
- `swiftDispatch.dll`, `dispatch.dll` - GCD/libdispatch
- `BlocksRuntime.dll` - Blocks runtime
- `swift_StringProcessing.dll`, `swift_RegexParser.dll` - String processing
- `Foundation*.dll` - Foundation framework
- `swiftSynchronization.dll`, `swiftObservation.dll` - Concurrency features

**VC++ Runtime:**
- `vcruntime140.dll`, `vcruntime140_1.dll`, `msvcp140.dll`

The build scripts (`scripts/build-release.ps1` and GitHub Actions workflows) automatically copy these DLLs from the Swift toolchain. For Tauri builds, the DLLs are bundled in `src-tauri/resources/` alongside `repobar.exe`.

## Troubleshooting

### "Swift Concurrency.dll / Swift Win SDK.dll / Swift Core.dll was not found"

This error occurs when the Swift runtime DLLs are not bundled with the application. This can happen if:
1. You built the application locally without using the provided build scripts
2. The CI/CD workflow failed to include the DLLs in the release

**Solution:** Ensure you're using the official release build, or build locally using `scripts/build-release.ps1` which automatically copies the required DLLs.
