use serde::{Deserialize, Serialize};

/// Repository owner (user or organization)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RepositoryOwner {
    pub id: i64,
    pub login: String,
    pub avatar_url: Option<String>,
    pub html_url: Option<String>,
}

/// GitHub repository
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Repository {
    pub id: i64,
    pub name: String,
    pub full_name: String,
    pub owner: RepositoryOwner,
    pub html_url: String,
    pub description: Option<String>,
    pub fork: bool,
    pub url: String,
    pub created_at: Option<String>,
    pub updated_at: Option<String>,
    pub pushed_at: Option<String>,
    pub homepage: Option<String>,
    pub size: Option<i64>,
    pub stargazers_count: Option<i64>,
    pub watchers_count: Option<i64>,
    pub language: Option<String>,
    pub forks_count: Option<i64>,
    pub open_issues_count: Option<i64>,
    pub default_branch: Option<String>,
    pub visibility: Option<String>,
    #[serde(rename = "private")]
    pub is_private: bool,
}

/// GitHub user profile
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct User {
    pub id: i64,
    pub login: String,
    pub name: Option<String>,
    pub email: Option<String>,
    pub avatar_url: Option<String>,
    pub html_url: String,
    pub public_repos: Option<i64>,
    pub public_gists: Option<i64>,
    pub followers: Option<i64>,
    pub following: Option<i64>,
    pub created_at: Option<String>,
    pub updated_at: Option<String>,
}

/// Authentication status
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AuthStatus {
    pub authenticated: bool,
    pub username: Option<String>,
    pub source: Option<String>, // "environment", "credential_manager", "file"
}

/// Health check status
#[derive(Debug, Clone, Serialize)]
pub struct HealthStatus {
    pub cli_available: bool,
    pub authenticated: bool,
    pub username: Option<String>,
}

/// GitHub Actions workflow run (simplified)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WorkflowRun {
    pub id: i64,
    pub name: Option<String>,
    pub status: Option<String>,       // "queued", "in_progress", "completed"
    pub conclusion: Option<String>,   // "success", "failure", "cancelled", "skipped", etc.
    pub html_url: String,
    pub created_at: Option<String>,
}

/// Response from GitHub Actions runs endpoint
#[derive(Debug, Clone, Deserialize)]
pub struct WorkflowRunsResponse {
    pub total_count: i64,
    pub workflow_runs: Vec<WorkflowRun>,
}

/// CI status for a repository
#[derive(Debug, Clone, Serialize)]
pub struct CIStatus {
    pub repo_id: i64,
    pub status: String,  // "passing", "failing", "pending", "unknown"
    pub workflow_name: Option<String>,
    pub html_url: Option<String>,
}

/// Commit activity for a week
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WeeklyCommitActivity {
    pub days: Vec<i64>,  // Array of 7 days (Sun-Sat) with commit counts
    pub total: i64,
    pub week: i64,       // Unix timestamp of the start of the week
}

/// Contribution data for a repository
#[derive(Debug, Clone, Serialize)]
pub struct ContributionData {
    pub repo_id: i64,
    pub weeks: Vec<WeeklyCommitActivity>,
    pub total_commits: i64,
}

/// Pull request counts for a repository
#[derive(Debug, Clone, Serialize)]
pub struct PRCounts {
    pub repo_id: i64,
    pub open_prs: i64,
}

/// GitHub Issue (simplified)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Issue {
    pub id: i64,
    pub number: i64,
    pub title: String,
    pub state: String,
    pub html_url: String,
    pub created_at: Option<String>,
    pub updated_at: Option<String>,
    pub user: Option<IssueUser>,
    pub labels: Option<Vec<IssueLabel>>,
    pub comments: Option<i64>,
}

/// Issue/PR author (simplified)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IssueUser {
    pub login: String,
    pub avatar_url: Option<String>,
}

/// Issue label
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IssueLabel {
    pub name: String,
    pub color: Option<String>,
}

/// PR branch reference
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PRBranch {
    pub label: Option<String>,
    #[serde(rename = "ref")]
    pub ref_name: String,
    pub sha: String,
}

/// GitHub Pull Request (simplified)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PullRequest {
    pub id: i64,
    pub number: i64,
    pub title: String,
    pub state: String,
    pub html_url: String,
    pub created_at: Option<String>,
    pub updated_at: Option<String>,
    pub user: Option<IssueUser>,
    pub draft: Option<bool>,
    pub merged_at: Option<String>,
    pub comments: Option<i64>,
    pub review_comments: Option<i64>,
    pub labels: Option<Vec<IssueLabel>>,
    pub head: Option<PRBranch>,
    pub base: Option<PRBranch>,
}

/// GitHub Commit (simplified)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Commit {
    pub sha: String,
    pub html_url: String,
    pub commit: CommitDetails,
}

/// Commit details
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CommitDetails {
    pub message: String,
    pub author: Option<CommitAuthor>,
}

/// Commit author
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CommitAuthor {
    pub name: Option<String>,
    pub email: Option<String>,
    pub date: Option<String>,
}

/// Release asset
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ReleaseAsset {
    pub id: i64,
    pub name: String,
    pub size: i64,
    pub download_count: i64,
    pub browser_download_url: String,
}

/// GitHub Release
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Release {
    pub id: i64,
    pub tag_name: String,
    pub name: Option<String>,
    pub body: Option<String>,
    pub html_url: String,
    pub draft: bool,
    pub prerelease: bool,
    pub created_at: Option<String>,
    pub published_at: Option<String>,
    pub author: Option<IssueUser>,
    pub assets: Option<Vec<ReleaseAsset>>,
}

/// Git Tag
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Tag {
    pub name: String,
    pub commit: TagCommit,
}

/// Tag commit reference
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TagCommit {
    pub sha: String,
    pub url: String,
}

/// Git Branch
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Branch {
    pub name: String,
    pub commit: BranchCommit,
    pub protected: bool,
}

/// Branch commit reference
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BranchCommit {
    pub sha: String,
    pub url: String,
}

/// Repository Contributor
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Contributor {
    pub id: i64,
    pub login: String,
    pub avatar_url: Option<String>,
    pub html_url: String,
    pub contributions: i64,
}

/// Activity event actor
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ActivityActor {
    pub id: i64,
    pub login: String,
    pub avatar_url: Option<String>,
}

/// Activity event repository
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ActivityRepo {
    pub id: i64,
    pub name: String,
    pub url: String,
}

/// GitHub Activity Event (from /users/:username/events)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ActivityEvent {
    pub id: String,
    #[serde(rename = "type")]
    pub event_type: String,
    pub actor: ActivityActor,
    pub repo: ActivityRepo,
    pub created_at: Option<String>,
    pub public: bool,
}

/// Traffic view/clone data point
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TrafficDataPoint {
    pub timestamp: String,
    pub count: i64,
    pub uniques: i64,
}

/// Traffic views response from GitHub API
#[derive(Debug, Clone, Deserialize)]
pub struct TrafficViewsResponse {
    pub count: i64,
    pub uniques: i64,
    pub views: Vec<TrafficDataPoint>,
}

/// Traffic clones response from GitHub API
#[derive(Debug, Clone, Deserialize)]
pub struct TrafficClonesResponse {
    pub count: i64,
    pub uniques: i64,
    pub clones: Vec<TrafficDataPoint>,
}

/// Combined traffic stats for a repository (last 14 days)
#[derive(Debug, Clone, Serialize)]
pub struct TrafficStats {
    pub repo_id: i64,
    pub views_count: i64,
    pub views_uniques: i64,
    pub clones_count: i64,
    pub clones_uniques: i64,
    pub has_access: bool,  // false if user doesn't have push access
}

// ============================================================================
// GitHub Discussions (GraphQL API)
// ============================================================================

/// Discussion category
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DiscussionCategory {
    pub name: String,
    pub emoji: Option<String>,
}

/// Discussion author
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DiscussionAuthor {
    pub login: String,
    #[serde(rename = "avatarUrl")]
    pub avatar_url: Option<String>,
}

/// Discussion comments info
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DiscussionComments {
    #[serde(rename = "totalCount")]
    pub total_count: i64,
}

/// GitHub Discussion
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Discussion {
    pub number: i64,
    pub title: String,
    pub url: String,
    #[serde(rename = "createdAt")]
    pub created_at: Option<String>,
    #[serde(rename = "updatedAt")]
    pub updated_at: Option<String>,
    pub author: Option<DiscussionAuthor>,
    pub category: DiscussionCategory,
    pub comments: DiscussionComments,
    #[serde(rename = "isAnswered")]
    pub is_answered: bool,
}

/// GraphQL response for discussions query
#[derive(Debug, Clone, Deserialize)]
pub struct DiscussionsGraphQLResponse {
    pub data: Option<DiscussionsData>,
    pub errors: Option<Vec<GraphQLError>>,
}

#[derive(Debug, Clone, Deserialize)]
pub struct DiscussionsData {
    pub repository: Option<DiscussionsRepository>,
}

#[derive(Debug, Clone, Deserialize)]
pub struct DiscussionsRepository {
    pub discussions: DiscussionsConnection,
}

#[derive(Debug, Clone, Deserialize)]
pub struct DiscussionsConnection {
    pub nodes: Vec<Discussion>,
    #[serde(rename = "totalCount")]
    pub total_count: i64,
}

/// GraphQL error
#[derive(Debug, Clone, Deserialize)]
pub struct GraphQLError {
    pub message: String,
}

// ============================================================================
// Changelog (Phase 15)
// ============================================================================

/// Changelog information from repository
#[derive(Debug, Clone, Serialize)]
pub struct ChangelogInfo {
    pub found: bool,
    pub filename: Option<String>,
    pub content: Option<String>,
    pub html_url: Option<String>,
    /// Parsed changelog entries (version -> changes)
    pub entries: Vec<ChangelogEntry>,
}

/// A single changelog entry (version/date with changes)
#[derive(Debug, Clone, Serialize)]
pub struct ChangelogEntry {
    pub version: String,
    pub date: Option<String>,
    pub changes: Vec<String>,
}

/// GitHub contents API response
#[derive(Debug, Clone, Deserialize)]
pub struct GitHubContentsResponse {
    pub name: String,
    pub path: String,
    pub sha: String,
    pub size: i64,
    pub url: String,
    pub html_url: String,
    pub git_url: Option<String>,
    pub download_url: Option<String>,
    #[serde(rename = "type")]
    pub content_type: String,
    pub content: Option<String>,
    pub encoding: Option<String>,
}

// ============================================================================
// Update Check Types (Phase 18)
// ============================================================================

/// Update check result
#[derive(Debug, Clone, Serialize)]
pub struct UpdateInfo {
    pub update_available: bool,
    pub current_version: String,
    pub latest_version: Option<String>,
    pub release_url: Option<String>,
    pub release_notes: Option<String>,
    pub published_at: Option<String>,
}

/// GitHub release from API
#[derive(Debug, Clone, Deserialize)]
pub struct GitHubRelease {
    pub tag_name: String,
    pub name: Option<String>,
    pub html_url: String,
    pub body: Option<String>,
    pub draft: bool,
    pub prerelease: bool,
    pub published_at: Option<String>,
}

// ============================================================================
// Issue Detail Types (Phase 20)
// ============================================================================

/// Full issue detail with body and comments
#[derive(Debug, Clone, Serialize)]
pub struct IssueDetail {
    pub id: i64,
    pub number: i64,
    pub title: String,
    pub body: Option<String>,
    pub state: String,
    pub html_url: String,
    pub created_at: Option<String>,
    pub updated_at: Option<String>,
    pub closed_at: Option<String>,
    pub user: Option<IssueUser>,
    pub labels: Vec<IssueLabel>,
    pub assignees: Vec<Assignee>,
    pub comments_count: i64,
    pub comments: Vec<IssueComment>,
}

/// Issue comment
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct IssueComment {
    pub id: i64,
    pub body: String,
    pub html_url: String,
    pub created_at: String,
    pub updated_at: Option<String>,
    pub user: Option<IssueUser>,
}

/// Issue assignee
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Assignee {
    pub login: String,
    pub avatar_url: Option<String>,
}

/// GitHub issue detail response (for deserialization)
#[derive(Debug, Clone, Deserialize)]
pub struct GitHubIssueDetailResponse {
    pub id: i64,
    pub number: i64,
    pub title: String,
    pub body: Option<String>,
    pub state: String,
    pub html_url: String,
    pub created_at: Option<String>,
    pub updated_at: Option<String>,
    pub closed_at: Option<String>,
    pub user: Option<IssueUser>,
    pub labels: Option<Vec<IssueLabel>>,
    pub assignees: Option<Vec<Assignee>>,
    pub comments: Option<i64>,
}

/// Result of an issue action (comment, close, reopen)
#[derive(Debug, Clone, Serialize)]
pub struct IssueActionResult {
    pub success: bool,
    pub message: String,
}

// ============================================================================
// PR Detail Types (Phase 21)
// ============================================================================

/// PR merge status from GitHub API
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PRMergeableStatus {
    pub mergeable: Option<bool>,
    pub mergeable_state: Option<String>,  // "clean", "dirty", "unknown", "blocked", "behind"
    pub merged: bool,
    pub merge_commit_sha: Option<String>,
}

/// PR review from GitHub API
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PRReview {
    pub id: i64,
    pub user: Option<IssueUser>,
    pub body: Option<String>,
    pub state: String,  // "APPROVED", "CHANGES_REQUESTED", "COMMENTED", "DISMISSED", "PENDING"
    pub html_url: String,
    pub submitted_at: Option<String>,
}

/// PR comment from GitHub API
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PRComment {
    pub id: i64,
    pub user: Option<IssueUser>,
    pub body: String,
    pub html_url: String,
    pub created_at: String,
    pub updated_at: Option<String>,
}

/// PR check run status
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PRCheckRun {
    pub name: String,
    pub status: String,       // "queued", "in_progress", "completed"
    pub conclusion: Option<String>,  // "success", "failure", "neutral", "cancelled", "skipped", "timed_out", "action_required"
    pub html_url: Option<String>,
}

/// PR checks summary
#[derive(Debug, Clone, Serialize)]
pub struct PRChecksSummary {
    pub total: i64,
    pub passing: i64,
    pub failing: i64,
    pub pending: i64,
}

/// Full PR detail for frontend
#[derive(Debug, Clone, Serialize)]
pub struct PRDetail {
    pub id: i64,
    pub number: i64,
    pub title: String,
    pub body: Option<String>,
    pub state: String,
    pub html_url: String,
    pub created_at: Option<String>,
    pub updated_at: Option<String>,
    pub closed_at: Option<String>,
    pub merged_at: Option<String>,
    pub user: Option<IssueUser>,
    pub labels: Vec<IssueLabel>,
    pub assignees: Vec<Assignee>,
    pub head: Option<PRBranch>,
    pub base: Option<PRBranch>,
    pub draft: bool,
    pub mergeable: Option<bool>,
    pub mergeable_state: Option<String>,
    pub merged: bool,
    pub additions: Option<i64>,
    pub deletions: Option<i64>,
    pub changed_files: Option<i64>,
    pub comments_count: i64,
    pub review_comments_count: i64,
    pub reviews: Vec<PRReview>,
    pub comments: Vec<PRComment>,
    pub checks_summary: PRChecksSummary,
}

/// GitHub PR detail response (for deserialization)
#[derive(Debug, Clone, Deserialize)]
pub struct GitHubPRDetailResponse {
    pub id: i64,
    pub number: i64,
    pub title: String,
    pub body: Option<String>,
    pub state: String,
    pub html_url: String,
    pub created_at: Option<String>,
    pub updated_at: Option<String>,
    pub closed_at: Option<String>,
    pub merged_at: Option<String>,
    pub user: Option<IssueUser>,
    pub labels: Option<Vec<IssueLabel>>,
    pub assignees: Option<Vec<Assignee>>,
    pub head: Option<PRBranch>,
    pub base: Option<PRBranch>,
    pub draft: Option<bool>,
    pub mergeable: Option<bool>,
    pub mergeable_state: Option<String>,
    pub merged: Option<bool>,
    pub additions: Option<i64>,
    pub deletions: Option<i64>,
    pub changed_files: Option<i64>,
    pub comments: Option<i64>,
    pub review_comments: Option<i64>,
}

/// Result of a PR action (comment, merge, approve, etc.)
#[derive(Debug, Clone, Serialize)]
pub struct PRActionResult {
    pub success: bool,
    pub message: String,
}

/// GitHub notification subject
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NotificationSubject {
    pub title: String,
    pub url: Option<String>,
    #[serde(rename = "type")]
    pub subject_type: String,  // "Issue", "PullRequest", "Release", "Discussion", "Commit", etc.
}

/// GitHub notification repository (simplified)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NotificationRepository {
    pub id: i64,
    pub name: String,
    pub full_name: String,
    pub owner: RepositoryOwner,
    pub html_url: String,
}

/// GitHub notification
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct GitHubNotification {
    pub id: String,
    pub unread: bool,
    pub reason: String,  // "assign", "author", "comment", "mention", "review_requested", "state_change", etc.
    pub updated_at: String,
    pub subject: NotificationSubject,
    pub repository: NotificationRepository,
    pub url: String,
}

/// Result of a notification action (mark as read, etc.)
#[derive(Debug, Clone, Serialize)]
pub struct NotificationActionResult {
    pub success: bool,
    pub message: String,
}
