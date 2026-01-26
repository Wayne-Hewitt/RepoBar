# RepoBar Windows Port - Senior Developer Handover Document

**Date:** 2026-01-26
**Version:** 1.23.0
**Status:** Feature Parity Complete (Phases 1-11) + Advanced Features (Phases 12-18, 20-23)

---

## Project Overview

RepoBar Windows is a port of the macOS RepoBar application (by steipete) to Windows. It's a system tray application that provides quick access to GitHub repositories, showing real-time status, CI information, issues, PRs, and more.

### Tech Stack

| Layer | Technology |
|-------|------------|
| Frontend | SvelteKit 2.0, Svelte 5 (runes), TypeScript |
| Backend | Rust (Tauri 2.0) |
| GitHub API | GitHub CLI (`gh`) for REST and GraphQL |
| Build | Vite, Cargo |

---

## Architecture

```
tauri-app/
├── src/                          # Frontend (Svelte)
│   ├── lib/
│   │   ├── components/           # UI Components
│   │   ├── stores/               # Svelte stores (state management)
│   │   ├── api.ts                # Tauri command wrappers
│   │   └── types.ts              # TypeScript interfaces
│   └── routes/
│       └── +page.svelte          # Main app entry
│
└── src-tauri/                    # Backend (Rust)
    └── src/
        ├── lib.rs                # Tauri app setup, command registration
        ├── commands.rs           # All Tauri commands (API endpoints)
        ├── models.rs             # Data structures
        └── local_repos.rs        # Local git repository scanning
```

### Key Design Decisions

1. **GitHub CLI (`gh`) for API calls** - Instead of direct HTTP requests, we shell out to `gh` CLI. This:
   - Handles authentication automatically
   - Respects user's existing GitHub credentials
   - Supports both REST and GraphQL APIs
   - Simplifies error handling

2. **Svelte 5 Runes** - Using the new reactivity system:
   - `$state()` for reactive state
   - `$derived()` and `$derived.by()` for computed values
   - `$props()` for component props

3. **Frontend-heavy state management** - Settings like pinned/hidden repos are stored in localStorage, not the Rust backend. This keeps the backend focused on GitHub API calls.

4. **Navigation stack** - View navigation uses a stack-based approach in `navigation.ts` for proper back navigation.

---

## Key Files Reference

### Backend (Rust)

| File | Purpose |
|------|---------|
| `lib.rs` | App initialization, plugin registration, command registration |
| `commands.rs` | All Tauri commands - GitHub API calls via `gh` CLI |
| `models.rs` | Data structures (Repository, Issue, PR, Release, Discussion, etc.) |
| `local_repos.rs` | Local repo scanning, git status detection |

### Frontend (TypeScript/Svelte)

| File | Purpose |
|------|---------|
| `+page.svelte` | Main app, keyboard handling, view routing |
| `stores/repos.ts` | Repository state, CI status, PR counts, traffic stats |
| `stores/settings.svelte.ts` | User settings (pinned, hidden, local project roots) |
| `stores/navigation.ts` | View stack navigation |
| `api.ts` | Tauri invoke wrappers |
| `types.ts` | TypeScript interfaces matching Rust models |

### Key Components

| Component | Purpose |
|-----------|---------|
| `RepoList.svelte` | Main repository list with search/filter |
| `RepoCard.svelte` | Individual repo card with stats |
| `RepoDetailPanel.svelte` | Repo detail view with section menu |
| `SectionPanel.svelte` | Issues, PRs, commits, releases, discussions views |
| `IssueDetailPanel.svelte` | Issue detail with comments and actions |
| `PRDetailPanel.svelte` | PR detail with reviews, comments, merge actions |
| `LocalRepoStatus.svelte` | Git status display for local repos |
| `RepoContextMenu.svelte` | Right-click menu (pin/hide/open) |
| `KeyboardHelp.svelte` | Keyboard shortcuts overlay |
| `Settings.svelte` | Settings panel |

---

## Implemented Features (v1.17.0)

### Core Features
- [x] GitHub authentication via `gh auth status`
- [x] Repository list with search and filtering
- [x] CI status indicators (passing/failing/pending)
- [x] Open PR counts per repo
- [x] Contribution graph (aggregated across all repos)
- [x] Activity feed (recent events)

### Repository Details
- [x] Issues list with state filters
- [x] Pull requests list with state/draft filters
- [x] Commits list
- [x] CI/Workflow runs
- [x] Releases with expandable assets
- [x] Tags
- [x] Branches
- [x] Contributors
- [x] Discussions (via GraphQL)

### Local Repository Features
- [x] Detect local clones by matching remote URLs
- [x] Git status (synced/ahead/behind/diverged/dirty)
- [x] Current branch display
- [x] Dirty files list
- [x] Quick actions: Sync, Fetch, Open Terminal, Open Explorer

### Advanced Git Operations (Phase 13 - NEW)
- [x] List local branches (`list_local_branches`)
- [x] Switch branches (`switch_branch`)
- [x] Create new branches (`create_branch`)
- [x] Rebase onto upstream with conflict detection (`rebase_upstream`)
- [x] Hard reset to upstream with confirmation dialog (`hard_reset_upstream`)
- [x] Git worktree support (list, create, remove)
- [x] Operation-in-progress detection (rebase, merge, cherry-pick)
- [x] Auto-abort on rebase conflicts with user-friendly error messages

### System Integration (Phase 17 - NEW)
- [x] Launch at Login toggle in Settings
- [x] Windows Registry integration (`HKCU\Software\Microsoft\Windows\CurrentVersion\Run`)
- [x] Proper path quoting for paths with spaces

### Authentication Improvements (Phase 12 - NEW)
- [x] Personal Access Token (PAT) support as alternative to gh CLI
- [x] PAT validation with scope checking (requires repo, read:org)
- [x] Secure PAT storage via Windows Credential Manager (keyring crate)
- [x] GitHub Enterprise support with custom host URL
- [x] Auth method indicator in Settings (PAT/gh_cli/none badge)
- [x] Direct HTTP requests via reqwest when using PAT (faster than gh CLI)

### Menu Customization (Phase 14 - NEW)
- [x] Drag-and-drop reordering of repo detail sections
- [x] Toggle visibility of individual sections (Issues, PRs, Releases, etc.)
- [x] Section order and visibility persisted in localStorage
- [x] Reset to default order button

### Changelog Preview (Phase 15 - NEW)
- [x] Auto-detect CHANGELOG.md and 11 other common changelog filenames
- [x] Fetch changelog content via GitHub Contents API with base64 decoding
- [x] Parse markdown to extract version entries (version, date, changes)
- [x] Display changelog section in repo detail with version entries
- [x] "View Full Changelog" button links to GitHub

### Advanced Filters (Phase 16 - NEW)
- [x] Filter pills: All / Pinned / Local with badge counts
- [x] Sort dropdown: Activity / Recently Pushed / Stars / Name
- [x] Filter and sort settings persisted in localStorage
- [x] Local filter disabled when no local repos detected
- [x] Pinned repos stay at top when using "All" filter

### Auto-Updates (Phase 18 - NEW)
- [x] Check GitHub releases for new versions via API
- [x] "Check for Updates" toggle (enabled by default)
- [x] "Check Now" button in Settings with loading state
- [x] Update available notification with version and release notes
- [x] Download link to GitHub releases for manual install
- [x] Semantic version comparison (major.minor.patch)

### Issue Detail View (Phase 20)
- [x] Dedicated issue detail panel with full issue data
- [x] Display issue title, state (open/closed), body, labels, assignees
- [x] Show comments with author avatars and timestamps
- [x] Close/Reopen issue actions via `gh issue close/reopen`
- [x] Add comment functionality via `gh issue comment`
- [x] Third-level navigation (list -> issues -> issue detail)
- [x] Keyboard navigation (Escape/Backspace to go back)
- [x] Open on GitHub button

### PR Detail View (Phase 21 - NEW)
- [x] Dedicated PR detail panel with comprehensive PR data
- [x] Display PR title, state (open/closed/merged), body, labels, assignees
- [x] Branch info (head -> base) with visual indicator
- [x] Diff stats (additions, deletions, changed files)
- [x] Checks summary with passing/failing/pending counts
- [x] Mergeable status indicator (mergeable/conflicting/unknown)
- [x] Reviews section with state badges (APPROVED, CHANGES_REQUESTED, COMMENTED)
- [x] Comments section with author avatars and timestamps
- [x] Merge action with method selection dialog (merge, squash, rebase)
- [x] Approve PR action
- [x] Close/Reopen PR actions
- [x] Add comment functionality
- [x] Third-level navigation (list -> prs -> pr detail)
- [x] ARIA accessibility labels on all interactive elements

### Quick Actions Bar (Phase 22 - NEW)
- [x] Hover-based quick action buttons on issue list items
- [x] Issue quick actions: Close/Reopen, Copy URL, Open in Browser
- [x] Hover-based quick action buttons on PR list items
- [x] PR quick actions: Approve, Close/Reopen, Copy URL, Open in Browser
- [x] Quick actions positioned as overlay (replacing chevron on hover)
- [x] Loading spinner during async operations with accessibility attributes
- [x] Error banner for failed quick actions with dismiss button
- [x] Proper HTML structure (buttons outside main item button to avoid nesting)

### Notifications (Phase 23 - NEW)
- [x] Fetch GitHub notifications via gh API (`get_notifications_simple` command)
- [x] Notification bell icon with unread count badge in header
- [x] Notification panel with list of notifications
- [x] Filter notifications by unread/all
- [x] Mark individual notification as read via API
- [x] Mark all notifications as read via API
- [x] Input validation for notification IDs
- [x] Polling for new notifications with configurable interval (1-30 minutes)
- [x] Settings to enable/disable notifications
- [x] Notification store with reactive state management
- [x] Keyboard navigation (Escape to close panel)

---

## macOS Feature Parity Status

**All core parity features (Phases 12-18) are COMPLETE.**
**Phase 20 (Issue Detail View) is COMPLETE.**
**Phase 21 (PR Detail View) is COMPLETE.**
**Phase 22 (Quick Actions Bar) is COMPLETE.**
**Phase 23 (Notifications) is COMPLETE.**

Remaining phases are low priority:
- Phase 19 (Low): CLI Tool - standalone binary

---

### Repository Management
- [x] Pin repos to top
- [x] Hide repos from list
- [x] Right-click context menu
- [x] Traffic stats (views/clones)

### UI/UX
- [x] Keyboard navigation (arrows, enter, escape)
- [x] Keyboard shortcuts (R, S, /, ?)
- [x] Help overlay
- [x] Dark theme (matches system)
- [x] Animations with reduced-motion support
- [x] ARIA labels for accessibility

---

## Adding New Features

### Adding a New Tauri Command

1. **Define types in `models.rs`**:
```rust
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NewType {
    pub field: String,
}
```

2. **Add command in `commands.rs`**:
```rust
#[tauri::command]
pub async fn new_command(owner: String, repo: String) -> Result<NewType, RepoBarError> {
    let output = Command::new("gh")
        .args(["api", &format!("repos/{}/{}/endpoint", owner, repo)])
        .output()
        .await?;
    // Parse and return
}
```

3. **Register in `lib.rs`**:
```rust
.invoke_handler(tauri::generate_handler![
    // ... existing commands
    commands::new_command,
])
```

4. **Add TypeScript interface in `types.ts`**:
```typescript
export interface NewType {
  field: string;
}
```

5. **Add API function in `api.ts`**:
```typescript
export async function newCommand(owner: string, repo: string): Promise<NewType> {
  return invoke('new_command', { owner, repo });
}
```

### Adding a New View/Section

1. Add to `SectionType` in `navigation.ts`
2. Add case in `SectionPanel.svelte` for data fetching
3. Add UI rendering in the template
4. Update `+page.svelte` to include in view routing

---

## Known Issues / Technical Debt

1. **Unused struct fields** - Some response types have fields that aren't read (warnings during build). These were added for completeness matching the API.

2. **Error handling** - Currently errors are logged to console. Could be improved with toast notifications.

3. **Caching** - No caching layer for API responses. Heavy users might hit rate limits.

4. **Tests** - No frontend tests. Rust backend has some integration tests.

---

## Build & Development

### Prerequisites
- Node.js 18+
- Rust 1.70+
- GitHub CLI (`gh`) authenticated
- Visual Studio 2022 with C++ workload (for Tauri)

### Development
```powershell
cd tauri-app
npm install
npm run tauri dev
```

### Production Build
```powershell
npm run tauri build
```

Output: `tauri-app/src-tauri/target/release/repobar.exe`

---

## Repository Links

- **Windows Port**: https://github.com/Wayne-Hewitt/RepoBar
- **Original macOS**: https://github.com/steipete/RepoBar

---

## Contact

For questions about this implementation, refer to the git history and commit messages which document each feature addition.
