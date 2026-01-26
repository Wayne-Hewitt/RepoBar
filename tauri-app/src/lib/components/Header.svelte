<script lang="ts">
  import { repoStore, lastUpdatedText } from '$lib/stores/repos';
  import NotificationBell from './NotificationBell.svelte';

  interface Props {
    onNotificationClick?: () => void;
  }

  let { onNotificationClick }: Props = $props();

  async function handleRefresh() {
    await repoStore.refresh();
  }
</script>

<header class="header">
  <div class="user-info">
    {#if $repoStore.user?.avatar_url}
      <img
        src={$repoStore.user.avatar_url}
        alt="{$repoStore.user.login}'s avatar"
        class="avatar"
      />
    {:else}
      <div class="avatar-placeholder"></div>
    {/if}
    <span class="username">{$repoStore.user?.login ?? 'Loading...'}</span>
  </div>

  <div class="sync-info">
    {#if $lastUpdatedText}
      <span class="last-synced">{$lastUpdatedText}</span>
    {/if}
    {#if onNotificationClick}
      <NotificationBell onclick={onNotificationClick} />
    {/if}
    <button
      class="refresh-btn"
      onclick={handleRefresh}
      disabled={$repoStore.isLoading}
      title="Refresh repositories (R)"
      aria-label="Refresh repositories"
    >
      {#if $repoStore.isLoading}
        <span class="spinner small"></span>
      {:else}
        <svg class="refresh-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M8 3a5 5 0 1 0 4.546 2.914.5.5 0 0 1 .908-.417A6 6 0 1 1 8 2v1z"/>
          <path d="M8 4.466V.534a.25.25 0 0 1 .41-.192l2.36 1.966c.12.1.12.284 0 .384L8.41 4.658A.25.25 0 0 1 8 4.466z"/>
        </svg>
      {/if}
    </button>
  </div>
</header>

<style>
  .header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: var(--space-md);
    border-bottom: 1px solid rgba(255, 255, 255, 0.1);
    flex-shrink: 0;
  }

  .user-info {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    min-width: 0;
  }

  .avatar,
  .avatar-placeholder {
    width: 24px;
    height: 24px;
    border-radius: 50%;
    flex-shrink: 0;
  }

  .avatar-placeholder {
    background-color: var(--bg-hover);
  }

  .username {
    font-weight: 500;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .sync-info {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    flex-shrink: 0;
  }

  .last-synced {
    color: var(--text-secondary);
    font-size: 11px;
  }

  .refresh-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 28px;
    height: 28px;
    padding: 0;
    border-radius: var(--radius-sm);
  }

  .refresh-btn:hover:not(:disabled) {
    background-color: var(--bg-hover);
  }

  .refresh-icon {
    width: 14px;
    height: 14px;
  }

  .spinner.small {
    width: 14px;
    height: 14px;
    border-width: 2px;
  }
</style>
