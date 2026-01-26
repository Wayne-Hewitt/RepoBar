<script lang="ts">
  import { repoStore } from '$lib/stores/repos';
  import { exit } from '@tauri-apps/plugin-process';

  interface Props {
    onSettingsClick?: () => void;
    onHelpClick?: () => void;
  }

  let { onSettingsClick, onHelpClick }: Props = $props();

  let showAbout = $state(false);

  function handlePreferences() {
    onSettingsClick?.();
  }

  function handleAbout() {
    showAbout = true;
  }

  function closeAbout() {
    showAbout = false;
  }

  async function handleQuit() {
    try {
      await exit(0);
    } catch (err) {
      console.error('Failed to quit:', err);
      // Fallback: close the window
      window.close();
    }
  }
</script>

<footer class="footer">
  {#if $repoStore.error}
    <div class="error-banner">
      <svg class="warning-icon" viewBox="0 0 16 16" fill="currentColor">
        <path d="M8.22 1.754a.25.25 0 0 0-.44 0L1.698 13.132a.25.25 0 0 0 .22.368h12.164a.25.25 0 0 0 .22-.368L8.22 1.754zm-1.763-.707c.659-1.234 2.427-1.234 3.086 0l6.082 11.378A1.75 1.75 0 0 1 14.082 15H1.918a1.75 1.75 0 0 1-1.543-2.575L6.457 1.047zM9 11a1 1 0 1 1-2 0 1 1 0 0 1 2 0zm-.25-5.25a.75.75 0 0 0-1.5 0v2.5a.75.75 0 0 0 1.5 0v-2.5z"/>
      </svg>
      <span class="error-text">Sync error</span>
    </div>
  {/if}

  <div class="menu-items">
    <button class="menu-item" onclick={handlePreferences} aria-label="Open preferences">
      <span>Preferences...</span>
      <kbd class="shortcut-hint">S</kbd>
    </button>
    <button class="menu-item" onclick={handleAbout} aria-label="About RepoBar">
      <span>About RepoBar</span>
    </button>
    <button class="menu-item hint-row" onclick={() => onHelpClick?.()} aria-label="Show keyboard shortcuts">
      <span>Keyboard Shortcuts</span>
      <kbd class="shortcut-hint">?</kbd>
    </button>
    <button class="menu-item" onclick={handleQuit} aria-label="Quit RepoBar">
      <span>Quit RepoBar</span>
    </button>
  </div>
</footer>

<!-- About Modal -->
{#if showAbout}
  <div class="about-overlay" onclick={closeAbout} onkeydown={(e) => e.key === 'Escape' && closeAbout()} role="button" tabindex="0">
    <div class="about-modal" onclick={(e) => e.stopPropagation()} onkeydown={(e) => e.key === 'Escape' && closeAbout()} role="dialog" aria-modal="true" tabindex="-1">
      <div class="about-icon">
        <svg viewBox="0 0 16 16" fill="currentColor">
          <path d="M2 2.5A2.5 2.5 0 0 1 4.5 0h8.75a.75.75 0 0 1 .75.75v12.5a.75.75 0 0 1-.75.75h-2.5a.75.75 0 0 1 0-1.5h1.75v-2h-8a1 1 0 0 0-.714 1.7.75.75 0 1 1-1.072 1.05A2.5 2.5 0 0 1 2 11.5Zm10.5-1h-8a1 1 0 0 0-1 1v6.708A2.486 2.486 0 0 1 4.5 9h8ZM5 12.25a.25.25 0 0 1 .25-.25h3.5a.25.25 0 0 1 .25.25v3.25a.25.25 0 0 1-.4.2l-1.45-1.087a.249.249 0 0 0-.3 0L5.4 15.7a.25.25 0 0 1-.4-.2Z"/>
        </svg>
      </div>
      <h2 class="about-title">RepoBar</h2>
      <p class="about-version">Version 1.15.0</p>
      <p class="about-desc">GitHub repository manager for your system tray</p>
      <p class="about-credit">Windows port of RepoBar by steipete</p>
      <button class="about-close" onclick={closeAbout}>Close</button>
    </div>
  </div>
{/if}

<style>
  .footer {
    display: flex;
    flex-direction: column;
    gap: 4px;
    padding: var(--space-sm) var(--space-md);
    border-top: 1px solid rgba(255, 255, 255, 0.1);
    flex-shrink: 0;
  }

  .error-banner {
    display: flex;
    align-items: center;
    gap: var(--space-xs);
    padding: var(--space-xs) var(--space-sm);
    background-color: rgba(239, 68, 68, 0.15);
    border-radius: var(--radius-sm);
    font-size: 11px;
    margin-bottom: 4px;
  }

  .warning-icon {
    width: 12px;
    height: 12px;
    color: var(--status-error);
  }

  .error-text {
    color: var(--status-error);
  }

  .menu-items {
    display: flex;
    flex-direction: column;
  }

  .menu-item {
    display: flex;
    align-items: center;
    justify-content: space-between;
    width: 100%;
    padding: 8px 12px;
    background: transparent;
    border: none;
    border-radius: 6px;
    color: var(--text-primary);
    font-size: 13px;
    text-align: left;
    cursor: pointer;
    transition: background-color 0.15s ease;
  }

  .menu-item:hover {
    background: rgba(255, 255, 255, 0.08);
  }

  .shortcut-hint {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    min-width: 18px;
    height: 18px;
    padding: 0 4px;
    background: var(--bg-tertiary);
    border: 1px solid var(--border-secondary);
    border-radius: 3px;
    font-family: var(--font-mono);
    font-size: 10px;
    font-weight: 500;
    color: var(--text-secondary);
  }

  /* About Modal */
  .about-overlay {
    position: fixed;
    top: 0;
    left: 0;
    right: 0;
    bottom: 0;
    background: rgba(0, 0, 0, 0.6);
    display: flex;
    align-items: center;
    justify-content: center;
    z-index: 200;
    backdrop-filter: blur(4px);
  }

  .about-modal {
    background: var(--bg-primary);
    border: 1px solid rgba(255, 255, 255, 0.15);
    border-radius: 12px;
    padding: 24px;
    text-align: center;
    min-width: 280px;
    box-shadow: 0 8px 32px rgba(0, 0, 0, 0.4);
  }

  .about-icon {
    width: 64px;
    height: 64px;
    margin: 0 auto 16px;
    background: linear-gradient(135deg, var(--accent), #7c3aed);
    border-radius: 16px;
    display: flex;
    align-items: center;
    justify-content: center;
  }

  .about-icon svg {
    width: 32px;
    height: 32px;
    color: white;
  }

  .about-title {
    font-size: 18px;
    font-weight: 600;
    margin: 0 0 4px;
    color: var(--text-primary);
  }

  .about-version {
    font-size: 12px;
    color: var(--text-secondary);
    margin: 0 0 12px;
  }

  .about-desc {
    font-size: 13px;
    color: var(--text-secondary);
    margin: 0 0 8px;
  }

  .about-credit {
    font-size: 11px;
    color: var(--text-secondary);
    opacity: 0.7;
    margin: 0 0 16px;
  }

  .about-close {
    padding: 8px 24px;
    background: var(--accent);
    color: white;
    border: none;
    border-radius: 6px;
    font-size: 13px;
    cursor: pointer;
    transition: background-color 0.15s ease;
  }

  .about-close:hover {
    background: var(--accent-hover);
  }

  @media (prefers-reduced-motion: reduce) {
    .menu-item,
    .about-close {
      transition: none;
    }
  }
</style>
