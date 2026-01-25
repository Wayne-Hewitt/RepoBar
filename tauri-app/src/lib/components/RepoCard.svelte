<script lang="ts">
  import type { Repository, CIStatusType } from '$lib/types';
  import StatusBadge from './StatusBadge.svelte';
  import RepoDetails from './RepoDetails.svelte';
  import { openUrl } from '$lib/api';
  import { repoStore } from '$lib/stores/repos';

  interface Props {
    repo: Repository;
    isSelected?: boolean;
    dataIndex?: number;
  }

  let { repo, isSelected = false, dataIndex = -1 }: Props = $props();

  // Expanded state
  let expanded = $state(false);

  // Get CI status from store (reactive)
  let ciStatus = $derived($repoStore.ciStatuses[repo.id]?.status as CIStatusType || 'unknown');

  // Get PR count from store (reactive)
  let openPRs = $derived($repoStore.prCounts[repo.id]?.open_prs || 0);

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

  function handleCardClick() {
    expanded = !expanded;
  }

  async function handleOpenRepo(event: MouseEvent) {
    event.stopPropagation();
    try {
      await openUrl(repo.html_url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  async function handleOpenCIStatus(event: MouseEvent) {
    event.stopPropagation();
    const ciStatusData = $repoStore.ciStatuses[repo.id];
    if (ciStatusData?.html_url) {
      try {
        await openUrl(ciStatusData.html_url);
      } catch (err) {
        console.error('Failed to open CI URL:', err);
      }
    }
  }

  // Get language color class
  function getLangClass(language: string | undefined): string {
    if (!language) return '';
    return `lang-${language.toLowerCase().replace(/[^a-z]/g, '')}`;
  }
</script>

<div
  class="repo-card card"
  class:selected={isSelected}
  class:expanded
  data-repo-index={dataIndex}
>
  <div class="repo-header">
    <button
      class="repo-header-btn"
      onclick={handleCardClick}
      title={expanded ? "Collapse" : "Expand to see details"}
    >
      <span class="expand-icon">{expanded ? '▼' : '▶'}</span>
      <span class="repo-name truncate">{repo.full_name}</span>
    </button>
    <button
      class="ci-badge-btn"
      onclick={handleOpenCIStatus}
      title={ciStatus !== 'unknown' ? 'View CI runs' : 'CI status unknown'}
    >
      <StatusBadge status={ciStatus} />
    </button>
  </div>

  <button
    class="repo-meta-btn"
    onclick={handleCardClick}
  >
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

      {#if openPRs > 0}
        <span class="stat" title="{openPRs} open pull requests">
          <svg class="stat-icon" viewBox="0 0 16 16" fill="currentColor">
            <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354ZM3.75 2.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm0 9.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm8.25.75a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Z"/>
          </svg>
          {openPRs}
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

  {#if expanded}
    <RepoDetails {repo} />
    <button class="open-repo-btn" onclick={handleOpenRepo}>
      <svg class="open-icon" viewBox="0 0 16 16" fill="currentColor">
        <path d="M3.75 2h3.5a.75.75 0 0 1 0 1.5h-3.5a.25.25 0 0 0-.25.25v8.5c0 .138.112.25.25.25h8.5a.25.25 0 0 0 .25-.25v-3.5a.75.75 0 0 1 1.5 0v3.5A1.75 1.75 0 0 1 12.25 14h-8.5A1.75 1.75 0 0 1 2 12.25v-8.5C2 2.784 2.784 2 3.75 2Zm6.854-1h4.146a.25.25 0 0 1 .25.25v4.146a.25.25 0 0 1-.427.177L13.03 4.03 9.28 7.78a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l3.75-3.75-1.543-1.543A.25.25 0 0 1 10.604 1Z"/>
      </svg>
      Open on GitHub
    </button>
  {/if}
</div>

<style>
  .repo-card {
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

  .repo-card.expanded {
    border-color: var(--accent);
  }

  .repo-header-btn {
    cursor: pointer;
    background: transparent;
    border: none;
    padding: 0;
    width: 100%;
    text-align: left;
    color: inherit;
  }

  .repo-header-btn:focus {
    outline: none;
  }

  .repo-meta-btn {
    cursor: pointer;
    background: transparent;
    border: none;
    padding: 0;
    width: 100%;
    text-align: left;
    color: inherit;
  }

  .repo-meta-btn:focus {
    outline: none;
  }

  .repo-header {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
  }

  .expand-icon {
    font-size: 8px;
    color: var(--text-secondary);
    flex-shrink: 0;
    width: 10px;
  }

  .repo-name {
    font-weight: 500;
    color: var(--accent);
    flex: 1;
    min-width: 0;
  }

  .ci-badge-btn {
    background: transparent;
    border: none;
    padding: 2px;
    cursor: pointer;
    border-radius: var(--radius-sm);
    transition: background-color 0.1s ease;
  }

  .ci-badge-btn:hover {
    background-color: var(--bg-hover);
  }

  .repo-meta {
    display: flex;
    align-items: center;
    gap: var(--space-md);
    font-size: 11px;
    color: var(--text-secondary);
    padding-left: 18px; /* Align with repo name (expand icon width + gap) */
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

  .open-repo-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: var(--space-xs);
    margin-top: var(--space-sm);
    padding: var(--space-sm);
    background: var(--accent);
    border: none;
    border-radius: var(--radius-sm);
    color: white;
    font-size: 12px;
    font-weight: 500;
    cursor: pointer;
    transition: background-color 0.1s ease;
  }

  .open-repo-btn:hover {
    background-color: var(--accent-hover, #2188ff);
  }

  .open-icon {
    width: 14px;
    height: 14px;
  }

  /* Respect reduced motion */
  @media (prefers-reduced-motion: reduce) {
    .repo-card,
    .ci-badge-btn,
    .open-repo-btn,
    .repo-header-btn,
    .repo-meta-btn {
      transition: none;
    }
  }
</style>
