<script lang="ts">
  import type { Repository, CIStatusType } from '$lib/types';
  import { repoStore } from '$lib/stores/repos';
  import { navigationStore } from '$lib/stores/navigation';
  import { settingsStore } from '$lib/stores/settings.svelte';
  import { openUrl } from '$lib/api';
  import LocalRepoStatus from './LocalRepoStatus.svelte';
  import RepoContextMenu from './RepoContextMenu.svelte';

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

  // Get local repo status from store (reactive, keyed by full_name)
  let localStatus = $derived($repoStore.localRepoStatuses[repo.full_name]);

  // Check if this repo is pinned
  let isPinned = $derived(settingsStore.isPinned(repo.full_name));

  // Get traffic stats from store (reactive)
  let trafficStats = $derived($repoStore.trafficStats[repo.id]);

  // Context menu state
  let showContextMenu = $state(false);
  let contextMenuX = $state(0);
  let contextMenuY = $state(0);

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
      return `${diffMonths} mo. ago`;
    } else if (diffDays > 0) {
      return diffDays === 1 ? '1 day ago' : `${diffDays} days ago`;
    } else if (diffHours > 0) {
      return diffHours === 1 ? '1 hr. ago' : `${diffHours} hr. ago`;
    } else if (diffMins > 0) {
      return diffMins === 1 ? '1 min. ago' : `${diffMins} min. ago`;
    } else {
      return 'just now';
    }
  }

  function handleClick() {
    navigationStore.openRepo(repo);
  }

  // Get CI status dot class
  function getCIStatusDotClass(status: CIStatusType): string {
    switch (status) {
      case 'passing': return 'dot-success';
      case 'failing': return 'dot-error';
      case 'pending': return 'dot-warning';
      default: return 'dot-neutral';
    }
  }

  // Get language color class
  function getLangClass(language: string | undefined): string {
    if (!language) return '';
    return `lang-${language.toLowerCase().replace(/[^a-z]/g, '')}`;
  }

  // Extract just the repo name from full_name
  let repoName = $derived(repo.full_name.split('/')[1] || repo.full_name);
  let ownerName = $derived(repo.full_name.split('/')[0] || '');

  // Refresh handler for local repo status
  function handleLocalRefresh() {
    repoStore.refresh();
  }

  // Context menu handler
  function handleContextMenu(event: MouseEvent) {
    event.preventDefault();
    event.stopPropagation();
    contextMenuX = event.clientX;
    contextMenuY = event.clientY;
    showContextMenu = true;
  }

  function closeContextMenu() {
    showContextMenu = false;
  }
</script>

<div
  class="repo-card"
  class:selected={isSelected}
  class:pinned={isPinned}
  data-repo-index={dataIndex}
  role="button"
  tabindex="0"
  aria-label="{repo.full_name}, {repo.open_issues_count || 0} issues, {openPRs} pull requests, {repo.stargazers_count || 0} stars"
  onclick={handleClick}
  onkeydown={(e) => e.key === 'Enter' && handleClick()}
  oncontextmenu={handleContextMenu}
>
  <!-- Header row: CI dot + pin icon + repo name + time + chevron -->
  <div class="card-header">
    <span class="ci-dot {getCIStatusDotClass(ciStatus)}"></span>
    {#if isPinned}
      <span class="pin-wrapper" title="Pinned">
        <svg class="pin-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M4.456.734a1.75 1.75 0 0 1 2.826.504l.613 1.327a3.08 3.08 0 0 0 2.084 1.707l2.454.584c1.332.317 1.8 1.972.832 2.94L11.06 10l3.72 3.72a.75.75 0 1 1-1.06 1.06L10 11.06l-2.204 2.205c-.968.968-2.623.5-2.94-.832l-.584-2.454a3.08 3.08 0 0 0-1.707-2.084l-1.327-.613a1.75 1.75 0 0 1-.504-2.826Z"/>
        </svg>
      </span>
    {/if}
    <span class="repo-name">
      <span class="owner">{ownerName}/</span>{repoName}
    </span>
    <span class="time">{formatRelativeTime(repo.pushed_at)}</span>
    <svg class="chevron" viewBox="0 0 16 16" fill="currentColor">
      <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
    </svg>
  </div>

  <!-- Stats row: Issues, PRs, Stars, Forks -->
  <div class="stats-row">
    <span class="stat">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z"/>
        <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
      </svg>
      Issues {repo.open_issues_count || 0}
    </span>
    <span class="stat">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354ZM3.75 2.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm0 9.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm8.25.75a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Z"/>
      </svg>
      PRs {openPRs}
    </span>
    <span class="stat">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path d="M8 .25a.75.75 0 0 1 .673.418l1.882 3.815 4.21.612a.75.75 0 0 1 .416 1.279l-3.046 2.97.719 4.192a.75.75 0 0 1-1.088.791L8 12.347l-3.766 1.98a.75.75 0 0 1-1.088-.79l.72-4.194L.818 6.374a.75.75 0 0 1 .416-1.28l4.21-.611L7.327.668A.75.75 0 0 1 8 .25z"/>
      </svg>
      {repo.stargazers_count || 0}
    </span>
    <span class="stat">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path d="M5 5.372v.878c0 .414.336.75.75.75h4.5a.75.75 0 0 0 .75-.75v-.878a2.25 2.25 0 1 1 1.5 0v.878a2.25 2.25 0 0 1-2.25 2.25h-1.5v2.128a2.251 2.251 0 1 1-1.5 0V8.5h-1.5A2.25 2.25 0 0 1 3.5 6.25v-.878a2.25 2.25 0 1 1 1.5 0ZM5 3.25a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Zm6.75.75a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5Zm-3 8.75a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Z"/>
      </svg>
      Forks {repo.forks_count || 0}
    </span>
    <span class="stat" title="Views (last 14 days)">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path d="M8 2c1.981 0 3.671.992 4.933 2.078 1.27 1.091 2.187 2.345 2.637 3.023a1.62 1.62 0 0 1 0 1.798c-.45.678-1.367 1.932-2.637 3.023C11.67 13.008 9.981 14 8 14c-1.981 0-3.671-.992-4.933-2.078C1.797 10.83.88 9.576.43 8.898a1.62 1.62 0 0 1 0-1.798c.45-.677 1.367-1.931 2.637-3.022C4.33 2.992 6.019 2 8 2ZM1.679 7.932a.12.12 0 0 0 0 .136c.411.622 1.241 1.75 2.366 2.717C5.176 11.758 6.527 12.5 8 12.5c1.473 0 2.825-.742 3.955-1.715 1.124-.967 1.954-2.096 2.366-2.717a.12.12 0 0 0 0-.136c-.412-.621-1.242-1.75-2.366-2.717C10.824 4.242 9.473 3.5 8 3.5c-1.473 0-2.824.742-3.955 1.715-1.124.967-1.954 2.096-2.366 2.717ZM8 10a2 2 0 1 1-.001-3.999A2 2 0 0 1 8 10Z"/>
      </svg>
      {trafficStats?.has_access ? trafficStats.views_count : '--'}
    </span>
    <span class="stat" title="Clones (last 14 days)">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path d="M0 6.75C0 5.784.784 5 1.75 5h1.5a.75.75 0 0 1 0 1.5h-1.5a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h7.5a.25.25 0 0 0 .25-.25v-1.5a.75.75 0 0 1 1.5 0v1.5A1.75 1.75 0 0 1 9.25 16h-7.5A1.75 1.75 0 0 1 0 14.25Z"/>
        <path d="M5 1.75C5 .784 5.784 0 6.75 0h7.5C15.216 0 16 .784 16 1.75v7.5A1.75 1.75 0 0 1 14.25 11h-7.5A1.75 1.75 0 0 1 5 9.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h7.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
      </svg>
      {trafficStats?.has_access ? trafficStats.clones_count : '--'}
    </span>
  </div>

  <!-- Branch status row - show local status if available -->
  {#if localStatus}
    <LocalRepoStatus status={localStatus} onRefresh={handleLocalRefresh} />
  {:else}
    <div class="branch-row">
      <svg class="branch-icon" viewBox="0 0 16 16" fill="currentColor">
        <path fill-rule="evenodd" d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/>
      </svg>
      <span class="branch-name">{repo.default_branch || 'main'}</span>
      <span class="branch-status">Not cloned locally</span>
    </div>
  {/if}

  <!-- Activity row -->
  <div class="activity-row">
    <svg class="activity-icon" viewBox="0 0 16 16" fill="currentColor">
      <path d="M1.75 1h8.5c.966 0 1.75.784 1.75 1.75v5.5A1.75 1.75 0 0 1 10.25 10H7.061l-2.574 2.573A1.458 1.458 0 0 1 2 11.543V10h-.25A1.75 1.75 0 0 1 0 8.25v-5.5C0 1.784.784 1 1.75 1ZM1.5 2.75v5.5c0 .138.112.25.25.25h1a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h3.5a.25.25 0 0 0 .25-.25v-5.5a.25.25 0 0 0-.25-.25h-8.5a.25.25 0 0 0-.25.25Zm13 2a.25.25 0 0 0-.25-.25h-.5a.75.75 0 0 1 0-1.5h.5c.966 0 1.75.784 1.75 1.75v5.5A1.75 1.75 0 0 1 14.25 12H14v1.543a1.458 1.458 0 0 1-2.487 1.03L9.22 12.28a.749.749 0 0 1 .326-1.275.749.749 0 0 1 .734.215l2.22 2.22v-2.19a.75.75 0 0 1 .75-.75h1a.25.25 0 0 0 .25-.25Z"/>
    </svg>
    <span class="activity-user">{ownerName}: Push</span>
    <span class="activity-time">{formatRelativeTime(repo.pushed_at)}</span>
  </div>
</div>

{#if showContextMenu}
  <RepoContextMenu
    repo={repo}
    x={contextMenuX}
    y={contextMenuY}
    onClose={closeContextMenu}
  />
{/if}

<style>
  .repo-card {
    cursor: pointer;
    text-align: left;
    width: 100%;
    display: flex;
    flex-direction: column;
    gap: 8px;
    padding: 12px 14px;
    background: linear-gradient(
      145deg,
      rgba(255, 255, 255, 0.08) 0%,
      rgba(255, 255, 255, 0.04) 50%,
      rgba(255, 255, 255, 0.02) 100%
    );
    backdrop-filter: blur(16px);
    -webkit-backdrop-filter: blur(16px);
    border-radius: 12px;
    border: 1px solid rgba(255, 255, 255, 0.1);
    transition: background 0.15s ease, border-color 0.15s ease;
  }

  .repo-card:hover {
    background: linear-gradient(
      145deg,
      rgba(255, 255, 255, 0.12) 0%,
      rgba(255, 255, 255, 0.06) 50%,
      rgba(255, 255, 255, 0.03) 100%
    );
    border-color: rgba(255, 255, 255, 0.15);
  }

  .repo-card.selected {
    background: linear-gradient(
      145deg,
      rgba(88, 166, 255, 0.2) 0%,
      rgba(88, 166, 255, 0.1) 50%,
      rgba(88, 166, 255, 0.05) 100%
    );
    border-color: rgba(88, 166, 255, 0.4);
  }

  .repo-card:focus {
    outline: none;
  }

  .repo-card:focus-visible {
    border-color: var(--accent);
  }

  /* Header row */
  .card-header {
    display: flex;
    align-items: center;
    gap: 8px;
  }

  .ci-dot {
    width: 8px;
    height: 8px;
    border-radius: 50%;
    flex-shrink: 0;
  }

  .ci-dot.dot-success { background: var(--status-success); }
  .ci-dot.dot-error { background: var(--status-error); }
  .ci-dot.dot-warning { background: var(--status-warning); }
  .ci-dot.dot-neutral { background: var(--text-secondary); opacity: 0.5; }

  .pin-wrapper {
    display: flex;
    align-items: center;
  }

  .pin-icon {
    width: 12px;
    height: 12px;
    color: var(--accent);
    flex-shrink: 0;
  }

  .repo-card.pinned {
    border-color: rgba(88, 166, 255, 0.25);
  }

  .repo-name {
    font-weight: 600;
    font-size: 13px;
    color: var(--text-primary);
    flex: 1;
    min-width: 0;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .repo-name .owner {
    color: var(--text-secondary);
    font-weight: 400;
  }

  .time {
    font-size: 11px;
    color: var(--text-secondary);
    flex-shrink: 0;
  }

  .chevron {
    width: 12px;
    height: 12px;
    color: var(--text-secondary);
    opacity: 0.6;
    flex-shrink: 0;
  }

  /* Stats row */
  .stats-row {
    display: flex;
    flex-wrap: wrap;
    gap: 12px;
    padding-left: 16px;
  }

  .stat {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    font-size: 11px;
    color: var(--text-secondary);
  }

  .stat svg {
    width: 12px;
    height: 12px;
    opacity: 0.7;
  }

  /* Branch row */
  .branch-row {
    display: flex;
    align-items: center;
    gap: 6px;
    padding-left: 16px;
    font-size: 11px;
  }

  .branch-icon {
    width: 12px;
    height: 12px;
    color: var(--status-success);
  }

  .branch-name {
    color: var(--text-primary);
    font-weight: 500;
  }

  .branch-status {
    color: var(--text-secondary);
  }

  /* Activity row */
  .activity-row {
    display: flex;
    align-items: center;
    gap: 6px;
    padding-left: 16px;
    font-size: 11px;
    color: var(--text-secondary);
  }

  .activity-icon {
    width: 12px;
    height: 12px;
    opacity: 0.7;
  }

  .activity-user {
    color: var(--text-primary);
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
  }
</style>
