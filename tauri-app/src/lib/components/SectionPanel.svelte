<script lang="ts">
  import type { Repository, Issue, PullRequest, Commit } from '$lib/types';
  import { getIssues, getPullRequests, getCommits, openUrl } from '$lib/api';
  import { navigationStore, type ViewType } from '$lib/stores/navigation';

  interface Props {
    repo: Repository;
    section: 'issues' | 'prs' | 'commits';
  }

  let { repo, section }: Props = $props();

  let issues: Issue[] = $state([]);
  let pullRequests: PullRequest[] = $state([]);
  let commits: Commit[] = $state([]);
  let loading = $state(true);
  let error: string | null = $state(null);

  // Load data when component mounts or section changes
  $effect(() => {
    const currentSection = section;
    let cancelled = false;

    async function load() {
      loading = true;
      error = null;
      const [owner, name] = repo.full_name.split('/');

      try {
        if (currentSection === 'issues') {
          const data = await getIssues(owner, name, 20);
          if (!cancelled) issues = data;
        } else if (currentSection === 'prs') {
          const data = await getPullRequests(owner, name, 20);
          if (!cancelled) pullRequests = data;
        } else if (currentSection === 'commits') {
          const data = await getCommits(owner, name, 20);
          if (!cancelled) commits = data;
        }
      } catch (err) {
        console.error(`Failed to load ${currentSection}:`, err);
        if (!cancelled) error = `Failed to load ${currentSection}`;
      } finally {
        if (!cancelled) loading = false;
      }
    }

    load();

    return () => {
      cancelled = true;
    };
  });

  function goBack() {
    navigationStore.goBack();
  }

  async function handleItemClick(url: string) {
    try {
      await openUrl(url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  async function handleViewAll() {
    const sectionPath = section === 'prs' ? 'pulls' : section;
    try {
      await openUrl(`${repo.html_url}/${sectionPath}`);
    } catch (err) {
      console.error('Failed to open URL:', err);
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

  function truncateMessage(message: string, maxLength: number = 60): string {
    const firstLine = message.split('\n')[0];
    if (firstLine.length <= maxLength) return firstLine;
    return firstLine.slice(0, maxLength - 3) + '...';
  }

  const sectionTitle = $derived({
    issues: 'Open Issues',
    prs: 'Pull Requests',
    commits: 'Recent Commits',
  }[section]);

  const sectionIcon = $derived({
    issues: 'M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3ZM8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z',
    prs: 'M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354ZM3.75 2.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm0 9.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm8.25.75a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Z',
    commits: 'M11.93 8.5a4.002 4.002 0 0 1-7.86 0H.75a.75.75 0 0 1 0-1.5h3.32a4.002 4.002 0 0 1 7.86 0h3.32a.75.75 0 0 1 0 1.5Zm-1.43-.75a2.5 2.5 0 1 0-5 0 2.5 2.5 0 0 0 5 0Z',
  }[section]);
</script>

<div class="panel">
  <header class="panel-header">
    <button class="back-btn" onclick={goBack} title="Back">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path fill-rule="evenodd" d="M7.78 12.53a.75.75 0 0 1-1.06 0L2.47 8.28a.75.75 0 0 1 0-1.06l4.25-4.25a.751.751 0 0 1 1.042.018.751.751 0 0 1 .018 1.042L4.81 7h7.44a.75.75 0 0 1 0 1.5H4.81l2.97 2.97a.75.75 0 0 1 0 1.06Z"/>
      </svg>
    </button>
    <svg class="header-icon" viewBox="0 0 16 16" fill="currentColor">
      <path d={sectionIcon}/>
    </svg>
    <span class="panel-title">{sectionTitle}</span>
  </header>

  <div class="panel-content">
    {#if loading}
      <div class="loading">Loading...</div>
    {:else if error}
      <div class="error">{error}</div>
    {:else if section === 'issues'}
      {#if issues.length === 0}
        <div class="empty">No open issues</div>
      {:else}
        <ul class="item-list">
          {#each issues as issue}
            <li>
              <button class="item" onclick={() => handleItemClick(issue.html_url)}>
                <div class="item-header">
                  <span class="item-number">#{issue.number}</span>
                  <span class="item-time">{formatRelativeTime(issue.updated_at)}</span>
                </div>
                <span class="item-title">{issue.title}</span>
                {#if issue.labels && issue.labels.length > 0}
                  <div class="labels">
                    {#each issue.labels.slice(0, 3) as label}
                      <span
                        class="label"
                        style="background-color: #{label.color || '666'}"
                      >
                        {label.name}
                      </span>
                    {/each}
                  </div>
                {/if}
              </button>
            </li>
          {/each}
        </ul>
      {/if}
    {:else if section === 'prs'}
      {#if pullRequests.length === 0}
        <div class="empty">No open pull requests</div>
      {:else}
        <ul class="item-list">
          {#each pullRequests as pr}
            <li>
              <button class="item" onclick={() => handleItemClick(pr.html_url)}>
                <div class="item-header">
                  <span class="item-number">
                    {#if pr.draft}<span class="draft-badge">Draft</span>{/if}
                    #{pr.number}
                  </span>
                  <span class="item-time">{formatRelativeTime(pr.updated_at)}</span>
                </div>
                <span class="item-title">{pr.title}</span>
                {#if pr.user}
                  <span class="item-author">by {pr.user.login}</span>
                {/if}
              </button>
            </li>
          {/each}
        </ul>
      {/if}
    {:else if section === 'commits'}
      {#if commits.length === 0}
        <div class="empty">No commits</div>
      {:else}
        <ul class="item-list">
          {#each commits as commit}
            <li>
              <button class="item" onclick={() => handleItemClick(commit.html_url)}>
                <div class="item-header">
                  <span class="item-sha">{commit.sha.slice(0, 7)}</span>
                  <span class="item-time">{formatRelativeTime(commit.commit.author?.date)}</span>
                </div>
                <span class="item-title">{truncateMessage(commit.commit.message)}</span>
                {#if commit.commit.author?.name}
                  <span class="item-author">by {commit.commit.author.name}</span>
                {/if}
              </button>
            </li>
          {/each}
        </ul>
      {/if}
    {/if}

    {#if !loading && !error}
      <button class="view-all-btn" onclick={handleViewAll}>
        View all {section === 'prs' ? 'pull requests' : section} on GitHub
        <svg viewBox="0 0 16 16" fill="currentColor">
          <path d="M3.75 2h3.5a.75.75 0 0 1 0 1.5h-3.5a.25.25 0 0 0-.25.25v8.5c0 .138.112.25.25.25h8.5a.25.25 0 0 0 .25-.25v-3.5a.75.75 0 0 1 1.5 0v3.5A1.75 1.75 0 0 1 12.25 14h-8.5A1.75 1.75 0 0 1 2 12.25v-8.5C2 2.784 2.784 2 3.75 2Zm6.854-1h4.146a.25.25 0 0 1 .25.25v4.146a.25.25 0 0 1-.427.177L13.03 4.03 9.28 7.78a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l3.75-3.75-1.543-1.543A.25.25 0 0 1 10.604 1Z"/>
        </svg>
      </button>
    {/if}
  </div>
</div>

<style>
  .panel {
    height: 100%;
    display: flex;
    flex-direction: column;
    background: var(--bg-primary);
  }

  .panel-header {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    padding: var(--space-sm) var(--space-md);
    border-bottom: 1px solid var(--border);
    background: var(--bg-secondary);
  }

  .back-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 28px;
    height: 28px;
    background: transparent;
    border: none;
    border-radius: var(--radius-sm);
    color: var(--text-secondary);
    cursor: pointer;
    transition: background-color 0.1s ease, color 0.1s ease;
  }

  .back-btn:hover {
    background: var(--bg-hover);
    color: var(--text-primary);
  }

  .back-btn svg {
    width: 16px;
    height: 16px;
  }

  .header-icon {
    width: 16px;
    height: 16px;
    color: var(--text-secondary);
  }

  .panel-title {
    flex: 1;
    font-weight: 600;
    font-size: 14px;
    color: var(--text-primary);
  }

  .panel-content {
    flex: 1;
    overflow-y: auto;
    padding: var(--space-sm);
  }

  .loading,
  .empty,
  .error {
    text-align: center;
    padding: var(--space-lg);
    color: var(--text-secondary);
    font-size: 13px;
  }

  .error {
    color: var(--error, #f85149);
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
    flex-direction: column;
    gap: 4px;
    width: 100%;
    padding: var(--space-sm);
    background: transparent;
    border: none;
    border-radius: var(--radius-sm);
    cursor: pointer;
    text-align: left;
    color: var(--text-primary);
    transition: background-color 0.1s ease;
  }

  .item:hover {
    background: var(--bg-hover);
  }

  .item-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
  }

  .item-number,
  .item-sha {
    font-family: monospace;
    font-size: 12px;
    color: var(--accent);
  }

  .item-time {
    font-size: 11px;
    color: var(--text-secondary);
  }

  .item-title {
    font-size: 13px;
    line-height: 1.3;
  }

  .item-author {
    font-size: 11px;
    color: var(--text-secondary);
  }

  .draft-badge {
    background: var(--text-secondary);
    color: var(--bg-primary);
    font-size: 10px;
    padding: 1px 4px;
    border-radius: 3px;
    margin-right: 4px;
    font-family: inherit;
  }

  .labels {
    display: flex;
    flex-wrap: wrap;
    gap: 4px;
    margin-top: 2px;
  }

  .label {
    font-size: 10px;
    padding: 2px 6px;
    border-radius: 10px;
    color: white;
    font-weight: 500;
  }

  .view-all-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: var(--space-xs);
    width: 100%;
    margin-top: var(--space-md);
    padding: var(--space-sm);
    background: transparent;
    border: 1px solid var(--border);
    border-radius: var(--radius-sm);
    color: var(--text-secondary);
    font-size: 12px;
    cursor: pointer;
    transition: background-color 0.1s ease, color 0.1s ease, border-color 0.1s ease;
  }

  .view-all-btn:hover {
    background: var(--bg-hover);
    color: var(--text-primary);
    border-color: var(--accent);
  }

  .view-all-btn svg {
    width: 12px;
    height: 12px;
  }

  @media (prefers-reduced-motion: reduce) {
    .back-btn,
    .item,
    .view-all-btn {
      transition: none;
    }
  }
</style>
