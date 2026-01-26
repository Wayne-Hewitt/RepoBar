# RepoBar Windows - Phase 3: Missing Features & Enhancements

**Date:** 2026-01-26
**Based on:** Analysis of macOS RepoBar (steipete/RepoBar)

---

## Important Finding

The macOS RepoBar does **NOT** have detail views for Issues/PRs - clicking any item opens the browser. All GitHub write operations (merge, comment, approve) are done in the browser.

The features below are split into:
1. **Parity Features** - Match macOS RepoBar
2. **Enhancement Features** - Go beyond macOS (in-app issue/PR management)

---

## Phase 12: Authentication Improvements (Medium Priority) ✅ COMPLETE

Currently using `gh` CLI for auth. macOS has more options.

### 12.1 PAT Authentication Option
- [x] **Settings**: Add Personal Access Token input option
- [x] **Backend**: Validate PAT has required scopes (repo, read:org)
- [x] **Backend**: Store PAT securely (Windows Credential Manager via keyring crate)
- [x] **UI**: Show which auth method is active (PAT/gh_cli/none badge)

### 12.2 GitHub Enterprise Support
- [x] **Settings**: Custom GitHub host URL input
- [x] **Backend**: Support custom API endpoints (auto-appends /api/v3)
- [x] **Backend**: Handle Enterprise auth flow (works with PAT or gh CLI)

---

## Phase 13: Advanced Local Git Operations (High Priority) ✅ COMPLETE

macOS has more git operations than our current implementation.

### 13.1 Branch Operations
- [x] **Backend**: Add `list_local_branches` command
- [x] **Backend**: Add `switch_branch` command
- [x] **Backend**: Add `create_branch` command
- [x] **Frontend**: Add LocalBranch interface to types.ts
- [x] **Frontend**: Add API functions (listLocalBranches, switchBranch, createBranch)
- [ ] **UI**: Branch switcher dropdown in LocalRepoStatus (SKIPPED for now - basic branch display works)

### 13.2 Rebase & Reset
- [x] **Backend**: Add `rebase_upstream` command (git fetch + git rebase upstream)
- [x] **Backend**: Add `hard_reset_upstream` command (git fetch + git reset --hard upstream)
- [x] **Frontend**: Add API functions (rebaseUpstream, hardResetUpstream)
- [x] **UI**: Rebase button in LocalRepoStatus (shown when behind or diverged)
- [x] **UI**: Reset button with confirmation dialog (shows warning, requires confirm click)

### 13.3 Git Worktrees
- [x] **Backend**: Add `list_worktrees` command
- [x] **Backend**: Add `create_worktree` command
- [x] **Backend**: Add `remove_worktree` command
- [x] **Frontend**: Add Worktree interface to types.ts
- [x] **Frontend**: Add API functions (listWorktrees, createWorktree, removeWorktree)
- [ ] **UI**: Worktree list in repo detail (SKIPPED - advanced feature)

### 13.4 Terminal App Integration
- [x] **Backend**: Already implemented in open_in_terminal (Windows Terminal with CMD fallback)
- [ ] **Settings**: Terminal app picker (SKIPPED - current auto-detect is sufficient)

---

## Phase 14: Menu Customization (Medium Priority) ✅ COMPLETE

macOS allows reordering menu items.

### 14.1 Drag-Drop Reordering
- [x] **Settings**: Draggable list of repo submenu sections
- [x] **Settings**: Persist order in localStorage
- [x] **UI**: Apply custom order in RepoDetailPanel menus

### 14.2 Section Visibility
- [x] **Settings**: Toggle visibility of each section (Issues, PRs, Releases, CI Runs, Tags, Branches, Contributors, Discussions, Commits)
- [x] **UI**: Hide toggled-off sections in repo detail view
- [x] **UI**: Reset to default order button

---

## Phase 15: Changelog Preview (Low Priority) ✅ COMPLETE

macOS shows inline changelog in repo submenu.

### 15.1 Changelog Detection
- [x] **Backend**: Detect CHANGELOG.md in repo root (searches 12 common filenames)
- [x] **Backend**: Fetch changelog content from default branch (via GitHub Contents API)
- [x] **Backend**: Parse markdown headings (extracts version, date, changes)

### 15.2 Changelog UI
- [x] **UI**: Add Changelog row to repo detail menu
- [x] **UI**: Show inline preview with recent changes (version entries)
- [x] **UI**: Markdown rendering (version headers, change lists)
- [x] **UI**: "View Full Changelog" button linking to GitHub

---

## Phase 16: Advanced Filters (Medium Priority) ✅ COMPLETE

macOS has more filter options.

### 16.1 Repository Filters
- [x] **UI**: Add filter pills: All / Pinned / Local
- [ ] **UI**: "Work" filter shows repos with open assigned issues/PRs (DEFERRED - requires additional backend)
- [ ] **Backend**: Fetch assigned issues/PRs count (DEFERRED)

### 16.2 Sort Options
- [x] **UI**: Sort dropdown: Activity / Stars / Recently Pushed / Name
- [x] **Settings**: Remember last sort selection (persisted in localStorage)

### 16.3 Issue Label Filter (DEFERRED - Phase 2)
- [ ] **Backend**: Fetch repository labels
- [ ] **UI**: Label filter dropdown in Issues section
- [ ] **UI**: Show colored label chips

### 16.4 PR Engagement Filter (DEFERRED - Phase 2)
- [ ] **UI**: Filter pills: All / Review Requested / Mentioned / Assigned
- [ ] **Backend**: Query PRs by engagement type

---

## Phase 17: Launch at Login (High Priority) ✅ COMPLETE

Essential for a tray app.

### 17.1 Windows Startup
- [x] **Settings**: "Launch at Login" toggle with loading state
- [x] **Backend**: Add `get_launch_at_login` command (read registry)
- [x] **Backend**: Add `set_launch_at_login` command (write registry)
- [x] **Backend**: Uses Windows Registry `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`
- [x] **Frontend**: API functions in `api.ts`
- [x] **Frontend**: Settings loads current state on mount

---

## Phase 18: Auto-Updates (Medium Priority) ✅ COMPLETE

macOS uses Sparkle. Windows needs equivalent.

### 18.1 Update Checker
- [x] **Backend**: Check GitHub releases for new versions (via GitHub API)
- [x] **UI**: "Update Available" notification with version and release notes
- [x] **UI**: Link to download from GitHub releases (manual install)

### 18.2 Settings
- [x] **Settings**: "Check for Updates" toggle (on by default)
- [x] **Settings**: "Check Now" button with loading state
- [x] **Settings**: Current version display
- [x] **Settings**: Update available banner with download link

---

## Phase 19: CLI Tool (Low Priority)

macOS has installable CLI.

### 19.1 CLI Commands
- [ ] Create standalone CLI binary
- [ ] Commands: `repobar repos`, `repobar issues`, `repobar prs`
- [ ] Add to PATH via installer

---

# ENHANCEMENT FEATURES (Beyond macOS)

These features would make Windows RepoBar more powerful than macOS.

---

## Phase 20: Issue Detail View (High Priority) ✅ COMPLETE

Allow users to view and manage issues without opening browser.

### 20.1 Issue Detail Panel
- [x] **Backend**: Add `get_issue_detail` command (full issue body, comments)
- [x] **Frontend**: Create `IssueDetailPanel.svelte`
- [x] **UI**: Show issue title, body (markdown rendered), labels, assignees
- [x] **UI**: Show comments thread with avatars and timestamps
- [x] **Navigation**: Add third-level drill-down (List → Section → Detail)

### 20.2 Issue Actions
- [x] **Backend**: Add `add_issue_comment` command
- [x] **Backend**: Add `close_issue` command
- [x] **Backend**: Add `reopen_issue` command
- [ ] **Backend**: Add `update_issue_labels` command (DEFERRED)
- [ ] **Backend**: Add `assign_issue` command (DEFERRED)
- [x] **UI**: Comment input box with submit button
- [x] **UI**: Close/Reopen button
- [ ] **UI**: Label picker (DEFERRED)
- [ ] **UI**: Assignee picker (DEFERRED)

---

## Phase 21: Pull Request Detail View (High Priority) ✅ COMPLETE

Allow users to view and manage PRs without opening browser.

### 21.1 PR Detail Panel
- [x] **Backend**: Add `get_pr_detail` command (full body, diff stats, reviews)
- [ ] **Backend**: Add `get_pr_diff` command (file changes) (DEFERRED)
- [x] **Frontend**: Create `PRDetailPanel.svelte`
- [x] **UI**: Show PR title, body (markdown), labels, reviewers
- [x] **UI**: Show file changes summary (additions/deletions)
- [x] **UI**: Show review comments thread
- [x] **UI**: Show CI check status

### 21.2 PR Review Actions
- [x] **Backend**: Add `approve_pr` command
- [x] **Backend**: Add `request_changes_pr` command
- [x] **Backend**: Add `add_pr_comment` command
- [x] **UI**: Approve button (green)
- [x] **UI**: Request Changes button (red)
- [x] **UI**: Comment-only button
- [x] **UI**: Review comment input

### 21.3 PR Merge Actions
- [x] **Backend**: Add `merge_pr` command with merge method option
- [x] **Backend**: Add `check_pr_mergeable` command (via get_pr_detail)
- [x] **UI**: Merge button (disabled if conflicts)
- [x] **UI**: Merge method dropdown (Merge, Squash, Rebase)
- [x] **UI**: "Merge Conflicts" warning with "Resolve in Browser" link
- [x] **UI**: Confirmation dialog before merge

### 21.4 PR Branch Actions
- [ ] **Backend**: Add `checkout_pr_branch` command (for local repos) (DEFERRED)
- [ ] **UI**: "Checkout Branch" button (if local clone detected) (DEFERRED)

---

## Phase 22: Quick Actions Bar (Medium Priority) ✅ COMPLETE

Inline actions without opening detail view.

### 22.1 Issue Quick Actions
- [x] **UI**: Hover actions on issue row: Close/Reopen, Copy URL, Open in Browser
- [ ] **UI**: Right-click context menu: Close, Labels, Assign, Copy URL (DEFERRED)

### 22.2 PR Quick Actions
- [x] **UI**: Hover actions on PR row: Approve, Close/Reopen, Copy URL, Open in Browser
- [ ] **UI**: Right-click context menu: Approve, Request Changes, Merge, Copy URL (DEFERRED)
- [ ] **UI**: Show merge status icon (mergeable, conflicts, checks pending) (DEFERRED)

---

## Phase 23: Notifications (Low Priority) ✅ COMPLETE

System notifications for important events.

### 23.1 Notification Types
- [x] **Backend**: Poll for new events (issues assigned, PRs to review, mentions)
- [ ] **UI**: Windows toast notifications (DEFERRED - using in-app panel instead)
- [x] **Settings**: Toggle notifications enabled/disabled
- [x] **Settings**: Configurable poll interval (1-30 minutes)

### 23.2 Notification Center
- [x] **UI**: Notification bell icon with unread count
- [x] **UI**: Notification dropdown/panel
- [x] **UI**: Mark as read / Mark all read
- [x] **UI**: Filter by unread/all notifications

---

## Implementation Priority

| Phase | Feature | Priority | Complexity | Impact | Status |
|-------|---------|----------|------------|--------|--------|
| 17 | Launch at Login | High | Low | High | ✅ COMPLETE |
| 20 | Issue Detail View | High | High | Very High | ✅ COMPLETE |
| 21 | PR Detail + Merge | High | Very High | Very High | ✅ COMPLETE |
| 13 | Advanced Git Ops | High | Medium | High | ✅ COMPLETE |
| 12 | Auth Improvements | Medium | Medium | Medium | ✅ COMPLETE |
| 14 | Menu Customization | Medium | Medium | Medium | ✅ COMPLETE |
| 16 | Advanced Filters | Medium | Medium | Medium | ✅ COMPLETE |
| 18 | Auto-Updates | Medium | Medium | High | ✅ COMPLETE |
| 22 | Quick Actions | Medium | Medium | High | ✅ COMPLETE |
| 15 | Changelog Preview | Low | Low | Low | ✅ COMPLETE |
| 19 | CLI Tool | Low | Medium | Low | ⏳ PENDING |
| 23 | Notifications | Low | High | Medium | ✅ COMPLETE |

---

## Notes on PR Merge Implementation

When implementing PR merge (Phase 21.3):

1. **Check mergeability first** - Use `gh pr view --json mergeable,mergeStateStatus`
2. **Merge states:**
   - `MERGEABLE` - Ready to merge
   - `CONFLICTING` - Has merge conflicts (show "Resolve in Browser" link)
   - `UNKNOWN` - GitHub is still calculating
3. **Required checks** - Don't allow merge if CI is failing (unless branch protection allows)
4. **Merge methods:**
   - `merge` - Create merge commit
   - `squash` - Squash and merge
   - `rebase` - Rebase and merge
5. **Command:** `gh pr merge <number> --merge|--squash|--rebase`

---

## Files to Create

### New Components
- `tauri-app/src/lib/components/IssueDetailPanel.svelte`
- `tauri-app/src/lib/components/PRDetailPanel.svelte`
- `tauri-app/src/lib/components/CommentThread.svelte`
- `tauri-app/src/lib/components/MarkdownRenderer.svelte`
- `tauri-app/src/lib/components/LabelPicker.svelte`
- `tauri-app/src/lib/components/MergeDialog.svelte`
- `tauri-app/src/lib/components/BranchSwitcher.svelte`
- `tauri-app/src/lib/components/WorktreeList.svelte`

### Backend Commands to Add
```rust
// Issue actions
get_issue_detail
add_issue_comment
close_issue
reopen_issue
update_issue_labels
assign_issue

// PR actions
get_pr_detail
get_pr_diff
approve_pr
request_changes_pr
add_pr_review_comment
merge_pr
check_pr_mergeable
checkout_pr_branch

// Git operations
switch_branch
create_branch
rebase_upstream
hard_reset_upstream
list_worktrees
create_worktree
switch_worktree
```

---

Last Updated: 2026-01-26 (Phases 12-18, 20-23 COMPLETE)
