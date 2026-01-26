import { invoke } from '@tauri-apps/api/core';
import type { Repository, User, AuthStatus, AuthInfo, HealthStatus, TrayState, CIStatus, ContributionData, PRCounts, Issue, PullRequest, Commit, WorkflowRun, Release, Tag, Branch, Contributor, ActivityEvent, LocalRepoStatus, LocalRepoScanResult, LocalBranch, Worktree, TrafficStats, Discussion, ChangelogInfo, UpdateInfo, IssueDetail, IssueActionResult, PRDetail, PRActionResult } from './types';

/**
 * Fetch repositories from GitHub
 */
export async function getRepos(limit: number = 10): Promise<Repository[]> {
  return invoke<Repository[]>('get_repos', { limit });
}

/**
 * Get current user info
 */
export async function getUser(): Promise<User> {
  return invoke<User>('get_user');
}

/**
 * Check authentication status
 */
export async function checkAuth(): Promise<AuthStatus> {
  return invoke<AuthStatus>('check_auth');
}

/**
 * Quick health check
 */
export async function healthCheck(): Promise<HealthStatus> {
  return invoke<HealthStatus>('health_check');
}

/**
 * Open setup wizard in terminal
 */
export async function openSetup(): Promise<void> {
  return invoke<void>('open_setup');
}

/**
 * Logout from GitHub
 */
export async function logout(): Promise<void> {
  return invoke<void>('logout');
}

/**
 * Open URL in default browser (must be github.com)
 */
export async function openUrl(url: string): Promise<void> {
  return invoke<void>('open_url', { url });
}

/**
 * Set tray icon state
 */
export async function setTrayState(state: TrayState): Promise<void> {
  return invoke<void>('set_tray_state', { state });
}

/**
 * Get current tray state
 */
export async function getTrayState(): Promise<TrayState> {
  return invoke<string>('get_tray_state') as Promise<TrayState>;
}

/**
 * Get CI status for a repository
 */
export async function getCIStatus(owner: string, repo: string, repoId: number): Promise<CIStatus> {
  return invoke<CIStatus>('get_ci_status', { owner, repo, repo_id: repoId });
}

/**
 * Get contribution data for a repository
 */
export async function getContributions(owner: string, repo: string, repoId: number): Promise<ContributionData> {
  return invoke<ContributionData>('get_contributions', { owner, repo, repo_id: repoId });
}

/**
 * Get open PR count for a repository
 */
export async function getPRCounts(owner: string, repo: string, repoId: number): Promise<PRCounts> {
  return invoke<PRCounts>('get_pr_counts', { owner, repo, repo_id: repoId });
}

/**
 * Get recent issues for a repository
 */
export async function getIssues(owner: string, repo: string, limit: number = 5): Promise<Issue[]> {
  return invoke<Issue[]>('get_issues', { owner, repo, limit });
}

/**
 * Get recent pull requests for a repository
 */
export async function getPullRequests(owner: string, repo: string, limit: number = 5): Promise<PullRequest[]> {
  return invoke<PullRequest[]>('get_pull_requests', { owner, repo, limit });
}

/**
 * Get recent commits for a repository
 */
export async function getCommits(owner: string, repo: string, limit: number = 5): Promise<Commit[]> {
  return invoke<Commit[]>('get_commits', { owner, repo, limit });
}

/**
 * Get workflow runs (CI runs) for a repository
 */
export async function getWorkflowRuns(owner: string, repo: string, limit: number = 10): Promise<WorkflowRun[]> {
  return invoke<WorkflowRun[]>('get_workflow_runs', { owner, repo, limit });
}

/**
 * Get releases for a repository
 */
export async function getReleases(owner: string, repo: string, limit: number = 10): Promise<Release[]> {
  return invoke<Release[]>('get_releases', { owner, repo, limit });
}

/**
 * Get tags for a repository
 */
export async function getTags(owner: string, repo: string, limit: number = 20): Promise<Tag[]> {
  return invoke<Tag[]>('get_tags', { owner, repo, limit });
}

/**
 * Get branches for a repository
 */
export async function getBranches(owner: string, repo: string, limit: number = 20): Promise<Branch[]> {
  return invoke<Branch[]>('get_branches', { owner, repo, limit });
}

/**
 * Get contributors for a repository
 */
export async function getContributors(owner: string, repo: string, limit: number = 20): Promise<Contributor[]> {
  return invoke<Contributor[]>('get_contributors', { owner, repo, limit });
}

/**
 * Get user activity events
 */
export async function getUserActivity(username: string, limit: number = 20): Promise<ActivityEvent[]> {
  return invoke<ActivityEvent[]>('get_user_activity', { username, limit });
}

/**
 * Get traffic statistics for a repository (views and clones, last 14 days)
 * Requires push access to the repository
 */
export async function getTrafficStats(owner: string, repo: string, repoId: number): Promise<TrafficStats> {
  return invoke<TrafficStats>('get_traffic_stats', { owner, repo, repo_id: repoId });
}

/**
 * Get discussions for a repository (requires GraphQL API)
 * Returns empty array if discussions are not enabled for the repo
 */
export async function getDiscussions(owner: string, repo: string, limit: number = 10): Promise<Discussion[]> {
  return invoke<Discussion[]>('get_discussions', { owner, repo, limit });
}

// ============================================================================
// Local Repository API
// ============================================================================

/**
 * Scan directories for local git repositories matching GitHub repos
 */
export async function scanLocalRepos(directories: string[], githubRepos: string[]): Promise<LocalRepoScanResult> {
  return invoke<LocalRepoScanResult>('scan_local_repos', { directories, githubRepos });
}

/**
 * Get status of a single local repository
 */
export async function getLocalRepoStatus(repoPath: string): Promise<LocalRepoStatus> {
  return invoke<LocalRepoStatus>('get_local_repo_status', { repoPath });
}

/**
 * Perform git fetch in a local repository
 */
export async function gitFetch(repoPath: string): Promise<string> {
  return invoke<string>('git_fetch', { repoPath });
}

/**
 * Perform git pull in a local repository
 */
export async function gitPull(repoPath: string): Promise<string> {
  return invoke<string>('git_pull', { repoPath });
}

/**
 * Perform git fetch and pull (sync) in a local repository
 */
export async function gitSync(repoPath: string): Promise<string> {
  return invoke<string>('git_sync', { repoPath });
}

/**
 * Open a path in the system file explorer
 */
export async function openInExplorer(path: string): Promise<void> {
  return invoke<void>('open_in_explorer', { path });
}

/**
 * Open a path in the terminal
 */
export async function openInTerminal(path: string): Promise<void> {
  return invoke<void>('open_in_terminal', { path });
}

// ============================================================================
// Advanced Git Operations API (Phase 13)
// ============================================================================

/**
 * List all local branches in a repository
 */
export async function listLocalBranches(repoPath: string): Promise<LocalBranch[]> {
  return invoke<LocalBranch[]>('list_local_branches', { repoPath });
}

/**
 * Switch to a different branch
 */
export async function switchBranch(repoPath: string, branchName: string): Promise<string> {
  return invoke<string>('switch_branch', { repoPath, branchName });
}

/**
 * Create a new branch
 */
export async function createBranch(repoPath: string, branchName: string, switchTo: boolean = true): Promise<string> {
  return invoke<string>('create_branch', { repoPath, branchName, switchTo });
}

/**
 * Rebase current branch onto upstream
 */
export async function rebaseUpstream(repoPath: string): Promise<string> {
  return invoke<string>('rebase_upstream', { repoPath });
}

/**
 * Hard reset to upstream (destructive - loses local changes)
 */
export async function hardResetUpstream(repoPath: string): Promise<string> {
  return invoke<string>('hard_reset_upstream', { repoPath });
}

/**
 * List all worktrees in a repository
 */
export async function listWorktrees(repoPath: string): Promise<Worktree[]> {
  return invoke<Worktree[]>('list_worktrees', { repoPath });
}

/**
 * Create a new worktree
 */
export async function createWorktree(
  repoPath: string,
  worktreePath: string,
  branchName: string,
  createNewBranch: boolean = false
): Promise<string> {
  return invoke<string>('create_worktree', { repoPath, worktreePath, branchName, createNewBranch });
}

/**
 * Remove a worktree
 */
export async function removeWorktree(repoPath: string, worktreePath: string, force: boolean = false): Promise<string> {
  return invoke<string>('remove_worktree', { repoPath, worktreePath, force });
}

// ============================================================================
// Launch at Login API
// ============================================================================

/**
 * Check if launch at login is enabled
 */
export async function getLaunchAtLogin(): Promise<boolean> {
  return invoke<boolean>('get_launch_at_login');
}

/**
 * Enable or disable launch at login
 */
export async function setLaunchAtLogin(enabled: boolean): Promise<void> {
  return invoke<void>('set_launch_at_login', { enabled });
}

// ============================================================================
// Authentication API (Phase 12)
// ============================================================================

/**
 * Get current authentication info
 */
export async function getAuthInfo(): Promise<AuthInfo> {
  return invoke<AuthInfo>('get_auth_info');
}

/**
 * Set Personal Access Token
 * Returns updated auth info on success
 */
export async function setPatToken(token: string): Promise<AuthInfo> {
  return invoke<AuthInfo>('set_pat_token', { token });
}

/**
 * Clear Personal Access Token
 */
export async function clearPatToken(): Promise<void> {
  return invoke<void>('clear_pat_token');
}

/**
 * Validate a PAT without storing it
 * Returns [username, scopes, missingScopes]
 */
export async function validatePat(token: string): Promise<[string, string[], string[]]> {
  return invoke<[string, string[], string[]]>('validate_pat', { token });
}

/**
 * Set custom GitHub host (for GitHub Enterprise)
 */
export async function setGitHubHost(host: string): Promise<void> {
  return invoke<void>('set_github_host', { host });
}

/**
 * Clear custom GitHub host (reset to default github.com)
 */
export async function clearGitHubHost(): Promise<void> {
  return invoke<void>('clear_github_host');
}

// ============================================================================
// Changelog API (Phase 15)
// ============================================================================

/**
 * Get changelog content from a repository
 * Looks for CHANGELOG.md and similar files
 */
export async function getChangelog(owner: string, repo: string): Promise<ChangelogInfo> {
  return invoke<ChangelogInfo>('get_changelog', { owner, repo });
}

// ============================================================================
// Update Check API (Phase 18)
// ============================================================================

/**
 * Check for updates from GitHub releases
 * Compares current version against latest release
 */
export async function checkForUpdates(): Promise<UpdateInfo> {
  return invoke<UpdateInfo>('check_for_updates');
}

// ============================================================================
// Issue Detail API (Phase 20)
// ============================================================================

/**
 * Get detailed issue information including comments
 */
export async function getIssueDetail(owner: string, repo: string, issueNumber: number): Promise<IssueDetail> {
  return invoke<IssueDetail>('get_issue_detail', { owner, repo, issueNumber });
}

/**
 * Add a comment to an issue
 */
export async function addIssueComment(owner: string, repo: string, issueNumber: number, body: string): Promise<IssueActionResult> {
  return invoke<IssueActionResult>('add_issue_comment', { owner, repo, issueNumber, body });
}

/**
 * Close an issue
 */
export async function closeIssue(owner: string, repo: string, issueNumber: number): Promise<IssueActionResult> {
  return invoke<IssueActionResult>('close_issue', { owner, repo, issueNumber });
}

/**
 * Reopen a closed issue
 */
export async function reopenIssue(owner: string, repo: string, issueNumber: number): Promise<IssueActionResult> {
  return invoke<IssueActionResult>('reopen_issue', { owner, repo, issueNumber });
}

// ============================================================================
// PR Detail API (Phase 21)
// ============================================================================

/**
 * Get detailed PR information including reviews and comments
 */
export async function getPRDetail(owner: string, repo: string, prNumber: number): Promise<PRDetail> {
  return invoke<PRDetail>('get_pr_detail', { owner, repo, prNumber });
}

/**
 * Add a comment to a PR
 */
export async function addPRComment(owner: string, repo: string, prNumber: number, body: string): Promise<PRActionResult> {
  return invoke<PRActionResult>('add_pr_comment', { owner, repo, prNumber, body });
}

/**
 * Merge a PR
 */
export async function mergePR(owner: string, repo: string, prNumber: number, mergeMethod: 'merge' | 'squash' | 'rebase'): Promise<PRActionResult> {
  return invoke<PRActionResult>('merge_pr', { owner, repo, prNumber, mergeMethod });
}

/**
 * Close a PR without merging
 */
export async function closePR(owner: string, repo: string, prNumber: number): Promise<PRActionResult> {
  return invoke<PRActionResult>('close_pr', { owner, repo, prNumber });
}

/**
 * Reopen a closed PR
 */
export async function reopenPR(owner: string, repo: string, prNumber: number): Promise<PRActionResult> {
  return invoke<PRActionResult>('reopen_pr', { owner, repo, prNumber });
}

/**
 * Approve a PR
 */
export async function approvePR(owner: string, repo: string, prNumber: number, body?: string): Promise<PRActionResult> {
  return invoke<PRActionResult>('approve_pr', { owner, repo, prNumber, body });
}

/**
 * Request changes on a PR
 */
export async function requestChangesPR(owner: string, repo: string, prNumber: number, body: string): Promise<PRActionResult> {
  return invoke<PRActionResult>('request_changes_pr', { owner, repo, prNumber, body });
}

// ============================================================================
// NOTIFICATION API (Phase 23)
// ============================================================================

import type { GitHubNotification, NotificationActionResult } from './types';

/**
 * Get GitHub notifications
 */
export async function getNotifications(all: boolean = false): Promise<GitHubNotification[]> {
  return invoke<GitHubNotification[]>('get_notifications_simple', { all });
}

/**
 * Mark a notification as read
 */
export async function markNotificationRead(notificationId: string): Promise<NotificationActionResult> {
  return invoke<NotificationActionResult>('mark_notification_read', { notificationId });
}

/**
 * Mark all notifications as read
 */
export async function markAllNotificationsRead(): Promise<NotificationActionResult> {
  return invoke<NotificationActionResult>('mark_all_notifications_read');
}
