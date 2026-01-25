import { invoke } from '@tauri-apps/api/core';
import type { Repository, User, AuthStatus, HealthStatus, TrayState, CIStatus, ContributionData, PRCounts, Issue, PullRequest, Commit } from './types';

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
