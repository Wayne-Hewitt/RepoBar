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
