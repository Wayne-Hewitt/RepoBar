<script lang="ts">
  import type { LocalRepoStatus, SyncState } from '$lib/types';
  import { gitSync, gitFetch, openInExplorer, openInTerminal, rebaseUpstream, hardResetUpstream } from '$lib/api';

  interface Props {
    status: LocalRepoStatus;
    onRefresh?: () => void;
  }

  let { status, onRefresh }: Props = $props();

  let syncing = $state(false);
  let expanded = $state(false);
  let showResetConfirm = $state(false);

  function getSyncIcon(state: SyncState): string {
    switch (state) {
      case 'synced':
        return 'M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z'; // Check
      case 'ahead':
        return 'M5.22 14.78a.75.75 0 0 0 1.06 0l7.22-7.22v5.69a.75.75 0 0 0 1.5 0v-7.5a.75.75 0 0 0-.75-.75h-7.5a.75.75 0 0 0 0 1.5h5.69l-7.22 7.22a.75.75 0 0 0 0 1.06Z'; // Arrow up-right
      case 'behind':
        return 'M10.78 1.22a.75.75 0 0 0-1.06 0L2.5 8.44V2.75a.75.75 0 0 0-1.5 0v7.5c0 .414.336.75.75.75h7.5a.75.75 0 0 0 0-1.5H3.56l7.22-7.22a.75.75 0 0 0 0-1.06Z'; // Arrow down-left
      case 'diverged':
        return 'M5.22 8L1.72 4.5a.75.75 0 0 1 1.06-1.06l2.97 2.97V1.75a.75.75 0 0 1 1.5 0v4.66l2.97-2.97a.75.75 0 1 1 1.06 1.06L7.78 8l3.5 3.5a.75.75 0 1 1-1.06 1.06l-2.97-2.97v4.66a.75.75 0 0 1-1.5 0V9.59l-2.97 2.97a.75.75 0 0 1-1.06-1.06L5.22 8Z'; // Diverged arrows
      case 'dirty':
        return 'M8 4a4 4 0 1 1 0 8 4 4 0 0 1 0-8Z'; // Filled circle (dirty)
      default:
        return 'M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z'; // Circle outline
    }
  }

  function getSyncColor(state: SyncState): string {
    switch (state) {
      case 'synced':
        return 'var(--status-success)';
      case 'ahead':
        return 'var(--accent)';
      case 'behind':
        return 'var(--status-warning)';
      case 'diverged':
        return 'var(--status-warning)';
      case 'dirty':
        return 'var(--status-error)';
      default:
        return 'var(--text-secondary)';
    }
  }

  async function handleSync() {
    syncing = true;
    try {
      await gitSync(status.path);
      onRefresh?.();
    } catch (err) {
      console.error('Failed to sync:', err);
    } finally {
      syncing = false;
    }
  }

  async function handleFetch() {
    syncing = true;
    try {
      await gitFetch(status.path);
      onRefresh?.();
    } catch (err) {
      console.error('Failed to fetch:', err);
    } finally {
      syncing = false;
    }
  }

  async function handleOpenExplorer() {
    try {
      await openInExplorer(status.path);
    } catch (err) {
      console.error('Failed to open explorer:', err);
    }
  }

  async function handleOpenTerminal() {
    try {
      await openInTerminal(status.path);
    } catch (err) {
      console.error('Failed to open terminal:', err);
    }
  }

  async function handleRebase() {
    syncing = true;
    try {
      await rebaseUpstream(status.path);
      onRefresh?.();
    } catch (err) {
      console.error('Failed to rebase:', err);
    } finally {
      syncing = false;
    }
  }

  async function handleHardReset() {
    syncing = true;
    try {
      await hardResetUpstream(status.path);
      showResetConfirm = false;
      onRefresh?.();
    } catch (err) {
      console.error('Failed to reset:', err);
    } finally {
      syncing = false;
    }
  }

  function toggleExpanded(e: MouseEvent) {
    e.stopPropagation();
    expanded = !expanded;
    // Reset confirmation dialog when collapsing
    if (!expanded) {
      showResetConfirm = false;
    }
  }
</script>

<div class="local-status">
  <button class="status-header" onclick={toggleExpanded}>
    <svg
      class="sync-icon"
      viewBox="0 0 16 16"
      fill="currentColor"
      style="color: {getSyncColor(status.sync_state)}"
    >
      <path d={getSyncIcon(status.sync_state)} />
    </svg>
    <span class="branch-name">{status.branch}</span>
    <span class="sync-detail">{status.sync_detail}</span>
    {#if status.dirty_files.length > 0 || status.ahead > 0 || status.behind > 0}
      <svg class="chevron" class:expanded viewBox="0 0 16 16" fill="currentColor">
        <path fill-rule="evenodd" d="M12.78 5.22a.75.75 0 0 1 0 1.06l-4.25 4.25a.75.75 0 0 1-1.06 0L3.22 6.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L8 8.94l3.72-3.72a.75.75 0 0 1 1.06 0Z"/>
      </svg>
    {/if}
  </button>

  {#if expanded}
    <div class="status-details">
      {#if status.dirty_files.length > 0}
        <div class="dirty-files">
          <span class="dirty-label">Modified files ({status.dirty_files.length})</span>
          <ul class="file-list">
            {#each status.dirty_files.slice(0, 5) as file}
              <li class="file-item">{file}</li>
            {/each}
            {#if status.dirty_files.length > 5}
              <li class="file-more">+{status.dirty_files.length - 5} more</li>
            {/if}
          </ul>
        </div>
      {/if}

      <div class="actions">
        {#if status.is_clean && status.upstream_branch}
          <button
            class="action-btn sync"
            onclick={handleSync}
            disabled={syncing}
            title="Fetch and pull"
          >
            {#if syncing}
              <span class="spinner small"></span>
            {:else}
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M1.705 8.005a.75.75 0 0 1 .834.656 5.5 5.5 0 0 0 9.592 2.97l-1.204-1.204a.25.25 0 0 1 .177-.427h3.646a.25.25 0 0 1 .25.25v3.646a.25.25 0 0 1-.427.177l-1.38-1.38A7.002 7.002 0 0 1 1.05 8.84a.75.75 0 0 1 .656-.834ZM8 2.5a5.487 5.487 0 0 0-4.131 1.869l1.204 1.204A.25.25 0 0 1 4.896 6H1.25A.25.25 0 0 1 1 5.75V2.104a.25.25 0 0 1 .427-.177l1.38 1.38A7.002 7.002 0 0 1 14.95 7.16a.75.75 0 0 1-1.49.178A5.5 5.5 0 0 0 8 2.5Z"/>
              </svg>
            {/if}
            Sync
          </button>
        {:else}
          <button
            class="action-btn fetch"
            onclick={handleFetch}
            disabled={syncing}
            title="Fetch from remote"
          >
            {#if syncing}
              <span class="spinner small"></span>
            {:else}
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M2.75 14A1.75 1.75 0 0 1 1 12.25v-2.5a.75.75 0 0 1 1.5 0v2.5c0 .138.112.25.25.25h10.5a.25.25 0 0 0 .25-.25v-2.5a.75.75 0 0 1 1.5 0v2.5A1.75 1.75 0 0 1 13.25 14Z"/>
                <path d="M7.25 7.689V2a.75.75 0 0 1 1.5 0v5.689l1.97-1.969a.749.749 0 1 1 1.06 1.06l-3.25 3.25a.749.749 0 0 1-1.06 0L4.22 6.78a.749.749 0 1 1 1.06-1.06l1.97 1.969Z"/>
              </svg>
            {/if}
            Fetch
          </button>
        {/if}
        {#if status.upstream_branch && (status.behind > 0 || status.sync_state === 'diverged')}
          <button
            class="action-btn rebase"
            onclick={handleRebase}
            disabled={syncing || !status.is_clean}
            title={status.is_clean ? "Rebase onto upstream" : "Commit or stash changes first"}
          >
            <svg viewBox="0 0 16 16" fill="currentColor">
              <path d="M5 2.5a2.5 2.5 0 0 1 5 0v5.033a3.001 3.001 0 1 1-1.5 0V2.5a1 1 0 0 0-2 0V7H5V2.5Zm2.25 8.5a1.5 1.5 0 1 0 0 3 1.5 1.5 0 0 0 0-3Z"/>
            </svg>
            Rebase
          </button>
        {/if}
        {#if status.upstream_branch && (status.behind > 0 || status.sync_state === 'diverged' || !status.is_clean)}
          {#if showResetConfirm}
            <div class="reset-confirm">
              <span class="reset-warning">Reset will lose all local changes!</span>
              <button class="action-btn danger" onclick={handleHardReset} disabled={syncing}>
                Confirm
              </button>
              <button class="action-btn" onclick={() => showResetConfirm = false}>
                Cancel
              </button>
            </div>
          {:else}
            <button
              class="action-btn danger-outline"
              onclick={() => showResetConfirm = true}
              disabled={syncing}
              title="Hard reset to upstream (loses local changes)"
            >
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M4 4a4 4 0 1 1 2.5 3.7L2.6 12H4a.75.75 0 0 1 0 1.5H1.25a.75.75 0 0 1-.75-.75V10a.75.75 0 0 1 1.5 0v1.4l3.9-4.3A4 4 0 0 1 4 4Zm4-2.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5Z"/>
              </svg>
              Reset
            </button>
          {/if}
        {/if}
        <button
          class="action-btn"
          onclick={handleOpenExplorer}
          title="Open in Explorer"
        >
          <svg viewBox="0 0 16 16" fill="currentColor">
            <path d="M.513 1.513A1.75 1.75 0 0 1 1.75 1h3.5c.55 0 1.07.26 1.4.7l.9 1.2a.25.25 0 0 0 .2.1H13a1 1 0 0 1 1 1v.5H2.75a.75.75 0 0 0 0 1.5h11.978a1 1 0 0 1 .994 1.117l-.944 7.553A1.75 1.75 0 0 1 13.04 15H1.75A1.75 1.75 0 0 1 0 13.25v-10c0-.464.184-.91.513-1.237Z"/>
          </svg>
        </button>
        <button
          class="action-btn"
          onclick={handleOpenTerminal}
          title="Open in Terminal"
        >
          <svg viewBox="0 0 16 16" fill="currentColor">
            <path d="M0 2.75C0 1.784.784 1 1.75 1h12.5c.966 0 1.75.784 1.75 1.75v10.5A1.75 1.75 0 0 1 14.25 15H1.75A1.75 1.75 0 0 1 0 13.25Zm1.75-.25a.25.25 0 0 0-.25.25v10.5c0 .138.112.25.25.25h12.5a.25.25 0 0 0 .25-.25V2.75a.25.25 0 0 0-.25-.25ZM7.25 8a.75.75 0 0 1-.22.53l-2.25 2.25a.75.75 0 1 1-1.06-1.06L5.44 8 3.72 6.28a.75.75 0 1 1 1.06-1.06l2.25 2.25c.141.14.22.331.22.53Zm1.5 1.5h3a.75.75 0 0 1 0 1.5h-3a.75.75 0 0 1 0-1.5Z"/>
          </svg>
        </button>
      </div>
    </div>
  {/if}
</div>

<style>
  .local-status {
    border-top: 1px solid rgba(255, 255, 255, 0.08);
    margin-top: 8px;
    padding-top: 8px;
  }

  .status-header {
    display: flex;
    align-items: center;
    gap: 6px;
    width: 100%;
    padding: 4px 0;
    background: transparent;
    border: none;
    cursor: pointer;
    text-align: left;
    color: var(--text-primary);
  }

  .status-header:hover {
    opacity: 0.8;
  }

  .sync-icon {
    width: 12px;
    height: 12px;
    flex-shrink: 0;
  }

  .branch-name {
    font-size: 11px;
    font-weight: 500;
    font-family: ui-monospace, SFMono-Regular, "SF Mono", Menlo, Monaco, Consolas, monospace;
    color: var(--text-primary);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
    max-width: 80px;
  }

  .sync-detail {
    font-size: 10px;
    color: var(--text-secondary);
    flex: 1;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .chevron {
    width: 10px;
    height: 10px;
    color: var(--text-secondary);
    transition: transform 0.15s ease;
    flex-shrink: 0;
  }

  .chevron.expanded {
    transform: rotate(180deg);
  }

  .status-details {
    padding: 8px 0 4px 18px;
  }

  .dirty-files {
    margin-bottom: 8px;
  }

  .dirty-label {
    font-size: 10px;
    color: var(--text-secondary);
    font-weight: 500;
  }

  .file-list {
    margin: 4px 0 0 0;
    padding: 0;
    list-style: none;
  }

  .file-item {
    font-size: 10px;
    color: var(--text-secondary);
    font-family: ui-monospace, SFMono-Regular, "SF Mono", Menlo, Monaco, Consolas, monospace;
    padding: 1px 0;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .file-item::before {
    content: "• ";
    color: var(--status-warning);
  }

  .file-more {
    font-size: 10px;
    color: var(--text-secondary);
    font-style: italic;
    padding: 1px 0;
  }

  .actions {
    display: flex;
    gap: 6px;
  }

  .action-btn {
    display: flex;
    align-items: center;
    gap: 4px;
    padding: 4px 8px;
    font-size: 10px;
    background: rgba(255, 255, 255, 0.08);
    border: none;
    border-radius: 4px;
    color: var(--text-primary);
    cursor: pointer;
    transition: background-color 0.15s ease;
  }

  .action-btn:hover:not(:disabled) {
    background: rgba(255, 255, 255, 0.15);
  }

  .action-btn:disabled {
    opacity: 0.5;
    cursor: not-allowed;
  }

  .action-btn svg {
    width: 12px;
    height: 12px;
  }

  .action-btn.sync {
    background: rgba(34, 197, 94, 0.15);
    color: var(--status-success);
  }

  .action-btn.sync:hover:not(:disabled) {
    background: rgba(34, 197, 94, 0.25);
  }

  .action-btn.fetch {
    background: rgba(59, 130, 246, 0.15);
    color: var(--accent);
  }

  .action-btn.fetch:hover:not(:disabled) {
    background: rgba(59, 130, 246, 0.25);
  }

  .action-btn.rebase {
    background: rgba(168, 85, 247, 0.15);
    color: #a855f7;
  }

  .action-btn.rebase:hover:not(:disabled) {
    background: rgba(168, 85, 247, 0.25);
  }

  .action-btn.danger {
    background: rgba(239, 68, 68, 0.2);
    color: var(--status-error);
  }

  .action-btn.danger:hover:not(:disabled) {
    background: rgba(239, 68, 68, 0.35);
  }

  .action-btn.danger-outline {
    background: transparent;
    border: 1px solid rgba(239, 68, 68, 0.3);
    color: var(--status-error);
  }

  .action-btn.danger-outline:hover:not(:disabled) {
    background: rgba(239, 68, 68, 0.1);
    border-color: rgba(239, 68, 68, 0.5);
  }

  .reset-confirm {
    display: flex;
    align-items: center;
    gap: 6px;
    flex-wrap: wrap;
  }

  .reset-warning {
    font-size: 10px;
    color: var(--status-error);
    font-weight: 500;
  }

  .spinner.small {
    width: 10px;
    height: 10px;
    border-width: 2px;
  }

  @media (prefers-reduced-motion: reduce) {
    .chevron {
      transition: none;
    }
  }
</style>
