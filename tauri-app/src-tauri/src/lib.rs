mod auth;
mod cli;
mod commands;
mod error;
mod local_repos;
mod models;
mod tray;

use tauri::{
    menu::{Menu, MenuItem, PredefinedMenuItem},
    tray::{MouseButton, MouseButtonState, TrayIconBuilder, TrayIconEvent},
    Emitter, Manager, WindowEvent, PhysicalPosition, PhysicalSize,
};
/// Marker file name for first-run detection
const FIRST_RUN_MARKER: &str = ".repobar_initialized";

/// Check if this is a first run after installation.
/// If the marker file doesn't exist, clear any existing credentials
/// from previous installations and create the marker.
async fn check_first_run(app_handle: &tauri::AppHandle) {
    let app_data_dir = app_handle.path().app_data_dir().ok();
    
    if let Some(data_dir) = app_data_dir {
        let marker_path = data_dir.join(FIRST_RUN_MARKER);
        
        if !marker_path.exists() {
            // First run detected - clear any existing credentials from Windows Credential Manager
            log::info!("First run detected. Clearing any existing credentials...");
            
            // Clear PAT and host from credential manager
            let _ = auth::clear_pat().await;
            let _ = auth::clear_github_host().await;
            
            // Create the data directory if it doesn't exist
            if let Err(e) = std::fs::create_dir_all(&data_dir) {
                log::error!("Failed to create app data directory: {}", e);
            }
            
            // Create the marker file
            if let Err(e) = std::fs::write(&marker_path, "") {
                log::error!("Failed to create first-run marker: {}", e);
            } else {
                log::info!("First-run marker created at: {:?}", marker_path);
            }
        }
    }
}

use commands::{
    add_issue_comment, add_pr_comment, approve_pr, check_auth, check_for_updates, clear_github_host,
    clear_pat_token, close_issue, close_pr, create_branch, create_worktree, get_auth_info, get_branches,
    get_changelog, get_ci_status, get_commits, get_contributions, get_contributors, get_discussions,
    get_issue_detail, get_issues, get_launch_at_login, get_local_repo_status, get_notifications_simple,
    get_pr_counts, get_pr_detail, get_pull_requests, get_releases, get_repos, get_tags, get_traffic_stats,
    get_user, get_user_activity, get_workflow_runs, git_fetch, git_pull, git_sync, hard_reset_upstream,
    health_check, list_local_branches, list_worktrees, logout, mark_all_notifications_read,
    mark_notification_read, merge_pr, open_in_explorer, open_in_terminal, open_setup, open_url,
    rebase_upstream, remove_worktree, reopen_issue, reopen_pr, request_changes_pr, scan_local_repos,
    set_github_host, set_launch_at_login, set_pat_token, switch_branch, validate_pat,
};
use tray::{get_tray_state, set_tray_state, TrayManager};

/// Get the primary monitor's work area and taskbar position
fn get_workarea_info(app: &tauri::AppHandle) -> Option<(PhysicalPosition<i32>, PhysicalSize<u32>, String)> {
    if let Some(monitor) = app.primary_monitor().ok().flatten() {
        let screen_size = monitor.size();
        let screen_pos = monitor.position();

        // Try to detect taskbar position based on work area vs screen size
        // On Windows, we can infer taskbar position from the difference
        // For now, assume bottom taskbar (most common)
        let taskbar_position = "bottom".to_string();

        Some((
            PhysicalPosition::new(screen_pos.x, screen_pos.y),
            PhysicalSize::new(screen_size.width, screen_size.height),
            taskbar_position,
        ))
    } else {
        None
    }
}

/// Position the window near the system tray (bottom-right for Windows)
fn position_window_near_tray(window: &tauri::WebviewWindow) {
    let app = window.app_handle();

    // Get window size
    let window_size = window.outer_size().unwrap_or(PhysicalSize::new(320, 500));

    if let Some((screen_pos, screen_size, taskbar_pos)) = get_workarea_info(&app) {
        let margin = 12; // Margin from screen edge

        let (x, y) = match taskbar_pos.as_str() {
            "bottom" => {
                // Position in bottom-right, above taskbar (assume ~48px taskbar)
                let taskbar_height = 48;
                let x = screen_pos.x + (screen_size.width as i32) - (window_size.width as i32) - margin;
                let y = screen_pos.y + (screen_size.height as i32) - (window_size.height as i32) - taskbar_height - margin;
                (x, y)
            }
            "top" => {
                // Position in top-right, below taskbar
                let taskbar_height = 48;
                let x = screen_pos.x + (screen_size.width as i32) - (window_size.width as i32) - margin;
                let y = screen_pos.y + taskbar_height + margin;
                (x, y)
            }
            "left" => {
                // Position in bottom-left, to the right of taskbar
                let taskbar_width = 48;
                let x = screen_pos.x + taskbar_width + margin;
                let y = screen_pos.y + (screen_size.height as i32) - (window_size.height as i32) - margin;
                (x, y)
            }
            "right" => {
                // Position in bottom-right, to the left of taskbar
                let taskbar_width = 48;
                let x = screen_pos.x + (screen_size.width as i32) - (window_size.width as i32) - taskbar_width - margin;
                let y = screen_pos.y + (screen_size.height as i32) - (window_size.height as i32) - margin;
                (x, y)
            }
            _ => {
                // Default to bottom-right
                let x = screen_pos.x + (screen_size.width as i32) - (window_size.width as i32) - margin;
                let y = screen_pos.y + (screen_size.height as i32) - (window_size.height as i32) - 60;
                (x, y)
            }
        };

        // Ensure position is within screen bounds
        let x = x.max(screen_pos.x + margin);
        let y = y.max(screen_pos.y + margin);

        let _ = window.set_position(PhysicalPosition::new(x, y));
    }
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .plugin(tauri_plugin_shell::init())
        .plugin(tauri_plugin_process::init())
        .plugin(tauri_plugin_dialog::init())
        .plugin(tauri_plugin_single_instance::init(|app, _args, _cwd| {
            // When a second instance is launched, show the existing window
            if let Some(window) = app.get_webview_window("main") {
                let _ = window.show();
                let _ = window.set_focus();
            }
        }))
        .manage(TrayManager::new())
        .setup(|app| {
            // Check for first run and clear any existing credentials from previous installs
            tauri::async_runtime::block_on(check_first_run(app.handle()));
            
            // Create tray menu
            let refresh = MenuItem::with_id(app, "refresh", "Refresh", true, None::<&str>)?;
            let separator1 = PredefinedMenuItem::separator(app)?;
            let settings = MenuItem::with_id(app, "settings", "Settings...", true, None::<&str>)?;
            let separator2 = PredefinedMenuItem::separator(app)?;
            let quit = MenuItem::with_id(app, "quit", "Quit RepoBar", true, None::<&str>)?;

            let menu = Menu::with_items(app, &[&refresh, &separator1, &settings, &separator2, &quit])?;

            // Create tray icon with ID for later reference
            // Use default window icon - this should be embedded at build time via tauri.conf.json
            let icon = app.default_window_icon()
                .cloned()
                .expect("Failed to load tray icon - ensure bundle.icon is configured in tauri.conf.json");

            let _tray = TrayIconBuilder::with_id("main")
                .icon(icon)
                .menu(&menu)
                .show_menu_on_left_click(false)
                .tooltip("RepoBar - GitHub Repository Manager")
                .on_menu_event(|app, event| {
                    match event.id.as_ref() {
                        "quit" => {
                            app.exit(0);
                        }
                        "refresh" => {
                            if let Some(window) = app.get_webview_window("main") {
                                let _ = window.emit("refresh", ());
                            }
                        }
                        "settings" => {
                            if let Some(window) = app.get_webview_window("main") {
                                let _ = window.show();
                                let _ = window.set_focus();
                                let _ = window.emit("open-settings", ());
                            }
                        }
                        _ => {}
                    }
                })
                .on_tray_icon_event(|tray, event| {
                    if let TrayIconEvent::Click {
                        button: MouseButton::Left,
                        button_state: MouseButtonState::Up,
                        ..
                    } = event
                    {
                        let app = tray.app_handle();
                        if let Some(window) = app.get_webview_window("main") {
                            if window.is_visible().unwrap_or(false) {
                                let _ = window.hide();
                            } else {
                                // Position window near tray before showing
                                position_window_near_tray(&window);
                                let _ = window.show();
                                let _ = window.set_focus();
                            }
                        }
                    }
                })
                .build(app)?;

            // Set up window event handler for blur (click-outside-to-dismiss)
            if let Some(window) = app.get_webview_window("main") {
                let window_clone = window.clone();
                window.on_window_event(move |event| {
                    if let WindowEvent::Focused(false) = event {
                        // Hide window when it loses focus (click outside)
                        let _ = window_clone.hide();
                    }
                });
            }

            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            get_repos,
            get_user,
            check_auth,
            health_check,
            open_setup,
            logout,
            open_url,
            set_tray_state,
            get_tray_state,
            get_ci_status,
            get_contributions,
            get_pr_counts,
            get_issues,
            get_pull_requests,
            get_commits,
            get_workflow_runs,
            get_releases,
            get_tags,
            get_branches,
            get_contributors,
            get_user_activity,
            // Traffic stats command
            get_traffic_stats,
            // Discussions command (GraphQL)
            get_discussions,
            // Local repo commands
            scan_local_repos,
            get_local_repo_status,
            git_fetch,
            git_pull,
            git_sync,
            open_in_explorer,
            open_in_terminal,
            // Advanced git operations (Phase 13)
            list_local_branches,
            switch_branch,
            create_branch,
            rebase_upstream,
            hard_reset_upstream,
            list_worktrees,
            create_worktree,
            remove_worktree,
            // Launch at login commands
            get_launch_at_login,
            set_launch_at_login,
            // Authentication commands (Phase 12)
            get_auth_info,
            set_pat_token,
            clear_pat_token,
            set_github_host,
            clear_github_host,
            validate_pat,
            // Changelog command (Phase 15)
            get_changelog,
            // Update check command (Phase 18)
            check_for_updates,
            // Issue detail commands (Phase 20)
            get_issue_detail,
            add_issue_comment,
            close_issue,
            reopen_issue,
            // PR detail commands (Phase 21)
            get_pr_detail,
            add_pr_comment,
            merge_pr,
            close_pr,
            reopen_pr,
            approve_pr,
            request_changes_pr,
            // Notification commands (Phase 23)
            get_notifications_simple,
            mark_notification_read,
            mark_all_notifications_read
        ])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
