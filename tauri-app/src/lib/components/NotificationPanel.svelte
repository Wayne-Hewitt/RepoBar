<script lang="ts">
  import { notificationStore } from '$lib/stores/notifications.svelte';
  import { openUrl } from '$lib/api';
  import { NotificationReasonLabels } from '$lib/types';
  import type { GitHubNotification } from '$lib/types';

  interface Props {
    onClose: () => void;
  }

  let { onClose }: Props = $props();

  let notifications = $derived(notificationStore.notifications);
  let loading = $derived(notificationStore.loading);
  let error = $derived(notificationStore.error);
  let unreadCount = $derived(notificationStore.unreadCount);

  let showAll = $state(false);
  let markingAllRead = $state(false);

  // Filtered notifications based on showAll toggle
  let displayedNotifications = $derived(
    showAll ? notifications : notifications.filter(n => n.unread)
  );

  function formatRelativeTime(dateString: string): string {
    const date = new Date(dateString);
    const now = new Date();
    const diffMs = now.getTime() - date.getTime();
    const diffMins = Math.floor(diffMs / 60000);
    const diffHours = Math.floor(diffMins / 60);
    const diffDays = Math.floor(diffHours / 24);

    if (diffMins < 1) return 'just now';
    if (diffMins < 60) return `${diffMins}m`;
    if (diffHours < 24) return `${diffHours}h`;
    if (diffDays < 7) return `${diffDays}d`;
    return date.toLocaleDateString();
  }

  function getReasonLabel(reason: string): string {
    return NotificationReasonLabels[reason] || reason;
  }

  function getSubjectIcon(type: string): string {
    switch (type) {
      case 'Issue':
        return 'M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3ZM8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z';
      case 'PullRequest':
        return 'M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354Z';
      case 'Release':
        return 'M1 7.775V2.75C1 1.784 1.784 1 2.75 1h5.025c.464 0 .91.184 1.238.513l6.25 6.25a1.75 1.75 0 0 1 0 2.474l-5.026 5.026a1.75 1.75 0 0 1-2.474 0l-6.25-6.25A1.752 1.752 0 0 1 1 7.775Zm1.5 0c0 .066.026.13.073.177l6.25 6.25a.25.25 0 0 0 .354 0l5.025-5.025a.25.25 0 0 0 0-.354l-6.25-6.25a.25.25 0 0 0-.177-.073H2.75a.25.25 0 0 0-.25.25ZM6 5a1 1 0 1 1 0 2 1 1 0 0 1 0-2Z';
      case 'Commit':
        return 'M11.93 8.5a4.002 4.002 0 0 1-7.86 0H.75a.75.75 0 0 1 0-1.5h3.32a4.002 4.002 0 0 1 7.86 0h3.32a.75.75 0 0 1 0 1.5Zm-1.43-.75a2.5 2.5 0 1 0-5 0 2.5 2.5 0 0 0 5 0Z';
      case 'Discussion':
        return 'M1.75 1h8.5c.966 0 1.75.784 1.75 1.75v5.5A1.75 1.75 0 0 1 10.25 10H7.061l-2.574 2.573A1.458 1.458 0 0 1 2 11.543V10h-.25A1.75 1.75 0 0 1 0 8.25v-5.5C0 1.784.784 1 1.75 1ZM1.5 2.75v5.5c0 .138.112.25.25.25h1a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h3.5a.25.25 0 0 0 .25-.25v-5.5a.25.25 0 0 0-.25-.25h-8.5a.25.25 0 0 0-.25.25Zm13 2a.25.25 0 0 0-.25-.25h-.5a.75.75 0 0 1 0-1.5h.5c.966 0 1.75.784 1.75 1.75v5.5A1.75 1.75 0 0 1 14.25 12H14v1.543a1.458 1.458 0 0 1-2.487 1.03L9.22 12.28a.749.749 0 0 1 .326-1.275.749.749 0 0 1 .734.215l2.22 2.22V12a.75.75 0 0 1 .75-.75h.5a.25.25 0 0 0 .25-.25Z';
      default:
        return 'M8 16A8 8 0 1 1 8 0a8 8 0 0 1 0 16Zm.93-9.412-1 4.705c-.07.34.029.533.304.533.194 0 .487-.07.686-.246l-.088.416c-.287.346-.92.598-1.465.598-.703 0-1.002-.422-.808-1.319l.738-3.468c.064-.293.006-.399-.287-.47l-.451-.081.082-.381 2.29-.287ZM8 5.5a1 1 0 1 0 0-2 1 1 0 0 0 0 2Z';
    }
  }

  async function handleNotificationClick(notification: GitHubNotification) {
    // Construct the URL from the notification
    // The subject.url is an API URL, we need to convert it to a web URL
    let webUrl = notification.repository.html_url;

    if (notification.subject.url) {
      // Convert API URL to web URL
      // e.g., https://api.github.com/repos/owner/repo/issues/1 -> https://github.com/owner/repo/issues/1
      const apiUrl = notification.subject.url;
      const match = apiUrl.match(/repos\/([^/]+\/[^/]+)\/(issues|pulls|releases|commits)\/(.+)/);
      if (match) {
        const [, repoPath, type, id] = match;
        const webType = type === 'pulls' ? 'pull' : type;
        webUrl = `https://github.com/${repoPath}/${webType}/${id}`;
      }
    }

    // Mark as read and open URL
    if (notification.unread) {
      await notificationStore.markAsRead(notification.id);
    }

    await openUrl(webUrl);
  }

  async function handleMarkAllRead() {
    markingAllRead = true;
    await notificationStore.markAllAsRead();
    markingAllRead = false;
  }

  function handleRefresh() {
    notificationStore.fetchNotifications(showAll);
  }
</script>

<div class="notification-panel">
  <div class="panel-header">
    <button class="back-btn" onclick={onClose} aria-label="Close notifications">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path fill-rule="evenodd" d="M9.78 12.78a.75.75 0 0 1-1.06 0L4.47 8.53a.75.75 0 0 1 0-1.06l4.25-4.25a.751.751 0 0 1 1.042.018.751.751 0 0 1 .018 1.042L6.06 8l3.72 3.72a.75.75 0 0 1 0 1.06Z"/>
      </svg>
    </button>
    <h2 class="panel-title">Notifications</h2>
    <div class="header-actions">
      <button
        class="action-btn"
        onclick={handleRefresh}
        disabled={loading}
        aria-label="Refresh notifications"
        title="Refresh"
      >
        <svg class:spinning={loading} viewBox="0 0 16 16" fill="currentColor">
          <path d="M1.705 8.005a.75.75 0 0 1 .834.656 5.5 5.5 0 0 0 9.592 2.97l-1.204-1.204a.25.25 0 0 1 .177-.427h3.646a.25.25 0 0 1 .25.25v3.646a.25.25 0 0 1-.427.177l-1.38-1.38A7.002 7.002 0 0 1 1.05 8.84a.75.75 0 0 1 .656-.834ZM8 2.5a5.487 5.487 0 0 0-4.131 1.869l1.204 1.204A.25.25 0 0 1 4.896 6H1.25a.25.25 0 0 1-.25-.25V2.104a.25.25 0 0 1 .427-.177l1.38 1.38A7.002 7.002 0 0 1 14.95 7.16a.75.75 0 0 1-1.49.178A5.5 5.5 0 0 0 8 2.5Z"/>
        </svg>
      </button>
      {#if unreadCount > 0}
        <button
          class="action-btn text-btn"
          onclick={handleMarkAllRead}
          disabled={markingAllRead}
          aria-label="Mark all as read"
        >
          {markingAllRead ? 'Marking...' : 'Mark all read'}
        </button>
      {/if}
    </div>
  </div>

  <!-- Filter toggle -->
  <div class="filter-toggle">
    <button
      class="toggle-btn"
      class:active={!showAll}
      onclick={() => showAll = false}
    >
      Unread ({unreadCount})
    </button>
    <button
      class="toggle-btn"
      class:active={showAll}
      onclick={() => showAll = true}
    >
      All
    </button>
  </div>

  {#if error}
    <div class="error-state">{error}</div>
  {:else if loading && notifications.length === 0}
    <div class="loading-state">
      <span class="spinner"></span>
      <span>Loading notifications...</span>
    </div>
  {:else if displayedNotifications.length === 0}
    <div class="empty-state">
      {showAll ? 'No notifications' : 'No unread notifications'}
    </div>
  {:else}
    <div class="notification-list">
      {#each displayedNotifications as notification}
        <button
          class="notification-item"
          class:unread={notification.unread}
          onclick={() => handleNotificationClick(notification)}
        >
          <!-- Subject icon -->
          <div class="notification-icon">
            <svg viewBox="0 0 16 16" fill="currentColor">
              <path d={getSubjectIcon(notification.subject.type)} />
            </svg>
          </div>

          <!-- Content -->
          <div class="notification-content">
            <div class="notification-title">{notification.subject.title}</div>
            <div class="notification-meta">
              <span class="notification-repo">{notification.repository.full_name}</span>
              <span class="notification-reason">{getReasonLabel(notification.reason)}</span>
              <span class="notification-time">{formatRelativeTime(notification.updated_at)}</span>
            </div>
          </div>

          <!-- Unread indicator -->
          {#if notification.unread}
            <div class="unread-dot" aria-label="Unread"></div>
          {/if}
        </button>
      {/each}
    </div>
  {/if}
</div>

<style>
  .notification-panel {
    display: flex;
    flex-direction: column;
    height: 100%;
    background: var(--bg-primary);
  }

  .panel-header {
    display: flex;
    align-items: center;
    gap: 8px;
    padding: 12px;
    border-bottom: 1px solid var(--border-color);
    flex-shrink: 0;
  }

  .back-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 28px;
    height: 28px;
    padding: 0;
    background: transparent;
    border: none;
    border-radius: 6px;
    color: var(--text-secondary);
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .back-btn:hover {
    background: rgba(255, 255, 255, 0.08);
    color: var(--text-primary);
  }

  .back-btn svg {
    width: 16px;
    height: 16px;
  }

  .panel-title {
    flex: 1;
    font-size: 14px;
    font-weight: 600;
    color: var(--text-primary);
    margin: 0;
  }

  .header-actions {
    display: flex;
    align-items: center;
    gap: 8px;
  }

  .action-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 4px 8px;
    background: transparent;
    border: none;
    border-radius: 6px;
    color: var(--text-secondary);
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .action-btn:hover:not(:disabled) {
    background: rgba(255, 255, 255, 0.08);
    color: var(--text-primary);
  }

  .action-btn:disabled {
    opacity: 0.5;
    cursor: not-allowed;
  }

  .action-btn svg {
    width: 14px;
    height: 14px;
  }

  .action-btn.text-btn {
    font-size: 12px;
  }

  .spinning {
    animation: spin 1s linear infinite;
  }

  @keyframes spin {
    from { transform: rotate(0deg); }
    to { transform: rotate(360deg); }
  }

  .filter-toggle {
    display: flex;
    gap: 4px;
    padding: 8px 12px;
    border-bottom: 1px solid var(--border-color);
    flex-shrink: 0;
  }

  .toggle-btn {
    padding: 4px 12px;
    background: transparent;
    border: none;
    border-radius: 16px;
    color: var(--text-secondary);
    font-size: 12px;
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .toggle-btn:hover {
    background: rgba(255, 255, 255, 0.08);
  }

  .toggle-btn.active {
    background: rgba(255, 255, 255, 0.12);
    color: var(--text-primary);
    font-weight: 500;
  }

  .loading-state,
  .empty-state,
  .error-state {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 8px;
    padding: 40px 20px;
    color: var(--text-secondary);
    font-size: 13px;
  }

  .error-state {
    color: var(--status-error);
  }

  .notification-list {
    flex: 1;
    overflow-y: auto;
  }

  .notification-item {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    width: 100%;
    padding: 12px;
    background: transparent;
    border: none;
    border-bottom: 1px solid var(--border-color);
    text-align: left;
    cursor: pointer;
    transition: background-color 0.15s ease;
  }

  .notification-item:hover {
    background: rgba(255, 255, 255, 0.04);
  }

  .notification-item.unread {
    background: rgba(47, 129, 247, 0.08);
  }

  .notification-item.unread:hover {
    background: rgba(47, 129, 247, 0.12);
  }

  .notification-icon {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 24px;
    height: 24px;
    flex-shrink: 0;
    color: var(--text-secondary);
  }

  .notification-icon svg {
    width: 16px;
    height: 16px;
  }

  .notification-content {
    flex: 1;
    min-width: 0;
  }

  .notification-title {
    font-size: 13px;
    font-weight: 500;
    color: var(--text-primary);
    line-height: 1.4;
    overflow: hidden;
    text-overflow: ellipsis;
    display: -webkit-box;
    -webkit-line-clamp: 2;
    -webkit-box-orient: vertical;
  }

  .notification-meta {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
    margin-top: 4px;
    font-size: 11px;
    color: var(--text-secondary);
  }

  .notification-repo {
    color: var(--text-secondary);
  }

  .notification-reason {
    background: rgba(255, 255, 255, 0.08);
    padding: 1px 6px;
    border-radius: 4px;
  }

  .notification-time {
    opacity: 0.7;
  }

  .unread-dot {
    width: 8px;
    height: 8px;
    background: var(--accent-color);
    border-radius: 50%;
    flex-shrink: 0;
    margin-top: 8px;
  }
</style>
