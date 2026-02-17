use std::path::PathBuf;
use std::time::Duration;
use tauri::Manager;
use tokio::process::Command;
use tokio::time::timeout;

#[cfg(windows)]
use std::os::windows::process::CommandExt;

use crate::error::{parse_cli_error, RepoBarError};

// Windows: CREATE_NO_WINDOW flag to hide console
#[cfg(windows)]
const CREATE_NO_WINDOW: u32 = 0x08000000;

const CLI_TIMEOUT_SECS: u64 = 30;

/// Resolve the path to the bundled CLI executable
pub fn resolve_cli_path(app: &tauri::AppHandle) -> Result<PathBuf, RepoBarError> {
    // In development, use the resources directory
    // In production, the CLI is bundled with the app
    let resource_path = app
        .path()
        .resource_dir()
        .map_err(|e| RepoBarError::CliNotFound {
            path: format!("Failed to get resource dir: {}", e),
        })?;

    let cli_path = resource_path.join("resources").join("repobar.exe");

    if !cli_path.exists() {
        // Try development path
        let dev_path = std::env::current_exe()
            .ok()
            .and_then(|p| p.parent().map(|p| p.to_path_buf()))
            .map(|p| p.join("resources").join("repobar.exe"));

        if let Some(dev) = dev_path {
            if dev.exists() {
                return Ok(dev);
            }
        }

        return Err(RepoBarError::CliNotFound {
            path: cli_path.display().to_string(),
        });
    }

    // Verify required Swift runtime DLLs are present (Windows only)
    #[cfg(windows)]
    {
        let resources_dir = cli_path.parent().unwrap_or(&resource_path);
        let required_dlls = [
            "swiftCore.dll",
            "swift_Concurrency.dll",
            "swiftWinSDK.dll",
        ];

        let mut missing = Vec::new();
        for dll in &required_dlls {
            if !resources_dir.join(dll).exists() {
                missing.push(*dll);
            }
        }

        if !missing.is_empty() {
            log::warn!(
                "Missing Swift runtime DLLs in {}: {:?}",
                resources_dir.display(),
                missing
            );
            // Don't fail here - let the execution attempt proceed
            // The OS will show the proper DLL error dialog if they're truly missing
        }
    }

    Ok(cli_path)
}

/// Run the CLI with the given arguments and return stdout
pub async fn run_cli(app: &tauri::AppHandle, args: &[&str]) -> Result<String, RepoBarError> {
    let cli_path = resolve_cli_path(app)?;

    let mut cmd = Command::new(&cli_path);
    cmd.args(args);

    // Hide console window on Windows to prevent flashing
    #[cfg(windows)]
    cmd.creation_flags(CREATE_NO_WINDOW);

    let output = timeout(Duration::from_secs(CLI_TIMEOUT_SECS), cmd.output())
        .await
        .map_err(|_| RepoBarError::CliTimeout {
            timeout_secs: CLI_TIMEOUT_SECS,
        })?
        .map_err(|e| {
            let error_msg = e.to_string();
            // Check for common DLL loading errors
            #[cfg(windows)]
            if error_msg.contains("0x") || error_msg.to_lowercase().contains("dll") {
                return RepoBarError::CliCrashed {
                    exit_code: -1,
                    stderr: format!(
                        "Failed to start repobar.exe. Missing Swift runtime DLLs? \
                        Ensure swiftCore.dll, swift_Concurrency.dll, and swiftWinSDK.dll \
                        are in the same folder as repobar.exe. Original error: {}",
                        error_msg
                    ),
                };
            }
            RepoBarError::CliCrashed {
                exit_code: -1,
                stderr: error_msg,
            }
        })?;

    if !output.status.success() {
        let stderr = String::from_utf8_lossy(&output.stderr).to_string();
        return Err(parse_cli_error(&stderr, output.status.code()));
    }

    let stdout = String::from_utf8_lossy(&output.stdout).to_string();
    Ok(stdout)
}

/// Run CLI and parse JSON output
pub async fn run_cli_json<T: serde::de::DeserializeOwned>(
    app: &tauri::AppHandle,
    args: &[&str],
) -> Result<T, RepoBarError> {
    let output = run_cli(app, args).await?;

    serde_json::from_str(&output).map_err(|e| RepoBarError::ParseError {
        message: format!("Failed to parse JSON: {}", e),
    })
}
