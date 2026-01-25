<script lang="ts">
  import type { Repository, CIStatusType } from '$lib/types';
  import { repoStore } from '$lib/stores/repos';
  import { navigationStore } from '$lib/stores/navigation';
  import { openUrl } from '$lib/api';

  interface Props {
    repo: Repository;
    isSelected?: boolean;
    dataIndex?: number;
  }

  let { repo, isSelected = false, dataIndex = -1 }: Props = $props();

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

  function handleClick() {
    navigationStore.openRepo(repo);
  }

  async function handleOpenGitHub(e: MouseEvent) {
    e.stopPropagation();
    try {
      await openUrl(repo.html_url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  // Get CI status pill class
  function getCIStatusClass(status: CIStatusType): string {
    switch (status) {
      case 'success': return 'success';
      case 'failure': return 'error';
      case 'pending': return 'warning';
      default: return 'neutral';
    }
  }

  // Get CI status label
  function getCIStatusLabel(status: CIStatusType): string {
    switch (status) {
      case 'success': return 'Passing';
      case 'failure': return 'Failing';
      case 'pending': return 'Pending';
      case 'no_runs': return 'No CI';
      default: return 'Unknown';
    }
  }

  // Get language color class
  function getLangClass(language: string | undefined): string {
    if (!language) return '';
    return `lang-${language.toLowerCase().replace(/[^a-z]/g, '')}`;
  }
</script>

<div
  class="repo-card glass-card"
  class:selected={isSelected}
  data-repo-index={dataIndex}
  role="button"
  tabindex="0"
  onclick={handleClick}
  onkeydown={(e) => e.key === 'Enter' && handleClick()}
>
  <!-- Header: Repo name + external link -->
  <div class="card-header">
    <span class="repo-name">{repo.full_name}</span>
    <button class="external-link" onclick={handleOpenGitHub} title="Open in GitHub">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path d="M3.75 2h3.5a.75.75 0 0 1 0 1.5h-3.5a.25.25 0 0 0-.25.25v8.5c0 .138.112.25.25.25h8.5a.25.25 0 0 0 .25-.25v-3.5a.75.75 0 0 1 1.5 0v3.5A1.75 1.75 0 0 1 12.25 14h-8.5A1.75 1.75 0 0 1 2 12.25v-8.5C2 2.784 2.784 2 3.75 2Zm6.854-1h4.146a.25.25 0 0 1 .25.25v4.146a.25.25 0 0 1-.427.177L13.03 4.03 9.28 7.78a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l3.75-3.75-1.543-1.543A.25.25 0 0 1 10.604 1Z"/>
      </svg>
    </button>
  </div>

  <!-- Stats row with pills -->
  <div class="stats-row">
    <!-- CI Status Pill -->
    <span class="stat-pill {getCIStatusClass(ciStatus)}">
      {#if ciStatus === 'success'}
        <svg viewBox="0 0 16 16" fill="currentColor"><path d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/></svg>
      {:else if ciStatus === 'failure'}
        <svg viewBox="0 0 16 16" fill="currentColor"><path d="M3.72 3.72a.75.75 0 0 1 1.06 0L8 6.94l3.22-3.22a.749.749 0 0 1 1.275.326.749.749 0 0 1-.215.734L9.06 8l3.22 3.22a.749.749 0 0 1-.326 1.275.749.749 0 0 1-.734-.215L8 9.06l-3.22 3.22a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L6.94 8 3.72 4.78a.75.75 0 0 1 0-1.06Z"/></svg>
      {:else if ciStatus === 'pending'}
        <svg viewBox="0 0 16 16" fill="currentColor"><path d="M8 4a4 4 0 1 1 0 8 4 4 0 0 1 0-8Z"/></svg>
      {:else}
        <svg viewBox="0 0 16 16" fill="currentColor"><path d="M0 8a8 8 0 1 1 16 0A8 8 0 0 1 0 8Zm8-6.5a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13Z"/></svg>
      {/if}
      {getCIStatusLabel(ciStatus)}
    </span>

    <!-- Issues Pill -->
    {#if repo.open_issues_count !== undefined}
      <span class="stat-pill accent" title="Open Issues">
        <svg viewBox="0 0 16 16" fill="currentColor">
          <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z"/>
          <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
        </svg>
        {repo.open_issues_count}
      </span>
    {/if}

    <!-- PRs Pill -->
    {#if openPRs > 0}
      <span class="stat-pill accent" title="Open PRs">
        <svg viewBox="0 0 16 16" fill="currentColor">
          <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354ZM3.75 2.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm0 9.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm8.25.75a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Z"/>
        </svg>
        {openPRs}
      </span>
    {/if}

    <!-- Stars Pill -->
    {#if repo.stargazers_count && repo.stargazers_count > 0}
      <span class="stat-pill" title="Stars">
        <svg viewBox="0 0 16 16" fill="currentColor">
          <path d="M8 .25a.75.75 0 0 1 .673.418l1.882 3.815 4.21.612a.75.75 0 0 1 .416 1.279l-3.046 2.97.719 4.192a.75.75 0 0 1-1.088.791L8 12.347l-3.766 1.98a.75.75 0 0 1-1.088-.79l.72-4.194L.818 6.374a.75.75 0 0 1 .416-1.28l4.21-.611L7.327.668A.75.75 0 0 1 8 .25z"/>
        </svg>
        {repo.stargazers_count}
      </span>
    {/if}

    <!-- Forks Pill -->
    {#if repo.forks_count && repo.forks_count > 0}
      <span class="stat-pill" title="Forks">
        <svg viewBox="0 0 16 16" fill="currentColor">
          <path d="M5 5.372v.878c0 .414.336.75.75.75h4.5a.75.75 0 0 0 .75-.75v-.878a2.25 2.25 0 1 1 1.5 0v.878a2.25 2.25 0 0 1-2.25 2.25h-1.5v2.128a2.251 2.251 0 1 1-1.5 0V8.5h-1.5A2.25 2.25 0 0 1 3.5 6.25v-.878a2.25 2.25 0 1 1 1.5 0ZM5 3.25a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Zm6.75.75a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5Zm-3 8.75a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Z"/>
        </svg>
        {repo.forks_count}
      </span>
    {/if}
  </div>

  <!-- Activity line -->
  <div class="activity-line">
    {#if repo.language}
      <span class="lang">
        <span class="lang-dot {getLangClass(repo.language)}"></span>
        {repo.language}
      </span>
    {/if}
    <span class="activity-time">Updated {formatRelativeTime(repo.pushed_at)}</span>
  </div>
</div>

<style>
  .repo-card {
    cursor: pointer;
    text-align: left;
    width: 100%;
    display: flex;
    flex-direction: column;
    gap: var(--space-sm);
    padding: var(--space-md);
    transition: transform 0.15s ease, box-shadow 0.15s ease;
  }

  .repo-card:hover {
    transform: translateY(-1px);
    box-shadow:
      0 6px 20px rgba(0, 0, 0, 0.3),
      inset 0 1px 0 rgba(255, 255, 255, 0.15);
  }

  .repo-card.selected {
    border-color: var(--accent);
    box-shadow:
      0 0 0 1px var(--accent),
      0 4px 16px rgba(88, 166, 255, 0.2);
  }

  .repo-card:focus {
    outline: none;
  }

  .repo-card:focus-visible {
    border-color: var(--accent);
  }

  .card-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: var(--space-sm);
  }

  .repo-name {
    font-weight: 600;
    font-size: 14px;
    color: var(--text-primary);
    flex: 1;
    min-width: 0;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .external-link {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 24px;
    height: 24px;
    padding: 0;
    border-radius: var(--radius-sm);
    color: var(--text-secondary);
    background: transparent;
    flex-shrink: 0;
  }

  .external-link:hover {
    color: var(--accent);
    background: rgba(88, 166, 255, 0.1);
  }

  .external-link svg {
    width: 14px;
    height: 14px;
  }

  .stats-row {
    display: flex;
    flex-wrap: wrap;
    gap: 6px;
  }

  .stats-row .stat-pill {
    font-size: 10px;
    padding: 2px 6px;
  }

  .stats-row .stat-pill svg {
    width: 10px;
    height: 10px;
  }

  .activity-line {
    display: flex;
    align-items: center;
    gap: var(--space-md);
    font-size: 11px;
    color: var(--text-secondary);
    padding-top: var(--space-xs);
    border-top: 1px solid rgba(255, 255, 255, 0.06);
  }

  .lang {
    display: flex;
    align-items: center;
    gap: var(--space-xs);
  }

  .activity-time {
    margin-left: auto;
    opacity: 0.7;
  }

  /* Respect reduced motion */
  @media (prefers-reduced-motion: reduce) {
    .repo-card {
      transition: none;
    }

    .repo-card:hover {
      transform: none;
    }
  }
</style>
