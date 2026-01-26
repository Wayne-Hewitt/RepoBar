<script lang="ts">
  import type { ActivityEvent } from '$lib/types';
  import { getUserActivity, openUrl } from '$lib/api';
  import { repoStore } from '$lib/stores/repos';

  let events: ActivityEvent[] = $state([]);
  let loading = $state(false);
  let error = $state(false);
  let expanded = $state(false);

  // Load activity when user is available
  $effect(() => {
    const username = $repoStore.user?.login;
    if (username && events.length === 0 && !loading && !error) {
      loadActivity(username);
    }
  });

  async function loadActivity(username: string) {
    loading = true;
    error = false;
    try {
      events = await getUserActivity(username, 5);
    } catch (err) {
      console.error('Failed to load activity:', err);
      error = true;
    } finally {
      loading = false;
    }
  }

  function formatRelativeTime(dateString: string | undefined): string {
    if (!dateString) return '';
    const date = new Date(dateString);
    const now = new Date();
    const diffMs = now.getTime() - date.getTime();
    const diffMins = Math.floor(diffMs / 60000);
    const diffHours = Math.floor(diffMins / 60);
    const diffDays = Math.floor(diffHours / 24);

    if (diffDays > 0) return `${diffDays}d`;
    if (diffHours > 0) return `${diffHours}h`;
    if (diffMins > 0) return `${diffMins}m`;
    return 'now';
  }

  function getEventIcon(type: string): string {
    switch (type) {
      case 'PushEvent':
        return 'M8.79 1.57a.75.75 0 0 1 .42.67v7.18l2.72-2.72a.751.751 0 0 1 1.042.018.751.751 0 0 1 .018 1.042l-4 4a.75.75 0 0 1-1.06 0l-4-4a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L7.5 9.42V2.24a.75.75 0 0 1 .29-.67ZM14 14.75a.75.75 0 0 1-.75.75h-10.5a.75.75 0 0 1 0-1.5h10.5a.75.75 0 0 1 .75.75Z';
      case 'PullRequestEvent':
        return 'M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354Z';
      case 'IssuesEvent':
      case 'IssueCommentEvent':
        return 'M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3ZM8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z';
      case 'CreateEvent':
        return 'M9.5 3.25a2.25 2.25 0 1 1 3 2.122V6A2.5 2.5 0 0 1 10 8.5H6a1 1 0 0 0-1 1v1.128a2.251 2.251 0 1 1-1.5 0V5.372a2.25 2.25 0 1 1 1.5 0v1.836A2.493 2.493 0 0 1 6 7h4a1 1 0 0 0 1-1v-.628A2.25 2.25 0 0 1 9.5 3.25Z';
      case 'DeleteEvent':
        return 'M11 1.75V3h2.25a.75.75 0 0 1 0 1.5H2.75a.75.75 0 0 1 0-1.5H5V1.75C5 .784 5.784 0 6.75 0h2.5C10.216 0 11 .784 11 1.75ZM4.496 6.675l.66 6.6a.25.25 0 0 0 .249.225h5.19a.25.25 0 0 0 .249-.225l.66-6.6a.75.75 0 0 1 1.492.149l-.66 6.6A1.748 1.748 0 0 1 10.595 15h-5.19a1.75 1.75 0 0 1-1.741-1.575l-.66-6.6a.75.75 0 1 1 1.492-.15ZM6.5 1.75V3h3V1.75a.25.25 0 0 0-.25-.25h-2.5a.25.25 0 0 0-.25.25Z';
      case 'WatchEvent':
        return 'M8 .25a.75.75 0 0 1 .673.418l1.882 3.815 4.21.612a.75.75 0 0 1 .416 1.279l-3.046 2.97.719 4.192a.751.751 0 0 1-1.088.791L8 12.347l-3.766 1.98a.75.75 0 0 1-1.088-.79l.72-4.194L.818 6.374a.75.75 0 0 1 .416-1.28l4.21-.611L7.327.668A.75.75 0 0 1 8 .25Z';
      case 'ForkEvent':
        return 'M5 5.372v.878c0 .414.336.75.75.75h4.5a.75.75 0 0 0 .75-.75v-.878a2.25 2.25 0 1 1 1.5 0v.878a2.25 2.25 0 0 1-2.25 2.25h-1.5v2.128a2.251 2.251 0 1 1-1.5 0V8.5h-1.5A2.25 2.25 0 0 1 3.5 6.25v-.878a2.25 2.25 0 1 1 1.5 0Z';
      case 'ReleaseEvent':
        return 'M1 7.775V2.75C1 1.784 1.784 1 2.75 1h5.025c.464 0 .91.184 1.238.513l6.25 6.25a1.75 1.75 0 0 1 0 2.474l-5.026 5.026a1.75 1.75 0 0 1-2.474 0l-6.25-6.25A1.752 1.752 0 0 1 1 7.775Z';
      case 'CommitCommentEvent':
      case 'PullRequestReviewEvent':
      case 'PullRequestReviewCommentEvent':
        return 'M1 2.75C1 1.784 1.784 1 2.75 1h10.5c.966 0 1.75.784 1.75 1.75v7.5A1.75 1.75 0 0 1 13.25 12H9.06l-2.573 2.573A1.458 1.458 0 0 1 4 13.543V12H2.75A1.75 1.75 0 0 1 1 10.25Z';
      default:
        return 'M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z';
    }
  }

  function getEventDescription(event: ActivityEvent): string {
    const repoName = event.repo.name.split('/')[1] || event.repo.name;
    switch (event.type) {
      case 'PushEvent':
        return `Pushed to ${repoName}`;
      case 'PullRequestEvent':
        return `PR in ${repoName}`;
      case 'IssuesEvent':
        return `Issue in ${repoName}`;
      case 'IssueCommentEvent':
        return `Commented in ${repoName}`;
      case 'CreateEvent':
        return `Created in ${repoName}`;
      case 'DeleteEvent':
        return `Deleted in ${repoName}`;
      case 'WatchEvent':
        return `Starred ${repoName}`;
      case 'ForkEvent':
        return `Forked ${repoName}`;
      case 'ReleaseEvent':
        return `Released in ${repoName}`;
      case 'PullRequestReviewEvent':
        return `Reviewed in ${repoName}`;
      case 'PullRequestReviewCommentEvent':
        return `Review comment in ${repoName}`;
      default:
        return `Activity in ${repoName}`;
    }
  }

  async function handleEventClick(event: ActivityEvent) {
    // Construct GitHub URL from repo name
    const url = `https://github.com/${event.repo.name}`;
    try {
      await openUrl(url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  function toggleExpanded() {
    expanded = !expanded;
  }
</script>

{#if events.length > 0}
  <div class="activity-feed">
    <button class="activity-header" onclick={toggleExpanded}>
      <svg class="activity-icon" viewBox="0 0 16 16" fill="currentColor">
        <path d="M.427 1.927A.25.25 0 0 1 .643 1.5h3.646a.25.25 0 0 1 .177.427L3.247 3.147a.25.25 0 0 1-.354 0L1.644 1.927A.25.25 0 0 1 .427 1.927ZM6 5a.75.75 0 0 0 0 1.5h7a.75.75 0 0 0 0-1.5H6ZM3.5 8a.75.75 0 0 0 0 1.5h10a.75.75 0 0 0 0-1.5h-10ZM.75 11a.75.75 0 0 0 0 1.5h12.5a.75.75 0 0 0 0-1.5H.75Z"/>
      </svg>
      <span class="activity-title">Recent Activity</span>
      <span class="activity-count">{events.length}</span>
      <svg class="chevron" class:expanded viewBox="0 0 16 16" fill="currentColor">
        <path fill-rule="evenodd" d="M12.78 5.22a.75.75 0 0 1 0 1.06l-4.25 4.25a.75.75 0 0 1-1.06 0L3.22 6.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L8 8.94l3.72-3.72a.75.75 0 0 1 1.06 0Z"/>
      </svg>
    </button>

    {#if expanded}
      <div class="activity-list">
        {#each events as event}
          <button class="activity-item" onclick={() => handleEventClick(event)}>
            <svg class="event-icon" viewBox="0 0 16 16" fill="currentColor">
              <path d={getEventIcon(event.type)}/>
            </svg>
            <span class="event-desc">{getEventDescription(event)}</span>
            <span class="event-time">{formatRelativeTime(event.created_at)}</span>
          </button>
        {/each}
      </div>
    {/if}
  </div>
{/if}

<style>
  .activity-feed {
    border-bottom: 1px solid rgba(255, 255, 255, 0.08);
  }

  .activity-header {
    display: flex;
    align-items: center;
    gap: 8px;
    width: 100%;
    padding: 10px 14px;
    background: transparent;
    border: none;
    cursor: pointer;
    text-align: left;
    color: var(--text-primary);
    transition: background-color 0.15s ease;
  }

  .activity-header:hover {
    background: rgba(255, 255, 255, 0.04);
  }

  .activity-icon {
    width: 14px;
    height: 14px;
    color: var(--text-secondary);
  }

  .activity-title {
    flex: 1;
    font-size: 12px;
    font-weight: 500;
    color: var(--text-secondary);
  }

  .activity-count {
    font-size: 11px;
    color: var(--text-secondary);
    background: rgba(255, 255, 255, 0.1);
    padding: 2px 6px;
    border-radius: 10px;
  }

  .chevron {
    width: 12px;
    height: 12px;
    color: var(--text-secondary);
    transition: transform 0.15s ease;
  }

  .chevron.expanded {
    transform: rotate(180deg);
  }

  .activity-list {
    padding: 0 8px 8px;
  }

  .activity-item {
    display: flex;
    align-items: center;
    gap: 8px;
    width: 100%;
    padding: 8px 10px;
    background: transparent;
    border: none;
    border-radius: 6px;
    cursor: pointer;
    text-align: left;
    color: var(--text-primary);
    transition: background-color 0.15s ease;
  }

  .activity-item:hover {
    background: rgba(255, 255, 255, 0.06);
  }

  .event-icon {
    width: 12px;
    height: 12px;
    color: var(--text-secondary);
    flex-shrink: 0;
  }

  .event-desc {
    flex: 1;
    font-size: 12px;
    color: var(--text-primary);
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .event-time {
    font-size: 11px;
    color: var(--text-secondary);
    flex-shrink: 0;
  }

  @media (prefers-reduced-motion: reduce) {
    .activity-header,
    .activity-item,
    .chevron {
      transition: none;
    }
  }
</style>
