<script lang="ts">
  import type { Repository, Issue, PullRequest, Commit } from '$lib/types';
  import { getIssues, getPullRequests, getCommits, openUrl } from '$lib/api';

  interface Props {
    repo: Repository;
  }

  let { repo }: Props = $props();

  let issues: Issue[] = $state([]);
  let pullRequests: PullRequest[] = $state([]);
  let commits: Commit[] = $state([]);
  let loading = $state(true);
  let error: string | null = $state(null);
  let activeTab: 'issues' | 'prs' | 'commits' = $state('issues');

  // Load data when component mounts or repo changes
  $effect(() => {
    // Track repo.id so effect re-runs when repo changes
    const repoId = repo.id;
    let cancelled = false;

    async function load() {
      loading = true;
      error = null;
      const [owner, name] = repo.full_name.split('/');

      try {
        const [issuesData, prsData, commitsData] = await Promise.all([
          getIssues(owner, name, 5),
          getPullRequests(owner, name, 5),
          getCommits(owner, name, 5),
        ]);

        if (!cancelled) {
          issues = issuesData;
          pullRequests = prsData;
          commits = commitsData;
        }
      } catch (err) {
        console.error('Failed to load repo details:', err);
        if (!cancelled) {
          error = 'Failed to load details';
        }
      } finally {
        if (!cancelled) {
          loading = false;
        }
      }
    }

    load();

    return () => {
      cancelled = true;
    };
  });

  function formatRelativeTime(dateString: string | undefined): string {
    if (!dateString) return '';

    const date = new Date(dateString);
    const now = new Date();
    const diffMs = now.getTime() - date.getTime();
    const diffMins = Math.floor(diffMs / 60000);
    const diffHours = Math.floor(diffMins / 60);
    const diffDays = Math.floor(diffHours / 24);

    if (diffDays > 30) {
      const diffMonths = Math.floor(diffDays / 30);
      return `${diffMonths}mo`;
    } else if (diffDays > 0) {
      return `${diffDays}d`;
    } else if (diffHours > 0) {
      return `${diffHours}h`;
    } else if (diffMins > 0) {
      return `${diffMins}m`;
    } else {
      return 'now';
    }
  }

  function truncateMessage(message: string, maxLength: number = 50): string {
    const firstLine = message.split('\n')[0];
    if (firstLine.length <= maxLength) return firstLine;
    return firstLine.slice(0, maxLength - 3) + '...';
  }

  async function handleItemClick(url: string, event: MouseEvent) {
    event.stopPropagation();
    try {
      await openUrl(url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  async function handleViewAll(type: 'issues' | 'pulls' | 'commits', event: MouseEvent) {
    event.stopPropagation();
    const url = `${repo.html_url}/${type}`;
    try {
      await openUrl(url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }
</script>

<div class="repo-details" onclick={(e) => e.stopPropagation()}>
  <div class="tabs">
    <button
      class="tab"
      class:active={activeTab === 'issues'}
      onclick={() => activeTab = 'issues'}
    >
      Issues {issues.length > 0 ? `(${issues.length})` : ''}
    </button>
    <button
      class="tab"
      class:active={activeTab === 'prs'}
      onclick={() => activeTab = 'prs'}
    >
      PRs {pullRequests.length > 0 ? `(${pullRequests.length})` : ''}
    </button>
    <button
      class="tab"
      class:active={activeTab === 'commits'}
      onclick={() => activeTab = 'commits'}
    >
      Commits
    </button>
  </div>

  <div class="tab-content">
    {#if loading}
      <div class="loading">Loading...</div>
    {:else if error}
      <div class="error">{error}</div>
    {:else if activeTab === 'issues'}
      {#if issues.length === 0}
        <div class="empty">No open issues</div>
      {:else}
        <ul class="item-list">
          {#each issues as issue}
            <li>
              <button class="item" onclick={(e) => handleItemClick(issue.html_url, e)}>
                <span class="item-number">#{issue.number}</span>
                <span class="item-title truncate">{issue.title}</span>
                <span class="item-time">{formatRelativeTime(issue.updated_at)}</span>
              </button>
            </li>
          {/each}
        </ul>
        <button class="view-all" onclick={(e) => handleViewAll('issues', e)}>
          View all issues
        </button>
      {/if}
    {:else if activeTab === 'prs'}
      {#if pullRequests.length === 0}
        <div class="empty">No open pull requests</div>
      {:else}
        <ul class="item-list">
          {#each pullRequests as pr}
            <li>
              <button class="item" onclick={(e) => handleItemClick(pr.html_url, e)}>
                <span class="item-number">#{pr.number}</span>
                <span class="item-title truncate">
                  {#if pr.draft}<span class="draft-badge">Draft</span>{/if}
                  {pr.title}
                </span>
                <span class="item-time">{formatRelativeTime(pr.updated_at)}</span>
              </button>
            </li>
          {/each}
        </ul>
        <button class="view-all" onclick={(e) => handleViewAll('pulls', e)}>
          View all PRs
        </button>
      {/if}
    {:else if activeTab === 'commits'}
      {#if commits.length === 0}
        <div class="empty">No commits</div>
      {:else}
        <ul class="item-list">
          {#each commits as commit}
            <li>
              <button class="item" onclick={(e) => handleItemClick(commit.html_url, e)}>
                <span class="item-sha">{commit.sha.slice(0, 7)}</span>
                <span class="item-title truncate">{truncateMessage(commit.commit.message)}</span>
                <span class="item-time">{formatRelativeTime(commit.commit.author?.date)}</span>
              </button>
            </li>
          {/each}
        </ul>
        <button class="view-all" onclick={(e) => handleViewAll('commits', e)}>
          View all commits
        </button>
      {/if}
    {/if}
  </div>
</div>

<style>
  .repo-details {
    border-top: 1px solid var(--border);
    margin-top: var(--space-sm);
    padding-top: var(--space-sm);
  }

  .tabs {
    display: flex;
    gap: var(--space-xs);
    margin-bottom: var(--space-sm);
  }

  .tab {
    background: transparent;
    border: none;
    color: var(--text-secondary);
    font-size: 11px;
    padding: var(--space-xs) var(--space-sm);
    cursor: pointer;
    border-radius: var(--radius-sm);
    transition: background-color 0.1s ease, color 0.1s ease;
  }

  .tab:hover {
    background-color: var(--bg-hover);
    color: var(--text-primary);
  }

  .tab.active {
    background-color: var(--accent);
    color: white;
  }

  .tab-content {
    min-height: 80px;
  }

  .loading,
  .empty {
    color: var(--text-secondary);
    font-size: 11px;
    text-align: center;
    padding: var(--space-md);
  }

  .error {
    color: var(--error, #f85149);
    font-size: 11px;
    text-align: center;
    padding: var(--space-md);
  }

  .item-list {
    list-style: none;
    padding: 0;
    margin: 0;
  }

  .item-list li {
    margin-bottom: 2px;
  }

  .item {
    display: flex;
    align-items: center;
    gap: var(--space-xs);
    width: 100%;
    padding: var(--space-xs);
    background: transparent;
    border: none;
    border-radius: var(--radius-sm);
    cursor: pointer;
    text-align: left;
    color: var(--text-primary);
    font-size: 11px;
    transition: background-color 0.1s ease;
  }

  .item:hover {
    background-color: var(--bg-hover);
  }

  .item-number,
  .item-sha {
    color: var(--accent);
    font-family: monospace;
    flex-shrink: 0;
  }

  .item-title {
    flex: 1;
    min-width: 0;
  }

  .item-time {
    color: var(--text-secondary);
    flex-shrink: 0;
    font-size: 10px;
  }

  .draft-badge {
    background-color: var(--text-secondary);
    color: var(--bg-primary);
    font-size: 9px;
    padding: 1px 4px;
    border-radius: 3px;
    margin-right: 4px;
  }

  .view-all {
    display: block;
    width: 100%;
    margin-top: var(--space-xs);
    padding: var(--space-xs);
    background: transparent;
    border: 1px solid var(--border);
    border-radius: var(--radius-sm);
    color: var(--text-secondary);
    font-size: 10px;
    cursor: pointer;
    transition: background-color 0.1s ease, color 0.1s ease;
  }

  .view-all:hover {
    background-color: var(--bg-hover);
    color: var(--text-primary);
  }

  .truncate {
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }

  @media (prefers-reduced-motion: reduce) {
    .tab,
    .item,
    .view-all {
      transition: none;
    }
  }
</style>
