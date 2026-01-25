# RepoBar Tauri UI - Senior Developer Handoff

**Date:** January 25, 2026
**Branch:** `feature/windows-port`
**Status:** All 9 phases complete, ready for review

---

## Quick Start

```powershell
# Prerequisites: Node.js 20+, Rust, Swift CLI built

# Copy CLI to Tauri resources (if not already done)
Copy-Item .build\x86_64-unknown-windows-msvc\release\repobar.exe tauri-app\src-tauri\resources\
Copy-Item .build\x86_64-unknown-windows-msvc\release\*.dll tauri-app\src-tauri\resources\

# Run in development mode
cd tauri-app
npm install
npm run tauri dev

# Build for release
npm run tauri build
```

---

## What Was Built

A Windows system tray application that mirrors the macOS RepoBar experience:

- **System Tray Icon** - Left-click toggles popup, right-click shows context menu
- **Repository List** - Shows GitHub repos with language, stars, and push time
- **Welcome Screen** - Setup flow for users without authentication
- **Settings Overlay** - Account info, display options, logout
- **Keyboard Navigation** - Arrow keys, Enter, Escape, Home/End
- **Click-Outside-to-Dismiss** - Window hides when focus lost

---

## Architecture

```
tauri-app/
├── src/                          # Svelte Frontend (TypeScript)
│   ├── routes/+page.svelte       # Main page with auth flow
│   └── lib/
│       ├── components/           # UI components (7 total)
│       ├── stores/repos.ts       # State management
│       ├── api.ts                # Tauri invoke wrappers
│       └── types.ts              # TypeScript interfaces
│
├── src-tauri/                    # Rust Backend
│   ├── src/
│   │   ├── lib.rs                # Tauri setup, window positioning
│   │   ├── cli.rs                # CLI wrapper (30s timeout)
│   │   ├── commands.rs           # Tauri commands
│   │   ├── models.rs             # Data models
│   │   ├── error.rs              # Structured errors
│   │   └── tray.rs               # Tray state management
│   └── resources/                # Bundled CLI + Swift DLLs
```

---

## Key Design Decisions

| Decision | Rationale |
|----------|-----------|
| CLI wrapper vs direct API | Reuses existing Swift authentication and API logic |
| Svelte 5 + TypeScript | Modern, reactive, type-safe frontend |
| Click-outside-to-dismiss | Matches native Windows flyout behavior |
| Dark theme only (MVP) | Simplified scope, light theme is post-MVP |

---

## Files to Review

**Rust Backend:**
- `src-tauri/src/lib.rs` - Window positioning logic, blur handler
- `src-tauri/src/commands.rs` - Tauri commands with URL validation
- `src-tauri/src/cli.rs` - CLI execution with timeout

**Svelte Frontend:**
- `src/routes/+page.svelte` - Auth flow, keyboard navigation
- `src/lib/components/Welcome.svelte` - Setup screen
- `src/lib/components/Settings.svelte` - Settings overlay
- `src/lib/stores/repos.ts` - State management

**Configuration:**
- `src-tauri/tauri.conf.json` - Bundler config (MSI + NSIS)
- `.github/workflows/release.yml` - CI/CD for CLI + Tauri

---

## Known Limitations (Deferred to Post-MVP)

1. **CI Status** - StatusBadge shows "unknown" (no GitHub Actions API integration yet)
2. **Settings Persistence** - Display settings (repo limit, sort) not saved
3. **Startup Registration** - "Start with Windows" checkbox is UI-only
4. **Tray Icon States** - Only default icon (no syncing/error/offline variants)

---

## Testing

See `docs/testing-checklist.md` for complete manual testing checklist.

**Quick smoke test:**
1. Set `GITHUB_TOKEN` environment variable
2. Run `npm run tauri dev`
3. Click tray icon - popup should appear
4. Repos should load and display
5. Click a repo - should open in browser
6. Click gear icon - settings should open
7. Click outside - popup should dismiss

---

## Release Artifacts

When a tag is pushed (e.g., `v1.0.0`), CI produces:

| Artifact | Description |
|----------|-------------|
| `RepoBar_x.x.x_x64-setup.exe` | NSIS installer |
| `RepoBar_x.x.x_x64_en-US.msi` | MSI installer |
| `repobar-cli-windows-x64.zip` | Standalone CLI |

---

## Questions for Review

1. Should window position use actual tray icon coordinates (requires platform-specific API)?
2. Should we add Tauri auto-updater for in-app updates?
3. Priority of CI status integration vs other Tier 2 features?

---

## Related Documents

- **Design Spec:** `docs/plans/2026-01-25-tauri-system-tray-design.md`
- **Testing Checklist:** `docs/testing-checklist.md`
- **Full Handoff:** `.claude/todos/notes/handoff-to-senior-dev.md`
- **Todo List:** `.claude/todos/tauri-ui.md`
