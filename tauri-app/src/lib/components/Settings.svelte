<script lang="ts">
  import { onMount } from 'svelte';
  import { repoStore } from '$lib/stores/repos';
  import { settingsStore, type SectionConfig, type SectionId } from '$lib/stores/settings.svelte';
  import { notificationStore } from '$lib/stores/notifications.svelte';
  import { logout, getLaunchAtLogin, setLaunchAtLogin, getAuthInfo, setPatToken, clearPatToken, setGitHubHost, clearGitHubHost, validatePat, checkForUpdates } from '$lib/api';
  import { open } from '@tauri-apps/plugin-dialog';
  import type { AuthInfo, UpdateInfo } from '$lib/types';

  interface Props {
    onClose: () => void;
  }

  let { onClose }: Props = $props();

  let isLoggingOut = $state(false);
  let isAddingDirectory = $state(false);
  let launchAtLoginEnabled = $state(false);
  let isUpdatingStartup = $state(false);

  // Authentication state
  let authInfo = $state<AuthInfo | null>(null);
  let patInput = $state('');
  let patError = $state('');
  let patSuccess = $state('');
  let isValidatingPat = $state(false);
  let isSavingPat = $state(false);
  let githubHostInput = $state('');
  let isSavingHost = $state(false);
  let hostError = $state('');
  let showPatInput = $state(false);

  // Update check state (Phase 18)
  let isCheckingForUpdates = $state(false);
  let updateInfo = $state<UpdateInfo | null>(null);
  let updateError = $state('');

  // Load launch at login state and auth info on mount
  onMount(async () => {
    try {
      launchAtLoginEnabled = await getLaunchAtLogin();
      // Sync with settings store
      settingsStore.updateSetting('startWithWindows', launchAtLoginEnabled);
    } catch (err) {
      console.error('Failed to get launch at login state:', err);
    }

    // Load auth info
    try {
      authInfo = await getAuthInfo();
      if (authInfo.github_host && authInfo.github_host !== 'https://api.github.com') {
        githubHostInput = authInfo.github_host.replace('/api/v3', '');
      }
    } catch (err) {
      console.error('Failed to get auth info:', err);
    }
  });

  // Get settings from store
  let settings = $derived(settingsStore.settings);
  let appVersion = $derived(settingsStore.appVersion);

  async function handleLogout() {
    isLoggingOut = true;
    try {
      await logout();
      repoStore.clear();
      repoStore.setAuthenticated(false);
      onClose();
    } catch (err) {
      console.error('Failed to logout:', err);
    } finally {
      isLoggingOut = false;
    }
  }

  function handleRepoLimitChange(event: Event) {
    const target = event.target as HTMLSelectElement;
    const newLimit = parseInt(target.value, 10);
    settingsStore.updateSetting('repoLimit', newLimit);
    // Trigger refresh with new limit
    repoStore.refresh();
  }

  function handleSortChange(event: Event) {
    const target = event.target as HTMLSelectElement;
    const newSort = target.value as 'updated' | 'name' | 'stars';
    settingsStore.updateSetting('sortBy', newSort);
    // Trigger refresh with new sort
    repoStore.refresh();
  }

  async function handleStartupChange(event: Event) {
    const target = event.target as HTMLInputElement;
    const enabled = target.checked;

    isUpdatingStartup = true;
    try {
      await setLaunchAtLogin(enabled);
      launchAtLoginEnabled = enabled;
      settingsStore.updateSetting('startWithWindows', enabled);
    } catch (err) {
      console.error('Failed to set launch at login:', err);
      // Revert both the checkbox and state if failed
      target.checked = !enabled;
      launchAtLoginEnabled = !enabled;
    } finally {
      isUpdatingStartup = false;
    }
  }

  function handlePrivateReposChange(event: Event) {
    const target = event.target as HTMLInputElement;
    settingsStore.updateSetting('showPrivateRepos', target.checked);
    repoStore.refresh();
  }

  function handleForkedReposChange(event: Event) {
    const target = event.target as HTMLInputElement;
    settingsStore.updateSetting('showForkedRepos', target.checked);
    repoStore.refresh();
  }

  function handleShowHiddenChange(event: Event) {
    const target = event.target as HTMLInputElement;
    settingsStore.updateSetting('showHiddenRepos', target.checked);
  }

  function handleLocalScanningChange(event: Event) {
    const target = event.target as HTMLInputElement;
    settingsStore.updateSetting('enableLocalRepoScanning', target.checked);
    if (target.checked && settings.localProjectDirs.length > 0) {
      repoStore.refresh();
    }
  }

  async function handleAddDirectory() {
    isAddingDirectory = true;
    try {
      const selected = await open({
        directory: true,
        multiple: false,
        title: 'Select Project Directory',
      });

      if (selected && typeof selected === 'string') {
        // Avoid duplicates
        if (!settings.localProjectDirs.includes(selected)) {
          settingsStore.updateSetting('localProjectDirs', [...settings.localProjectDirs, selected]);
          if (settings.enableLocalRepoScanning) {
            repoStore.refresh();
          }
        }
      }
    } catch (err) {
      console.error('Failed to select directory:', err);
    } finally {
      isAddingDirectory = false;
    }
  }

  function handleRemoveDirectory(dir: string) {
    const newDirs = settings.localProjectDirs.filter(d => d !== dir);
    settingsStore.updateSetting('localProjectDirs', newDirs);
    if (settings.enableLocalRepoScanning) {
      repoStore.refresh();
    }
  }

  // Authentication handlers
  async function handleValidatePat() {
    if (!patInput.trim()) {
      patError = 'Please enter a token';
      return;
    }

    isValidatingPat = true;
    patError = '';
    patSuccess = '';

    try {
      const [username, scopes, missing] = await validatePat(patInput.trim());
      if (missing.length > 0) {
        patError = `Token is missing required scopes: ${missing.join(', ')}`;
      } else {
        patSuccess = `Valid token for user: ${username} (scopes: ${scopes.join(', ')})`;
      }
    } catch (err) {
      patError = err instanceof Error ? err.message : 'Invalid token';
    } finally {
      isValidatingPat = false;
    }
  }

  async function handleSavePat() {
    if (!patInput.trim()) {
      patError = 'Please enter a token';
      return;
    }

    isSavingPat = true;
    patError = '';
    patSuccess = '';

    try {
      authInfo = await setPatToken(patInput.trim());
      patSuccess = `Token saved for user: ${authInfo.username}`;
      patInput = '';
      showPatInput = false;
      repoStore.refresh();
    } catch (err) {
      patError = err instanceof Error ? err.message : 'Failed to save token';
    } finally {
      isSavingPat = false;
    }
  }

  async function handleClearPat() {
    try {
      await clearPatToken();
      authInfo = await getAuthInfo();
      patSuccess = '';
      patError = '';
      repoStore.refresh();
    } catch (err) {
      patError = err instanceof Error ? err.message : 'Failed to clear token';
    }
  }

  async function handleSaveGitHubHost() {
    if (!githubHostInput.trim()) {
      hostError = 'Please enter a host URL';
      return;
    }

    isSavingHost = true;
    hostError = '';

    try {
      await setGitHubHost(githubHostInput.trim());
      authInfo = await getAuthInfo();
    } catch (err) {
      hostError = err instanceof Error ? err.message : 'Failed to save host';
    } finally {
      isSavingHost = false;
    }
  }

  async function handleResetGitHubHost() {
    try {
      await clearGitHubHost();
      githubHostInput = '';
      authInfo = await getAuthInfo();
    } catch (err) {
      hostError = err instanceof Error ? err.message : 'Failed to reset host';
    }
  }

  // Update check handlers (Phase 18)
  async function handleCheckForUpdates() {
    isCheckingForUpdates = true;
    updateError = '';
    updateInfo = null;

    try {
      updateInfo = await checkForUpdates();
    } catch (err) {
      updateError = err instanceof Error ? err.message : 'Failed to check for updates';
    } finally {
      isCheckingForUpdates = false;
    }
  }

  function handleUpdateToggle() {
    settingsStore.updateSetting('checkForUpdatesEnabled', !settings.checkForUpdatesEnabled);
  }

  // Section customization (Phase 14)
  // Access settings directly for proper Svelte 5 reactivity
  let sections = $derived(settingsStore.settings.sectionOrder);
  let draggedIndex = $state<number | null>(null);

  function handleSectionDragStart(e: DragEvent, index: number) {
    draggedIndex = index;
    if (e.dataTransfer) {
      e.dataTransfer.effectAllowed = 'move';
      e.dataTransfer.setData('text/plain', index.toString());
    }
  }

  function handleSectionDragOver(e: DragEvent) {
    e.preventDefault();
    if (e.dataTransfer) {
      e.dataTransfer.dropEffect = 'move';
    }
  }

  function handleSectionDrop(e: DragEvent, toIndex: number) {
    e.preventDefault();
    if (draggedIndex !== null && draggedIndex !== toIndex) {
      settingsStore.reorderSections(draggedIndex, toIndex);
    }
    draggedIndex = null;
  }

  function handleSectionDragEnd() {
    draggedIndex = null;
  }

  function handleSectionVisibilityChange(sectionId: SectionId, visible: boolean) {
    settingsStore.setSectionVisibility(sectionId, visible);
  }

  function handleResetSectionOrder() {
    settingsStore.resetSectionOrder();
  }
</script>

<div class="settings-overlay">
  <div class="settings-panel">
    <header class="settings-header">
      <button class="back-btn" onclick={onClose} title="Back">
        <svg viewBox="0 0 16 16" fill="currentColor">
          <path d="M7.78 12.53a.75.75 0 0 1-1.06 0L2.47 8.28a.75.75 0 0 1 0-1.06l4.25-4.25a.75.75 0 0 1 1.06 1.06L4.81 7h7.44a.75.75 0 0 1 0 1.5H4.81l2.97 2.97a.75.75 0 0 1 0 1.06z"/>
        </svg>
      </button>
      <span class="settings-title">Settings</span>
    </header>

    <div class="settings-content">
      <!-- Account Section -->
      <section class="settings-section">
        <h3 class="section-title">Account</h3>
        <div class="section-content">
          <div class="account-row">
            {#if $repoStore.user?.avatar_url}
              <img
                src={$repoStore.user.avatar_url}
                alt="{$repoStore.user.login}'s avatar"
                class="account-avatar"
              />
            {:else}
              <div class="account-avatar-placeholder"></div>
            {/if}
            <div class="account-info">
              <span class="account-name">{$repoStore.user?.login ?? 'Unknown'}</span>
              {#if $repoStore.user?.name}
                <span class="account-fullname">{$repoStore.user.name}</span>
              {/if}
            </div>
          </div>
          <button
            class="logout-btn"
            onclick={handleLogout}
            disabled={isLoggingOut}
          >
            {#if isLoggingOut}
              <span class="spinner small"></span>
              Logging out...
            {:else}
              Log Out
            {/if}
          </button>
        </div>
      </section>

      <!-- Authentication Section -->
      <section class="settings-section">
        <h3 class="section-title">Authentication</h3>
        <div class="section-content">
          <!-- Current Auth Method -->
          <div class="auth-status">
            <span class="auth-label">Current method:</span>
            <span class="auth-method">
              {#if authInfo?.method === 'pat'}
                <span class="auth-badge pat">Personal Access Token</span>
              {:else if authInfo?.method === 'gh_cli'}
                <span class="auth-badge gh">GitHub CLI</span>
              {:else}
                <span class="auth-badge none">Not authenticated</span>
              {/if}
            </span>
          </div>

          {#if authInfo?.method === 'pat'}
            <div class="pat-active">
              <span class="pat-user">Authenticated as: <strong>{authInfo.username}</strong></span>
              <button class="clear-pat-btn" onclick={handleClearPat}>
                Remove Token
              </button>
            </div>
          {:else}
            <!-- PAT Input -->
            <div class="pat-section">
              {#if !showPatInput}
                <button class="add-pat-btn" onclick={() => showPatInput = true}>
                  <svg viewBox="0 0 16 16" fill="currentColor">
                    <path d="M6.5 1.75a.75.75 0 0 1 1.5 0V4h2.25a.75.75 0 0 1 0 1.5H8v2.25a.75.75 0 0 1-1.5 0V5.5H4.25a.75.75 0 0 1 0-1.5H6.5V1.75Z"/>
                    <path d="M11.5 9.5a3 3 0 1 1-6 0 3 3 0 0 1 6 0Z"/>
                  </svg>
                  Add Personal Access Token
                </button>
                <p class="pat-hint">
                  Use a PAT instead of GitHub CLI. Required scopes: <code>repo</code>, <code>read:org</code>
                </p>
              {:else}
                <div class="pat-input-section">
                  <label for="pat-input" class="pat-input-label">Personal Access Token</label>
                  <div class="pat-input-row">
                    <input
                      id="pat-input"
                      type="password"
                      class="pat-input"
                      bind:value={patInput}
                      placeholder="ghp_xxxxxxxxxxxxxxxxxxxx"
                      autocomplete="off"
                    />
                  </div>
                  <div class="pat-buttons">
                    <button
                      class="pat-validate-btn"
                      onclick={handleValidatePat}
                      disabled={isValidatingPat || !patInput.trim()}
                    >
                      {#if isValidatingPat}
                        <span class="spinner small"></span>
                      {:else}
                        Validate
                      {/if}
                    </button>
                    <button
                      class="pat-save-btn"
                      onclick={handleSavePat}
                      disabled={isSavingPat || !patInput.trim()}
                    >
                      {#if isSavingPat}
                        <span class="spinner small"></span>
                      {:else}
                        Save
                      {/if}
                    </button>
                    <button class="pat-cancel-btn" onclick={() => { showPatInput = false; patInput = ''; patError = ''; patSuccess = ''; }}>
                      Cancel
                    </button>
                  </div>
                  {#if patError}
                    <p class="pat-error">{patError}</p>
                  {/if}
                  {#if patSuccess}
                    <p class="pat-success">{patSuccess}</p>
                  {/if}
                </div>
              {/if}
            </div>
          {/if}

          <!-- GitHub Enterprise Host -->
          <div class="host-section">
            <label for="github-host" class="host-label">GitHub Enterprise Host</label>
            <div class="host-input-row">
              <input
                id="github-host"
                type="text"
                class="host-input"
                bind:value={githubHostInput}
                placeholder="https://github.mycompany.com"
              />
              <button
                class="host-save-btn"
                onclick={handleSaveGitHubHost}
                disabled={isSavingHost || !githubHostInput.trim()}
              >
                {#if isSavingHost}
                  <span class="spinner small"></span>
                {:else}
                  Save
                {/if}
              </button>
              {#if authInfo?.github_host && authInfo.github_host !== 'https://api.github.com'}
                <button class="host-reset-btn" onclick={handleResetGitHubHost}>
                  Reset
                </button>
              {/if}
            </div>
            {#if hostError}
              <p class="host-error">{hostError}</p>
            {/if}
            <p class="host-hint">
              Leave empty for github.com. For Enterprise, enter your server URL.
            </p>
          </div>
        </div>
      </section>

      <!-- Display Section -->
      <section class="settings-section">
        <h3 class="section-title">Display</h3>
        <div class="section-content">
          <div class="setting-row">
            <label for="repo-limit">Repositories to show</label>
            <select id="repo-limit" value={settings.repoLimit} onchange={handleRepoLimitChange}>
              <option value="10">10</option>
              <option value="20">20</option>
              <option value="50">50</option>
              <option value="100">100</option>
            </select>
          </div>
          <div class="setting-row">
            <label for="sort-by">Sort by</label>
            <select id="sort-by" value={settings.sortBy} onchange={handleSortChange}>
              <option value="updated">Recently updated</option>
              <option value="name">Name</option>
              <option value="stars">Stars</option>
            </select>
          </div>
        </div>
      </section>

      <!-- Filter Section -->
      <section class="settings-section">
        <h3 class="section-title">Filters</h3>
        <div class="section-content">
          <div class="setting-row checkbox-row">
            <label for="show-private">
              <input
                type="checkbox"
                id="show-private"
                checked={settings.showPrivateRepos}
                onchange={handlePrivateReposChange}
              />
              Show private repositories
            </label>
          </div>
          <div class="setting-row checkbox-row">
            <label for="show-forked">
              <input
                type="checkbox"
                id="show-forked"
                checked={settings.showForkedRepos}
                onchange={handleForkedReposChange}
              />
              Show forked repositories
            </label>
          </div>
          <div class="setting-row checkbox-row">
            <label for="show-hidden">
              <input
                type="checkbox"
                id="show-hidden"
                checked={settings.showHiddenRepos}
                onchange={handleShowHiddenChange}
              />
              Show hidden repositories
              {#if settings.hiddenRepos.length > 0}
                <span class="hidden-count">({settings.hiddenRepos.length} hidden)</span>
              {/if}
            </label>
          </div>
        </div>
      </section>

      <!-- Local Projects Section -->
      <section class="settings-section">
        <h3 class="section-title">Local Projects</h3>
        <div class="section-content">
          <div class="setting-row checkbox-row">
            <label for="enable-local-scanning">
              <input
                type="checkbox"
                id="enable-local-scanning"
                checked={settings.enableLocalRepoScanning}
                onchange={handleLocalScanningChange}
              />
              Detect local clones of your repositories
            </label>
          </div>

          {#if settings.enableLocalRepoScanning}
            <div class="directories-section">
              <div class="directories-header">
                <span class="directories-label">Directories to scan</span>
                <button
                  class="add-dir-btn"
                  onclick={handleAddDirectory}
                  disabled={isAddingDirectory}
                >
                  {#if isAddingDirectory}
                    <span class="spinner small"></span>
                  {:else}
                    <svg viewBox="0 0 16 16" fill="currentColor">
                      <path d="M7.75 2a.75.75 0 0 1 .75.75V7h4.25a.75.75 0 0 1 0 1.5H8.5v4.25a.75.75 0 0 1-1.5 0V8.5H2.75a.75.75 0 0 1 0-1.5H7V2.75A.75.75 0 0 1 7.75 2Z"/>
                    </svg>
                    Add
                  {/if}
                </button>
              </div>

              {#if settings.localProjectDirs.length === 0}
                <p class="no-dirs-message">
                  No directories configured. Add a directory containing your local Git repositories.
                </p>
              {:else}
                <ul class="directory-list">
                  {#each settings.localProjectDirs as dir}
                    <li class="directory-item">
                      <span class="directory-path" title={dir}>{dir}</span>
                      <button
                        class="remove-dir-btn"
                        onclick={() => handleRemoveDirectory(dir)}
                        title="Remove directory"
                      >
                        <svg viewBox="0 0 16 16" fill="currentColor">
                          <path d="M3.72 3.72a.75.75 0 0 1 1.06 0L8 6.94l3.22-3.22a.749.749 0 0 1 1.275.326.749.749 0 0 1-.215.734L9.06 8l3.22 3.22a.749.749 0 0 1-.326 1.275.749.749 0 0 1-.734-.215L8 9.06l-3.22 3.22a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L6.94 8 3.72 4.78a.75.75 0 0 1 0-1.06Z"/>
                        </svg>
                      </button>
                    </li>
                  {/each}
                </ul>
              {/if}
            </div>
          {/if}
        </div>
      </section>

      <!-- Menu Customization Section (Phase 14) -->
      <section class="settings-section">
        <h3 class="section-title">Menu Sections</h3>
        <div class="section-content">
          <p class="section-description">
            Drag to reorder sections. Toggle visibility with checkboxes.
          </p>
          <ul class="section-list">
            {#each sections as section, index (section.id)}
              <li
                class="section-item"
                class:dragging={draggedIndex === index}
                draggable="true"
                ondragstart={(e) => handleSectionDragStart(e, index)}
                ondragover={handleSectionDragOver}
                ondrop={(e) => handleSectionDrop(e, index)}
                ondragend={handleSectionDragEnd}
              >
                <span class="drag-handle">
                  <svg viewBox="0 0 16 16" fill="currentColor">
                    <path d="M10 13a1 1 0 1 1 0-2 1 1 0 0 1 0 2Zm0-4a1 1 0 1 1 0-2 1 1 0 0 1 0 2Zm-4 4a1 1 0 1 1 0-2 1 1 0 0 1 0 2Zm0-4a1 1 0 1 1 0-2 1 1 0 0 1 0 2Zm0-4a1 1 0 1 1 0-2 1 1 0 0 1 0 2Zm4 0a1 1 0 1 1 0-2 1 1 0 0 1 0 2Z"/>
                  </svg>
                </span>
                <label class="section-toggle">
                  <input
                    type="checkbox"
                    checked={section.visible}
                    onchange={(e) => handleSectionVisibilityChange(section.id, (e.target as HTMLInputElement).checked)}
                  />
                  <span class="section-label">{section.label}</span>
                </label>
              </li>
            {/each}
          </ul>
          <button class="reset-order-btn" onclick={handleResetSectionOrder}>
            Reset to Default Order
          </button>
        </div>
      </section>

      <!-- Startup Section -->
      <section class="settings-section">
        <h3 class="section-title">Startup</h3>
        <div class="section-content">
          <div class="setting-row checkbox-row">
            <label for="start-with-windows">
              <input
                type="checkbox"
                id="start-with-windows"
                checked={launchAtLoginEnabled}
                onchange={handleStartupChange}
                disabled={isUpdatingStartup}
              />
              Start RepoBar with Windows
              {#if isUpdatingStartup}
                <span class="spinner small"></span>
              {/if}
            </label>
          </div>
        </div>
      </section>

      <!-- Updates Section (Phase 18) -->
      <section class="settings-section">
        <h3 class="section-title">Updates</h3>
        <div class="section-content">
          <div class="setting-row checkbox-row">
            <label for="check-updates">
              <input
                type="checkbox"
                id="check-updates"
                checked={settings.checkForUpdatesEnabled}
                onchange={handleUpdateToggle}
              />
              Check for updates automatically
            </label>
          </div>
          <div class="setting-row">
            <span class="setting-label-simple">Current version</span>
            <span class="version-badge">v{appVersion}</span>
          </div>
          <div class="update-check-row">
            <button
              class="check-updates-btn"
              onclick={handleCheckForUpdates}
              disabled={isCheckingForUpdates}
            >
              {#if isCheckingForUpdates}
                <span class="spinner small"></span>
                Checking...
              {:else}
                Check for Updates
              {/if}
            </button>
            {#if updateError}
              <span class="update-error">{updateError}</span>
            {/if}
          </div>
          {#if updateInfo}
            {#if updateInfo.update_available}
              <div class="update-available">
                <div class="update-info">
                  <span class="update-badge">Update Available</span>
                  <span class="update-version">v{updateInfo.latest_version}</span>
                </div>
                {#if updateInfo.release_notes}
                  <p class="release-notes">{updateInfo.release_notes.slice(0, 200)}{updateInfo.release_notes.length > 200 ? '...' : ''}</p>
                {/if}
                {#if updateInfo.release_url}
                  <a href={updateInfo.release_url} target="_blank" rel="noopener" class="download-link">
                    Download from GitHub
                  </a>
                {/if}
              </div>
            {:else}
              <div class="update-current">
                <svg class="check-icon" viewBox="0 0 16 16" fill="currentColor">
                  <path d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/>
                </svg>
                <span>You're on the latest version</span>
              </div>
            {/if}
          {/if}
        </div>
      </section>

      <!-- Notifications Section (Phase 23) -->
      <section class="settings-section">
        <h3 class="section-title">Notifications</h3>
        <div class="setting-group">
          <div class="setting-row toggle-row">
            <label class="toggle-label">
              <input
                type="checkbox"
                id="notifications-enabled"
                checked={settings.notificationsEnabled}
                onchange={() => {
                  const newValue = !settings.notificationsEnabled;
                  settingsStore.updateSetting('notificationsEnabled', newValue);
                  // Toggle polling based on new setting
                  if (newValue) {
                    // Now enabled, start polling
                    const pollInterval = settings.notificationPollInterval * 60 * 1000;
                    notificationStore.startPolling(pollInterval);
                  } else {
                    // Now disabled, stop polling
                    notificationStore.stopPolling();
                  }
                }}
              />
              Enable notifications
            </label>
          </div>
          <p class="setting-hint">Show GitHub notifications (assigned, mentions, review requests)</p>
          {#if settings.notificationsEnabled}
            <div class="setting-row">
              <label class="setting-label" for="poll-interval">Poll interval (minutes)</label>
              <select
                id="poll-interval"
                class="setting-select"
                value={settings.notificationPollInterval}
                onchange={(e) => {
                  const newInterval = parseInt(e.currentTarget.value);
                  settingsStore.updateSetting('notificationPollInterval', newInterval);
                  // Restart polling with new interval
                  notificationStore.startPolling(newInterval * 60 * 1000);
                }}
              >
                <option value={1}>1</option>
                <option value={2}>2</option>
                <option value={5}>5</option>
                <option value={10}>10</option>
                <option value={15}>15</option>
                <option value={30}>30</option>
              </select>
            </div>
          {/if}
        </div>
      </section>

      <!-- About Section -->
      <section class="settings-section">
        <h3 class="section-title">About</h3>
        <div class="section-content">
          <div class="about-row">
            <span>RepoBar for Windows</span>
            <span class="version">v{appVersion}</span>
          </div>
          <p class="about-description">
            A Windows system tray app for managing your GitHub repositories.
          </p>
          <div class="about-links">
            <a href="https://github.com/steipete/RepoBar" target="_blank" rel="noopener">
              View on GitHub
            </a>
          </div>
        </div>
      </section>
    </div>
  </div>
</div>

<style>
  .settings-overlay {
    position: fixed;
    top: 0;
    left: 0;
    right: 0;
    bottom: 0;
    background-color: var(--bg-primary);
    z-index: 100;
    display: flex;
    flex-direction: column;
  }

  .settings-panel {
    flex: 1;
    display: flex;
    flex-direction: column;
    overflow: hidden;
  }

  .settings-header {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    padding: var(--space-md);
    border-bottom: 1px solid rgba(255, 255, 255, 0.1);
    flex-shrink: 0;
  }

  .back-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 28px;
    height: 28px;
    padding: 0;
    border-radius: var(--radius-sm);
  }

  .back-btn svg {
    width: 16px;
    height: 16px;
  }

  .settings-title {
    font-weight: 500;
  }

  .settings-content {
    flex: 1;
    overflow-y: auto;
    padding: var(--space-md);
  }

  .settings-section {
    margin-bottom: var(--space-lg);
  }

  .settings-section:last-child {
    margin-bottom: 0;
  }

  .section-title {
    font-size: 11px;
    font-weight: 600;
    text-transform: uppercase;
    color: var(--text-secondary);
    margin: 0 0 var(--space-sm) 0;
    letter-spacing: 0.5px;
  }

  .section-content {
    background-color: var(--bg-secondary);
    border-radius: var(--radius-md);
    padding: var(--space-md);
    border: 1px solid rgba(255, 255, 255, 0.1);
  }

  /* Account Section */
  .account-row {
    display: flex;
    align-items: center;
    gap: var(--space-md);
    margin-bottom: var(--space-md);
  }

  .account-avatar,
  .account-avatar-placeholder {
    width: 40px;
    height: 40px;
    border-radius: 50%;
    flex-shrink: 0;
  }

  .account-avatar-placeholder {
    background-color: var(--bg-hover);
  }

  .account-info {
    display: flex;
    flex-direction: column;
    gap: 2px;
  }

  .account-name {
    font-weight: 500;
  }

  .account-fullname {
    font-size: 12px;
    color: var(--text-secondary);
  }

  .logout-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: var(--space-sm);
    width: 100%;
    padding: var(--space-sm) var(--space-md);
    background-color: rgba(239, 68, 68, 0.15);
    color: var(--status-error);
    border-radius: var(--radius-sm);
  }

  .logout-btn:hover:not(:disabled) {
    background-color: rgba(239, 68, 68, 0.25);
  }

  /* Setting Rows */
  .setting-row {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: var(--space-sm) 0;
    border-bottom: 1px solid rgba(255, 255, 255, 0.05);
  }

  .setting-row:last-child {
    border-bottom: none;
    padding-bottom: 0;
  }

  .setting-row:first-child {
    padding-top: 0;
  }

  .setting-row label {
    font-size: 13px;
  }

  .setting-row select {
    background-color: var(--bg-primary);
    color: var(--text-primary);
    border: 1px solid rgba(255, 255, 255, 0.15);
    border-radius: var(--radius-sm);
    padding: var(--space-xs) var(--space-sm);
    font-size: 12px;
    cursor: pointer;
  }

  .setting-row select:hover {
    border-color: rgba(255, 255, 255, 0.25);
  }

  .checkbox-row label {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    cursor: pointer;
  }

  .checkbox-row input[type="checkbox"] {
    width: 16px;
    height: 16px;
    cursor: pointer;
    accent-color: var(--accent);
  }

  .hidden-count {
    font-size: 11px;
    color: var(--text-secondary);
    margin-left: 4px;
  }

  /* About Section */
  .about-row {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: var(--space-sm);
  }

  .version {
    color: var(--text-secondary);
    font-size: 12px;
  }

  .about-description {
    font-size: 12px;
    color: var(--text-secondary);
    margin: 0 0 var(--space-md) 0;
    line-height: 1.4;
  }

  .about-links a {
    font-size: 12px;
    color: var(--accent);
  }

  .about-links a:hover {
    text-decoration: underline;
  }

  .spinner.small {
    width: 14px;
    height: 14px;
    border-width: 2px;
  }

  /* Local Projects Section */
  .directories-section {
    margin-top: var(--space-md);
    padding-top: var(--space-md);
    border-top: 1px solid rgba(255, 255, 255, 0.05);
  }

  .directories-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: var(--space-sm);
  }

  .directories-label {
    font-size: 12px;
    color: var(--text-secondary);
  }

  .add-dir-btn {
    display: flex;
    align-items: center;
    gap: 4px;
    padding: 4px 8px;
    font-size: 11px;
    background-color: rgba(59, 130, 246, 0.15);
    color: var(--accent);
    border-radius: var(--radius-sm);
  }

  .add-dir-btn:hover:not(:disabled) {
    background-color: rgba(59, 130, 246, 0.25);
  }

  .add-dir-btn:disabled {
    opacity: 0.5;
    cursor: not-allowed;
  }

  .add-dir-btn svg {
    width: 12px;
    height: 12px;
  }

  .no-dirs-message {
    font-size: 12px;
    color: var(--text-secondary);
    margin: 0;
    padding: var(--space-sm);
    background-color: var(--bg-primary);
    border-radius: var(--radius-sm);
    text-align: center;
  }

  .directory-list {
    list-style: none;
    margin: 0;
    padding: 0;
  }

  .directory-item {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    padding: var(--space-sm);
    background-color: var(--bg-primary);
    border-radius: var(--radius-sm);
    margin-bottom: var(--space-xs);
  }

  .directory-item:last-child {
    margin-bottom: 0;
  }

  .directory-path {
    flex: 1;
    font-size: 11px;
    font-family: ui-monospace, SFMono-Regular, "SF Mono", Menlo, Monaco, Consolas, monospace;
    color: var(--text-primary);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .remove-dir-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 20px;
    height: 20px;
    padding: 0;
    background-color: transparent;
    color: var(--text-secondary);
    border-radius: var(--radius-sm);
    flex-shrink: 0;
  }

  .remove-dir-btn:hover {
    background-color: rgba(239, 68, 68, 0.15);
    color: var(--status-error);
  }

  .remove-dir-btn svg {
    width: 12px;
    height: 12px;
  }

  /* Authentication Section */
  .auth-status {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    margin-bottom: var(--space-md);
    padding-bottom: var(--space-md);
    border-bottom: 1px solid rgba(255, 255, 255, 0.05);
  }

  .auth-label {
    font-size: 12px;
    color: var(--text-secondary);
  }

  .auth-badge {
    font-size: 11px;
    padding: 2px 8px;
    border-radius: 10px;
    font-weight: 500;
  }

  .auth-badge.pat {
    background-color: rgba(34, 197, 94, 0.2);
    color: var(--status-success);
  }

  .auth-badge.gh {
    background-color: rgba(59, 130, 246, 0.2);
    color: var(--accent);
  }

  .auth-badge.none {
    background-color: rgba(239, 68, 68, 0.2);
    color: var(--status-error);
  }

  .pat-active {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: var(--space-md);
    padding-bottom: var(--space-md);
    border-bottom: 1px solid rgba(255, 255, 255, 0.05);
  }

  .pat-user {
    font-size: 12px;
    color: var(--text-secondary);
  }

  .pat-user strong {
    color: var(--text-primary);
  }

  .clear-pat-btn {
    font-size: 11px;
    padding: 4px 8px;
    background-color: rgba(239, 68, 68, 0.15);
    color: var(--status-error);
    border-radius: var(--radius-sm);
  }

  .clear-pat-btn:hover {
    background-color: rgba(239, 68, 68, 0.25);
  }

  .pat-section {
    margin-bottom: var(--space-md);
    padding-bottom: var(--space-md);
    border-bottom: 1px solid rgba(255, 255, 255, 0.05);
  }

  .add-pat-btn {
    display: flex;
    align-items: center;
    gap: 6px;
    padding: 6px 12px;
    font-size: 12px;
    background-color: rgba(59, 130, 246, 0.15);
    color: var(--accent);
    border-radius: var(--radius-sm);
    margin-bottom: var(--space-sm);
  }

  .add-pat-btn:hover {
    background-color: rgba(59, 130, 246, 0.25);
  }

  .add-pat-btn svg {
    width: 14px;
    height: 14px;
  }

  .pat-hint {
    font-size: 11px;
    color: var(--text-secondary);
    margin: 0;
  }

  .pat-hint code {
    background-color: var(--bg-primary);
    padding: 1px 4px;
    border-radius: 3px;
    font-size: 10px;
  }

  .pat-input-section {
    background-color: var(--bg-primary);
    padding: var(--space-md);
    border-radius: var(--radius-sm);
  }

  .pat-input-label {
    display: block;
    font-size: 12px;
    color: var(--text-secondary);
    margin-bottom: var(--space-sm);
  }

  .pat-input-row {
    margin-bottom: var(--space-sm);
  }

  .pat-input {
    width: 100%;
    padding: var(--space-sm);
    font-size: 12px;
    font-family: ui-monospace, SFMono-Regular, "SF Mono", Menlo, Monaco, Consolas, monospace;
    background-color: var(--bg-secondary);
    color: var(--text-primary);
    border: 1px solid rgba(255, 255, 255, 0.15);
    border-radius: var(--radius-sm);
  }

  .pat-input:focus {
    outline: none;
    border-color: var(--accent);
  }

  .pat-buttons {
    display: flex;
    gap: var(--space-sm);
  }

  .pat-validate-btn,
  .pat-save-btn,
  .pat-cancel-btn {
    padding: 6px 12px;
    font-size: 11px;
    border-radius: var(--radius-sm);
    display: flex;
    align-items: center;
    gap: 4px;
  }

  .pat-validate-btn {
    background-color: rgba(255, 255, 255, 0.1);
    color: var(--text-primary);
  }

  .pat-validate-btn:hover:not(:disabled) {
    background-color: rgba(255, 255, 255, 0.15);
  }

  .pat-save-btn {
    background-color: rgba(34, 197, 94, 0.2);
    color: var(--status-success);
  }

  .pat-save-btn:hover:not(:disabled) {
    background-color: rgba(34, 197, 94, 0.3);
  }

  .pat-cancel-btn {
    background-color: transparent;
    color: var(--text-secondary);
  }

  .pat-cancel-btn:hover {
    color: var(--text-primary);
  }

  .pat-validate-btn:disabled,
  .pat-save-btn:disabled {
    opacity: 0.5;
    cursor: not-allowed;
  }

  .pat-error {
    font-size: 11px;
    color: var(--status-error);
    margin: var(--space-sm) 0 0 0;
  }

  .pat-success {
    font-size: 11px;
    color: var(--status-success);
    margin: var(--space-sm) 0 0 0;
  }

  .host-section {
    margin-top: var(--space-sm);
  }

  .host-label {
    display: block;
    font-size: 12px;
    color: var(--text-secondary);
    margin-bottom: var(--space-sm);
  }

  .host-input-row {
    display: flex;
    gap: var(--space-sm);
    margin-bottom: var(--space-xs);
  }

  .host-input {
    flex: 1;
    padding: var(--space-sm);
    font-size: 12px;
    background-color: var(--bg-primary);
    color: var(--text-primary);
    border: 1px solid rgba(255, 255, 255, 0.15);
    border-radius: var(--radius-sm);
  }

  .host-input:focus {
    outline: none;
    border-color: var(--accent);
  }

  .host-save-btn,
  .host-reset-btn {
    padding: 6px 12px;
    font-size: 11px;
    border-radius: var(--radius-sm);
    display: flex;
    align-items: center;
    gap: 4px;
  }

  .host-save-btn {
    background-color: rgba(59, 130, 246, 0.15);
    color: var(--accent);
  }

  .host-save-btn:hover:not(:disabled) {
    background-color: rgba(59, 130, 246, 0.25);
  }

  .host-save-btn:disabled {
    opacity: 0.5;
    cursor: not-allowed;
  }

  .host-reset-btn {
    background-color: rgba(255, 255, 255, 0.1);
    color: var(--text-secondary);
  }

  .host-reset-btn:hover {
    background-color: rgba(255, 255, 255, 0.15);
    color: var(--text-primary);
  }

  .host-error {
    font-size: 11px;
    color: var(--status-error);
    margin: var(--space-xs) 0;
  }

  .host-hint {
    font-size: 11px;
    color: var(--text-secondary);
    margin: var(--space-xs) 0 0 0;
  }

  /* Menu Customization Section (Phase 14) */
  .section-description {
    font-size: 12px;
    color: var(--text-secondary);
    margin: 0 0 var(--space-md) 0;
  }

  .section-list {
    list-style: none;
    margin: 0;
    padding: 0;
  }

  .section-item {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    padding: var(--space-sm);
    background-color: var(--bg-primary);
    border-radius: var(--radius-sm);
    margin-bottom: var(--space-xs);
    cursor: grab;
    transition: background-color 0.15s ease, opacity 0.15s ease;
  }

  .section-item:active {
    cursor: grabbing;
  }

  .section-item.dragging {
    opacity: 0.5;
    background-color: var(--bg-hover);
  }

  .section-item:hover {
    background-color: var(--bg-hover);
  }

  .drag-handle {
    display: flex;
    align-items: center;
    color: var(--text-secondary);
    cursor: grab;
  }

  .drag-handle:active {
    cursor: grabbing;
  }

  .drag-handle svg {
    width: 14px;
    height: 14px;
  }

  .section-toggle {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    flex: 1;
    cursor: pointer;
  }

  .section-toggle input[type="checkbox"] {
    width: 14px;
    height: 14px;
    cursor: pointer;
    accent-color: var(--accent);
  }

  .section-label {
    font-size: 12px;
    color: var(--text-primary);
  }

  .reset-order-btn {
    display: block;
    width: 100%;
    margin-top: var(--space-md);
    padding: 6px 12px;
    font-size: 11px;
    background-color: rgba(255, 255, 255, 0.1);
    color: var(--text-secondary);
    border-radius: var(--radius-sm);
    text-align: center;
  }

  .reset-order-btn:hover {
    background-color: rgba(255, 255, 255, 0.15);
    color: var(--text-primary);
  }

  /* Updates Section (Phase 18) */
  .setting-label-simple {
    font-size: 13px;
    color: var(--text-secondary);
  }

  .version-badge {
    font-size: 12px;
    padding: 2px 8px;
    background-color: var(--bg-hover);
    border-radius: var(--radius-full);
    color: var(--text-secondary);
  }

  .update-check-row {
    display: flex;
    align-items: center;
    gap: var(--space-md);
    margin-top: var(--space-sm);
  }

  .check-updates-btn {
    display: flex;
    align-items: center;
    gap: var(--space-xs);
    padding: 6px 12px;
    font-size: 12px;
    background-color: var(--accent);
    color: var(--bg-primary);
    border-radius: var(--radius-sm);
    min-width: 140px;
    justify-content: center;
  }

  .check-updates-btn:hover:not(:disabled) {
    background-color: var(--accent-hover);
  }

  .check-updates-btn:disabled {
    opacity: 0.6;
    cursor: not-allowed;
  }

  .update-error {
    font-size: 11px;
    color: var(--status-error);
  }

  .update-available {
    margin-top: var(--space-md);
    padding: var(--space-md);
    background-color: rgba(46, 160, 67, 0.1);
    border: 1px solid rgba(46, 160, 67, 0.3);
    border-radius: var(--radius-md);
  }

  .update-info {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    margin-bottom: var(--space-sm);
  }

  .update-badge {
    font-size: 11px;
    font-weight: 600;
    padding: 2px 8px;
    background-color: #2ea043;
    color: white;
    border-radius: var(--radius-full);
  }

  .update-version {
    font-size: 13px;
    font-weight: 500;
    color: var(--text-primary);
  }

  .release-notes {
    font-size: 12px;
    color: var(--text-secondary);
    margin: var(--space-sm) 0;
    line-height: 1.4;
  }

  .download-link {
    display: inline-block;
    font-size: 12px;
    color: var(--accent);
    text-decoration: none;
  }

  .download-link:hover {
    text-decoration: underline;
  }

  .update-current {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    margin-top: var(--space-md);
    padding: var(--space-sm);
    font-size: 12px;
    color: #2ea043;
  }

  .check-icon {
    width: 16px;
    height: 16px;
  }
</style>
