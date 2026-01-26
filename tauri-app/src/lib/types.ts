// Types matching Rust models (snake_case to match GitHub API response)

export interface RepositoryOwner {
  id: number;
  login: string;
  avatar_url?: string;
  html_url?: string;
}

export interface Repository {
  id: number;
  name: string;
  full_name: string;
  owner: RepositoryOwner;
  html_url: string;
  description?: string;
  fork: boolean;
  url: string;
  created_at?: string;
  updated_at?: string;
  pushed_at?: string;
  homepage?: string;
  size?: number;
  stargazers_count?: number;
  watchers_count?: number;
  language?: string;
  forks_count?: number;
  open_issues_count?: number;
  default_branch?: string;
  visibility?: string;
  private: boolean;
}

export interface User {
  id: number;
  login: string;
  name?: string;
  email?: string;
  avatar_url?: string;
  html_url: string;
  public_repos?: number;
  public_gists?: number;
  followers?: number;
  following?: number;
  created_at?: string;
  updated_at?: string;
}

export interface AuthStatus {
  authenticated: boolean;
  username?: string;
  source?: string;
}

// Authentication method enum
export type AuthMethod = 'pat' | 'gh_cli' | 'none';

// Detailed authentication info (Phase 12)
export interface AuthInfo {
  method: AuthMethod;
  username?: string;
  scopes: string[];
  github_host: string;
}

export interface HealthStatus {
  cli_available: boolean;
  authenticated: boolean;
  username?: string;
}

export type TrayState = 'default' | 'syncing' | 'error' | 'offline';

export interface RepoBarError {
  type: string;
  data?: Record<string, unknown>;
}

// CI Status types
export type CIStatusType = 'passing' | 'failing' | 'pending' | 'cancelled' | 'unknown';

export interface CIStatus {
  repo_id: number;
  status: CIStatusType;
  workflow_name?: string;
  html_url?: string;
}

// Contribution/commit activity types
export interface WeeklyCommitActivity {
  days: number[];  // Array of 7 days (Sun-Sat) with commit counts
  total: number;
  week: number;    // Unix timestamp of the start of the week
}

export interface ContributionData {
  repo_id: number;
  weeks: WeeklyCommitActivity[];
  total_commits: number;
}

// PR counts
export interface PRCounts {
  repo_id: number;
  open_prs: number;
}

// Issue types
export interface IssueUser {
  login: string;
  avatar_url?: string;
}

export interface IssueLabel {
  name: string;
  color?: string;
}

export interface Issue {
  id: number;
  number: number;
  title: string;
  state: string;
  html_url: string;
  created_at?: string;
  updated_at?: string;
  user?: IssueUser;
  labels?: IssueLabel[];
  comments?: number;
}

// PR branch reference
export interface PRBranch {
  label?: string;
  ref: string;
  sha: string;
}

// Pull Request types
export interface PullRequest {
  id: number;
  number: number;
  title: string;
  state: string;
  html_url: string;
  created_at?: string;
  updated_at?: string;
  user?: IssueUser;
  draft?: boolean;
  merged_at?: string;
  comments?: number;
  review_comments?: number;
  labels?: IssueLabel[];
  head?: PRBranch;
  base?: PRBranch;
}

// Commit types
export interface CommitAuthor {
  name?: string;
  email?: string;
  date?: string;
}

export interface CommitDetails {
  message: string;
  author?: CommitAuthor;
}

export interface Commit {
  sha: string;
  html_url: string;
  commit: CommitDetails;
}

// Workflow Run (CI) types
export interface WorkflowRun {
  id: number;
  name?: string;
  status?: string;       // "queued", "in_progress", "completed"
  conclusion?: string;   // "success", "failure", "cancelled", "skipped"
  html_url: string;
  created_at?: string;
  head_branch?: string;
  event?: string;
  actor?: IssueUser;
}

// Release types
export interface ReleaseAsset {
  id: number;
  name: string;
  size: number;
  download_count: number;
  browser_download_url: string;
}

export interface Release {
  id: number;
  tag_name: string;
  name?: string;
  body?: string;
  html_url: string;
  draft: boolean;
  prerelease: boolean;
  created_at?: string;
  published_at?: string;
  author?: IssueUser;
  assets?: ReleaseAsset[];
}

// Tag types
export interface TagCommit {
  sha: string;
  url: string;
}

export interface Tag {
  name: string;
  commit: TagCommit;
}

// Branch types
export interface BranchCommit {
  sha: string;
  url: string;
}

export interface Branch {
  name: string;
  commit: BranchCommit;
  protected: boolean;
}

// Contributor types
export interface Contributor {
  id: number;
  login: string;
  avatar_url?: string;
  html_url: string;
  contributions: number;
}

// Activity event types
export interface ActivityActor {
  id: number;
  login: string;
  avatar_url?: string;
}

export interface ActivityRepo {
  id: number;
  name: string;
  url: string;
}

export interface ActivityEvent {
  id: string;
  type: string;
  actor: ActivityActor;
  repo: ActivityRepo;
  created_at?: string;
  public: boolean;
}

// Local repository types
export type SyncState = 'synced' | 'ahead' | 'behind' | 'diverged' | 'dirty' | 'unknown';

export interface DirtyCounts {
  modified: number;
  staged: number;
  untracked: number;
}

export interface LocalRepoStatus {
  path: string;
  branch: string;
  upstream_branch?: string;
  sync_state: SyncState;
  ahead: number;
  behind: number;
  sync_detail: string;
  dirty_files: string[];
  dirty_counts?: DirtyCounts;
  is_clean: boolean;
  github_remote?: string;
  github_repo_name?: string;
}

export interface LocalRepoScanResult {
  repos: Record<string, LocalRepoStatus>;
  scanned_dirs: string[];
  errors: string[];
}

// Local branch information (Phase 13)
export interface LocalBranch {
  name: string;
  is_current: boolean;
  upstream?: string;
  last_commit?: string;
}

// Git worktree information (Phase 13)
export interface Worktree {
  path: string;
  branch?: string;
  is_main: boolean;
  head?: string;
}

// Traffic statistics (last 14 days)
export interface TrafficStats {
  repo_id: number;
  views_count: number;
  views_uniques: number;
  clones_count: number;
  clones_uniques: number;
  has_access: boolean;  // false if user doesn't have push access
}

// GitHub Discussions (GraphQL API)
export interface DiscussionCategory {
  name: string;
  emoji?: string;
}

export interface DiscussionAuthor {
  login: string;
  avatarUrl?: string;
}

export interface DiscussionComments {
  totalCount: number;
}

export interface Discussion {
  number: number;
  title: string;
  url: string;
  createdAt?: string;
  updatedAt?: string;
  author?: DiscussionAuthor;
  category: DiscussionCategory;
  comments: DiscussionComments;
  isAnswered: boolean;
}

// Changelog types (Phase 15)
export interface ChangelogEntry {
  version: string;
  date?: string;
  changes: string[];
}

export interface ChangelogInfo {
  found: boolean;
  filename?: string;
  content?: string;
  html_url?: string;
  entries: ChangelogEntry[];
}

// Update check types (Phase 18)
export interface UpdateInfo {
  update_available: boolean;
  current_version: string;
  latest_version?: string;
  release_url?: string;
  release_notes?: string;
  published_at?: string;
}

// Issue detail types (Phase 20)
export interface IssueComment {
  id: number;
  body: string;
  html_url: string;
  created_at: string;
  updated_at?: string;
  user?: IssueUser;
}

export interface Assignee {
  login: string;
  avatar_url?: string;
}

export interface IssueDetail {
  id: number;
  number: number;
  title: string;
  body?: string;
  state: string;
  html_url: string;
  created_at?: string;
  updated_at?: string;
  closed_at?: string;
  user?: IssueUser;
  labels: IssueLabel[];
  assignees: Assignee[];
  comments_count: number;
  comments: IssueComment[];
}

export interface IssueActionResult {
  success: boolean;
  message: string;
}

// PR detail types (Phase 21)
export interface PRReview {
  id: number;
  user?: IssueUser;
  body?: string;
  state: string;  // "APPROVED", "CHANGES_REQUESTED", "COMMENTED", "DISMISSED", "PENDING"
  html_url: string;
  submitted_at?: string;
}

export interface PRComment {
  id: number;
  user?: IssueUser;
  body: string;
  html_url: string;
  created_at: string;
  updated_at?: string;
}

export interface PRChecksSummary {
  total: number;
  passing: number;
  failing: number;
  pending: number;
}

export interface PRDetail {
  id: number;
  number: number;
  title: string;
  body?: string;
  state: string;
  html_url: string;
  created_at?: string;
  updated_at?: string;
  closed_at?: string;
  merged_at?: string;
  user?: IssueUser;
  labels: IssueLabel[];
  assignees: Assignee[];
  head?: PRBranch;
  base?: PRBranch;
  draft: boolean;
  mergeable?: boolean;
  mergeable_state?: string;
  merged: boolean;
  additions?: number;
  deletions?: number;
  changed_files?: number;
  comments_count: number;
  review_comments_count: number;
  reviews: PRReview[];
  comments: PRComment[];
  checks_summary: PRChecksSummary;
}

export interface PRActionResult {
  success: boolean;
  message: string;
}

// Notification types (Phase 23)
export interface NotificationSubject {
  title: string;
  url?: string;
  type: string;  // "Issue", "PullRequest", "Release", "Discussion", "Commit", etc.
}

export interface NotificationRepository {
  id: number;
  name: string;
  full_name: string;
  owner: RepositoryOwner;
  html_url: string;
}

export interface GitHubNotification {
  id: string;
  unread: boolean;
  reason: string;  // "assign", "author", "comment", "mention", "review_requested", "state_change", etc.
  updated_at: string;
  subject: NotificationSubject;
  repository: NotificationRepository;
  url: string;
}

export interface NotificationActionResult {
  success: boolean;
  message: string;
}

// Notification reason labels for display
export const NotificationReasonLabels: Record<string, string> = {
  assign: 'Assigned',
  author: 'Author',
  comment: 'Comment',
  mention: 'Mentioned',
  review_requested: 'Review Requested',
  state_change: 'State Changed',
  subscribed: 'Subscribed',
  team_mention: 'Team Mentioned',
  ci_activity: 'CI Activity',
  invitation: 'Invitation',
  manual: 'Manual',
  security_alert: 'Security Alert',
};
