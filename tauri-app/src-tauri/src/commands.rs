use tauri::AppHandle;

use crate::cli::{resolve_cli_path, run_cli, run_cli_json};
use crate::error::RepoBarError;
use crate::models::{AuthStatus, HealthStatus, Repository, User};

/// Get list of repositories
#[tauri::command]
pub async fn get_repos(app: AppHandle, limit: u32) -> Result<Vec<Repository>, RepoBarError> {
    let limit_str = limit.to_string();
    run_cli_json(&app, &["repos", "--json", "--limit", &limit_str]).await
}

/// Get current user info
#[tauri::command]
pub async fn get_user(app: AppHandle) -> Result<User, RepoBarError> {
    run_cli_json(&app, &["user", "--json"]).await
}

/// Check authentication status
#[tauri::command]
pub async fn check_auth(app: AppHandle) -> Result<AuthStatus, RepoBarError> {
    // Try to get user info - if it succeeds, we're authenticated
    match run_cli(&app, &["user", "--json"]).await {
        Ok(output) => {
            // Try to parse user info for username
            let user: Result<User, _> = serde_json::from_str(&output);
            Ok(AuthStatus {
                authenticated: true,
                username: user.ok().map(|u| u.login),
                source: None, // Let the CLI determine the source
            })
        }
        Err(RepoBarError::AuthRequired { .. }) => Ok(AuthStatus {
            authenticated: false,
            username: None,
            source: None,
        }),
        Err(e) => Err(e),
    }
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

/// Open setup wizard (opens terminal with repobar setup)
#[tauri::command]
pub async fn open_setup(app: AppHandle) -> Result<(), RepoBarError> {
    let cli_path = resolve_cli_path(&app)?;

    #[cfg(target_os = "windows")]
    {
        use std::process::Command;

        let cli_path_str = cli_path.to_str().ok_or_else(|| RepoBarError::SystemError {
            message: "CLI path contains invalid UTF-8 characters".to_string(),
        })?;

        Command::new("cmd")
            .args(["/c", "start", "cmd", "/k", cli_path_str, "setup"])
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
