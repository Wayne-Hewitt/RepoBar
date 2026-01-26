<script lang="ts">
  interface Props {
    onClose: () => void;
  }

  let { onClose }: Props = $props();

  function handleBackdropClick(event: MouseEvent) {
    if (event.target === event.currentTarget) {
      onClose();
    }
  }

  function handleKeyDown(event: KeyboardEvent) {
    if (event.key === 'Escape' || event.key === '?') {
      event.preventDefault();
      onClose();
    }
  }
</script>

<svelte:window on:keydown={handleKeyDown} />

<!-- svelte-ignore a11y_click_events_have_key_events a11y_no_static_element_interactions -->
<div class="backdrop" onclick={handleBackdropClick}>
  <div class="help-panel" role="dialog" aria-labelledby="help-title" aria-modal="true">
    <div class="help-header">
      <h2 id="help-title">Keyboard Shortcuts</h2>
      <button class="close-button" onclick={onClose} aria-label="Close help">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="currentColor">
          <path d="M3.72 3.72a.75.75 0 0 1 1.06 0L8 6.94l3.22-3.22a.749.749 0 0 1 1.275.326.749.749 0 0 1-.215.734L9.06 8l3.22 3.22a.749.749 0 0 1-.326 1.275.749.749 0 0 1-.734-.215L8 9.06l-3.22 3.22a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L6.94 8 3.72 4.78a.75.75 0 0 1 0-1.06Z" />
        </svg>
      </button>
    </div>

    <div class="shortcuts-grid">
      <div class="shortcut-section">
        <h3>Navigation</h3>
        <div class="shortcut-row">
          <kbd aria-label="Up arrow">↑</kbd>
          <span>Previous repository</span>
        </div>
        <div class="shortcut-row">
          <kbd aria-label="Down arrow">↓</kbd>
          <span>Next repository</span>
        </div>
        <div class="shortcut-row">
          <kbd>Enter</kbd>
          <span>Open repository details</span>
        </div>
        <div class="shortcut-row">
          <kbd>Esc</kbd>
          <span>Go back / Clear selection</span>
        </div>
        <div class="shortcut-row">
          <kbd>Backspace</kbd>
          <span>Go back</span>
        </div>
        <div class="shortcut-row">
          <kbd>Home</kbd>
          <span>First repository</span>
        </div>
        <div class="shortcut-row">
          <kbd>End</kbd>
          <span>Last repository</span>
        </div>
      </div>

      <div class="shortcut-section">
        <h3>Actions</h3>
        <div class="shortcut-row">
          <kbd>R</kbd>
          <span>Refresh repositories</span>
        </div>
        <div class="shortcut-row">
          <kbd>S</kbd>
          <span>Open settings</span>
        </div>
        <div class="shortcut-row">
          <kbd>/</kbd>
          <span>Focus search</span>
        </div>
        <div class="shortcut-row">
          <kbd>?</kbd>
          <span>Show this help</span>
        </div>
      </div>
    </div>

    <div class="help-footer">
      <span class="hint">Press <kbd>?</kbd> or <kbd>Esc</kbd> to close</span>
    </div>
  </div>
</div>

<style>
  .backdrop {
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
    animation: fadeIn 0.15s ease-out;
  }

  .help-panel {
    background: var(--bg-secondary);
    border: 1px solid var(--border-primary);
    border-radius: 12px;
    padding: var(--space-lg);
    width: 90%;
    max-width: 400px;
    box-shadow: 0 8px 32px rgba(0, 0, 0, 0.3);
    animation: scaleIn 0.15s ease-out;
  }

  .help-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    margin-bottom: var(--space-lg);
  }

  .help-header h2 {
    margin: 0;
    font-size: 16px;
    font-weight: 600;
    color: var(--text-primary);
  }

  .close-button {
    background: none;
    border: none;
    padding: var(--space-xs);
    cursor: pointer;
    color: var(--text-secondary);
    border-radius: 4px;
    display: flex;
    align-items: center;
    justify-content: center;
    transition: all 0.15s ease;
  }

  .close-button:hover {
    background: var(--bg-hover);
    color: var(--text-primary);
  }

  .shortcuts-grid {
    display: flex;
    flex-direction: column;
    gap: var(--space-lg);
  }

  .shortcut-section h3 {
    margin: 0 0 var(--space-sm) 0;
    font-size: 12px;
    font-weight: 600;
    color: var(--text-secondary);
    text-transform: uppercase;
    letter-spacing: 0.5px;
  }

  .shortcut-row {
    display: flex;
    align-items: center;
    gap: var(--space-md);
    padding: var(--space-xs) 0;
  }

  kbd {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    min-width: 24px;
    height: 22px;
    padding: 0 var(--space-sm);
    background: var(--bg-tertiary);
    border: 1px solid var(--border-secondary);
    border-radius: 4px;
    font-family: var(--font-mono);
    font-size: 11px;
    font-weight: 500;
    color: var(--text-primary);
    box-shadow: 0 1px 2px rgba(0, 0, 0, 0.1);
  }

  .shortcut-row span {
    font-size: 13px;
    color: var(--text-secondary);
  }

  .help-footer {
    margin-top: var(--space-lg);
    padding-top: var(--space-md);
    border-top: 1px solid var(--border-primary);
    text-align: center;
  }

  .hint {
    font-size: 12px;
    color: var(--text-tertiary);
  }

  .hint kbd {
    font-size: 10px;
    min-width: 18px;
    height: 18px;
    padding: 0 var(--space-xs);
  }

  @keyframes fadeIn {
    from { opacity: 0; }
    to { opacity: 1; }
  }

  @keyframes scaleIn {
    from {
      opacity: 0;
      transform: scale(0.95);
    }
    to {
      opacity: 1;
      transform: scale(1);
    }
  }

  @media (prefers-reduced-motion: reduce) {
    .backdrop,
    .help-panel {
      animation: none;
    }
  }
</style>
