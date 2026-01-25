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
