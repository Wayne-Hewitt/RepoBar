//! Authentication module for RepoBar
//!
//! Supports two authentication methods:
//! 1. Personal Access Token (PAT) stored in Windows Credential Manager
//! 2. GitHub CLI (gh) fallback

use keyring::Entry;
use reqwest::Client;
use serde::{Deserialize, Serialize};
use std::sync::OnceLock;
use tokio::sync::RwLock;

const KEYRING_SERVICE: &str = "RepoBar";
const KEYRING_PAT_USER: &str = "github-pat";
const KEYRING_HOST_USER: &str = "github-host";
const GITHUB_API_VERSION: &str = "2022-11-28";
const DEFAULT_GITHUB_HOST: &str = "https://api.github.com";

/// GitHub API response for token validation
#[derive(Debug, Deserialize)]
struct TokenUser {
    pub login: String,
}

/// GitHub API response for rate limit (includes scopes in headers)
#[derive(Debug, Deserialize)]
struct RateLimitResponse {
    pub resources: RateLimitResources,
}

#[derive(Debug, Deserialize)]
struct RateLimitResources {
    pub core: RateLimitCore,
}

#[derive(Debug, Deserialize)]
struct RateLimitCore {
    pub limit: i32,
    pub remaining: i32,
}

/// Authentication method being used
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "snake_case")]
pub enum AuthMethod {
    /// Personal Access Token stored in Credential Manager
    Pat,
    /// GitHub CLI (gh)
    GhCli,
    /// Not authenticated
    None,
}

/// Authentication status with details
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AuthInfo {
    pub method: AuthMethod,
    pub username: Option<String>,
    pub scopes: Vec<String>,
    pub github_host: String,
}

/// Cached authentication state
struct AuthState {
    pat: Option<String>,
    host: String,
    client: Client,
}

/// Global authentication state (initialized on first use)
static AUTH_STATE: OnceLock<RwLock<AuthState>> = OnceLock::new();

fn get_auth_state() -> &'static RwLock<AuthState> {
    AUTH_STATE.get_or_init(|| {
        let pat = load_pat_from_keyring();
        let host = load_host_from_keyring().unwrap_or_else(|| DEFAULT_GITHUB_HOST.to_string());
        let client = Client::builder()
            .user_agent("RepoBar/1.0")
            .build()
            .expect("Failed to create HTTP client");

        RwLock::new(AuthState { pat, host, client })
    })
}

/// Load PAT from Windows Credential Manager
fn load_pat_from_keyring() -> Option<String> {
    let entry = Entry::new(KEYRING_SERVICE, KEYRING_PAT_USER).ok()?;
    entry.get_password().ok()
}

/// Load custom GitHub host from keyring
fn load_host_from_keyring() -> Option<String> {
    let entry = Entry::new(KEYRING_SERVICE, KEYRING_HOST_USER).ok()?;
    entry.get_password().ok()
}

/// Store PAT in Windows Credential Manager
pub async fn store_pat(token: &str) -> Result<(), String> {
    let entry = Entry::new(KEYRING_SERVICE, KEYRING_PAT_USER)
        .map_err(|e| format!("Failed to access credential store: {}", e))?;

    entry.set_password(token)
        .map_err(|e| format!("Failed to store token: {}", e))?;

    // Update cached state - await the write lock to ensure consistency
    let state = get_auth_state();
    let mut guard = state.write().await;
    guard.pat = Some(token.to_string());

    Ok(())
}

/// Clear PAT from Windows Credential Manager
pub async fn clear_pat() -> Result<(), String> {
    let entry = Entry::new(KEYRING_SERVICE, KEYRING_PAT_USER)
        .map_err(|e| format!("Failed to access credential store: {}", e))?;

    // Ignore error if credential doesn't exist
    let _ = entry.delete_credential();

    // Update cached state - await the write lock to ensure consistency
    let state = get_auth_state();
    let mut guard = state.write().await;
    guard.pat = None;

    Ok(())
}

/// Store custom GitHub host
pub async fn store_github_host(host: &str) -> Result<(), String> {
    let entry = Entry::new(KEYRING_SERVICE, KEYRING_HOST_USER)
        .map_err(|e| format!("Failed to access credential store: {}", e))?;

    entry.set_password(host)
        .map_err(|e| format!("Failed to store host: {}", e))?;

    // Update cached state - await the write lock to ensure consistency
    let state = get_auth_state();
    let mut guard = state.write().await;
    guard.host = host.to_string();

    Ok(())
}

/// Clear custom GitHub host (reset to default)
pub async fn clear_github_host() -> Result<(), String> {
    let entry = Entry::new(KEYRING_SERVICE, KEYRING_HOST_USER)
        .map_err(|e| format!("Failed to access credential store: {}", e))?;

    let _ = entry.delete_credential();

    // Update cached state to default - await the write lock to ensure consistency
    let state = get_auth_state();
    let mut guard = state.write().await;
    guard.host = DEFAULT_GITHUB_HOST.to_string();

    Ok(())
}

/// Get the current GitHub API host
pub async fn get_github_host() -> String {
    let state = get_auth_state().read().await;
    state.host.clone()
}

/// Check if PAT is configured
pub async fn has_pat() -> bool {
    let state = get_auth_state().read().await;
    state.pat.is_some()
}

/// Get the configured PAT (if any)
pub async fn get_pat() -> Option<String> {
    let state = get_auth_state().read().await;
    state.pat.clone()
}

/// Validate a PAT and return its scopes
pub async fn validate_pat(token: &str) -> Result<(String, Vec<String>), String> {
    let state = get_auth_state().read().await;
    let host = &state.host;

    // Make request to rate_limit endpoint which returns scopes in headers
    let response = state.client
        .get(format!("{}/rate_limit", host))
        .header("Authorization", format!("Bearer {}", token))
        .header("Accept", "application/vnd.github+json")
        .header("X-GitHub-Api-Version", GITHUB_API_VERSION)
        .send()
        .await
        .map_err(|e| format!("Failed to connect to GitHub: {}", e))?;

    if response.status() == 401 {
        return Err("Invalid token".to_string());
    }

    if !response.status().is_success() {
        return Err(format!("GitHub API error: {}", response.status()));
    }

    // Extract scopes from X-OAuth-Scopes header
    let scopes: Vec<String> = response
        .headers()
        .get("x-oauth-scopes")
        .and_then(|v| v.to_str().ok())
        .map(|s| s.split(", ").map(|s| s.trim().to_string()).collect())
        .unwrap_or_default();

    // Now get the username
    drop(response); // Release the response to make another request

    let user_response = state.client
        .get(format!("{}/user", host))
        .header("Authorization", format!("Bearer {}", token))
        .header("Accept", "application/vnd.github+json")
        .header("X-GitHub-Api-Version", GITHUB_API_VERSION)
        .send()
        .await
        .map_err(|e| format!("Failed to get user info: {}", e))?;

    if !user_response.status().is_success() {
        return Err("Failed to get user info".to_string());
    }

    let user: TokenUser = user_response.json().await
        .map_err(|e| format!("Failed to parse user info: {}", e))?;

    Ok((user.login, scopes))
}

/// Get current authentication info
pub async fn get_auth_info() -> AuthInfo {
    let state = get_auth_state().read().await;
    let host = state.host.clone();

    if let Some(ref token) = state.pat {
        // Try to validate PAT
        match validate_pat_internal(&state.client, &host, token).await {
            Ok((username, scopes)) => {
                return AuthInfo {
                    method: AuthMethod::Pat,
                    username: Some(username),
                    scopes,
                    github_host: host,
                };
            }
            Err(_) => {
                // PAT is invalid, but we still report it's configured
                return AuthInfo {
                    method: AuthMethod::Pat,
                    username: None,
                    scopes: vec![],
                    github_host: host,
                };
            }
        }
    }

    // Check gh CLI
    if check_gh_cli_auth().await {
        return AuthInfo {
            method: AuthMethod::GhCli,
            username: None, // We'd need to run gh api user to get this
            scopes: vec![], // gh CLI handles scopes
            github_host: host,
        };
    }

    AuthInfo {
        method: AuthMethod::None,
        username: None,
        scopes: vec![],
        github_host: host,
    }
}

/// Internal PAT validation without lock
async fn validate_pat_internal(client: &Client, host: &str, token: &str) -> Result<(String, Vec<String>), String> {
    let response = client
        .get(format!("{}/rate_limit", host))
        .header("Authorization", format!("Bearer {}", token))
        .header("Accept", "application/vnd.github+json")
        .header("X-GitHub-Api-Version", GITHUB_API_VERSION)
        .send()
        .await
        .map_err(|e| format!("Failed to connect: {}", e))?;

    if response.status() == 401 {
        return Err("Invalid token".to_string());
    }

    let scopes: Vec<String> = response
        .headers()
        .get("x-oauth-scopes")
        .and_then(|v| v.to_str().ok())
        .map(|s| s.split(", ").map(|s| s.trim().to_string()).collect())
        .unwrap_or_default();

    let user_response = client
        .get(format!("{}/user", host))
        .header("Authorization", format!("Bearer {}", token))
        .header("Accept", "application/vnd.github+json")
        .header("X-GitHub-Api-Version", GITHUB_API_VERSION)
        .send()
        .await
        .map_err(|e| format!("Failed to get user: {}", e))?;

    let user: TokenUser = user_response.json().await
        .map_err(|e| format!("Failed to parse user: {}", e))?;

    Ok((user.login, scopes))
}

/// Check if gh CLI is authenticated
async fn check_gh_cli_auth() -> bool {
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        const CREATE_NO_WINDOW: u32 = 0x08000000;

        let output = tokio::process::Command::new("gh")
            .args(["auth", "status"])
            .creation_flags(CREATE_NO_WINDOW)
            .output()
            .await;

        match output {
            Ok(out) => out.status.success(),
            Err(_) => false,
        }
    }

    #[cfg(not(windows))]
    {
        let output = tokio::process::Command::new("gh")
            .args(["auth", "status"])
            .output()
            .await;

        match output {
            Ok(out) => out.status.success(),
            Err(_) => false,
        }
    }
}

/// Make an authenticated GitHub API request
/// Returns the response body as a string
pub async fn github_api_request(endpoint: &str) -> Result<String, String> {
    let state = get_auth_state().read().await;
    let host = &state.host;

    // If we have a PAT, use it directly
    if let Some(ref token) = state.pat {
        let url = if endpoint.starts_with("http") {
            endpoint.to_string()
        } else {
            format!("{}{}", host, endpoint)
        };

        let response = state.client
            .get(&url)
            .header("Authorization", format!("Bearer {}", token))
            .header("Accept", "application/vnd.github+json")
            .header("X-GitHub-Api-Version", GITHUB_API_VERSION)
            .send()
            .await
            .map_err(|e| format!("Request failed: {}", e))?;

        if !response.status().is_success() {
            return Err(format!("GitHub API error: {} - {}", response.status(), endpoint));
        }

        return response.text().await
            .map_err(|e| format!("Failed to read response: {}", e));
    }

    // Fall back to gh CLI
    drop(state); // Release lock before spawning process

    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        const CREATE_NO_WINDOW: u32 = 0x08000000;

        let output = tokio::process::Command::new("gh")
            .args(["api", endpoint])
            .creation_flags(CREATE_NO_WINDOW)
            .output()
            .await
            .map_err(|e| format!("Failed to run gh CLI: {}", e))?;

        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(format!("gh CLI error: {}", stderr));
        }

        Ok(String::from_utf8_lossy(&output.stdout).to_string())
    }

    #[cfg(not(windows))]
    {
        let output = tokio::process::Command::new("gh")
            .args(["api", endpoint])
            .output()
            .await
            .map_err(|e| format!("Failed to run gh CLI: {}", e))?;

        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(format!("gh CLI error: {}", stderr));
        }

        Ok(String::from_utf8_lossy(&output.stdout).to_string())
    }
}

/// Make an authenticated GraphQL request to GitHub
pub async fn github_graphql_request(query: &str, variables: Option<&str>) -> Result<String, String> {
    let state = get_auth_state().read().await;
    let host = &state.host;

    // If we have a PAT, use it directly
    if let Some(ref token) = state.pat {
        let graphql_url = if host.contains("api.github.com") {
            "https://api.github.com/graphql".to_string()
        } else {
            // For GitHub Enterprise, graphql endpoint is at /api/graphql
            format!("{}/graphql", host.trim_end_matches("/api/v3"))
        };

        let body = if let Some(vars) = variables {
            serde_json::json!({
                "query": query,
                "variables": serde_json::from_str::<serde_json::Value>(vars).unwrap_or_default()
            })
        } else {
            serde_json::json!({ "query": query })
        };

        let response = state.client
            .post(&graphql_url)
            .header("Authorization", format!("Bearer {}", token))
            .header("Accept", "application/vnd.github+json")
            .header("X-GitHub-Api-Version", GITHUB_API_VERSION)
            .json(&body)
            .send()
            .await
            .map_err(|e| format!("GraphQL request failed: {}", e))?;

        if !response.status().is_success() {
            return Err(format!("GraphQL error: {}", response.status()));
        }

        return response.text().await
            .map_err(|e| format!("Failed to read GraphQL response: {}", e));
    }

    // Fall back to gh CLI for GraphQL
    drop(state);

    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        const CREATE_NO_WINDOW: u32 = 0x08000000;

        let mut cmd = tokio::process::Command::new("gh");
        cmd.args(["api", "graphql", "-f", &format!("query={}", query)]);

        if let Some(vars) = variables {
            // Parse variables and add them as -f arguments
            if let Ok(vars_obj) = serde_json::from_str::<serde_json::Value>(vars) {
                if let Some(obj) = vars_obj.as_object() {
                    for (key, value) in obj {
                        cmd.args(["-f", &format!("{}={}", key, value)]);
                    }
                }
            }
        }

        cmd.creation_flags(CREATE_NO_WINDOW);

        let output = cmd.output().await
            .map_err(|e| format!("Failed to run gh CLI: {}", e))?;

        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(format!("gh CLI GraphQL error: {}", stderr));
        }

        Ok(String::from_utf8_lossy(&output.stdout).to_string())
    }

    #[cfg(not(windows))]
    {
        let mut cmd = tokio::process::Command::new("gh");
        cmd.args(["api", "graphql", "-f", &format!("query={}", query)]);

        let output = cmd.output().await
            .map_err(|e| format!("Failed to run gh CLI: {}", e))?;

        if !output.status.success() {
            let stderr = String::from_utf8_lossy(&output.stderr);
            return Err(format!("gh CLI GraphQL error: {}", stderr));
        }

        Ok(String::from_utf8_lossy(&output.stdout).to_string())
    }
}

/// Required scopes for full functionality
pub const REQUIRED_SCOPES: &[&str] = &["repo", "read:org"];

/// Check if a scope requirement is satisfied by the given scopes
/// GitHub scope hierarchy: admin:org > write:org > read:org
fn scope_satisfied(required: &str, scopes: &[String]) -> bool {
    scopes.iter().any(|s| {
        s == required ||
        // admin:org includes write:org and read:org
        (s == "admin:org" && (required == "write:org" || required == "read:org")) ||
        // write:org includes read:org
        (s == "write:org" && required == "read:org")
    })
}

/// Check if token has required scopes
pub fn has_required_scopes(scopes: &[String]) -> bool {
    REQUIRED_SCOPES.iter().all(|required| scope_satisfied(required, scopes))
}

/// Get missing scopes
pub fn get_missing_scopes(scopes: &[String]) -> Vec<String> {
    REQUIRED_SCOPES.iter()
        .filter(|required| !scope_satisfied(required, scopes))
        .map(|s| s.to_string())
        .collect()
}
