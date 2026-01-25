<script lang="ts">
  import { openSetup, checkAuth } from '$lib/api';
  import { repoStore } from '$lib/stores/repos';

  let isSettingUp = $state(false);
  let isChecking = $state(false);

  async function handleSetup() {
    isSettingUp = true;
    try {
      await openSetup();
    } catch (err) {
      console.error('Failed to open setup:', err);
    } finally {
      isSettingUp = false;
    }
  }

  async function handleCheckAuth() {
    isChecking = true;
    try {
      const auth = await checkAuth();
      if (auth.authenticated) {
        repoStore.setAuthenticated(true);
        await repoStore.refresh();
      }
    } catch (err) {
      console.error('Failed to check auth:', err);
    } finally {
      isChecking = false;
    }
  }
</script>

<div class="welcome">
  <div class="welcome-content">
    <svg class="github-logo" viewBox="0 0 16 16" fill="currentColor">
      <path d="M8 0c4.42 0 8 3.58 8 8a8.013 8.013 0 0 1-5.45 7.59c-.4.08-.55-.17-.55-.38 0-.27.01-1.13.01-2.2 0-.75-.25-1.23-.54-1.48 1.78-.2 3.65-.88 3.65-3.95 0-.88-.31-1.59-.82-2.15.08-.2.36-1.02-.08-2.12 0 0-.67-.22-2.2.82-.64-.18-1.32-.27-2-.27-.68 0-1.36.09-2 .27-1.53-1.03-2.2-.82-2.2-.82-.44 1.1-.16 1.92-.08 2.12-.51.56-.82 1.28-.82 2.15 0 3.06 1.86 3.75 3.64 3.95-.23.2-.44.55-.51 1.07-.46.21-1.61.55-2.33-.66-.15-.24-.6-.83-1.23-.82-.67.01-.27.38.01.53.34.19.73.9.82 1.13.16.45.68 1.31 2.69.94 0 .67.01 1.3.01 1.49 0 .21-.15.45-.55.38A7.995 7.995 0 0 1 0 8c0-4.42 3.58-8 8-8Z"/>
    </svg>

    <h1 class="title">Welcome to RepoBar</h1>
    <p class="subtitle">Your GitHub repositories, always accessible from your system tray</p>

    <div class="setup-section">
      <h2 class="setup-title">Get Started</h2>
      <p class="setup-description">
        RepoBar uses the GitHub CLI to access your repositories securely.
        Click below to set up authentication.
      </p>

      <div class="button-group">
        <button
          class="primary-btn"
          onclick={handleSetup}
          disabled={isSettingUp}
        >
          {#if isSettingUp}
            <span class="spinner small"></span>
            Opening Terminal...
          {:else}
            <svg class="btn-icon" viewBox="0 0 16 16" fill="currentColor">
              <path d="M0 2.75A2.75 2.75 0 0 1 2.75 0h10.5A2.75 2.75 0 0 1 16 2.75v10.5A2.75 2.75 0 0 1 13.25 16H2.75A2.75 2.75 0 0 1 0 13.25V2.75zm1.5 0v10.5c0 .69.56 1.25 1.25 1.25h10.5c.69 0 1.25-.56 1.25-1.25V2.75c0-.69-.56-1.25-1.25-1.25H2.75c-.69 0-1.25.56-1.25 1.25zm4.25 2.5a.75.75 0 0 1 0 1.5H4.25a.75.75 0 0 1 0-1.5h1.5zm0 3.5a.75.75 0 0 1 0 1.5H4.25a.75.75 0 0 1 0-1.5h1.5zm0 3.5a.75.75 0 0 1 0 1.5H4.25a.75.75 0 0 1 0-1.5h1.5zm7.5-7a.75.75 0 0 1 0 1.5h-4.5a.75.75 0 0 1 0-1.5h4.5zm0 3.5a.75.75 0 0 1 0 1.5h-4.5a.75.75 0 0 1 0-1.5h4.5zm0 3.5a.75.75 0 0 1 0 1.5h-4.5a.75.75 0 0 1 0-1.5h4.5z"/>
            </svg>
            Set Up GitHub CLI
          {/if}
        </button>

        <button
          class="secondary-btn"
          onclick={handleCheckAuth}
          disabled={isChecking}
        >
          {#if isChecking}
            <span class="spinner small"></span>
            Checking...
          {:else}
            I've Completed Setup
          {/if}
        </button>
      </div>
    </div>

    <div class="help-section">
      <p class="help-text">
        Need help? Visit the
        <a href="https://cli.github.com" target="_blank" rel="noopener">GitHub CLI documentation</a>
      </p>
    </div>
  </div>
</div>

<style>
  .welcome {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    height: 100vh;
    padding: var(--space-xl);
  }

  .welcome-content {
    display: flex;
    flex-direction: column;
    align-items: center;
    text-align: center;
    max-width: 280px;
  }

  .github-logo {
    width: 48px;
    height: 48px;
    color: var(--accent);
    margin-bottom: var(--space-lg);
  }

  .title {
    font-size: 18px;
    font-weight: 600;
    margin: 0 0 var(--space-xs) 0;
  }

  .subtitle {
    font-size: 13px;
    color: var(--text-secondary);
    margin: 0;
    line-height: 1.4;
  }

  .setup-section {
    margin-top: var(--space-xl);
    width: 100%;
  }

  .setup-title {
    font-size: 14px;
    font-weight: 500;
    margin: 0 0 var(--space-sm) 0;
  }

  .setup-description {
    font-size: 12px;
    color: var(--text-secondary);
    margin: 0 0 var(--space-lg) 0;
    line-height: 1.5;
  }

  .button-group {
    display: flex;
    flex-direction: column;
    gap: var(--space-sm);
    width: 100%;
  }

  .primary-btn,
  .secondary-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: var(--space-sm);
    padding: var(--space-md) var(--space-lg);
    border-radius: var(--radius-md);
    font-weight: 500;
    width: 100%;
  }

  .primary-btn {
    background-color: var(--accent);
    color: var(--bg-primary);
  }

  .primary-btn:hover:not(:disabled) {
    background-color: var(--accent-hover);
  }

  .secondary-btn {
    background-color: var(--bg-secondary);
    border: 1px solid rgba(255, 255, 255, 0.15);
  }

  .secondary-btn:hover:not(:disabled) {
    background-color: var(--bg-hover);
  }

  .btn-icon {
    width: 16px;
    height: 16px;
  }

  .spinner.small {
    width: 14px;
    height: 14px;
    border-width: 2px;
  }

  .help-section {
    margin-top: var(--space-xl);
  }

  .help-text {
    font-size: 11px;
    color: var(--text-secondary);
    margin: 0;
  }

  .help-text a {
    color: var(--accent);
  }

  .help-text a:hover {
    text-decoration: underline;
  }
</style>
