<script lang="ts">
  import { repoStore } from '$lib/stores/repos';
  import { settingsStore } from '$lib/stores/settings.svelte';
  import { logout } from '$lib/api';

  interface Props {
    onClose: () => void;
  }

  let { onClose }: Props = $props();

  let isLoggingOut = $state(false);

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

  function handleStartupChange(event: Event) {
    const target = event.target as HTMLInputElement;
    settingsStore.updateSetting('startWithWindows', target.checked);
    // Note: Windows startup registration would require additional Rust command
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
                checked={settings.startWithWindows}
                onchange={handleStartupChange}
              />
              Start RepoBar with Windows
            </label>
          </div>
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
</style>
