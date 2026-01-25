<script lang="ts">
  import type { Repository, Issue, PullRequest, Commit } from '$lib/types';
  import { getIssues, getPullRequests, getCommits, openUrl } from '$lib/api';
  import { navigationStore } from '$lib/stores/navigation';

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
      return `${diffMonths} mo. ago`;
    } else if (diffDays > 0) {
      return `${diffDays} day${diffDays > 1 ? 's' : ''} ago`;
    } else if (diffHours > 0) {
      return `${diffHours} hr. ago`;
    } else if (diffMins > 0) {
      return `${diffMins} min. ago`;
    } else {
      return 'just now';
    }
  }

  function truncateMessage(message: string, maxLength: number = 60): string {
    const firstLine = message.split('\n')[0];
    if (firstLine.length <= maxLength) return firstLine;
    return firstLine.slice(0, maxLength - 3) + '...';
  }

  // Get contrasting text color for a background
  function getContrastColor(hexColor: string): string {
    const r = parseInt(hexColor.slice(0, 2), 16);
    const g = parseInt(hexColor.slice(2, 4), 16);
    const b = parseInt(hexColor.slice(4, 6), 16);
    const luminance = (0.299 * r + 0.587 * g + 0.114 * b) / 255;
    return luminance > 0.5 ? '#000000' : '#ffffff';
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
    <div class="header-icon-wrapper">
      <svg class="header-icon" viewBox="0 0 16 16" fill="currentColor">
        <path d={sectionIcon}/>
      </svg>
    </div>
    <span class="panel-title">{sectionTitle}</span>
  </header>

  <div class="panel-content">
    {#if loading}
      <div class="loading-state">
        <span class="spinner"></span>
        <span>Loading...</span>
      </div>
    {:else if error}
      <div class="error-state">{error}</div>
    {:else if section === 'issues'}
      {#if issues.length === 0}
        <div class="empty-state">No open issues</div>
      {:else}
        <div class="item-list">
          {#each issues as issue}
            <button class="item" onclick={() => handleItemClick(issue.html_url)}>
              <!-- Avatar -->
              <div class="item-avatar">
                {#if issue.user?.avatar_url}
                  <img src={issue.user.avatar_url} alt={issue.user.login} />
                {:else}
                  <div class="avatar-placeholder">
                    <svg viewBox="0 0 16 16" fill="currentColor">
                      <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
                    </svg>
                  </div>
                {/if}
              </div>

              <!-- Content -->
              <div class="item-content">
                <div class="item-title">{issue.title}</div>
                <div class="item-meta">
                  <span class="item-number">#{issue.number}</span>
                  {#if issue.user}
                    <span class="item-author">{issue.user.login}</span>
                  {/if}
                  <span class="item-time">{formatRelativeTime(issue.updated_at)}</span>
                </div>
                {#if issue.labels && issue.labels.length > 0}
                  <div class="labels">
                    {#each issue.labels.slice(0, 4) as label}
                      <span class="label" style="--label-color: #{label.color || '666'}">
                        <span class="label-dot"></span>
                        {label.name}
                      </span>
                    {/each}
                  </div>
                {/if}
              </div>

              <!-- Comment count -->
              {#if issue.comments && issue.comments > 0}
                <div class="comment-count">
                  <svg viewBox="0 0 16 16" fill="currentColor">
                    <path d="M1 2.75C1 1.784 1.784 1 2.75 1h10.5c.966 0 1.75.784 1.75 1.75v7.5A1.75 1.75 0 0 1 13.25 12H9.06l-2.573 2.573A1.458 1.458 0 0 1 4 13.543V12H2.75A1.75 1.75 0 0 1 1 10.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h2a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h4.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
                  </svg>
                  {issue.comments}
                </div>
              {/if}

              <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
              </svg>
            </button>
          {/each}
        </div>
      {/if}
    {:else if section === 'prs'}
      {#if pullRequests.length === 0}
        <div class="empty-state">No open pull requests</div>
      {:else}
        <div class="item-list">
          {#each pullRequests as pr}
            <button class="item" onclick={() => handleItemClick(pr.html_url)}>
              <!-- Avatar -->
              <div class="item-avatar">
                {#if pr.user?.avatar_url}
                  <img src={pr.user.avatar_url} alt={pr.user.login} />
                {:else}
                  <div class="avatar-placeholder">
                    <svg viewBox="0 0 16 16" fill="currentColor">
                      <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Z"/>
                    </svg>
                  </div>
                {/if}
              </div>

              <!-- Content -->
              <div class="item-content">
                <div class="item-title">
                  {#if pr.draft}<span class="draft-badge">Draft</span>{/if}
                  {pr.title}
                </div>
                <div class="item-meta">
                  <span class="item-number">#{pr.number}</span>
                  {#if pr.user}
                    <span class="item-author">{pr.user.login}</span>
                  {/if}
                  <span class="item-time">{formatRelativeTime(pr.updated_at)}</span>
                </div>
              </div>

              <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
              </svg>
            </button>
          {/each}
        </div>
      {/if}
    {:else if section === 'commits'}
      {#if commits.length === 0}
        <div class="empty-state">No commits</div>
      {:else}
        <div class="item-list">
          {#each commits as commit}
            <button class="item" onclick={() => handleItemClick(commit.html_url)}>
              <!-- Commit icon -->
              <div class="item-avatar commit-icon">
                <svg viewBox="0 0 16 16" fill="currentColor">
                  <path d="M11.93 8.5a4.002 4.002 0 0 1-7.86 0H.75a.75.75 0 0 1 0-1.5h3.32a4.002 4.002 0 0 1 7.86 0h3.32a.75.75 0 0 1 0 1.5Zm-1.43-.75a2.5 2.5 0 1 0-5 0 2.5 2.5 0 0 0 5 0Z"/>
                </svg>
              </div>

              <!-- Content -->
              <div class="item-content">
                <div class="item-title">{truncateMessage(commit.commit.message)}</div>
                <div class="item-meta">
                  <span class="item-sha">{commit.sha.slice(0, 7)}</span>
                  {#if commit.commit.author?.name}
                    <span class="item-author">{commit.commit.author.name}</span>
                  {/if}
                  <span class="item-time">{formatRelativeTime(commit.commit.author?.date)}</span>
                </div>
              </div>

              <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
              </svg>
            </button>
          {/each}
        </div>
      {/if}
    {/if}

    {#if !loading && !error}
      <button class="view-all-btn" onclick={handleViewAll}>
        View all on GitHub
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
    gap: 10px;
    padding: 12px 14px;
    border-bottom: 1px solid rgba(255, 255, 255, 0.08);
  }

  .back-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 24px;
    height: 24px;
    padding: 0;
    background: transparent;
    border: none;
    border-radius: 6px;
    color: var(--text-secondary);
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .back-btn:hover {
    background: rgba(255, 255, 255, 0.1);
    color: var(--text-primary);
  }

  .back-btn svg {
    width: 16px;
    height: 16px;
  }

  .header-icon-wrapper {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 24px;
    height: 24px;
    border-radius: 6px;
    background: rgba(88, 166, 255, 0.15);
  }

  .header-icon {
    width: 14px;
    height: 14px;
    color: var(--accent);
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
    padding: 8px;
  }

  .loading-state,
  .empty-state,
  .error-state {
    display: flex;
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

  .item-list {
    display: flex;
    flex-direction: column;
    gap: 2px;
  }

  .item {
    display: flex;
    align-items: flex-start;
    gap: 10px;
    width: 100%;
    padding: 10px 12px;
    background: transparent;
    border: none;
    border-radius: 8px;
    cursor: pointer;
    text-align: left;
    color: var(--text-primary);
    transition: background-color 0.15s ease;
  }

  .item:hover {
    background: rgba(255, 255, 255, 0.06);
  }

  .item-avatar {
    width: 32px;
    height: 32px;
    border-radius: 50%;
    overflow: hidden;
    flex-shrink: 0;
    background: rgba(255, 255, 255, 0.1);
  }

  .item-avatar img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }

  .item-avatar.commit-icon {
    display: flex;
    align-items: center;
    justify-content: center;
    background: rgba(255, 255, 255, 0.08);
  }

  .item-avatar.commit-icon svg {
    width: 16px;
    height: 16px;
    color: var(--text-secondary);
  }

  .avatar-placeholder {
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
  }

  .avatar-placeholder svg {
    width: 16px;
    height: 16px;
    color: var(--text-secondary);
  }

  .item-content {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    gap: 4px;
  }

  .item-title {
    font-size: 13px;
    font-weight: 500;
    line-height: 1.4;
    color: var(--text-primary);
  }

  .item-meta {
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 11px;
    color: var(--text-secondary);
  }

  .item-number,
  .item-sha {
    font-family: var(--font-mono);
    color: var(--text-secondary);
  }

  .item-author {
    color: var(--text-secondary);
  }

  .item-time {
    color: var(--text-secondary);
    opacity: 0.8;
  }

  .item-chevron {
    width: 12px;
    height: 12px;
    color: var(--text-secondary);
    flex-shrink: 0;
    margin-top: 10px;
    opacity: 0.5;
  }

  .comment-count {
    display: flex;
    align-items: center;
    gap: 4px;
    font-size: 11px;
    color: var(--text-secondary);
    margin-top: 10px;
  }

  .comment-count svg {
    width: 12px;
    height: 12px;
  }

  .draft-badge {
    display: inline-block;
    background: rgba(107, 114, 128, 0.3);
    color: var(--text-secondary);
    font-size: 10px;
    font-weight: 500;
    padding: 2px 6px;
    border-radius: 4px;
    margin-right: 6px;
    text-transform: uppercase;
    letter-spacing: 0.3px;
  }

  .labels {
    display: flex;
    flex-wrap: wrap;
    gap: 6px;
    margin-top: 4px;
  }

  .label {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    font-size: 11px;
    padding: 3px 8px;
    border-radius: 12px;
    background: rgba(255, 255, 255, 0.08);
    border: 1px solid rgba(255, 255, 255, 0.1);
    color: var(--text-primary);
  }

  .label-dot {
    width: 8px;
    height: 8px;
    border-radius: 50%;
    background-color: var(--label-color);
  }

  .view-all-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 6px;
    width: 100%;
    margin-top: 12px;
    padding: 10px 16px;
    background: rgba(88, 166, 255, 0.1);
    border: 1px solid rgba(88, 166, 255, 0.2);
    border-radius: 8px;
    color: var(--accent);
    font-size: 12px;
    font-weight: 500;
    cursor: pointer;
    transition: background-color 0.15s ease, border-color 0.15s ease;
  }

  .view-all-btn:hover {
    background: rgba(88, 166, 255, 0.15);
    border-color: rgba(88, 166, 255, 0.3);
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
