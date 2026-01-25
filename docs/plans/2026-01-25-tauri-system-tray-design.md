# RepoBar Windows System Tray UI - Design Document

**Date:** 2026-01-25
**Status:** Approved
**Target:** MVP (Tier 1)

---

## Overview

A Windows system tray application that provides a visual interface for RepoBar, similar to the macOS menu bar app. Built with Tauri (Rust) + Svelte, calling the existing Swift CLI for all GitHub data.

## Decisions Made

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Frontend Framework | Svelte | Lightweight, fast, minimal runtime overhead |
| Data Source | Existing CLI | Reuses auth, caching, rate limits; no duplication |
| UI Structure | Single popup window | Matches macOS experience, quick glance |
| MVP Scope | Tier 1 | Get working quickly, iterate |

## MVP Features (Tier 1)

- System tray icon with popup window
- Repository list with CI status badges (with shape differentiation)
- Stars, language, last pushed time
- Click repo to open in browser
- Right-click tray menu (Refresh, Settings, Quit)
- Settings: view auth status, logout, startup options

## Project Structure

```
RepoBar/
├── Package.swift              # Existing Swift package
├── Sources/
│   ├── repobar/               # Existing CLI
│   └── RepoBarCore/           # Existing core library
├── tauri-app/                 # NEW: Tauri application
│   ├── src-tauri/             # Rust backend
│   │   ├── src/
│   │   │   ├── main.rs        # Tauri entry point
│   │   │   ├── lib.rs         # Tauri commands
│   │   │   ├── cli.rs         # CLI wrapper
│   │   │   ├── error.rs       # Structured errors
│   │   │   └── tray.rs        # System tray setup
│   │   ├── resources/         # Bundled files
│   │   │   ├── repobar.exe
│   │   │   └── *.dll          # Swift runtime
│   │   ├── icons/
│   │   │   ├── tray-default.ico
│   │   │   ├── tray-syncing.ico
│   │   │   ├── tray-error.ico
│   │   │   └── tray-offline.ico
│   │   ├── Cargo.toml
│   │   └── tauri.conf.json
│   ├── src/                   # Svelte frontend
│   │   ├── App.svelte
│   │   ├── components/
│   │   │   ├── Header.svelte
│   │   │   ├── RepoList.svelte
│   │   │   ├── RepoCard.svelte
│   │   │   ├── StatusBadge.svelte
│   │   │   ├── Settings.svelte
│   │   │   ├── Welcome.svelte
│   │   │   └── Footer.svelte
│   │   ├── stores/
│   │   │   └── repos.ts
│   │   ├── lib/
│   │   │   └── api.ts         # Tauri invoke wrappers
│   │   ├── app.css
│   │   └── main.ts
│   ├── package.json
│   └── vite.config.ts
└── .github/workflows/
    └── release.yml            # Updated for CLI + Tauri
```

## Data Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                        Tauri App                                │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────────┐  │
│  │   Svelte UI  │◄──►│  Rust Core   │◄──►│  repobar.exe     │  │
│  │              │    │              │    │  (bundled)       │  │
│  │  - RepoCards │    │  - IPC cmds  │    │                  │  │
│  │  - Settings  │    │  - CLI spawn │    │  --json output   │  │
│  │  - Tray menu │    │  - Parse JSON│    │                  │  │
│  └──────────────┘    └──────────────┘    └──────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

1. User clicks tray icon → Tauri shows popup window
2. Svelte calls Rust command → `invoke('get_repos')`
3. Rust spawns CLI → `repobar.exe repos --json --limit 20`
4. CLI returns JSON → Rust parses into typed structs
5. Rust returns to Svelte → UI renders repository cards
6. User clicks repo → Rust opens URL in default browser

## Tauri Commands

| Svelte calls | Rust command | CLI executed |
|--------------|--------------|--------------|
| `getRepos()` | `get_repos` | `repobar repos --json` |
| `getUser()` | `get_user` | `repobar user --json` |
| `checkAuth()` | `check_auth` | `repobar auth status --json` |
| `healthCheck()` | `health_check` | Quick CLI + auth check |
| `openSetup()` | `open_setup` | Opens terminal with `repobar setup` |
| `logout()` | `logout` | `repobar auth logout` |
| `openUrl(url)` | `open_url` | `shell::open(url)` (validated) |

## Structured Error Types

```rust
#[derive(Serialize, Clone)]
#[serde(tag = "type")]
pub enum RepoBarError {
    CliNotFound,
    CliCrashed { exit_code: i32, stderr: String },
    CliTimeout,
    AuthRequired,
    RateLimited { retry_after_secs: u64 },
    NetworkError { message: String },
    ParseError { message: String },
}
```

## CLI Execution

```rust
async fn run_cli(args: &[&str]) -> Result<String, RepoBarError> {
    let cli_path = resolve_cli_path()?;  // Uses Tauri resource_dir()

    let output = tokio::time::timeout(
        Duration::from_secs(30),
        Command::new(&cli_path)
            .args(args)
            .output()
    ).await
        .map_err(|_| RepoBarError::CliTimeout)?
        .map_err(|e| RepoBarError::CliCrashed {
            exit_code: -1,
            stderr: e.to_string()
        })?;

    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        return Err(parse_cli_error(&stderr, output.status.code()));
    }

    Ok(String::from_utf8_lossy(&output.stdout).to_string())
}
```

## UI Components

### Popup Window

- **Size:** 380px wide × 500px tall (fixed)
- **Position:** Anchored to system tray icon
- **Behavior:** Click outside to dismiss

### Component Hierarchy

```
App.svelte
├── Welcome.svelte (shown when not authenticated)
│   ├── Welcome message
│   └── "Set up GitHub" button
│
├── Main view (shown when authenticated)
│   ├── Header
│   │   ├── User avatar (24px circle)
│   │   ├── Username
│   │   ├── Last synced indicator
│   │   └── Refresh button (↻)
│   │
│   ├── RepoList (scrollable)
│   │   └── RepoCard (repeated)
│   │       ├── Repo name (clickable)
│   │       ├── StatusBadge (CI status, right-aligned)
│   │       ├── Language pill
│   │       ├── Stars (★ count)
│   │       └── Last pushed ("2h ago")
│   │
│   └── Footer
│       ├── Settings button (⚙)
│       └── Error banner (when applicable)
│
└── Settings.svelte (overlay)
    ├── Account section (logged in as, logout)
    ├── Display section (limit, sort)
    ├── Startup section (start with Windows)
    └── About section (version)
```

### Visual Design

**Colors:**
- Background: `#1e1e1e`
- Cards: `#2d2d2d` with subtle border
- Primary text: `#ffffff`
- Secondary text: `#a1a1a1` (accessible)
- Accent: `#58a6ff` (GitHub blue)

**CI Status Badges (with shape differentiation for accessibility):**

| Status | Color | Shape | Display |
|--------|-------|-------|---------|
| Passing | `#22c55e` | Checkmark | ✓ |
| Failing | `#ef4444` | Cross | ✕ |
| Pending | `#eab308` | Half-circle | ◐ |
| Unknown | `#6b7280` | Hollow | ○ |

### RepoCard Layout

```
┌────────────────────────────────────────┐
│ anthropics/claude-code              ✓  │
│ TypeScript  ★ 142  •  2h ago           │
└────────────────────────────────────────┘
```

### Right-Click Tray Menu

```
┌─────────────────┐
│ Refresh         │
│ ─────────────── │
│ Settings...     │
│ ─────────────── │
│ Quit RepoBar    │
└─────────────────┘
```

### Tray Icon States

| State | Icon | When |
|-------|------|------|
| Default | `tray-default.ico` | Normal operation |
| Syncing | `tray-syncing.ico` | Refreshing data |
| Error | `tray-error.ico` | Auth error, API failure |
| Offline | `tray-offline.ico` | Network unavailable |

## Behavior

**Tray interactions:**
- Left-click → Show/hide popup
- Right-click → Show context menu

**Popup interactions:**
- Click repo card → Open in browser (popup stays open)
- Click outside → Dismiss popup
- Click settings → Show settings overlay
- Click refresh → Reload data

**Caching:**
- Cache last successful response
- Show stale data with "Last updated X ago" on refresh failure
- Don't clear UI on transient errors

## Settings Panel

```
┌────────────────────────────────────────┐
│ ← Settings                             │
├────────────────────────────────────────┤
│                                        │
│ Account                                │
│ ┌────────────────────────────────────┐ │
│ │ ✓ Logged in as @username           │ │
│ │   [Logout]                         │ │
│ └────────────────────────────────────┘ │
│                                        │
│ Display                                │
│ ┌────────────────────────────────────┐ │
│ │ Repositories to show    [10 ▼]    │ │
│ │ Sort by                 [Recent ▼]│ │
│ └────────────────────────────────────┘ │
│                                        │
│ Startup                                │
│ ┌────────────────────────────────────┐ │
│ │ ☐ Start with Windows               │ │
│ └────────────────────────────────────┘ │
│                                        │
│ About                                  │
│ RepoBar v1.0.0                         │
│                                        │
└────────────────────────────────────────┘
```

## Authentication Flow

1. **First launch (no token):**
   - Popup shows Welcome screen with setup button
   - Click "Set up GitHub" → Opens terminal running `repobar setup`
   - User pastes token in terminal (existing wizard)
   - User clicks "I've completed setup" → App refreshes

2. **Token expired/invalid:**
   - Popup shows error with "Re-authenticate" button
   - Same flow as first launch

3. **Logout:**
   - Settings → Logout → Runs `repobar auth logout`
   - Returns to Welcome screen

## Security Considerations

- **CLI path validation:** Verify CLI is inside app directory
- **URL validation:** Only open `https://github.com/` URLs
- **Token handling:** Never passes through Svelte layer
- **Updates:** Use Tauri's signed updater

## Tauri Configuration

```json
{
  "productName": "RepoBar",
  "version": "1.0.0",
  "identifier": "com.repobar.app",
  "build": {
    "beforeBuildCommand": "npm run build",
    "beforeDevCommand": "npm run dev",
    "devPath": "http://localhost:5173",
    "distDir": "../dist"
  },
  "app": {
    "windows": [{
      "title": "RepoBar",
      "width": 380,
      "height": 500,
      "resizable": false,
      "decorations": false,
      "visible": false,
      "skipTaskbar": true,
      "transparent": true
    }],
    "security": {
      "csp": "default-src 'self'; img-src 'self' https://avatars.githubusercontent.com"
    }
  },
  "bundle": {
    "active": true,
    "targets": ["msi", "nsis"],
    "resources": ["resources/*"],
    "icon": ["icons/icon.ico"]
  },
  "systemTray": {
    "iconPath": "icons/tray-default.ico",
    "iconAsTemplate": false
  }
}
```

## Build & Release

**Development:**
```powershell
# Build CLI
swift build -c release --product repobar
copy .build\x86_64-unknown-windows-msvc\release\repobar.exe tauri-app\src-tauri\resources\
copy .build\x86_64-unknown-windows-msvc\release\*.dll tauri-app\src-tauri\resources\

# Run Tauri dev
cd tauri-app
npm install
npm run tauri dev
```

**CI/CD Release Workflow:**
```yaml
jobs:
  build-cli:
    # Existing Swift CLI build
    # Outputs: repobar.exe + Swift DLLs

  build-tauri:
    needs: build-cli
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v4

      - name: Download CLI artifact
        uses: actions/download-artifact@v4
        with:
          name: repobar-cli
          path: tauri-app/src-tauri/resources/

      - name: Setup Node
        uses: actions/setup-node@v4
        with:
          node-version: 20

      - name: Setup Rust
        uses: dtolnay/rust-toolchain@stable

      - name: Install dependencies
        run: |
          cd tauri-app
          npm install

      - name: Build Tauri
        uses: tauri-apps/tauri-action@v0
        with:
          projectPath: tauri-app
```

**Release Artifacts:**
- `repobar-windows-x64.zip` - CLI only (existing)
- `RepoBar-Setup-1.0.0.exe` - NSIS installer (NEW)
- `RepoBar-1.0.0.msi` - MSI installer (NEW)

## Future Enhancements (Post-MVP)

**Tier 2:**
- Expandable repo cards (PRs, issues count)
- Pin/unpin repos
- Auto-refresh interval
- Light/dark theme toggle

**Tier 3:**
- Contribution heatmap header
- PR/issue/release submenus
- Local git status (branch, ahead/behind)
- Windows toast notifications
- Workflow run details

---

*Document created during brainstorming session, 2026-01-25*
