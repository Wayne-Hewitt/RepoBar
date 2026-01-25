# RepoBar Windows Port - Senior Developer Handoff

**Date:** January 2026
**Branch:** `feature/windows-port`
**PR Status:** Open, ready for review
**Target Platform:** Windows only (macOS app already exists separately)

---

## Executive Summary

RepoBar is a macOS menu bar application for GitHub repository management. This project ports the core functionality to **Windows only** as both a CLI tool and a **Tauri-based system tray application**. The macOS app already exists as a separate SwiftUI-based application, so this port focuses exclusively on Windows.

**Current State:**
- **CLI:** Fully functional on Windows with 89 tests passing
- **Tauri UI:** Complete system tray application with all 9 phases implemented
- **CI is green** with Windows-only builds using Swift 6.1

---

## What Has Been Completed

### CLI Implementation (Phase 1-9) ✅

| Phase | Description | Status |
|-------|-------------|--------|
| 1 | Core Infrastructure | ✅ Complete |
| 2 | Build Verification | ✅ Complete |
| 3 | Extended API Features | ✅ Complete |
| 4 | Local Projects Support | ✅ Complete |
| 5 | Output & Formatting | ✅ Complete |
| 6 | Configuration | ✅ Complete |
| 7 | Advanced Authentication | ✅ Complete |
| 8 | Testing & Quality | ✅ Complete |
| 9 | Distribution | ✅ Complete |

### Tauri UI Implementation (Phase 1-9) ✅

| Phase | Description | Status |
|-------|-------------|--------|
| 1 | Project Setup | ✅ Complete |
| 2 | Rust Backend (CLI Integration) | ✅ Complete |
| 3 | System Tray | ✅ Complete |
| 4 | Svelte Frontend - Core | ✅ Complete |
| 5 | Svelte Frontend - Components | ✅ Complete |
| 6 | Settings & Auth | ✅ Complete |
| 7 | Window Positioning & Polish | ✅ Complete |
| 8 | Build & Release Integration | ✅ Complete |
| 9 | Testing & Documentation | ✅ Complete |

---

## Architecture Overview

### CLI Architecture

```
Sources/
├── repobar/                    # CLI executable
│   ├── RepoBar.swift           # Entry point with ArgumentParser
│   ├── Commands/               # 11 command implementations
│   │   ├── ReposCommand.swift  # List repositories
│   │   ├── RepoCommand.swift   # Repository details
│   │   ├── IssuesCommand.swift # List issues
│   │   ├── PullsCommand.swift  # List pull requests
│   │   ├── ReleasesCommand.swift
│   │   ├── LocalCommand.swift  # Scan local git repos
│   │   ├── UserCommand.swift   # Current user info
│   │   ├── AuthCommand.swift   # Login/logout/status
│   │   ├── ConfigCommand.swift # Settings management
│   │   ├── RateLimitCommand.swift
│   │   └── CacheCommand.swift  # Response cache management
│   └── Utilities/
│
├── RepoBarCore/                # Core library
│   ├── API/
│   │   ├── GitHubClient.swift  # REST API client (actor)
│   │   ├── Pagination.swift    # Link header parsing
│   │   ├── ResponseCache.swift # ETag-based LRU cache
│   │   └── RetryPolicy.swift   # Exponential backoff
│   ├── Auth/
│   │   ├── AuthManager.swift   # Credential coordination (actor)
│   │   ├── TokenStore.swift    # Token access (actor)
│   │   ├── WindowsCredentialProvider.swift  # Windows Credential Manager
│   │   ├── FileCredentialProvider.swift     # Fallback storage
│   │   └── EnvironmentTokenProvider.swift   # GITHUB_TOKEN
│   ├── Config/
│   │   ├── Settings.swift      # Settings model
│   │   └── SettingsStore.swift # Persistence (actor)
│   ├── LocalProjects/
│   │   └── LocalGitService.swift  # Git CLI wrapper
│   ├── Models/                 # Codable GitHub models
│   │   ├── User.swift
│   │   ├── Repository.swift
│   │   ├── Issue.swift
│   │   ├── PullRequest.swift
│   │   └── Release.swift
│   └── Output/
│       ├── TerminalStyle.swift # ANSI colors (Windows compatible)
│       ├── TableFormatter.swift
│       ├── OutputFormat.swift  # table/json/csv/plain
│       └── DateFormatter.swift # Cross-platform relative dates
│
Tests/
└── RepoBarTests/               # 89 tests
```

### Tauri UI Architecture

```
tauri-app/
├── src/                        # Svelte Frontend
│   ├── routes/
│   │   ├── +layout.svelte      # Global CSS import
│   │   └── +page.svelte        # Main page with auth flow
│   └── lib/
│       ├── app.css             # Dark theme CSS variables
│       ├── api.ts              # Tauri invoke wrappers
│       ├── types.ts            # TypeScript interfaces
│       ├── stores/
│       │   └── repos.ts        # Svelte store for repo state
│       └── components/
│           ├── Header.svelte   # User info + refresh button
│           ├── RepoList.svelte # Scrollable repo container
│           ├── RepoCard.svelte # Individual repo card
│           ├── StatusBadge.svelte # CI status indicator
│           ├── Footer.svelte   # Settings button + error banner
│           ├── Welcome.svelte  # Setup screen
│           └── Settings.svelte # Settings overlay
│
├── src-tauri/
│   ├── src/
│   │   ├── lib.rs              # Tauri setup + window positioning
│   │   ├── cli.rs              # CLI wrapper with timeout
│   │   ├── commands.rs         # Tauri commands
│   │   ├── models.rs           # Rust data models
│   │   ├── error.rs            # Structured error types
│   │   └── tray.rs             # Tray state management
│   ├── resources/              # Bundled CLI + DLLs
│   ├── icons/                  # App icons
│   └── tauri.conf.json         # Tauri configuration
│
└── package.json                # Frontend dependencies
```

---

## Key Technical Decisions

### CLI

1. **Windows-Only Target:** macOS/Linux builds removed from CI since macOS app exists separately

2. **Swift Concurrency:** Heavy use of actors (`GitHubClient`, `AuthManager`, `TokenStore`, `SettingsStore`, `ResponseCache`) for thread safety

3. **Platform Abstraction:**
   - `#if canImport(FoundationNetworking)` for networking types on Windows
   - `#if os(Windows)` for Windows-specific code (Credential Manager, console detection)
   - Custom `RelativeDateFormatter` because `RelativeDateTimeFormatter` unavailable on Windows

4. **Authentication Priority:**
   1. Environment variable (`GITHUB_TOKEN`)
   2. Windows Credential Manager
   3. File-based storage (fallback)

### Tauri UI

1. **Framework Choice:** Tauri 2.0 + Svelte 5 + TypeScript
   - Tauri for native Windows integration and small binary size
   - Svelte for reactive UI with minimal boilerplate
   - TypeScript for type safety

2. **CLI Integration:** Wraps existing Swift CLI rather than reimplementing API
   - Reuses all authentication logic
   - Single source of truth for GitHub data
   - 30-second timeout for CLI operations

3. **Window Behavior:**
   - Popup positions near system tray (bottom-right)
   - Click-outside-to-dismiss via blur event
   - Always on top, no taskbar icon

4. **Keyboard Navigation:**
   - Arrow keys for list navigation
   - Enter to open selected repo
   - Escape to close settings/clear selection
   - Home/End for first/last item

5. **Accessibility:**
   - All animations respect `prefers-reduced-motion`
   - Buttons have title attributes
   - Images have alt text

---

## Windows-Specific Implementations

| Feature | CLI Implementation | Tauri Implementation |
|---------|-------------------|---------------------|
| Credential Storage | Windows Credential Manager via WinSDK | Uses CLI via invoke |
| Terminal Colors | ANSI escape codes with `SetConsoleMode` | N/A (web-based UI) |
| Tray Icon | N/A | Tauri tray API |
| Window Positioning | N/A | Custom positioning logic |
| Installers | ZIP distribution | NSIS (.exe) + MSI |

---

## Build & Development

### Prerequisites

**CLI:**
- Swift 6.0+ for Windows
- Visual Studio 2022 with "Desktop development with C++" workload
- Git for Windows in System PATH

**Tauri UI:**
- Node.js 20+
- Rust (stable)
- CLI built and available in `tauri-app/src-tauri/resources/`

### Build Commands

```powershell
# CLI Build (Developer PowerShell for VS 2022)
swift build -c release --product repobar
swift test

# Tauri UI Build
cd tauri-app
npm install
npm run tauri build
```

### Development Mode

```powershell
# Copy CLI to resources first
Copy-Item .build\x86_64-unknown-windows-msvc\release\repobar.exe tauri-app\src-tauri\resources\
Copy-Item .build\x86_64-unknown-windows-msvc\release\*.dll tauri-app\src-tauri\resources\

# Run Tauri dev server
cd tauri-app
npm run tauri dev
```

---

## CI/CD

### Workflows

| Workflow | Purpose |
|----------|---------|
| `ci.yml` | Build and test CLI on push/PR (Windows) |
| `release.yml` | Build CLI + Tauri app, create GitHub release |

### Release Artifacts

| Artifact | Description |
|----------|-------------|
| `repobar-cli-windows-x64.zip` | Standalone CLI + Swift DLLs |
| `RepoBar_x.x.x_x64-setup.exe` | NSIS installer (includes CLI) |
| `RepoBar_x.x.x_x64_en-US.msi` | MSI installer (includes CLI) |

---

## Testing

See `docs/testing-checklist.md` for complete manual testing checklist.

### Key Test Scenarios

1. **First Launch:** Welcome screen displays, setup flow works
2. **Authentication:** Login/logout cycle, token persistence
3. **Repository List:** Loads, refreshes, opens in browser
4. **System Tray:** Icon shows, left-click toggles, right-click menu works
5. **Keyboard Navigation:** Arrow keys, Enter, Escape all functional
6. **Error Handling:** Network errors, auth errors display correctly

---

## What Needs To Be Done

### Immediate (Before Merge)

1. **PR Review** - The PR is ready for code review with **green CI** ✅

2. **Manual Testing with Real Token**
   ```powershell
   $env:GITHUB_TOKEN = "ghp_your_token"
   cd tauri-app && npm run tauri dev
   ```

### Short-Term (Post-Merge)

1. **Publish First Release**
   - Create a GitHub release tag (e.g., `v1.0.0`) to trigger build
   - Artifacts: CLI ZIP + NSIS/MSI installers

2. **Windows Store / WinGet Submission** (Optional)
   - Package for Microsoft Store or WinGet

### Medium-Term (Future Enhancements)

1. **CI Status Integration**
   - Currently StatusBadge shows "unknown"
   - Add GitHub Actions API integration for real CI status

2. **PR/Issue Counts**
   - Show open PR and issue counts on repo cards

3. **Light Theme**
   - Currently dark theme only

4. **Auto-Refresh**
   - Periodic background refresh with configurable interval

---

## Known Issues & Limitations

1. **CI Status Placeholder** - StatusBadge always shows "unknown" (API integration deferred)

2. **Settings Persistence** - Display settings (repo limit, sort) not persisted yet

3. **Startup Registration** - "Start with Windows" checkbox is UI-only (registry integration needed)

4. **Swift DLL Size** - CLI bundle includes ~30MB of Swift runtime DLLs

---

## File Locations

| Item | Path |
|------|------|
| CLI Todo List | `.claude/todos/windows-port.md` |
| Tauri UI Todo List | `.claude/todos/tauri-ui.md` |
| Design Document | `docs/plans/2026-01-25-tauri-system-tray-design.md` |
| Testing Checklist | `docs/testing-checklist.md` |
| This Document | `.claude/todos/notes/handoff-to-senior-dev.md` |
| Build Guide | `CLAUDE.md` |
| CI/CD Workflows | `.github/workflows/` |
| Installation Docs | `docs/INSTALL.md` |

---

## Contact & Resources

- **PR:** Check GitHub for the open pull request on `feature/windows-port`
- **Original macOS App:** RepoBar macOS (separate codebase, SwiftUI-based)
- **Tauri Docs:** https://tauri.app/
- **Swift on Windows:** https://www.swift.org/documentation/articles/getting-started-with-windows.html

---

*Document updated by Claude Code during Tauri UI implementation session.*
