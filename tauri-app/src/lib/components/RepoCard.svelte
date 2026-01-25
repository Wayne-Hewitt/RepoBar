<script lang="ts">
  import type { Repository } from '$lib/types';
  import StatusBadge from './StatusBadge.svelte';
  import { openUrl } from '$lib/api';

  interface Props {
    repo: Repository;
    isSelected?: boolean;
    dataIndex?: number;
  }

  let { repo, isSelected = false, dataIndex = -1 }: Props = $props();

  // Format relative time
  function formatRelativeTime(dateString: string | undefined): string {
    if (!dateString) return '';

    const date = new Date(dateString);
    const now = new Date();
    const diffMs = now.getTime() - date.getTime();
    const diffSecs = Math.floor(diffMs / 1000);
    const diffMins = Math.floor(diffSecs / 60);
    const diffHours = Math.floor(diffMins / 60);
    const diffDays = Math.floor(diffHours / 24);

    if (diffDays > 30) {
      const diffMonths = Math.floor(diffDays / 30);
      return `${diffMonths}mo ago`;
    } else if (diffDays > 0) {
      return `${diffDays}d ago`;
    } else if (diffHours > 0) {
      return `${diffHours}h ago`;
    } else if (diffMins > 0) {
      return `${diffMins}m ago`;
    } else {
      return 'just now';
    }
  }

  async function handleClick() {
    try {
      await openUrl(repo.html_url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  // Determine CI status (placeholder - will be enhanced when CI data is available)
  function getCIStatus(): 'passing' | 'failing' | 'pending' | 'unknown' {
    // For now, return unknown. This will be enhanced when we add CI status API
    return 'unknown';
  }

  // Get language color class
  function getLangClass(language: string | undefined): string {
    if (!language) return '';
    return `lang-${language.toLowerCase().replace(/[^a-z]/g, '')}`;
  }
</script>

<button
  class="repo-card card"
  class:selected={isSelected}
  onclick={handleClick}
  data-repo-index={dataIndex}
  title="Open {repo.full_name} on GitHub"
>
  <div class="repo-header">
    <span class="repo-name truncate">{repo.full_name}</span>
    <StatusBadge status={getCIStatus()} />
  </div>

  <div class="repo-meta">
    {#if repo.language}
      <span class="lang">
        <span class="lang-dot {getLangClass(repo.language)}"></span>
        {repo.language}
      </span>
    {/if}

    {#if repo.stargazers_count && repo.stargazers_count > 0}
      <span class="stat" title="{repo.stargazers_count} stars">
        <svg class="stat-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M8 .25a.75.75 0 0 1 .673.418l1.882 3.815 4.21.612a.75.75 0 0 1 .416 1.279l-3.046 2.97.719 4.192a.75.75 0 0 1-1.088.791L8 12.347l-3.766 1.98a.75.75 0 0 1-1.088-.79l.72-4.194L.818 6.374a.75.75 0 0 1 .416-1.28l4.21-.611L7.327.668A.75.75 0 0 1 8 .25z"/>
        </svg>
        {repo.stargazers_count}
      </span>
    {/if}

    {#if repo.forks_count && repo.forks_count > 0}
      <span class="stat" title="{repo.forks_count} forks">
        <svg class="stat-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M5 5.372v.878c0 .414.336.75.75.75h4.5a.75.75 0 0 0 .75-.75v-.878a2.25 2.25 0 1 1 1.5 0v.878a2.25 2.25 0 0 1-2.25 2.25h-1.5v2.128a2.251 2.251 0 1 1-1.5 0V8.5h-1.5A2.25 2.25 0 0 1 3.5 6.25v-.878a2.25 2.25 0 1 1 1.5 0ZM5 3.25a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Zm6.75.75a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5Zm-3 8.75a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Z"/>
        </svg>
        {repo.forks_count}
      </span>
    {/if}

    {#if repo.open_issues_count && repo.open_issues_count > 0}
      <span class="stat" title="{repo.open_issues_count} open issues">
        <svg class="stat-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z"/>
          <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
        </svg>
        {repo.open_issues_count}
      </span>
    {/if}

    {#if repo.pushed_at}
      <span class="pushed" title="Last pushed">
        {formatRelativeTime(repo.pushed_at)}
      </span>
    {/if}
  </div>
</button>

<style>
  .repo-card {
    cursor: pointer;
    text-align: left;
    width: 100%;
    display: flex;
    flex-direction: column;
    gap: var(--space-xs);
    transition: background-color 0.1s ease, border-color 0.1s ease;
  }

  .repo-card.selected {
    background-color: var(--bg-hover);
    border-color: var(--accent);
    outline: none;
  }

  .repo-card:focus {
    outline: none;
  }

  .repo-card:focus-visible {
    border-color: var(--accent);
  }

  .repo-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: var(--space-sm);
  }

  .repo-name {
    font-weight: 500;
    color: var(--accent);
    flex: 1;
    min-width: 0;
  }

  .repo-meta {
    display: flex;
    align-items: center;
    gap: var(--space-md);
    font-size: 11px;
    color: var(--text-secondary);
  }

  .lang {
    display: flex;
    align-items: center;
    gap: var(--space-xs);
  }

  .stat {
    display: flex;
    align-items: center;
    gap: 2px;
  }

  .stat-icon {
    width: 12px;
    height: 12px;
  }

  .pushed {
    margin-left: auto;
  }

  /* Respect reduced motion */
  @media (prefers-reduced-motion: reduce) {
    .repo-card {
      transition: none;
    }
  }
</style>
