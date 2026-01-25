use tauri::{AppHandle, Manager, Runtime};
use std::sync::Mutex;

/// Tray icon states
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TrayState {
    /// Normal state - everything is working
    Default,
    /// Syncing/loading state
    Syncing,
    /// Error state (auth error, API error)
    Error,
    /// Offline state (network unavailable)
    Offline,
}

/// Manages tray icon state
pub struct TrayManager {
    current_state: Mutex<TrayState>,
}

impl TrayManager {
    pub fn new() -> Self {
        Self {
            current_state: Mutex::new(TrayState::Default),
        }
    }

    /// Get current tray state
    pub fn state(&self) -> TrayState {
        *self.current_state.lock().unwrap()
    }

    /// Update tray icon state
    pub fn set_state<R: Runtime>(&self, app: &AppHandle<R>, state: TrayState) {
        let mut current = self.current_state.lock().unwrap();
        if *current == state {
            return;
        }
        *current = state;
        drop(current);

        // Update the tray icon
        if let Some(tray) = app.tray_by_id("main") {
            let tooltip = match state {
                TrayState::Default => "RepoBar - GitHub Repository Manager",
                TrayState::Syncing => "RepoBar - Syncing...",
                TrayState::Error => "RepoBar - Error (click to view)",
                TrayState::Offline => "RepoBar - Offline",
            };
            let _ = tray.set_tooltip(Some(tooltip));

            // Note: To change icons dynamically, you would load different icon files
            // For now, we update the tooltip to indicate state
            // In production, load icons from resources:
            // let icon = load_icon_for_state(app, state);
            // let _ = tray.set_icon(Some(icon));
        }
    }
}

impl Default for TrayManager {
    fn default() -> Self {
        Self::new()
    }
}

/// Get icon filename for a given state
/// Note: This requires actual icon files to be present in the icons directory
#[allow(dead_code)]
pub fn icon_name_for_state(state: TrayState) -> &'static str {
    match state {
        TrayState::Default => "tray-default.ico",
        TrayState::Syncing => "tray-syncing.ico",
        TrayState::Error => "tray-error.ico",
        TrayState::Offline => "tray-offline.ico",
    }
}

/// Tauri command to update tray state from frontend
#[tauri::command]
pub fn set_tray_state(app: AppHandle, state: String) -> Result<(), String> {
    let tray_state = match state.as_str() {
        "default" => TrayState::Default,
        "syncing" => TrayState::Syncing,
        "error" => TrayState::Error,
        "offline" => TrayState::Offline,
        _ => return Err(format!("Invalid tray state: {}", state)),
    };

    if let Some(manager) = app.try_state::<TrayManager>() {
        manager.set_state(&app, tray_state);
        Ok(())
    } else {
        Err("TrayManager not initialized".to_string())
    }
}

/// Tauri command to get current tray state
#[tauri::command]
pub fn get_tray_state(app: AppHandle) -> Result<String, String> {
    if let Some(manager) = app.try_state::<TrayManager>() {
        let state = match manager.state() {
            TrayState::Default => "default",
            TrayState::Syncing => "syncing",
            TrayState::Error => "error",
            TrayState::Offline => "offline",
        };
        Ok(state.to_string())
    } else {
        Err("TrayManager not initialized".to_string())
    }
}
