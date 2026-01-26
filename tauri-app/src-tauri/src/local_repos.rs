//! Local repository detection and git status operations
//!
//! This module handles:
//! - Scanning directories for local git repositories
//! - Matching local repos to GitHub repos by remote URL
//! - Getting git status (branch, ahead/behind, dirty files)

use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

#[cfg(target_os = "windows")]
use std::os::windows::process::CommandExt;

#[cfg(target_os = "windows")]
const CREATE_NO_WINDOW: u32 = 0x08000000;

/// Sync state of a local repository
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "snake_case")]
pub enum SyncState {
    /// Fully synced with upstream
    Synced,
    /// Local is ahead of upstream
    Ahead,
    /// Local is behind upstream
    Behind,
    /// Local has diverged from upstream (both ahead and behind)
    Diverged,
    /// Working directory has uncommitted changes
    Dirty,
    /// Unable to determine state
    Unknown,
}

/// Status of a local git repository
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LocalRepoStatus {
    /// Full path to the repository
    pub path: String,
    /// Current branch name
    pub branch: String,
    /// Upstream branch (if tracking)
    pub upstream_branch: Option<String>,
    /// Current sync state
    pub sync_state: SyncState,
    /// Number of commits ahead of upstream
    pub ahead: i32,
    /// Number of commits behind upstream
    pub behind: i32,
    /// Summary of sync state (e.g., "2 ahead, 1 behind")
    pub sync_detail: String,
    /// List of dirty (modified/staged/untracked) files
    pub dirty_files: Vec<String>,
    /// Dirty file counts by type
    pub dirty_counts: Option<DirtyCounts>,
    /// Whether the working directory is clean
    pub is_clean: bool,
    /// GitHub remote URL (if found)
    pub github_remote: Option<String>,
    /// Matched GitHub repo full name (owner/repo)
    pub github_repo_name: Option<String>,
}

/// Counts of dirty files by type
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DirtyCounts {
    pub modified: i32,
    pub staged: i32,
    pub untracked: i32,
}

impl DirtyCounts {
    pub fn summary(&self) -> String {
        let mut parts = Vec::new();
        if self.modified > 0 {
            parts.push(format!("{}M", self.modified));
        }
        if self.staged > 0 {
            parts.push(format!("{}S", self.staged));
        }
        if self.untracked > 0 {
            parts.push(format!("{}?", self.untracked));
        }
        parts.join(" ")
    }
}

/// Result of scanning for local repositories
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LocalRepoScanResult {
    /// Map of GitHub repo full_name -> LocalRepoStatus
    pub repos: HashMap<String, LocalRepoStatus>,
    /// Directories that were scanned
    pub scanned_dirs: Vec<String>,
    /// Any errors encountered during scanning
    pub errors: Vec<String>,
}

/// Run a git command in a directory
fn run_git_command(repo_path: &Path, args: &[&str]) -> Result<String, String> {
    let mut cmd = Command::new("git");
    cmd.args(args).current_dir(repo_path);

    #[cfg(target_os = "windows")]
    cmd.creation_flags(CREATE_NO_WINDOW);

    let output = cmd.output().map_err(|e| format!("Failed to run git: {}", e))?;

    if output.status.success() {
        Ok(String::from_utf8_lossy(&output.stdout).trim().to_string())
    } else {
        Err(String::from_utf8_lossy(&output.stderr).trim().to_string())
    }
}

/// Get the current branch name
fn get_current_branch(repo_path: &Path) -> Result<String, String> {
    run_git_command(repo_path, &["rev-parse", "--abbrev-ref", "HEAD"])
}

/// Get the upstream branch for the current branch
fn get_upstream_branch(repo_path: &Path) -> Option<String> {
    run_git_command(repo_path, &["rev-parse", "--abbrev-ref", "@{upstream}"])
        .ok()
        .filter(|s| !s.is_empty())
}

/// Get ahead/behind counts relative to upstream
fn get_ahead_behind(repo_path: &Path) -> (i32, i32) {
    let result = run_git_command(repo_path, &["rev-list", "--left-right", "--count", "HEAD...@{upstream}"]);

    match result {
        Ok(output) => {
            let parts: Vec<&str> = output.split_whitespace().collect();
            if parts.len() == 2 {
                let ahead = parts[0].parse().unwrap_or(0);
                let behind = parts[1].parse().unwrap_or(0);
                (ahead, behind)
            } else {
                (0, 0)
            }
        }
        Err(_) => (0, 0),
    }
}

/// Get list of dirty files with status
fn get_dirty_files(repo_path: &Path) -> (Vec<String>, DirtyCounts) {
    let result = run_git_command(repo_path, &["status", "--porcelain"]);

    match result {
        Ok(output) => {
            let mut files = Vec::new();
            let mut modified = 0;
            let mut staged = 0;
            let mut untracked = 0;

            for line in output.lines() {
                if line.len() < 3 {
                    continue;
                }

                let status = &line[0..2];
                let file = line[3..].to_string();

                // Count by status type
                match status.chars().next() {
                    Some('M') | Some('A') | Some('D') | Some('R') | Some('C') => staged += 1,
                    Some('?') => untracked += 1,
                    _ => {}
                }
                match status.chars().nth(1) {
                    Some('M') | Some('D') => modified += 1,
                    _ => {}
                }

                files.push(file);
            }

            let counts = DirtyCounts { modified, staged, untracked };
            (files, counts)
        }
        Err(_) => (Vec::new(), DirtyCounts { modified: 0, staged: 0, untracked: 0 }),
    }
}

/// Get the GitHub remote URL from a repository
fn get_github_remote(repo_path: &Path) -> Option<String> {
    // Try origin first, then other remotes
    let remotes = ["origin", "upstream", "github"];

    for remote in remotes {
        if let Ok(url) = run_git_command(repo_path, &["remote", "get-url", remote]) {
            if url.contains("github.com") {
                return Some(url);
            }
        }
    }

    // Try listing all remotes
    if let Ok(output) = run_git_command(repo_path, &["remote", "-v"]) {
        for line in output.lines() {
            if line.contains("github.com") && line.contains("(fetch)") {
                let parts: Vec<&str> = line.split_whitespace().collect();
                if parts.len() >= 2 {
                    return Some(parts[1].to_string());
                }
            }
        }
    }

    None
}

/// Parse a GitHub URL to extract owner/repo
fn parse_github_repo_name(url: &str) -> Option<String> {
    // Handle various GitHub URL formats:
    // https://github.com/owner/repo.git
    // https://github.com/owner/repo
    // git@github.com:owner/repo.git
    // ssh://git@github.com/owner/repo.git

    let url = url.trim();

    // Remove .git suffix
    let url = url.strip_suffix(".git").unwrap_or(url);

    if url.contains("github.com") {
        // HTTPS format
        if let Some(rest) = url.split("github.com/").nth(1) {
            let parts: Vec<&str> = rest.split('/').collect();
            if parts.len() >= 2 {
                return Some(format!("{}/{}", parts[0], parts[1]));
            }
        }
        // SSH format (git@github.com:owner/repo)
        if let Some(rest) = url.split("github.com:").nth(1) {
            let parts: Vec<&str> = rest.split('/').collect();
            if parts.len() >= 2 {
                return Some(format!("{}/{}", parts[0], parts[1]));
            }
        }
    }

    None
}

/// Check if a directory is a git repository
fn is_git_repo(path: &Path) -> bool {
    path.join(".git").exists()
}

/// Get the status of a single local repository
pub fn get_repo_status(repo_path: &Path) -> Result<LocalRepoStatus, String> {
    if !is_git_repo(repo_path) {
        return Err("Not a git repository".to_string());
    }

    let branch = get_current_branch(repo_path)?;
    let upstream_branch = get_upstream_branch(repo_path);
    let (ahead, behind) = get_ahead_behind(repo_path);
    let (dirty_files, dirty_counts) = get_dirty_files(repo_path);
    let github_remote = get_github_remote(repo_path);
    let github_repo_name = github_remote.as_ref().and_then(|url| parse_github_repo_name(url));

    let is_clean = dirty_files.is_empty();

    // Determine sync state
    let sync_state = if !is_clean {
        SyncState::Dirty
    } else if upstream_branch.is_none() {
        SyncState::Unknown
    } else if ahead > 0 && behind > 0 {
        SyncState::Diverged
    } else if ahead > 0 {
        SyncState::Ahead
    } else if behind > 0 {
        SyncState::Behind
    } else {
        SyncState::Synced
    };

    // Build sync detail string
    let sync_detail = if upstream_branch.is_none() {
        "No upstream".to_string()
    } else if ahead == 0 && behind == 0 && is_clean {
        "Up to date".to_string()
    } else {
        let mut parts = Vec::new();
        if ahead > 0 {
            parts.push(format!("{} ahead", ahead));
        }
        if behind > 0 {
            parts.push(format!("{} behind", behind));
        }
        if !is_clean {
            let dirty_summary = dirty_counts.summary();
            if !dirty_summary.is_empty() {
                parts.push(dirty_summary);
            }
        }
        if parts.is_empty() {
            "Up to date".to_string()
        } else {
            parts.join(", ")
        }
    };

    Ok(LocalRepoStatus {
        path: repo_path.to_string_lossy().to_string(),
        branch,
        upstream_branch,
        sync_state,
        ahead,
        behind,
        sync_detail,
        dirty_files,
        dirty_counts: Some(dirty_counts),
        is_clean,
        github_remote,
        github_repo_name,
    })
}

/// Scan a directory for git repositories (non-recursive by default, one level deep)
pub fn scan_directory(dir: &Path, max_depth: usize) -> Vec<PathBuf> {
    let mut repos = Vec::new();
    scan_directory_recursive(dir, max_depth, 0, &mut repos);
    repos
}

fn scan_directory_recursive(dir: &Path, max_depth: usize, current_depth: usize, repos: &mut Vec<PathBuf>) {
    if current_depth > max_depth {
        return;
    }

    // Check if this directory is a git repo
    if is_git_repo(dir) {
        repos.push(dir.to_path_buf());
        return; // Don't scan inside git repos
    }

    // Scan subdirectories
    if let Ok(entries) = fs::read_dir(dir) {
        for entry in entries.filter_map(|e| e.ok()) {
            let path = entry.path();
            if path.is_dir() {
                // Skip hidden directories (except .git which we check above)
                if let Some(name) = path.file_name() {
                    let name_str = name.to_string_lossy();
                    if name_str.starts_with('.') {
                        continue;
                    }
                    // Skip common non-project directories
                    if matches!(name_str.as_ref(), "node_modules" | "target" | "build" | "dist" | ".git" | "__pycache__" | "venv" | ".venv") {
                        continue;
                    }
                }
                scan_directory_recursive(&path, max_depth, current_depth + 1, repos);
            }
        }
    }
}

/// Scan multiple directories and match to GitHub repos
pub fn scan_local_repos(dirs: &[String], github_repos: &[String]) -> LocalRepoScanResult {
    let mut result = LocalRepoScanResult {
        repos: HashMap::new(),
        scanned_dirs: dirs.to_vec(),
        errors: Vec::new(),
    };

    // Create a set of GitHub repo names for quick lookup
    let github_repo_set: std::collections::HashSet<&str> = github_repos.iter().map(|s| s.as_str()).collect();

    for dir in dirs {
        let dir_path = Path::new(dir);
        if !dir_path.exists() {
            result.errors.push(format!("Directory not found: {}", dir));
            continue;
        }

        // Scan for repos (2 levels deep by default)
        let found_repos = scan_directory(dir_path, 2);

        for repo_path in found_repos {
            match get_repo_status(&repo_path) {
                Ok(status) => {
                    // Only include if it matches a GitHub repo we're tracking
                    if let Some(ref repo_name) = status.github_repo_name {
                        if github_repo_set.contains(repo_name.as_str()) {
                            result.repos.insert(repo_name.clone(), status);
                        }
                    }
                }
                Err(e) => {
                    result.errors.push(format!("Error scanning {}: {}", repo_path.display(), e));
                }
            }
        }
    }

    result
}

/// Perform a git fetch in a repository
pub fn git_fetch(repo_path: &Path) -> Result<String, String> {
    run_git_command(repo_path, &["fetch", "--all", "--prune"])
}

/// Perform a git pull in a repository
pub fn git_pull(repo_path: &Path) -> Result<String, String> {
    run_git_command(repo_path, &["pull"])
}

/// Perform a git fetch and pull (sync)
pub fn git_sync(repo_path: &Path) -> Result<String, String> {
    git_fetch(repo_path)?;
    git_pull(repo_path)
}

// ============================================================================
// Advanced Git Operations (Phase 13)
// ============================================================================

/// Information about a local branch
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LocalBranch {
    /// Branch name
    pub name: String,
    /// Whether this is the current branch
    pub is_current: bool,
    /// Upstream tracking branch (if any)
    pub upstream: Option<String>,
    /// Last commit message (abbreviated)
    pub last_commit: Option<String>,
}

/// Information about a git worktree
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Worktree {
    /// Worktree path
    pub path: String,
    /// Branch checked out in this worktree
    pub branch: Option<String>,
    /// Whether this is the main worktree
    pub is_main: bool,
    /// HEAD commit SHA
    pub head: Option<String>,
}

/// List all local branches
pub fn list_branches(repo_path: &Path) -> Result<Vec<LocalBranch>, String> {
    // Get branch list with more info
    let output = run_git_command(
        repo_path,
        &["branch", "-vv", "--format=%(if)%(HEAD)%(then)*%(else) %(end)%(refname:short)|%(upstream:short)|%(subject)"],
    )?;

    let mut branches = Vec::new();

    for line in output.lines() {
        let is_current = line.starts_with('*');
        let line = line.trim_start_matches('*').trim_start_matches(' ');

        let parts: Vec<&str> = line.splitn(3, '|').collect();
        if parts.is_empty() {
            continue;
        }

        let name = parts[0].trim().to_string();
        let upstream = parts.get(1).and_then(|s| {
            let s = s.trim();
            if s.is_empty() { None } else { Some(s.to_string()) }
        });
        let last_commit = parts.get(2).map(|s| {
            let s = s.trim();
            if s.len() > 50 {
                format!("{}...", &s[..47])
            } else {
                s.to_string()
            }
        });

        branches.push(LocalBranch {
            name,
            is_current,
            upstream,
            last_commit,
        });
    }

    Ok(branches)
}

/// Switch to a different branch
pub fn switch_branch(repo_path: &Path, branch_name: &str) -> Result<String, String> {
    run_git_command(repo_path, &["checkout", branch_name])
}

/// Create a new branch and optionally switch to it
pub fn create_branch(repo_path: &Path, branch_name: &str, switch_to: bool) -> Result<String, String> {
    if switch_to {
        run_git_command(repo_path, &["checkout", "-b", branch_name])
    } else {
        run_git_command(repo_path, &["branch", branch_name])
    }
}

/// Check if a git operation (rebase, merge, cherry-pick) is in progress
fn is_operation_in_progress(repo_path: &Path) -> Option<&'static str> {
    let git_dir = repo_path.join(".git");

    if git_dir.join("rebase-merge").exists() || git_dir.join("rebase-apply").exists() {
        return Some("A rebase is already in progress. Complete or abort it first (git rebase --abort).");
    }
    if git_dir.join("MERGE_HEAD").exists() {
        return Some("A merge is already in progress. Complete or abort it first (git merge --abort).");
    }
    if git_dir.join("CHERRY_PICK_HEAD").exists() {
        return Some("A cherry-pick is already in progress. Complete or abort it first (git cherry-pick --abort).");
    }

    None
}

/// Rebase current branch onto upstream
pub fn rebase_upstream(repo_path: &Path) -> Result<String, String> {
    // Check for existing operations
    if let Some(msg) = is_operation_in_progress(repo_path) {
        return Err(msg.to_string());
    }

    // Check for uncommitted changes
    let (dirty_files, _) = get_dirty_files(repo_path);
    if !dirty_files.is_empty() {
        return Err("Cannot rebase with uncommitted changes. Commit or stash your changes first.".to_string());
    }

    // First fetch to ensure we have latest
    git_fetch(repo_path)?;

    // Get the upstream branch
    let upstream = get_upstream_branch(repo_path)
        .ok_or_else(|| "No upstream branch configured".to_string())?;

    // Rebase onto upstream
    let result = run_git_command(repo_path, &["rebase", &upstream]);

    // Check if rebase resulted in conflicts
    if result.is_err() && is_operation_in_progress(repo_path).is_some() {
        // Abort the failed rebase to leave repo in clean state
        let _ = run_git_command(repo_path, &["rebase", "--abort"]);
        return Err("Rebase failed due to conflicts. The rebase has been aborted. Resolve conflicts manually using your terminal.".to_string());
    }

    result
}

/// Hard reset to upstream (destructive - loses local changes)
pub fn hard_reset_upstream(repo_path: &Path) -> Result<String, String> {
    // First fetch to ensure we have latest
    git_fetch(repo_path)?;

    // Get the upstream branch
    let upstream = get_upstream_branch(repo_path)
        .ok_or_else(|| "No upstream branch configured".to_string())?;

    // Hard reset to upstream
    run_git_command(repo_path, &["reset", "--hard", &upstream])
}

/// List all worktrees
pub fn list_worktrees(repo_path: &Path) -> Result<Vec<Worktree>, String> {
    let output = run_git_command(repo_path, &["worktree", "list", "--porcelain"])?;

    let mut worktrees = Vec::new();
    let mut current_worktree: Option<Worktree> = None;
    let mut is_first = true;

    for line in output.lines() {
        if line.starts_with("worktree ") {
            // Save previous worktree
            if let Some(wt) = current_worktree.take() {
                worktrees.push(wt);
            }
            // Start new worktree - first one is the main worktree
            current_worktree = Some(Worktree {
                path: line.strip_prefix("worktree ").unwrap_or("").to_string(),
                branch: None,
                is_main: is_first,
                head: None,
            });
            is_first = false;
        } else if let Some(ref mut wt) = current_worktree {
            if line.starts_with("HEAD ") {
                wt.head = Some(line.strip_prefix("HEAD ").unwrap_or("").to_string());
            } else if line.starts_with("branch ") {
                let branch = line.strip_prefix("branch refs/heads/").unwrap_or(
                    line.strip_prefix("branch ").unwrap_or("")
                );
                wt.branch = Some(branch.to_string());
            }
            // Note: "bare" line indicates a bare repository - we just ignore it
        }
    }

    // Don't forget the last one
    if let Some(wt) = current_worktree {
        worktrees.push(wt);
    }

    Ok(worktrees)
}

/// Create a new worktree
pub fn create_worktree(repo_path: &Path, worktree_path: &str, branch_name: &str, create_branch: bool) -> Result<String, String> {
    if create_branch {
        run_git_command(repo_path, &["worktree", "add", "-b", branch_name, worktree_path])
    } else {
        run_git_command(repo_path, &["worktree", "add", worktree_path, branch_name])
    }
}

/// Remove a worktree
pub fn remove_worktree(repo_path: &Path, worktree_path: &str, force: bool) -> Result<String, String> {
    if force {
        run_git_command(repo_path, &["worktree", "remove", "--force", worktree_path])
    } else {
        run_git_command(repo_path, &["worktree", "remove", worktree_path])
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_parse_github_repo_name() {
        assert_eq!(
            parse_github_repo_name("https://github.com/owner/repo.git"),
            Some("owner/repo".to_string())
        );
        assert_eq!(
            parse_github_repo_name("https://github.com/owner/repo"),
            Some("owner/repo".to_string())
        );
        assert_eq!(
            parse_github_repo_name("git@github.com:owner/repo.git"),
            Some("owner/repo".to_string())
        );
        assert_eq!(
            parse_github_repo_name("ssh://git@github.com/owner/repo.git"),
            Some("owner/repo".to_string())
        );
    }

    #[test]
    fn test_dirty_counts_summary() {
        let counts = DirtyCounts { modified: 2, staged: 1, untracked: 3 };
        assert_eq!(counts.summary(), "2M 1S 3?");

        let clean = DirtyCounts { modified: 0, staged: 0, untracked: 0 };
        assert_eq!(clean.summary(), "");
    }
}
