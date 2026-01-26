use serde::Serialize;

/// Structured error types for CLI operations
#[derive(Debug, Clone, Serialize)]
#[serde(tag = "type", content = "data")]
pub enum RepoBarError {
    /// CLI executable not found in resources
    CliNotFound { path: String },

    /// CLI process crashed or returned non-zero exit code
    CliCrashed { exit_code: i32, stderr: String },

    /// CLI operation timed out
    CliTimeout { timeout_secs: u64 },

    /// GitHub authentication required
    AuthRequired { message: String },

    /// GitHub API rate limit exceeded
    RateLimited { retry_after_secs: u64 },

    /// Network error connecting to GitHub
    NetworkError { message: String },

    /// Failed to parse CLI JSON output
    ParseError { message: String },

    /// Invalid URL provided
    InvalidUrl { url: String, reason: String },

    /// System error (e.g., failed to open URL)
    SystemError { message: String },

    /// Invalid input provided
    InvalidInput { message: String },
}

impl std::fmt::Display for RepoBarError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            RepoBarError::CliNotFound { path } => {
                write!(f, "CLI not found at: {}", path)
            }
            RepoBarError::CliCrashed { exit_code, stderr } => {
                write!(f, "CLI crashed with exit code {}: {}", exit_code, stderr)
            }
            RepoBarError::CliTimeout { timeout_secs } => {
                write!(f, "CLI operation timed out after {} seconds", timeout_secs)
            }
            RepoBarError::AuthRequired { message } => {
                write!(f, "Authentication required: {}", message)
            }
            RepoBarError::RateLimited { retry_after_secs } => {
                write!(f, "Rate limited. Retry after {} seconds", retry_after_secs)
            }
            RepoBarError::NetworkError { message } => {
                write!(f, "Network error: {}", message)
            }
            RepoBarError::ParseError { message } => {
                write!(f, "Failed to parse response: {}", message)
            }
            RepoBarError::InvalidUrl { url, reason } => {
                write!(f, "Invalid URL '{}': {}", url, reason)
            }
            RepoBarError::SystemError { message } => {
                write!(f, "System error: {}", message)
            }
            RepoBarError::InvalidInput { message } => {
                write!(f, "Invalid input: {}", message)
            }
        }
    }
}

impl std::error::Error for RepoBarError {}

/// Parse CLI stderr to determine error type
pub fn parse_cli_error(stderr: &str, exit_code: Option<i32>) -> RepoBarError {
    let stderr_lower = stderr.to_lowercase();

    if stderr_lower.contains("not authenticated") || stderr_lower.contains("authentication") {
        return RepoBarError::AuthRequired {
            message: stderr.trim().to_string(),
        };
    }

    if stderr_lower.contains("rate limit") {
        // Try to extract retry time, default to 60 seconds
        return RepoBarError::RateLimited {
            retry_after_secs: 60,
        };
    }

    if stderr_lower.contains("network") || stderr_lower.contains("connection") {
        return RepoBarError::NetworkError {
            message: stderr.trim().to_string(),
        };
    }

    RepoBarError::CliCrashed {
        exit_code: exit_code.unwrap_or(-1),
        stderr: stderr.trim().to_string(),
    }
}
