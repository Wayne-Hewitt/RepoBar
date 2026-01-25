# RepoBar Windows Testing Checklist

This checklist covers manual testing for the RepoBar Windows Tauri application.

## Prerequisites

- [ ] Windows 10/11 installed
- [ ] GitHub CLI (`gh`) installed and in PATH
- [ ] GitHub token set up (via `gh auth login` or `GITHUB_TOKEN` environment variable)

## First Launch Tests

### No Authentication
- [ ] Launch app with no GitHub authentication configured
- [ ] Welcome screen displays with GitHub logo and "Welcome to RepoBar" title
- [ ] "Set Up GitHub CLI" button is visible and clickable
- [ ] "I've Completed Setup" button is visible

### Setup Flow
- [ ] Click "Set Up GitHub CLI" opens terminal/command prompt
- [ ] After completing `gh auth login`, click "I've Completed Setup"
- [ ] App transitions from Welcome screen to main repository view

## Authenticated User Tests

### Repository List
- [ ] User avatar displays in header (from GitHub)
- [ ] Username displays correctly
- [ ] "Last synced" timestamp shows and updates
- [ ] Repository cards display with correct formatting
- [ ] Repository name shows in accent color
- [ ] Language pill shows with correct color dot
- [ ] Star count shows for repos with stars
- [ ] "Pushed X ago" timestamp displays

### Repository Interaction
- [ ] Click on repository card opens browser to GitHub repo page
- [ ] Hover state changes card background color
- [ ] Loading skeleton shows while fetching repos

### Refresh
- [ ] Click refresh button in header triggers data refresh
- [ ] Spinner shows during refresh
- [ ] "Last synced" updates after refresh completes

## System Tray Tests

### Tray Icon
- [ ] Tray icon appears in Windows system tray
- [ ] Tooltip shows "RepoBar - GitHub Repository Manager" on hover
- [ ] Left-click on tray icon toggles popup visibility
- [ ] Right-click shows context menu

### Context Menu
- [ ] "Refresh" menu item triggers data refresh
- [ ] "Settings..." menu item opens Settings overlay
- [ ] "Quit RepoBar" menu item exits the application

## Window Behavior Tests

### Positioning
- [ ] Window appears near system tray (bottom-right corner)
- [ ] Window stays within screen bounds
- [ ] Window positions correctly with taskbar at bottom
- [ ] (Optional) Test with taskbar on other edges

### Click Outside to Dismiss
- [ ] Clicking outside the window hides it
- [ ] Clicking tray icon again shows the window

## Keyboard Navigation Tests

- [ ] Arrow Down moves selection down in repo list
- [ ] Arrow Up moves selection up in repo list
- [ ] Enter on selected repo opens it in browser
- [ ] Escape clears selection (if selected) or closes settings (if open)
- [ ] Home key jumps to first repo
- [ ] End key jumps to last repo
- [ ] Selected item scrolls into view if off-screen

## Settings Tests

### Opening/Closing
- [ ] Click gear icon in footer opens Settings overlay
- [ ] Back button closes Settings overlay
- [ ] Escape key closes Settings overlay

### Account Section
- [ ] User avatar displays
- [ ] Username and full name display
- [ ] Logout button is visible

### Display Section
- [ ] "Repositories to show" dropdown works (10, 20, 50, 100)
- [ ] "Sort by" dropdown works (Recently updated, Name, Stars)

### Startup Section
- [ ] "Start RepoBar with Windows" checkbox toggles

### About Section
- [ ] Version number displays
- [ ] "View on GitHub" link opens repository

### Logout Flow
- [ ] Click "Log Out" button
- [ ] App returns to Welcome screen
- [ ] Repository data is cleared

## Error State Tests

### Network Error
- [ ] Disconnect network, attempt refresh
- [ ] Error state displays with retry button
- [ ] Stale data still visible (if previously loaded)
- [ ] Reconnect network, retry works

### Authentication Error
- [ ] Revoke token, attempt refresh
- [ ] Appropriate error message displays

### Rate Limit (if testable)
- [ ] Rate limit error shows retry-after information

## Accessibility Tests

- [ ] All interactive elements have focus indicators
- [ ] Buttons have title/aria-label attributes
- [ ] Images have alt text
- [ ] Animations respect `prefers-reduced-motion`

## Display Scaling Tests

Test at different Windows display scaling settings:
- [ ] 100% scaling - UI renders correctly
- [ ] 125% scaling - UI renders correctly
- [ ] 150% scaling - UI renders correctly
- [ ] 200% scaling - UI renders correctly

## Installation Tests (Release Build)

### NSIS Installer (.exe)
- [ ] Installer runs without errors
- [ ] App installs to correct location
- [ ] Start menu shortcut created
- [ ] App launches after installation
- [ ] Uninstaller removes app cleanly

### MSI Installer (.msi)
- [ ] Installer runs without errors
- [ ] App installs to correct location
- [ ] App launches after installation
- [ ] Uninstaller removes app cleanly

## Performance Tests

- [ ] App starts within 2-3 seconds
- [ ] Repository list scrolls smoothly
- [ ] No memory leaks during extended use
- [ ] CPU usage stays low when idle

---

## Test Results

| Category | Pass | Fail | Notes |
|----------|------|------|-------|
| First Launch | | | |
| Authenticated | | | |
| System Tray | | | |
| Window Behavior | | | |
| Keyboard Nav | | | |
| Settings | | | |
| Error States | | | |
| Accessibility | | | |
| Display Scaling | | | |
| Installation | | | |
| Performance | | | |

**Tested By:** _________________
**Date:** _________________
**Version:** _________________
