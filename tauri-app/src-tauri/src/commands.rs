use serde::Deserialize;
use tauri::AppHandle;

use crate::cli::{resolve_cli_path, run_cli, run_cli_json};
use crate::error::RepoBarError;
use crate::models::{ActivityEvent, Assignee, AuthStatus, Branch, CIStatus, Commit, ContributionData, Contributor, GitHubIssueDetailResponse, GitHubNotification, GitHubPRDetailResponse, GitHubRelease, HealthStatus, Issue, IssueActionResult, IssueComment, IssueDetail, IssueLabel, NotificationActionResult, PRActionResult, PRCheckRun, PRChecksSummary, PRComment, PRCounts, PRDetail, PRReview, PullRequest, Release, Repository, Tag, TrafficClonesResponse, TrafficStats, TrafficViewsResponse, UpdateInfo, User, WeeklyCommitActivity, WorkflowRunsResponse};

// Windows: CREATE_NO_WINDOW flag to hide console windows
#[cfg(windows)]
const CREATE_NO_WINDOW: u32 = 0x08000000;

/// Helper to create a tokio Command with hidden window on Windows
#[cfg(windows)]
fn gh_command() -> tokio::process::Command {
    use std::os::windows::process::CommandExt;
    let mut cmd = tokio::process::Command::new("gh");
    cmd.creation_flags(CREATE_NO_WINDOW);
    cmd
}

#[cfg(not(windows))]
fn gh_command() -> tokio::process::Command {
    tokio::process::Command::new("gh")
}

/// Get list of repositories
#[tauri::command]
pub async fn get_repos(app: AppHandle, limit: u32) -> Result<Vec<Repository>, RepoBarError> {
    let limit_str = limit.to_string();

    // Try bundled CLI first
    match run_cli_json::<Vec<Repository>>(&app, &["repos", "--json", "--limit", &limit_str]).await {
        Ok(repos) => return Ok(repos),
        Err(RepoBarError::AuthRequired { .. }) => {
            // Fall back to gh CLI
        }
        Err(e) => return Err(e),
    }

    // Fall back to gh CLI
    #[cfg(target_os = "windows")]
    {
        // Get repos sorted by pushed_at, limited
        let output = gh_command()
            .args([
                "api",
                &format!("user/repos?sort=pushed&per_page={}", limit),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(RepoBarError::AuthRequired {
                message: format!("gh CLI error: {}", stderr),
            });
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let repos: Vec<Repository> = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse repos: {}", e),
            })?;

        return Ok(repos);
    }

    #[cfg(not(target_os = "windows"))]
    Err(RepoBarError::AuthRequired {
        message: "Not authenticated".to_string(),
    })
}

/// Get current user info
#[tauri::command]
pub async fn get_user(app: AppHandle) -> Result<User, RepoBarError> {
    // Try bundled CLI first
    match run_cli_json::<User>(&app, &["user", "--json"]).await {
        Ok(user) => return Ok(user),
        Err(RepoBarError::AuthRequired { .. }) => {
            // Fall back to gh CLI
        }
        Err(e) => return Err(e),
    }

    // Fall back to gh CLI
    #[cfg(target_os = "windows")]
    {
        let output = gh_command()
            .args(["api", "user"])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(RepoBarError::AuthRequired {
                message: format!("gh CLI error: {}", stderr),
            });
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let user: User = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse user: {}", e),
            })?;

        return Ok(user);
    }

    #[cfg(not(target_os = "windows"))]
    Err(RepoBarError::AuthRequired {
        message: "Not authenticated".to_string(),
    })
}

/// Check authentication status
#[tauri::command]
pub async fn check_auth(app: AppHandle) -> Result<AuthStatus, RepoBarError> {
    // First try our bundled CLI
    match run_cli(&app, &["user", "--json"]).await {
        Ok(output) => {
            // Try to parse user info for username
            let user: Result<User, _> = serde_json::from_str(&output);
            return Ok(AuthStatus {
                authenticated: true,
                username: user.ok().map(|u| u.login),
                source: Some("repobar".to_string()),
            });
        }
        Err(RepoBarError::AuthRequired { .. }) => {
            // Not authenticated via our CLI, try gh CLI as fallback
        }
        Err(e) => return Err(e),
    }

    // Try gh CLI as fallback (checks if user already has gh auth)
    #[cfg(target_os = "windows")]
    {
        // Check gh auth status
        if let Ok(output) = gh_command()
            .args(["auth", "status"])
            .output()
            .await
        {
            if output.status.success() {
                // gh is authenticated, try to get username
                if let Ok(user_output) = gh_command()
                    .args(["api", "user", "--jq", ".login"])
                    .output()
                    .await
                {
                    if user_output.status.success() {
                        let username = String::from_utf8_lossy(&user_output.stdout)
                            .trim()
                            .to_string();
                        return Ok(AuthStatus {
                            authenticated: true,
                            username: Some(username),
                            source: Some("gh-cli".to_string()),
                        });
                    }
                }

                return Ok(AuthStatus {
                    authenticated: true,
                    username: None,
                    source: Some("gh-cli".to_string()),
                });
            }
        }
    }

    Ok(AuthStatus {
        authenticated: false,
        username: None,
        source: None,
    })
}

/// Quick health check
#[tauri::command]
pub async fn health_check(app: AppHandle) -> Result<HealthStatus, RepoBarError> {
    // Check if CLI exists
    let cli_available = resolve_cli_path(&app).is_ok();

    if !cli_available {
        return Ok(HealthStatus {
            cli_available: false,
            authenticated: false,
            username: None,
        });
    }

    // Check auth status
    let auth = check_auth(app).await?;

    Ok(HealthStatus {
        cli_available: true,
        authenticated: auth.authenticated,
        username: auth.username,
    })
}

/// Open setup wizard (opens terminal with gh auth login)
#[tauri::command]
pub async fn open_setup(_app: AppHandle) -> Result<(), RepoBarError> {
    #[cfg(target_os = "windows")]
    {
        use std::process::Command;

        // Open a terminal with gh auth login command
        // This uses GitHub CLI which handles OAuth flow nicely
        Command::new("cmd")
            .args(["/c", "start", "cmd", "/k", "gh", "auth", "login"])
            .spawn()
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to open terminal: {}", e),
            })?;
    }

    #[cfg(not(target_os = "windows"))]
    {
        return Err(RepoBarError::SystemError {
            message: "open_setup is only supported on Windows".to_string(),
        });
    }

    Ok(())
}

/// Logout from GitHub
#[tauri::command]
pub async fn logout(app: AppHandle) -> Result<(), RepoBarError> {
    run_cli(&app, &["auth", "logout"]).await?;
    Ok(())
}

/// Validate repository identifier (owner or repo name)
fn validate_repo_identifier(value: &str, field_name: &str) -> Result<(), RepoBarError> {
    // GitHub usernames/repo names: alphanumeric, hyphens, max 100 chars
    // Cannot start with hyphen, cannot contain consecutive hyphens (for usernames)
    if value.is_empty() {
        return Err(RepoBarError::InvalidUrl {
            url: value.to_string(),
            reason: format!("{} cannot be empty", field_name),
        });
    }
    if value.len() > 100 {
        return Err(RepoBarError::InvalidUrl {
            url: value.to_string(),
            reason: format!("{} is too long", field_name),
        });
    }
    if value.contains('/') || value.contains("..") || value.contains(' ') {
        return Err(RepoBarError::InvalidUrl {
            url: value.to_string(),
            reason: format!("{} contains invalid characters", field_name),
        });
    }
    Ok(())
}

/// Validate that a URL is a valid GitHub URL
fn validate_github_url(url: &str) -> Result<(), RepoBarError> {
    // Must start with https://
    if !url.starts_with("https://") {
        return Err(RepoBarError::InvalidUrl {
            url: url.to_string(),
            reason: "URL must use HTTPS".to_string(),
        });
    }

    // Parse the URL to validate structure
    let parsed = url::Url::parse(url).map_err(|e| RepoBarError::InvalidUrl {
        url: url.to_string(),
        reason: format!("Invalid URL format: {}", e),
    })?;

    // Must be github.com domain
    let host = parsed.host_str().ok_or_else(|| RepoBarError::InvalidUrl {
        url: url.to_string(),
        reason: "URL must have a host".to_string(),
    })?;

    if host != "github.com" && host != "www.github.com" {
        return Err(RepoBarError::InvalidUrl {
            url: url.to_string(),
            reason: format!("URL must be from github.com, got: {}", host),
        });
    }

    // Ensure path doesn't contain path traversal
    let path = parsed.path();
    if path.contains("..") {
        return Err(RepoBarError::InvalidUrl {
            url: url.to_string(),
            reason: "URL path cannot contain '..'".to_string(),
        });
    }

    Ok(())
}

/// Open URL in default browser (with validation)
#[tauri::command]
pub fn open_url(url: String) -> Result<(), RepoBarError> {
    // Validate URL is a safe GitHub URL
    validate_github_url(&url)?;

    open::that(&url).map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to open URL in browser: {}", e),
    })?;

    Ok(())
}

/// Get CI status for a repository
#[tauri::command]
pub async fn get_ci_status(_app: AppHandle, owner: String, repo: String, repo_id: i64) -> Result<CIStatus, RepoBarError> {
    #[cfg(target_os = "windows")]
    {
        // Get the latest workflow run for the default branch
        let output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/actions/runs?per_page=1&branch=main", owner, repo),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            // Try with 'master' branch as fallback
            let output_master = gh_command()
                .args([
                    "api",
                    &format!("repos/{}/{}/actions/runs?per_page=1&branch=master", owner, repo),
                ])
                .output()
                .await
                .map_err(|e| RepoBarError::SystemError {
                    message: format!("Failed to run gh CLI: {}", e),
                })?;

            if !output_master.status.success() {
                return Ok(CIStatus {
                    repo_id,
                    status: "unknown".to_string(),
                    workflow_name: None,
                    html_url: None,
                });
            }

            let stdout = String::from_utf8_lossy(&output_master.stdout);
            return parse_workflow_runs(&stdout, repo_id);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        return parse_workflow_runs(&stdout, repo_id);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(CIStatus {
        repo_id,
        status: "unknown".to_string(),
        workflow_name: None,
        html_url: None,
    })
}

/// Parse workflow runs response into CI status
fn parse_workflow_runs(json_str: &str, repo_id: i64) -> Result<CIStatus, RepoBarError> {
    let response: WorkflowRunsResponse = serde_json::from_str(json_str)
        .map_err(|e| RepoBarError::ParseError {
            message: format!("Failed to parse workflow runs: {}", e),
        })?;

    if response.workflow_runs.is_empty() {
        return Ok(CIStatus {
            repo_id,
            status: "unknown".to_string(),
            workflow_name: None,
            html_url: None,
        });
    }

    let run = &response.workflow_runs[0];
    let status = match (run.status.as_deref(), run.conclusion.as_deref()) {
        (Some("completed"), Some("success")) => "passing",
        (Some("completed"), Some("failure")) => "failing",
        (Some("completed"), Some("cancelled")) => "cancelled",
        (Some("in_progress"), _) | (Some("queued"), _) => "pending",
        _ => "unknown",
    };

    Ok(CIStatus {
        repo_id,
        status: status.to_string(),
        workflow_name: run.name.clone(),
        html_url: Some(run.html_url.clone()),
    })
}

/// Get contribution data (commit activity) for a repository
#[tauri::command]
pub async fn get_contributions(_app: AppHandle, owner: String, repo: String, repo_id: i64) -> Result<ContributionData, RepoBarError> {
    #[cfg(target_os = "windows")]
    {
        // Get commit activity for the last year (52 weeks)
        let output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/stats/commit_activity", owner, repo),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            // Return empty data if API fails (repo might not have enough history)
            return Ok(ContributionData {
                repo_id,
                weeks: vec![],
                total_commits: 0,
            });
        }

        let stdout = String::from_utf8_lossy(&output.stdout);

        // Handle empty response or "202 Accepted" (GitHub computing stats)
        if stdout.trim().is_empty() || stdout.trim() == "null" {
            return Ok(ContributionData {
                repo_id,
                weeks: vec![],
                total_commits: 0,
            });
        }

        let weeks: Vec<WeeklyCommitActivity> = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse commit activity: {}", e),
            })?;

        let total_commits: i64 = weeks.iter().map(|w| w.total).sum();

        return Ok(ContributionData {
            repo_id,
            weeks,
            total_commits,
        });
    }

    #[cfg(not(target_os = "windows"))]
    Ok(ContributionData {
        repo_id,
        weeks: vec![],
        total_commits: 0,
    })
}

/// Get open PR count for a repository
#[tauri::command]
pub async fn get_pr_counts(_app: AppHandle, owner: String, repo: String, repo_id: i64) -> Result<PRCounts, RepoBarError> {
    #[cfg(target_os = "windows")]
    {
        // Use GitHub search API to count open PRs
        let output = gh_command()
            .args([
                "api",
                &format!("search/issues?q=repo:{}/{}+type:pr+state:open&per_page=1", owner, repo),
                "--jq",
                ".total_count",
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            return Ok(PRCounts {
                repo_id,
                open_prs: 0,
            });
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let open_prs: i64 = stdout.trim().parse().unwrap_or(0);

        return Ok(PRCounts {
            repo_id,
            open_prs,
        });
    }

    #[cfg(not(target_os = "windows"))]
    Ok(PRCounts {
        repo_id,
        open_prs: 0,
    })
}

/// Get recent issues for a repository
#[tauri::command]
pub async fn get_issues(_app: AppHandle, owner: String, repo: String, limit: u32) -> Result<Vec<Issue>, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        let output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/issues?state=open&per_page={}&sort=updated", owner, repo, limit),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            return Ok(vec![]);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);

        // Filter out pull requests (GitHub API returns PRs in issues endpoint)
        let all_items: Vec<serde_json::Value> = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse issues: {}", e),
            })?;

        // Filter out items that have "pull_request" field (PRs are included in issues endpoint)
        let issues: Vec<Issue> = all_items
            .into_iter()
            .filter(|item| item.get("pull_request").is_none())
            .filter_map(|item| serde_json::from_value(item).ok())
            .collect();

        return Ok(issues);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(vec![])
}

/// Get recent pull requests for a repository
#[tauri::command]
pub async fn get_pull_requests(_app: AppHandle, owner: String, repo: String, limit: u32) -> Result<Vec<PullRequest>, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        let output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/pulls?state=open&per_page={}&sort=updated", owner, repo, limit),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            return Ok(vec![]);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let prs: Vec<PullRequest> = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse pull requests: {}", e),
            })?;

        return Ok(prs);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(vec![])
}

/// Get workflow runs (CI runs) for a repository
#[tauri::command]
pub async fn get_workflow_runs(_app: AppHandle, owner: String, repo: String, limit: u32) -> Result<Vec<crate::models::WorkflowRun>, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        let output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/actions/runs?per_page={}", owner, repo, limit),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            return Ok(vec![]);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let response: WorkflowRunsResponse = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse workflow runs: {}", e),
            })?;

        return Ok(response.workflow_runs);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(vec![])
}

/// Get recent commits for a repository
#[tauri::command]
pub async fn get_commits(_app: AppHandle, owner: String, repo: String, limit: u32) -> Result<Vec<Commit>, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        let output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/commits?per_page={}", owner, repo, limit),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            return Ok(vec![]);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let commits: Vec<Commit> = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse commits: {}", e),
            })?;

        return Ok(commits);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(vec![])
}

/// Get releases for a repository
#[tauri::command]
pub async fn get_releases(_app: AppHandle, owner: String, repo: String, limit: u32) -> Result<Vec<Release>, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        let output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/releases?per_page={}", owner, repo, limit),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            return Ok(vec![]);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let releases: Vec<Release> = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse releases: {}", e),
            })?;

        return Ok(releases);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(vec![])
}

/// Get tags for a repository
#[tauri::command]
pub async fn get_tags(_app: AppHandle, owner: String, repo: String, limit: u32) -> Result<Vec<Tag>, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        let output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/tags?per_page={}", owner, repo, limit),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            return Ok(vec![]);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let tags: Vec<Tag> = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse tags: {}", e),
            })?;

        return Ok(tags);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(vec![])
}

/// Get branches for a repository
#[tauri::command]
pub async fn get_branches(_app: AppHandle, owner: String, repo: String, limit: u32) -> Result<Vec<Branch>, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        let output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/branches?per_page={}", owner, repo, limit),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            return Ok(vec![]);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let branches: Vec<Branch> = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse branches: {}", e),
            })?;

        return Ok(branches);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(vec![])
}

/// Get contributors for a repository
#[tauri::command]
pub async fn get_contributors(_app: AppHandle, owner: String, repo: String, limit: u32) -> Result<Vec<Contributor>, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        let output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/contributors?per_page={}", owner, repo, limit),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            return Ok(vec![]);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let contributors: Vec<Contributor> = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse contributors: {}", e),
            })?;

        return Ok(contributors);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(vec![])
}

/// Get user activity events
#[tauri::command]
pub async fn get_user_activity(_app: AppHandle, username: String, limit: u32) -> Result<Vec<ActivityEvent>, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&username, "username")?;

    #[cfg(target_os = "windows")]
    {
        let output = gh_command()
            .args([
                "api",
                &format!("users/{}/events?per_page={}", username, limit),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI: {}", e),
            })?;

        if !output.status.success() {
            return Ok(vec![]);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let events: Vec<ActivityEvent> = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse activity events: {}", e),
            })?;

        return Ok(events);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(vec![])
}

// ============================================================================
// Local Repository Commands
// ============================================================================

use crate::local_repos::{self, LocalRepoScanResult, LocalRepoStatus};
use std::path::Path;

/// Scan directories for local git repositories and match to GitHub repos
#[tauri::command]
pub async fn scan_local_repos(
    _app: AppHandle,
    directories: Vec<String>,
    github_repos: Vec<String>,
) -> Result<LocalRepoScanResult, RepoBarError> {
    // Run in blocking task since it does filesystem operations
    let result = tokio::task::spawn_blocking(move || {
        local_repos::scan_local_repos(&directories, &github_repos)
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to scan local repos: {}", e),
    })?;

    Ok(result)
}

/// Get status of a single local repository
#[tauri::command]
pub async fn get_local_repo_status(
    _app: AppHandle,
    repo_path: String,
) -> Result<LocalRepoStatus, RepoBarError> {
    let path = repo_path.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::get_repo_status(Path::new(&path))
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to get repo status: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git error: {}", e),
    })
}

/// Perform git fetch in a local repository
#[tauri::command]
pub async fn git_fetch(_app: AppHandle, repo_path: String) -> Result<String, RepoBarError> {
    let path = repo_path.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::git_fetch(Path::new(&path))
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to run git fetch: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git fetch failed: {}", e),
    })
}

/// Perform git pull in a local repository
#[tauri::command]
pub async fn git_pull(_app: AppHandle, repo_path: String) -> Result<String, RepoBarError> {
    let path = repo_path.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::git_pull(Path::new(&path))
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to run git pull: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git pull failed: {}", e),
    })
}

/// Perform git fetch and pull (sync) in a local repository
#[tauri::command]
pub async fn git_sync(_app: AppHandle, repo_path: String) -> Result<String, RepoBarError> {
    let path = repo_path.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::git_sync(Path::new(&path))
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to run git sync: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git sync failed: {}", e),
    })
}

// ============================================================================
// Advanced Git Operations (Phase 13)
// ============================================================================

use crate::local_repos::{LocalBranch, Worktree};

/// List all local branches in a repository
#[tauri::command]
pub async fn list_local_branches(_app: AppHandle, repo_path: String) -> Result<Vec<LocalBranch>, RepoBarError> {
    let path = repo_path.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::list_branches(Path::new(&path))
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to list branches: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git error: {}", e),
    })
}

/// Switch to a different branch
#[tauri::command]
pub async fn switch_branch(_app: AppHandle, repo_path: String, branch_name: String) -> Result<String, RepoBarError> {
    let path = repo_path.clone();
    let branch = branch_name.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::switch_branch(Path::new(&path), &branch)
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to switch branch: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git checkout failed: {}", e),
    })
}

/// Create a new branch
#[tauri::command]
pub async fn create_branch(_app: AppHandle, repo_path: String, branch_name: String, switch_to: bool) -> Result<String, RepoBarError> {
    let path = repo_path.clone();
    let branch = branch_name.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::create_branch(Path::new(&path), &branch, switch_to)
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to create branch: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git branch creation failed: {}", e),
    })
}

/// Rebase current branch onto upstream
#[tauri::command]
pub async fn rebase_upstream(_app: AppHandle, repo_path: String) -> Result<String, RepoBarError> {
    let path = repo_path.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::rebase_upstream(Path::new(&path))
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to rebase: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git rebase failed: {}", e),
    })
}

/// Hard reset to upstream (destructive operation)
#[tauri::command]
pub async fn hard_reset_upstream(_app: AppHandle, repo_path: String) -> Result<String, RepoBarError> {
    let path = repo_path.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::hard_reset_upstream(Path::new(&path))
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to reset: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git reset failed: {}", e),
    })
}

/// List all worktrees
#[tauri::command]
pub async fn list_worktrees(_app: AppHandle, repo_path: String) -> Result<Vec<Worktree>, RepoBarError> {
    let path = repo_path.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::list_worktrees(Path::new(&path))
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to list worktrees: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git error: {}", e),
    })
}

/// Create a new worktree
#[tauri::command]
pub async fn create_worktree(
    _app: AppHandle,
    repo_path: String,
    worktree_path: String,
    branch_name: String,
    create_new_branch: bool,
) -> Result<String, RepoBarError> {
    let path = repo_path.clone();
    let wt_path = worktree_path.clone();
    let branch = branch_name.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::create_worktree(Path::new(&path), &wt_path, &branch, create_new_branch)
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to create worktree: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git worktree creation failed: {}", e),
    })
}

/// Remove a worktree
#[tauri::command]
pub async fn remove_worktree(_app: AppHandle, repo_path: String, worktree_path: String, force: bool) -> Result<String, RepoBarError> {
    let path = repo_path.clone();
    let wt_path = worktree_path.clone();
    let result = tokio::task::spawn_blocking(move || {
        local_repos::remove_worktree(Path::new(&path), &wt_path, force)
    })
    .await
    .map_err(|e| RepoBarError::SystemError {
        message: format!("Failed to remove worktree: {}", e),
    })?;

    result.map_err(|e| RepoBarError::SystemError {
        message: format!("Git worktree removal failed: {}", e),
    })
}

/// Open a path in the system file explorer
#[tauri::command]
pub async fn open_in_explorer(_app: AppHandle, path: String) -> Result<(), RepoBarError> {
    #[cfg(target_os = "windows")]
    {
        use std::process::Command;
        Command::new("explorer")
            .arg(&path)
            .spawn()
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to open explorer: {}", e),
            })?;
    }

    #[cfg(target_os = "macos")]
    {
        use std::process::Command;
        Command::new("open")
            .arg(&path)
            .spawn()
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to open Finder: {}", e),
            })?;
    }

    #[cfg(target_os = "linux")]
    {
        use std::process::Command;
        Command::new("xdg-open")
            .arg(&path)
            .spawn()
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to open file manager: {}", e),
            })?;
    }

    Ok(())
}

/// Open a path in the terminal
#[tauri::command]
pub async fn open_in_terminal(_app: AppHandle, path: String) -> Result<(), RepoBarError> {
    #[cfg(target_os = "windows")]
    {
        use std::process::Command;
        // Try Windows Terminal first, fall back to cmd
        let wt_result = Command::new("wt")
            .args(["-d", &path])
            .spawn();

        if wt_result.is_err() {
            // Fall back to cmd
            Command::new("cmd")
                .args(["/c", "start", "cmd", "/k", &format!("cd /d {}", path)])
                .spawn()
                .map_err(|e| RepoBarError::SystemError {
                    message: format!("Failed to open terminal: {}", e),
                })?;
        }
    }

    #[cfg(target_os = "macos")]
    {
        use std::process::Command;
        Command::new("open")
            .args(["-a", "Terminal", &path])
            .spawn()
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to open Terminal: {}", e),
            })?;
    }

    #[cfg(target_os = "linux")]
    {
        use std::process::Command;
        // Try common terminals
        let terminals = ["gnome-terminal", "konsole", "xfce4-terminal", "xterm"];
        let mut opened = false;

        for term in terminals {
            if Command::new(term)
                .args(["--working-directory", &path])
                .spawn()
                .is_ok()
            {
                opened = true;
                break;
            }
        }

        if !opened {
            return Err(RepoBarError::SystemError {
                message: "No supported terminal found".to_string(),
            });
        }
    }

    Ok(())
}

// ============================================================================
// Traffic Statistics Commands
// ============================================================================

/// Get traffic statistics (views and clones) for a repository
/// Requires push access to the repository. Returns has_access=false if no access.
#[tauri::command]
pub async fn get_traffic_stats(_app: AppHandle, owner: String, repo: String, repo_id: i64) -> Result<TrafficStats, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        // Fetch views
        let views_output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/traffic/views", owner, repo),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI for views: {}", e),
            })?;

        // Check if we have access (403 means no push access)
        if !views_output.status.success() {
            return Ok(TrafficStats {
                repo_id,
                views_count: 0,
                views_uniques: 0,
                clones_count: 0,
                clones_uniques: 0,
                has_access: false,
            });
        }

        // Fetch clones
        let clones_output = gh_command()
            .args([
                "api",
                &format!("repos/{}/{}/traffic/clones", owner, repo),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI for clones: {}", e),
            })?;

        if !clones_output.status.success() {
            return Ok(TrafficStats {
                repo_id,
                views_count: 0,
                views_uniques: 0,
                clones_count: 0,
                clones_uniques: 0,
                has_access: false,
            });
        }

        // Parse views
        let views_stdout = String::from_utf8_lossy(&views_output.stdout);
        let views: TrafficViewsResponse = serde_json::from_str(&views_stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse traffic views: {}", e),
            })?;

        // Parse clones
        let clones_stdout = String::from_utf8_lossy(&clones_output.stdout);
        let clones: TrafficClonesResponse = serde_json::from_str(&clones_stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse traffic clones: {}", e),
            })?;

        return Ok(TrafficStats {
            repo_id,
            views_count: views.count,
            views_uniques: views.uniques,
            clones_count: clones.count,
            clones_uniques: clones.uniques,
            has_access: true,
        });
    }

    #[cfg(not(target_os = "windows"))]
    Ok(TrafficStats {
        repo_id,
        views_count: 0,
        views_uniques: 0,
        clones_count: 0,
        clones_uniques: 0,
        has_access: false,
    })
}

// ============================================================================
// GitHub Discussions Commands (GraphQL API)
// ============================================================================

use crate::models::{Discussion, DiscussionsGraphQLResponse};

/// Get discussions for a repository using GraphQL API
#[tauri::command]
pub async fn get_discussions(_app: AppHandle, owner: String, repo: String, limit: u32) -> Result<Vec<Discussion>, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        // GraphQL query to fetch discussions
        let query = format!(
            r#"query {{
                repository(owner: "{}", name: "{}") {{
                    discussions(first: {}, orderBy: {{field: UPDATED_AT, direction: DESC}}) {{
                        totalCount
                        nodes {{
                            number
                            title
                            url
                            createdAt
                            updatedAt
                            isAnswered
                            author {{
                                login
                                avatarUrl
                            }}
                            category {{
                                name
                                emoji
                            }}
                            comments {{
                                totalCount
                            }}
                        }}
                    }}
                }}
            }}"#,
            owner, repo, limit
        );

        // Use gh api graphql
        let output = gh_command()
            .args([
                "api",
                "graphql",
                "-f",
                &format!("query={}", query),
            ])
            .output()
            .await
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to run gh CLI for discussions: {}", e),
            })?;

        if !output.status.success() {
            // Discussions might not be enabled for this repo
            return Ok(vec![]);
        }

        let stdout = String::from_utf8_lossy(&output.stdout);
        let response: DiscussionsGraphQLResponse = serde_json::from_str(&stdout)
            .map_err(|e| RepoBarError::ParseError {
                message: format!("Failed to parse discussions response: {}", e),
            })?;

        // Check for GraphQL errors
        if let Some(errors) = response.errors {
            if !errors.is_empty() {
                // Discussions might not be enabled
                return Ok(vec![]);
            }
        }

        // Extract discussions from response
        let discussions = response
            .data
            .and_then(|d| d.repository)
            .map(|r| r.discussions.nodes)
            .unwrap_or_default();

        return Ok(discussions);
    }

    #[cfg(not(target_os = "windows"))]
    Ok(vec![])
}

// ============================================================================
// Launch at Login Commands
// ============================================================================

/// Check if launch at login is enabled
#[tauri::command]
pub fn get_launch_at_login() -> Result<bool, RepoBarError> {
    #[cfg(target_os = "windows")]
    {
        use winreg::enums::*;
        use winreg::RegKey;

        let hkcu = RegKey::predef(HKEY_CURRENT_USER);
        let run_key = hkcu.open_subkey("Software\\Microsoft\\Windows\\CurrentVersion\\Run");

        match run_key {
            Ok(key) => {
                let value: Result<String, _> = key.get_value("RepoBar");
                Ok(value.is_ok())
            }
            Err(_) => Ok(false),
        }
    }

    #[cfg(not(target_os = "windows"))]
    Ok(false)
}

/// Enable or disable launch at login
#[tauri::command]
pub fn set_launch_at_login(enabled: bool) -> Result<(), RepoBarError> {
    #[cfg(target_os = "windows")]
    {
        use winreg::enums::*;
        use winreg::RegKey;

        let hkcu = RegKey::predef(HKEY_CURRENT_USER);
        let (run_key, _) = hkcu
            .create_subkey("Software\\Microsoft\\Windows\\CurrentVersion\\Run")
            .map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to open registry: {}", e),
            })?;

        if enabled {
            // Get the current executable path
            let exe_path = std::env::current_exe().map_err(|e| RepoBarError::SystemError {
                message: format!("Failed to get executable path: {}", e),
            })?;

            // Quote the path to handle spaces (e.g., "C:\Program Files\RepoBar\RepoBar.exe")
            let exe_path_quoted = format!("\"{}\"", exe_path.to_string_lossy());

            run_key
                .set_value("RepoBar", &exe_path_quoted)
                .map_err(|e| RepoBarError::SystemError {
                    message: format!("Failed to set registry value: {}", e),
                })?;
        } else {
            // Remove the registry value (ignore error if it doesn't exist)
            let _ = run_key.delete_value("RepoBar");
        }

        Ok(())
    }

    #[cfg(not(target_os = "windows"))]
    {
        let _ = enabled;
        Ok(())
    }
}

// ============================================================================
// Authentication Commands (Phase 12)
// ============================================================================

use crate::auth::{self, AuthInfo, AuthMethod};

/// Get current authentication info
#[tauri::command]
pub async fn get_auth_info() -> Result<AuthInfo, RepoBarError> {
    Ok(auth::get_auth_info().await)
}

/// Set Personal Access Token
#[tauri::command]
pub async fn set_pat_token(token: String) -> Result<AuthInfo, RepoBarError> {
    // Validate empty input
    if token.trim().is_empty() {
        return Err(RepoBarError::InvalidInput {
            message: "Token cannot be empty".to_string(),
        });
    }

    // Validate the token first
    let (username, scopes) = auth::validate_pat(&token).await
        .map_err(|e| RepoBarError::AuthRequired { message: e })?;

    // Check required scopes
    let missing = auth::get_missing_scopes(&scopes);
    if !missing.is_empty() {
        return Err(RepoBarError::AuthRequired {
            message: format!(
                "Token is missing required scopes: {}. Please create a token with 'repo' and 'read:org' scopes.",
                missing.join(", ")
            ),
        });
    }

    // Store the token
    auth::store_pat(&token).await
        .map_err(|e| RepoBarError::SystemError { message: e })?;

    Ok(AuthInfo {
        method: AuthMethod::Pat,
        username: Some(username),
        scopes,
        github_host: auth::get_github_host().await,
    })
}

/// Clear Personal Access Token
#[tauri::command]
pub async fn clear_pat_token() -> Result<(), RepoBarError> {
    auth::clear_pat().await
        .map_err(|e| RepoBarError::SystemError { message: e })?;
    Ok(())
}

/// Set custom GitHub host (for GitHub Enterprise)
#[tauri::command]
pub async fn set_github_host(host: String) -> Result<(), RepoBarError> {
    // Validate the host URL format using proper URL parsing
    let parsed_url = url::Url::parse(&host)
        .map_err(|e| RepoBarError::InvalidInput {
            message: format!("Invalid URL: {}", e),
        })?;

    // Ensure it's http or https
    if parsed_url.scheme() != "http" && parsed_url.scheme() != "https" {
        return Err(RepoBarError::InvalidInput {
            message: "Host must use http:// or https:// protocol".to_string(),
        });
    }

    // Ensure there's a valid host
    if parsed_url.host_str().is_none() {
        return Err(RepoBarError::InvalidInput {
            message: "Host URL must contain a valid hostname".to_string(),
        });
    }

    // Normalize the host URL (remove trailing slash, ensure /api/v3 suffix for enterprise)
    let normalized_host = host.trim_end_matches('/').to_string();
    let api_host = if normalized_host.contains("api.github.com") {
        normalized_host
    } else if normalized_host.ends_with("/api/v3") {
        normalized_host
    } else {
        format!("{}/api/v3", normalized_host)
    };

    auth::store_github_host(&api_host).await
        .map_err(|e| RepoBarError::SystemError { message: e })?;
    Ok(())
}

/// Clear custom GitHub host (reset to default)
#[tauri::command]
pub async fn clear_github_host() -> Result<(), RepoBarError> {
    auth::clear_github_host().await
        .map_err(|e| RepoBarError::SystemError { message: e })?;
    Ok(())
}

/// Validate a PAT without storing it
#[tauri::command]
pub async fn validate_pat(token: String) -> Result<(String, Vec<String>, Vec<String>), RepoBarError> {
    // Validate empty input
    if token.trim().is_empty() {
        return Err(RepoBarError::InvalidInput {
            message: "Token cannot be empty".to_string(),
        });
    }

    let (username, scopes) = auth::validate_pat(&token).await
        .map_err(|e| RepoBarError::AuthRequired { message: e })?;

    let missing = auth::get_missing_scopes(&scopes);
    Ok((username, scopes, missing))
}

// ============================================================================
// Changelog (Phase 15)
// ============================================================================

use crate::models::{ChangelogInfo, ChangelogEntry, GitHubContentsResponse};

/// Common changelog filenames to check (in order of preference)
const CHANGELOG_FILENAMES: &[&str] = &[
    "CHANGELOG.md",
    "changelog.md",
    "CHANGELOG",
    "changelog",
    "CHANGES.md",
    "changes.md",
    "HISTORY.md",
    "history.md",
    "NEWS.md",
    "news.md",
    "RELEASES.md",
    "releases.md",
];

/// Get changelog content from a repository
#[tauri::command]
pub async fn get_changelog(_app: AppHandle, owner: String, repo: String) -> Result<ChangelogInfo, RepoBarError> {
    // Validate inputs
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    #[cfg(target_os = "windows")]
    {
        // Try each changelog filename
        for filename in CHANGELOG_FILENAMES {
            let output = gh_command()
                .args([
                    "api",
                    &format!("repos/{}/{}/contents/{}", owner, repo, filename),
                ])
                .output()
                .await
                .map_err(|e| RepoBarError::SystemError {
                    message: format!("Failed to run gh CLI: {}", e),
                })?;

            if output.status.success() {
                let stdout = String::from_utf8_lossy(&output.stdout);
                if let Ok(response) = serde_json::from_str::<GitHubContentsResponse>(&stdout) {
                    // Decode base64 content
                    if let Some(encoded_content) = &response.content {
                        // GitHub returns base64 with newlines, remove them
                        let clean_content = encoded_content.replace('\n', "").replace('\r', "");
                        if let Ok(decoded) = base64_decode(&clean_content) {
                            if let Ok(content) = String::from_utf8(decoded) {
                                let entries = parse_changelog(&content);
                                return Ok(ChangelogInfo {
                                    found: true,
                                    filename: Some(filename.to_string()),
                                    content: Some(content),
                                    html_url: Some(response.html_url),
                                    entries,
                                });
                            }
                        }
                    }
                }
            }
        }

        // No changelog found
        return Ok(ChangelogInfo {
            found: false,
            filename: None,
            content: None,
            html_url: None,
            entries: vec![],
        });
    }

    #[cfg(not(target_os = "windows"))]
    Ok(ChangelogInfo {
        found: false,
        filename: None,
        content: None,
        html_url: None,
        entries: vec![],
    })
}

/// Decode base64 string using the standard base64 crate
fn base64_decode(input: &str) -> Result<Vec<u8>, String> {
    use base64::{Engine as _, engine::general_purpose};

    general_purpose::STANDARD
        .decode(input)
        .map_err(|e| format!("Base64 decode error: {}", e))
}

/// Parse changelog content into structured entries
fn parse_changelog(content: &str) -> Vec<ChangelogEntry> {
    let mut entries = Vec::new();
    let mut current_version: Option<String> = None;
    let mut current_date: Option<String> = None;
    let mut current_changes: Vec<String> = Vec::new();

    // Regex-like patterns for version headers
    // Common formats:
    // ## [1.0.0] - 2024-01-01
    // ## v1.0.0 (2024-01-01)
    // # Version 1.0.0
    // ## 1.0.0

    for line in content.lines() {
        let trimmed = line.trim();

        // Check if this is a version header
        if let Some(header_info) = parse_version_header(trimmed) {
            // Save previous entry if exists
            if let Some(version) = current_version.take() {
                if !current_changes.is_empty() {
                    entries.push(ChangelogEntry {
                        version,
                        date: current_date.take(),
                        changes: current_changes.clone(),
                    });
                    current_changes.clear();
                }
            }

            current_version = Some(header_info.0);
            current_date = header_info.1;
        } else if current_version.is_some() {
            // Collect changes (list items)
            if trimmed.starts_with("- ") || trimmed.starts_with("* ") || trimmed.starts_with("• ") {
                let change = trimmed[2..].trim().to_string();
                if !change.is_empty() {
                    current_changes.push(change);
                }
            }
        }

        // Limit to 5 versions
        if entries.len() >= 5 {
            break;
        }
    }

    // Don't forget the last entry
    if let Some(version) = current_version {
        if !current_changes.is_empty() && entries.len() < 5 {
            entries.push(ChangelogEntry {
                version,
                date: current_date,
                changes: current_changes,
            });
        }
    }

    entries
}

/// Parse a version header line, returning (version, optional date)
fn parse_version_header(line: &str) -> Option<(String, Option<String>)> {
    // Skip non-header lines (## starts with # so only need to check #)
    if !line.starts_with('#') {
        return None;
    }

    let content = line.trim_start_matches('#').trim();

    // Skip "Changelog" or "Change Log" headers
    let lower = content.to_lowercase();
    if lower == "changelog" || lower == "change log" || lower.starts_with("changelog") && !lower.contains(char::is_numeric) {
        return None;
    }

    // Try to extract version number
    // Patterns: [1.0.0], v1.0.0, Version 1.0.0, 1.0.0

    let mut version: Option<String> = None;
    let mut date: Option<String> = None;

    // Look for bracketed version [1.0.0]
    if let Some(start) = content.find('[') {
        if let Some(end) = content[start..].find(']') {
            let v = &content[start + 1..start + end];
            if !v.is_empty() && v.chars().any(|c| c.is_numeric()) {
                version = Some(v.to_string());
            }
        }
    }

    // Look for v-prefixed or plain version
    if version.is_none() {
        let parts: Vec<&str> = content.split_whitespace().collect();
        for part in &parts {
            let p = part.trim_start_matches('v').trim_start_matches('V');
            // Check if it looks like a version number (contains digits and dots)
            if p.chars().any(|c| c.is_numeric()) && p.chars().any(|c| c == '.') {
                version = Some(part.to_string());
                break;
            }
        }
    }

    // Look for date patterns: YYYY-MM-DD, (YYYY-MM-DD), YYYY/MM/DD
    // Don't split on '-' as it would break dates like 2024-01-15
    for part in content.split(|c: char| c == ' ' || c == '(' || c == ')') {
        let trimmed = part.trim();
        if trimmed.len() == 10 && trimmed.chars().filter(|&c| c == '-' || c == '/').count() == 2 {
            if trimmed.chars().filter(|c| c.is_numeric()).count() == 8 {
                date = Some(trimmed.to_string());
                break;
            }
        }
    }

    version.map(|v| (v, date))
}

// ============================================================================
// Update Check Commands (Phase 18)
// ============================================================================

/// The GitHub repository to check for updates
const UPDATE_REPO_OWNER: &str = "Wayne-Hewitt";
const UPDATE_REPO_NAME: &str = "RepoBar";

/// Check for updates from GitHub releases
#[tauri::command]
pub async fn check_for_updates(app: AppHandle) -> Result<UpdateInfo, RepoBarError> {
    // Get current app version
    let current_version = app.package_info().version.to_string();

    #[cfg(target_os = "windows")]
    {
        // Try to fetch latest release from GitHub
        let url = format!(
            "https://api.github.com/repos/{}/{}/releases/latest",
            UPDATE_REPO_OWNER, UPDATE_REPO_NAME
        );

        let client = reqwest::Client::new();
        let response = client
            .get(&url)
            .header("User-Agent", "RepoBar")
            .header("Accept", "application/vnd.github+json")
            .send()
            .await
            .map_err(|e| RepoBarError::NetworkError { message: e.to_string() })?;

        if !response.status().is_success() {
            // No releases found or error - return no update available
            return Ok(UpdateInfo {
                update_available: false,
                current_version,
                latest_version: None,
                release_url: None,
                release_notes: None,
                published_at: None,
            });
        }

        let release: GitHubRelease = response
            .json()
            .await
            .map_err(|e| RepoBarError::ParseError { message: e.to_string() })?;

        // Skip drafts and prereleases
        if release.draft || release.prerelease {
            return Ok(UpdateInfo {
                update_available: false,
                current_version,
                latest_version: None,
                release_url: None,
                release_notes: None,
                published_at: None,
            });
        }

        // Parse version from tag (remove 'v' prefix if present)
        let latest_version = release.tag_name.trim_start_matches('v').to_string();

        // Compare versions
        let update_available = compare_versions(&current_version, &latest_version);

        Ok(UpdateInfo {
            update_available,
            current_version,
            latest_version: Some(latest_version),
            release_url: Some(release.html_url),
            release_notes: release.body,
            published_at: release.published_at,
        })
    }

    #[cfg(not(target_os = "windows"))]
    Ok(UpdateInfo {
        update_available: false,
        current_version,
        latest_version: None,
        release_url: None,
        release_notes: None,
        published_at: None,
    })
}

/// Compare two semantic version strings
/// Returns true if latest is newer than current
fn compare_versions(current: &str, latest: &str) -> bool {
    let parse_version = |s: &str| -> Vec<u32> {
        s.split('.')
            .filter_map(|part| part.parse::<u32>().ok())
            .collect()
    };

    let current_parts = parse_version(current);
    let latest_parts = parse_version(latest);

    // Compare each part
    for i in 0..std::cmp::max(current_parts.len(), latest_parts.len()) {
        let curr = current_parts.get(i).copied().unwrap_or(0);
        let lat = latest_parts.get(i).copied().unwrap_or(0);

        if lat > curr {
            return true;
        } else if lat < curr {
            return false;
        }
    }

    false // Versions are equal
}

// ============================================================================
// Issue Detail Commands (Phase 20)
// ============================================================================

/// Get full issue detail with comments
#[tauri::command]
pub async fn get_issue_detail(
    app: AppHandle,
    owner: String,
    repo: String,
    issue_number: i64,
) -> Result<IssueDetail, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    // First get the issue detail
    let issue: GitHubIssueDetailResponse = run_cli_json(
        &app,
        &[
            "api",
            &format!("repos/{}/{}/issues/{}", owner, repo, issue_number),
        ],
    )
    .await?;

    // Then get the comments
    let comments: Vec<IssueComment> = run_cli_json(
        &app,
        &[
            "api",
            &format!("repos/{}/{}/issues/{}/comments", owner, repo, issue_number),
            "--paginate",
        ],
    )
    .await
    .unwrap_or_default();

    Ok(IssueDetail {
        id: issue.id,
        number: issue.number,
        title: issue.title,
        body: issue.body,
        state: issue.state,
        html_url: issue.html_url,
        created_at: issue.created_at,
        updated_at: issue.updated_at,
        closed_at: issue.closed_at,
        user: issue.user,
        labels: issue.labels.unwrap_or_default(),
        assignees: issue.assignees.unwrap_or_default(),
        comments_count: issue.comments.unwrap_or(0),
        comments,
    })
}

/// Add a comment to an issue
#[tauri::command]
pub async fn add_issue_comment(
    app: AppHandle,
    owner: String,
    repo: String,
    issue_number: i64,
    body: String,
) -> Result<IssueActionResult, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    if body.trim().is_empty() {
        return Err(RepoBarError::InvalidInput {
            message: "Comment body cannot be empty".to_string(),
        });
    }

    let result = run_cli(
        &app,
        &[
            "issue",
            "comment",
            &issue_number.to_string(),
            "--repo",
            &format!("{}/{}", owner, repo),
            "--body",
            &body,
        ],
    )
    .await;

    match result {
        Ok(_) => Ok(IssueActionResult {
            success: true,
            message: "Comment added successfully".to_string(),
        }),
        Err(e) => Ok(IssueActionResult {
            success: false,
            message: format!("Failed to add comment: {}", e),
        }),
    }
}

/// Close an issue
#[tauri::command]
pub async fn close_issue(
    app: AppHandle,
    owner: String,
    repo: String,
    issue_number: i64,
) -> Result<IssueActionResult, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    let result = run_cli(
        &app,
        &[
            "issue",
            "close",
            &issue_number.to_string(),
            "--repo",
            &format!("{}/{}", owner, repo),
        ],
    )
    .await;

    match result {
        Ok(_) => Ok(IssueActionResult {
            success: true,
            message: "Issue closed successfully".to_string(),
        }),
        Err(e) => Ok(IssueActionResult {
            success: false,
            message: format!("Failed to close issue: {}", e),
        }),
    }
}

/// Reopen an issue
#[tauri::command]
pub async fn reopen_issue(
    app: AppHandle,
    owner: String,
    repo: String,
    issue_number: i64,
) -> Result<IssueActionResult, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    let result = run_cli(
        &app,
        &[
            "issue",
            "reopen",
            &issue_number.to_string(),
            "--repo",
            &format!("{}/{}", owner, repo),
        ],
    )
    .await;

    match result {
        Ok(_) => Ok(IssueActionResult {
            success: true,
            message: "Issue reopened successfully".to_string(),
        }),
        Err(e) => Ok(IssueActionResult {
            success: false,
            message: format!("Failed to reopen issue: {}", e),
        }),
    }
}

// ============================================================================
// PR Detail Commands (Phase 21)
// ============================================================================

/// Get full PR detail with reviews and comments
#[tauri::command]
pub async fn get_pr_detail(
    app: AppHandle,
    owner: String,
    repo: String,
    pr_number: i64,
) -> Result<PRDetail, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    // Get the PR detail
    let pr: GitHubPRDetailResponse = run_cli_json(
        &app,
        &[
            "api",
            &format!("repos/{}/{}/pulls/{}", owner, repo, pr_number),
        ],
    )
    .await?;

    // Get reviews
    let reviews: Vec<PRReview> = run_cli_json(
        &app,
        &[
            "api",
            &format!("repos/{}/{}/pulls/{}/reviews", owner, repo, pr_number),
        ],
    )
    .await
    .unwrap_or_default();

    // Get comments (issue comments on the PR)
    let comments: Vec<PRComment> = run_cli_json(
        &app,
        &[
            "api",
            &format!("repos/{}/{}/issues/{}/comments", owner, repo, pr_number),
        ],
    )
    .await
    .unwrap_or_default();

    // Get check runs for the PR head commit
    let checks_summary = if let Some(ref head) = pr.head {
        get_pr_checks_summary(&app, &owner, &repo, &head.sha).await
    } else {
        PRChecksSummary {
            total: 0,
            passing: 0,
            failing: 0,
            pending: 0,
        }
    };

    Ok(PRDetail {
        id: pr.id,
        number: pr.number,
        title: pr.title,
        body: pr.body,
        state: pr.state,
        html_url: pr.html_url,
        created_at: pr.created_at,
        updated_at: pr.updated_at,
        closed_at: pr.closed_at,
        merged_at: pr.merged_at,
        user: pr.user,
        labels: pr.labels.unwrap_or_default(),
        assignees: pr.assignees.unwrap_or_default(),
        head: pr.head,
        base: pr.base,
        draft: pr.draft.unwrap_or(false),
        mergeable: pr.mergeable,
        mergeable_state: pr.mergeable_state,
        merged: pr.merged.unwrap_or(false),
        additions: pr.additions,
        deletions: pr.deletions,
        changed_files: pr.changed_files,
        comments_count: pr.comments.unwrap_or(0),
        review_comments_count: pr.review_comments.unwrap_or(0),
        reviews,
        comments,
        checks_summary,
    })
}

/// Helper to get check runs summary for a commit
async fn get_pr_checks_summary(
    app: &AppHandle,
    owner: &str,
    repo: &str,
    sha: &str,
) -> PRChecksSummary {
    #[derive(Deserialize)]
    struct CheckRunsResponse {
        total_count: i64,
        check_runs: Vec<PRCheckRun>,
    }

    let response: Result<CheckRunsResponse, _> = run_cli_json(
        app,
        &[
            "api",
            &format!("repos/{}/{}/commits/{}/check-runs", owner, repo, sha),
        ],
    )
    .await;

    match response {
        Ok(data) => {
            let mut passing = 0;
            let mut failing = 0;
            let mut pending = 0;

            for run in &data.check_runs {
                match run.conclusion.as_deref() {
                    Some("success") | Some("neutral") | Some("skipped") => passing += 1,
                    Some("failure") | Some("cancelled") | Some("timed_out") | Some("action_required") => failing += 1,
                    _ => pending += 1,
                }
            }

            PRChecksSummary {
                total: data.total_count,
                passing,
                failing,
                pending,
            }
        }
        Err(_) => PRChecksSummary {
            total: 0,
            passing: 0,
            failing: 0,
            pending: 0,
        },
    }
}

/// Add a comment to a PR
#[tauri::command]
pub async fn add_pr_comment(
    app: AppHandle,
    owner: String,
    repo: String,
    pr_number: i64,
    body: String,
) -> Result<PRActionResult, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    if body.trim().is_empty() {
        return Err(RepoBarError::InvalidInput {
            message: "Comment body cannot be empty".to_string(),
        });
    }

    let result = run_cli(
        &app,
        &[
            "pr",
            "comment",
            &pr_number.to_string(),
            "--repo",
            &format!("{}/{}", owner, repo),
            "--body",
            &body,
        ],
    )
    .await;

    match result {
        Ok(_) => Ok(PRActionResult {
            success: true,
            message: "Comment added successfully".to_string(),
        }),
        Err(e) => Ok(PRActionResult {
            success: false,
            message: format!("Failed to add comment: {}", e),
        }),
    }
}

/// Merge a PR
#[tauri::command]
pub async fn merge_pr(
    app: AppHandle,
    owner: String,
    repo: String,
    pr_number: i64,
    merge_method: String,  // "merge", "squash", "rebase"
) -> Result<PRActionResult, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    let method_flag = match merge_method.as_str() {
        "squash" => "--squash",
        "rebase" => "--rebase",
        _ => "--merge",
    };

    let result = run_cli(
        &app,
        &[
            "pr",
            "merge",
            &pr_number.to_string(),
            "--repo",
            &format!("{}/{}", owner, repo),
            method_flag,
        ],
    )
    .await;

    match result {
        Ok(_) => Ok(PRActionResult {
            success: true,
            message: format!("PR merged successfully using {}", merge_method),
        }),
        Err(e) => Ok(PRActionResult {
            success: false,
            message: format!("Failed to merge PR: {}", e),
        }),
    }
}

/// Close a PR without merging
#[tauri::command]
pub async fn close_pr(
    app: AppHandle,
    owner: String,
    repo: String,
    pr_number: i64,
) -> Result<PRActionResult, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    let result = run_cli(
        &app,
        &[
            "pr",
            "close",
            &pr_number.to_string(),
            "--repo",
            &format!("{}/{}", owner, repo),
        ],
    )
    .await;

    match result {
        Ok(_) => Ok(PRActionResult {
            success: true,
            message: "PR closed successfully".to_string(),
        }),
        Err(e) => Ok(PRActionResult {
            success: false,
            message: format!("Failed to close PR: {}", e),
        }),
    }
}

/// Reopen a closed PR
#[tauri::command]
pub async fn reopen_pr(
    app: AppHandle,
    owner: String,
    repo: String,
    pr_number: i64,
) -> Result<PRActionResult, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    let result = run_cli(
        &app,
        &[
            "pr",
            "reopen",
            &pr_number.to_string(),
            "--repo",
            &format!("{}/{}", owner, repo),
        ],
    )
    .await;

    match result {
        Ok(_) => Ok(PRActionResult {
            success: true,
            message: "PR reopened successfully".to_string(),
        }),
        Err(e) => Ok(PRActionResult {
            success: false,
            message: format!("Failed to reopen PR: {}", e),
        }),
    }
}

/// Approve a PR
#[tauri::command]
pub async fn approve_pr(
    app: AppHandle,
    owner: String,
    repo: String,
    pr_number: i64,
    body: Option<String>,
) -> Result<PRActionResult, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    // Create owned strings to avoid temporary borrow issues
    let pr_num_str = pr_number.to_string();
    let repo_path = format!("{}/{}", owner, repo);
    let body_owned = body.unwrap_or_default();

    let mut args = vec![
        "pr",
        "review",
        &pr_num_str,
        "--repo",
        &repo_path,
        "--approve",
    ];

    // Add body if provided
    if !body_owned.is_empty() {
        args.push("--body");
        args.push(&body_owned);
    }

    let result = run_cli(&app, &args).await;

    match result {
        Ok(_) => Ok(PRActionResult {
            success: true,
            message: "PR approved successfully".to_string(),
        }),
        Err(e) => Ok(PRActionResult {
            success: false,
            message: format!("Failed to approve PR: {}", e),
        }),
    }
}

/// Request changes on a PR
#[tauri::command]
pub async fn request_changes_pr(
    app: AppHandle,
    owner: String,
    repo: String,
    pr_number: i64,
    body: String,
) -> Result<PRActionResult, RepoBarError> {
    validate_repo_identifier(&owner, "owner")?;
    validate_repo_identifier(&repo, "repo")?;

    if body.trim().is_empty() {
        return Err(RepoBarError::InvalidInput {
            message: "Review body cannot be empty when requesting changes".to_string(),
        });
    }

    let result = run_cli(
        &app,
        &[
            "pr",
            "review",
            &pr_number.to_string(),
            "--repo",
            &format!("{}/{}", owner, repo),
            "--request-changes",
            "--body",
            &body,
        ],
    )
    .await;

    match result {
        Ok(_) => Ok(PRActionResult {
            success: true,
            message: "Changes requested successfully".to_string(),
        }),
        Err(e) => Ok(PRActionResult {
            success: false,
            message: format!("Failed to request changes: {}", e),
        }),
    }
}

// ============================================================================
// NOTIFICATION COMMANDS
// ============================================================================

/// Get GitHub notifications
#[tauri::command]
pub async fn get_notifications_simple(all: bool) -> Result<Vec<GitHubNotification>, RepoBarError> {
    let endpoint = if all {
        "notifications?all=true&per_page=50"
    } else {
        "notifications?per_page=50"
    };

    let output = gh_command()
        .args(["api", endpoint])
        .output()
        .await
        .map_err(|e| RepoBarError::SystemError {
            message: format!("Failed to run gh CLI: {}", e),
        })?;

    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        return Err(RepoBarError::SystemError {
            message: format!("Failed to get notifications: {}", stderr),
        });
    }

    let stdout = String::from_utf8_lossy(&output.stdout);
    let notifications: Vec<GitHubNotification> = serde_json::from_str(&stdout)
        .map_err(|e| RepoBarError::SystemError {
            message: format!("Failed to parse notifications: {}", e),
        })?;

    Ok(notifications)
}

/// Validate notification ID (GitHub notification IDs are numeric)
fn validate_notification_id(id: &str) -> Result<(), RepoBarError> {
    if id.is_empty() || !id.chars().all(|c| c.is_ascii_digit()) {
        return Err(RepoBarError::InvalidInput {
            message: "Invalid notification ID: must be numeric".to_string(),
        });
    }
    Ok(())
}

/// Mark a notification as read
#[tauri::command]
pub async fn mark_notification_read(notification_id: String) -> Result<NotificationActionResult, RepoBarError> {
    validate_notification_id(&notification_id)?;

    let output = gh_command()
        .args([
            "api",
            "-X", "PATCH",
            &format!("notifications/threads/{}", notification_id),
        ])
        .output()
        .await
        .map_err(|e| RepoBarError::SystemError {
            message: format!("Failed to run gh CLI: {}", e),
        })?;

    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        return Ok(NotificationActionResult {
            success: false,
            message: format!("Failed to mark notification as read: {}", stderr),
        });
    }

    Ok(NotificationActionResult {
        success: true,
        message: "Notification marked as read".to_string(),
    })
}

/// Mark all notifications as read
#[tauri::command]
pub async fn mark_all_notifications_read() -> Result<NotificationActionResult, RepoBarError> {
    // GitHub API requires a PUT request to /notifications with last_read_at
    let output = gh_command()
        .args([
            "api",
            "-X", "PUT",
            "notifications",
            "-f", "read=true",
        ])
        .output()
        .await
        .map_err(|e| RepoBarError::SystemError {
            message: format!("Failed to run gh CLI: {}", e),
        })?;

    // GitHub returns 202 Accepted or 205 Reset Content for this endpoint
    // gh CLI considers these as success
    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr);
        return Ok(NotificationActionResult {
            success: false,
            message: format!("Failed to mark all notifications as read: {}", stderr),
        });
    }

    Ok(NotificationActionResult {
        success: true,
        message: "All notifications marked as read".to_string(),
    })
}
