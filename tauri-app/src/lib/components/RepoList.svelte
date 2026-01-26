<script lang="ts">
  import { repoStore } from '$lib/stores/repos';
  import { settingsStore } from '$lib/stores/settings.svelte';
  import RepoCard from './RepoCard.svelte';

  interface Props {
    selectedIndex?: number;
  }

  let { selectedIndex = -1 }: Props = $props();

  // Get filtered and sorted repos based on settings
  let displayedRepos = $derived.by(() => {
    const settings = settingsStore.settings;
    let repos = [...$repoStore.repos];
    const localStatuses = $repoStore.localRepoStatuses;

    // Filter out hidden repos unless showHiddenRepos is enabled
    if (!settings.showHiddenRepos) {
      repos = repos.filter(r => !settings.hiddenRepos.includes(r.full_name));
    }

    // Apply filter from Phase 16
    if (settings.repoFilter === 'pinned') {
      repos = repos.filter(r => settings.pinnedRepos.includes(r.full_name));
    } else if (settings.repoFilter === 'local') {
      repos = repos.filter(r => r.full_name in localStatuses);
    }

    // Apply sorting
    if (settings.sortBy === 'name') {
      repos.sort((a, b) => a.name.localeCompare(b.name));
    } else if (settings.sortBy === 'stars') {
      repos.sort((a, b) => (b.stargazers_count || 0) - (a.stargazers_count || 0));
    } else if (settings.sortBy === 'pushed') {
      repos.sort((a, b) => {
        const dateA = a.pushed_at ? new Date(a.pushed_at).getTime() : 0;
        const dateB = b.pushed_at ? new Date(b.pushed_at).getTime() : 0;
        return dateB - dateA;
      });
    }
    // 'updated' uses the API default order

    // Sort pinned repos to the top while preserving relative order (only in 'all' filter)
    if (settings.repoFilter === 'all') {
      const pinned = repos.filter(r => settings.pinnedRepos.includes(r.full_name));
      const unpinned = repos.filter(r => !settings.pinnedRepos.includes(r.full_name));
      return [...pinned, ...unpinned];
    }

    return repos;
  });

  // Empty state messages based on active filter
  let emptyState = $derived.by(() => {
    const filter = settingsStore.settings.repoFilter;
    if (filter === 'pinned') {
      return {
        message: 'No pinned repositories',
        detail: 'Right-click a repository and select "Pin" to add it here'
      };
    } else if (filter === 'local') {
      return {
        message: 'No local repositories found',
        detail: 'Configure local project directories in Settings'
      };
    }
    return {
      message: 'No repositories found',
      detail: 'Your repositories will appear here'
    };
  });

  async function handleRetry() {
    await repoStore.refresh();
  }
</script>

<main class="repo-list">
  {#if $repoStore.isLoading && $repoStore.repos.length === 0}
    <!-- Loading skeleton state -->
    <div class="loading-state">
      <div class="skeleton-card">
        <div class="skeleton-header">
          <div class="skeleton-text skeleton-title"></div>
          <div class="skeleton-badge"></div>
        </div>
        <div class="skeleton-meta">
          <div class="skeleton-text skeleton-short"></div>
          <div class="skeleton-text skeleton-short"></div>
        </div>
      </div>
      <div class="skeleton-card">
        <div class="skeleton-header">
          <div class="skeleton-text skeleton-title"></div>
          <div class="skeleton-badge"></div>
        </div>
        <div class="skeleton-meta">
          <div class="skeleton-text skeleton-short"></div>
        </div>
      </div>
      <div class="skeleton-card">
        <div class="skeleton-header">
          <div class="skeleton-text skeleton-title"></div>
          <div class="skeleton-badge"></div>
        </div>
        <div class="skeleton-meta">
          <div class="skeleton-text skeleton-short"></div>
          <div class="skeleton-text skeleton-short"></div>
        </div>
      </div>
    </div>
  {:else if $repoStore.error && $repoStore.repos.length === 0}
    <!-- Error state -->
    <div class="error-state">
      <svg class="error-icon" viewBox="0 0 16 16" fill="currentColor">
        <path d="M8 1a7 7 0 1 1 0 14A7 7 0 0 1 8 1zm0 12a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5zM8 4a.75.75 0 0 0-.75.75v4.5a.75.75 0 0 0 1.5 0v-4.5A.75.75 0 0 0 8 4z"/>
      </svg>
      <p class="error-message">Failed to load repositories</p>
      <p class="error-detail">{$repoStore.error.type}</p>
      <button class="retry-btn" onclick={handleRetry}>
        Retry
      </button>
    </div>
  {:else if displayedRepos.length === 0}
    <!-- Empty state with contextual message based on filter -->
    <div class="empty-state">
      <svg class="empty-icon" viewBox="0 0 16 16" fill="currentColor">
        <path d="M2 2.5A2.5 2.5 0 0 1 4.5 0h8.75a.75.75 0 0 1 .75.75v12.5a.75.75 0 0 1-.75.75h-2.5a.75.75 0 0 1 0-1.5h1.75v-2h-8a1 1 0 0 0-.714 1.7.75.75 0 1 1-1.072 1.05A2.5 2.5 0 0 1 2 11.5v-9zm10.5-1h-8a1 1 0 0 0-1 1v6.708A2.49 2.49 0 0 1 4.5 9h8V1.5z"/>
      </svg>
      <p class="empty-message">{emptyState.message}</p>
      <p class="empty-detail">{emptyState.detail}</p>
    </div>
  {:else}
    <!-- Repo list with optional loading overlay -->
    <div class="repos-container">
      {#if $repoStore.isLoading}
        <div class="loading-overlay">
          <span class="spinner"></span>
          <span class="loading-text">Refreshing...</span>
        </div>
      {/if}
      <div class="repos" class:dimmed={$repoStore.isLoading}>
        {#each displayedRepos as repo, index (repo.id)}
          <RepoCard
            {repo}
            isSelected={index === selectedIndex}
            dataIndex={index}
          />
        {/each}
      </div>
    </div>
  {/if}
</main>

<style>
  .repo-list {
    flex: 1;
    overflow-y: auto;
    padding: var(--space-sm);
    min-height: 0;
  }

  .repos-container {
    position: relative;
  }

  .repos {
    display: flex;
    flex-direction: column;
    gap: var(--space-sm);
    transition: opacity 0.2s ease;
  }

  .repos.dimmed {
    opacity: 0.5;
    pointer-events: none;
  }

  .loading-overlay {
    position: absolute;
    top: 50%;
    left: 50%;
    transform: translate(-50%, -50%);
    z-index: 10;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: var(--space-sm);
    padding: var(--space-lg);
    background: rgba(30, 30, 30, 0.9);
    border-radius: var(--radius-lg);
    backdrop-filter: blur(8px);
  }

  .loading-text {
    font-size: 12px;
    color: var(--text-secondary);
  }

  /* Loading skeleton */
  .loading-state {
    display: flex;
    flex-direction: column;
    gap: var(--space-sm);
  }

  .skeleton-card {
    background-color: var(--bg-secondary);
    border-radius: var(--radius-md);
    padding: var(--space-md);
    border: 1px solid rgba(255, 255, 255, 0.1);
  }

  .skeleton-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: var(--space-sm);
  }

  .skeleton-meta {
    display: flex;
    gap: var(--space-md);
  }

  .skeleton-text {
    background: linear-gradient(90deg, var(--bg-hover) 25%, var(--bg-secondary) 50%, var(--bg-hover) 75%);
    background-size: 200% 100%;
    animation: shimmer 1.5s infinite;
    border-radius: var(--radius-sm);
    height: 14px;
  }

  .skeleton-title {
    width: 60%;
  }

  .skeleton-short {
    width: 50px;
  }

  .skeleton-badge {
    width: 16px;
    height: 16px;
    border-radius: 50%;
    background: linear-gradient(90deg, var(--bg-hover) 25%, var(--bg-secondary) 50%, var(--bg-hover) 75%);
    background-size: 200% 100%;
    animation: shimmer 1.5s infinite;
  }

  @keyframes shimmer {
    0% {
      background-position: 200% 0;
    }
    100% {
      background-position: -200% 0;
    }
  }

  /* Respect reduced motion */
  @media (prefers-reduced-motion: reduce) {
    .skeleton-text,
    .skeleton-badge {
      animation: none;
      background: var(--bg-hover);
    }

    .repos {
      transition: none;
    }
  }

  /* Error state */
  .error-state {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: var(--space-xl);
    text-align: center;
    height: 200px;
  }

  .error-icon {
    width: 32px;
    height: 32px;
    color: var(--status-error);
    margin-bottom: var(--space-md);
  }

  .error-message {
    font-weight: 500;
    margin-bottom: var(--space-xs);
  }

  .error-detail {
    color: var(--text-secondary);
    font-size: 12px;
    margin-bottom: var(--space-md);
  }

  .retry-btn {
    background-color: var(--accent);
    color: var(--bg-primary);
    padding: var(--space-sm) var(--space-lg);
  }

  .retry-btn:hover {
    background-color: var(--accent-hover);
  }

  /* Empty state */
  .empty-state {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    padding: var(--space-xl);
    text-align: center;
    height: 200px;
  }

  .empty-icon {
    width: 32px;
    height: 32px;
    color: var(--text-secondary);
    margin-bottom: var(--space-md);
  }

  .empty-message {
    font-weight: 500;
    margin-bottom: var(--space-xs);
  }

  .empty-detail {
    color: var(--text-secondary);
    font-size: 12px;
  }
</style>
