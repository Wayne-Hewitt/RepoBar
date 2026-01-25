use tauri::AppHandle;

use crate::cli::{resolve_cli_path, run_cli, run_cli_json};
use crate::error::RepoBarError;
use crate::models::{AuthStatus, HealthStatus, Repository, User};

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
        use tokio::process::Command;

        let output = Command::new("gh")
            .args([
                "api", "user/repos",
                "--jq", &format!(
                    "[.[:{}] | .[] | {{name: .name, full_name: .full_name, description: .description, html_url: .html_url, language: .language, stargazers_count: .stargazers_count, pushed_at: .pushed_at, private: .private}}]",
                    limit
                ),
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
        use tokio::process::Command;

        let output = Command::new("gh")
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
        use tokio::process::Command;

        // Check gh auth status
        if let Ok(output) = Command::new("gh")
            .args(["auth", "status"])
            .output()
            .await
        {
            if output.status.success() {
                // gh is authenticated, try to get username
                if let Ok(user_output) = Command::new("gh")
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
