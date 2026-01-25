// Types matching Rust models

export interface RepositoryOwner {
  id: number;
  login: string;
  avatarUrl?: string;
  htmlUrl?: string;
}

export interface Repository {
  id: number;
  name: string;
  fullName: string;
  owner: RepositoryOwner;
  htmlUrl: string;
  description?: string;
  fork: boolean;
  url: string;
  createdAt?: string;
  updatedAt?: string;
  pushedAt?: string;
  homepage?: string;
  size?: number;
  stargazersCount?: number;
  watchersCount?: number;
  language?: string;
  forksCount?: number;
  openIssuesCount?: number;
  defaultBranch?: string;
  visibility?: string;
  isPrivate: boolean;
}

export interface User {
  id: number;
  login: string;
  name?: string;
  email?: string;
  avatarUrl?: string;
  htmlUrl: string;
  publicRepos?: number;
  publicGists?: number;
  followers?: number;
  following?: number;
  createdAt?: string;
  updatedAt?: string;
}

export interface AuthStatus {
  authenticated: boolean;
  username?: string;
  source?: string;
}

export interface HealthStatus {
  cliAvailable: boolean;
  authenticated: boolean;
  username?: string;
}

export type TrayState = 'default' | 'syncing' | 'error' | 'offline';

export interface RepoBarError {
  type: string;
  data?: Record<string, unknown>;
}
