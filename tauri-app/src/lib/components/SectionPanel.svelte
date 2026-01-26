<script lang="ts">
  import type { Repository, Issue, PullRequest, Commit, WorkflowRun, Release, Tag, Branch, Contributor, Discussion, ChangelogInfo } from '$lib/types';
  import { getIssues, getPullRequests, getCommits, getWorkflowRuns, getReleases, getTags, getBranches, getContributors, getDiscussions, getChangelog, openUrl, closeIssue, reopenIssue, approvePR, closePR, reopenPR } from '$lib/api';
  import { navigationStore, type SectionType } from '$lib/stores/navigation';

  interface Props {
    repo: Repository;
    section: SectionType;
  }

  let { repo, section }: Props = $props();

  let issues: Issue[] = $state([]);
  let pullRequests: PullRequest[] = $state([]);
  let commits: Commit[] = $state([]);
  let workflowRuns: WorkflowRun[] = $state([]);
  let releases: Release[] = $state([]);
  let tags: Tag[] = $state([]);
  let branches: Branch[] = $state([]);
  let contributors: Contributor[] = $state([]);
  let discussions: Discussion[] = $state([]);
  let changelog: ChangelogInfo | null = $state(null);
  let loading = $state(true);
  let error: string | null = $state(null);

  // Quick actions state
  let hoveredIssueId: number | null = $state(null);
  let hoveredPRId: number | null = $state(null);
  let quickActionLoading: number | null = $state(null);
  let quickActionError: string | null = $state(null);

  // Filter state for issues
  type IssueStateFilter = 'open' | 'closed' | 'all';
  let issueStateFilter: IssueStateFilter = $state('open');

  // Filter state for PRs
  type PRStateFilter = 'open' | 'closed' | 'merged' | 'all';
  let prStateFilter: PRStateFilter = $state('open');
  let prDraftFilter: 'all' | 'ready' | 'draft' = $state('all');

  // Filtered data computed from raw data
  let filteredIssues = $derived.by(() => {
    if (issueStateFilter === 'all') return issues;
    return issues.filter(i => i.state === issueStateFilter);
  });

  let filteredPRs = $derived.by(() => {
    let filtered = pullRequests;

    // Filter by state
    if (prStateFilter !== 'all') {
      if (prStateFilter === 'merged') {
        filtered = filtered.filter(pr => pr.merged_at !== null);
      } else {
        filtered = filtered.filter(pr => pr.state === prStateFilter && !pr.merged_at);
      }
    }

    // Filter by draft status
    if (prDraftFilter === 'ready') {
      filtered = filtered.filter(pr => !pr.draft);
    } else if (prDraftFilter === 'draft') {
      filtered = filtered.filter(pr => pr.draft);
    }

    return filtered;
  });

  // Track expanded releases (by release id)
  let expandedReleases: Set<number> = $state(new Set());

  function toggleReleaseExpanded(releaseId: number, event: MouseEvent) {
    event.stopPropagation();
    if (expandedReleases.has(releaseId)) {
      expandedReleases.delete(releaseId);
      expandedReleases = new Set(expandedReleases);
    } else {
      expandedReleases.add(releaseId);
      expandedReleases = new Set(expandedReleases);
    }
  }

  function formatFileSize(bytes: number): string {
    if (bytes < 1024) return `${bytes} B`;
    if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
    if (bytes < 1024 * 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
    return `${(bytes / (1024 * 1024 * 1024)).toFixed(1)} GB`;
  }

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
        } else if (currentSection === 'ci-runs') {
          const data = await getWorkflowRuns(owner, name, 20);
          if (!cancelled) workflowRuns = data;
        } else if (currentSection === 'releases') {
          const data = await getReleases(owner, name, 20);
          if (!cancelled) releases = data;
        } else if (currentSection === 'tags') {
          const data = await getTags(owner, name, 30);
          if (!cancelled) tags = data;
        } else if (currentSection === 'branches') {
          const data = await getBranches(owner, name, 30);
          if (!cancelled) branches = data;
        } else if (currentSection === 'contributors') {
          const data = await getContributors(owner, name, 30);
          if (!cancelled) contributors = data;
        } else if (currentSection === 'discussions') {
          const data = await getDiscussions(owner, name, 20);
          if (!cancelled) discussions = data;
        } else if (currentSection === 'changelog') {
          const data = await getChangelog(owner, name);
          if (!cancelled) changelog = data;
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

  function handleIssueClick(issue: Issue) {
    navigationStore.openIssueDetail(issue);
  }

  function handlePRClick(pr: PullRequest) {
    navigationStore.openPRDetail(pr);
  }

  // Quick action handlers for issues
  async function handleQuickCloseIssue(issue: Issue, event: MouseEvent) {
    event.stopPropagation();
    if (quickActionLoading !== null) return;

    quickActionLoading = issue.id;
    quickActionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await closeIssue(owner, name, issue.number);
      if (result.success) {
        // Update the issue state locally
        issues = issues.map(i => i.id === issue.id ? { ...i, state: 'closed' } : i);
      } else {
        quickActionError = result.message;
      }
    } catch (err) {
      quickActionError = err instanceof Error ? err.message : 'Failed to close issue';
    } finally {
      quickActionLoading = null;
    }
  }

  async function handleQuickReopenIssue(issue: Issue, event: MouseEvent) {
    event.stopPropagation();
    if (quickActionLoading !== null) return;

    quickActionLoading = issue.id;
    quickActionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await reopenIssue(owner, name, issue.number);
      if (result.success) {
        // Update the issue state locally
        issues = issues.map(i => i.id === issue.id ? { ...i, state: 'open' } : i);
      } else {
        quickActionError = result.message;
      }
    } catch (err) {
      quickActionError = err instanceof Error ? err.message : 'Failed to reopen issue';
    } finally {
      quickActionLoading = null;
    }
  }

  // Quick action handlers for PRs
  async function handleQuickApprovePR(pr: PullRequest, event: MouseEvent) {
    event.stopPropagation();
    if (quickActionLoading !== null) return;

    quickActionLoading = pr.id;
    quickActionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await approvePR(owner, name, pr.number);
      if (!result.success) {
        quickActionError = result.message;
      }
    } catch (err) {
      quickActionError = err instanceof Error ? err.message : 'Failed to approve PR';
    } finally {
      quickActionLoading = null;
    }
  }

  async function handleQuickClosePR(pr: PullRequest, event: MouseEvent) {
    event.stopPropagation();
    if (quickActionLoading !== null) return;

    quickActionLoading = pr.id;
    quickActionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await closePR(owner, name, pr.number);
      if (result.success) {
        // Update the PR state locally
        pullRequests = pullRequests.map(p => p.id === pr.id ? { ...p, state: 'closed' } : p);
      } else {
        quickActionError = result.message;
      }
    } catch (err) {
      quickActionError = err instanceof Error ? err.message : 'Failed to close PR';
    } finally {
      quickActionLoading = null;
    }
  }

  async function handleQuickReopenPR(pr: PullRequest, event: MouseEvent) {
    event.stopPropagation();
    if (quickActionLoading !== null) return;

    quickActionLoading = pr.id;
    quickActionError = null;
    const [owner, name] = repo.full_name.split('/');

    try {
      const result = await reopenPR(owner, name, pr.number);
      if (result.success) {
        // Update the PR state locally
        pullRequests = pullRequests.map(p => p.id === pr.id ? { ...p, state: 'open' } : p);
      } else {
        quickActionError = result.message;
      }
    } catch (err) {
      quickActionError = err instanceof Error ? err.message : 'Failed to reopen PR';
    } finally {
      quickActionLoading = null;
    }
  }

  async function handleCopyUrl(url: string, event: MouseEvent) {
    event.stopPropagation();
    try {
      await navigator.clipboard.writeText(url);
    } catch (err) {
      console.error('Failed to copy URL:', err);
    }
  }

  async function handleOpenInBrowser(url: string, event: MouseEvent) {
    event.stopPropagation();
    try {
      await openUrl(url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  async function handleViewAll() {
    const sectionPaths: Record<SectionType, string> = {
      issues: 'issues',
      prs: 'pulls',
      commits: 'commits',
      'ci-runs': 'actions',
      releases: 'releases',
      tags: 'tags',
      branches: 'branches',
      contributors: 'graphs/contributors',
      discussions: 'discussions',
      changelog: 'blob/main/CHANGELOG.md',
    };
    const sectionPath = sectionPaths[section];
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

  const sectionTitles: Record<SectionType, string> = {
    issues: 'Open Issues',
    prs: 'Pull Requests',
    commits: 'Recent Commits',
    'ci-runs': 'CI Runs',
    releases: 'Releases',
    tags: 'Tags',
    branches: 'Branches',
    contributors: 'Contributors',
    discussions: 'Discussions',
    changelog: 'Changelog',
  };
  const sectionTitle = $derived(sectionTitles[section]);

  const sectionIcons: Record<SectionType, string> = {
    issues: 'M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3ZM8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z',
    prs: 'M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354ZM3.75 2.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm0 9.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm8.25.75a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Z',
    commits: 'M11.93 8.5a4.002 4.002 0 0 1-7.86 0H.75a.75.75 0 0 1 0-1.5h3.32a4.002 4.002 0 0 1 7.86 0h3.32a.75.75 0 0 1 0 1.5Zm-1.43-.75a2.5 2.5 0 1 0-5 0 2.5 2.5 0 0 0 5 0Z',
    'ci-runs': 'M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Zm4.879-2.773 4.264 2.559a.25.25 0 0 1 0 .428l-4.264 2.559A.25.25 0 0 1 6 10.559V5.442a.25.25 0 0 1 .379-.215Z',
    releases: 'M1 7.775V2.75C1 1.784 1.784 1 2.75 1h5.025c.464 0 .91.184 1.238.513l6.25 6.25a1.75 1.75 0 0 1 0 2.474l-5.026 5.026a1.75 1.75 0 0 1-2.474 0l-6.25-6.25A1.752 1.752 0 0 1 1 7.775Zm1.5 0c0 .066.026.13.073.177l6.25 6.25a.25.25 0 0 0 .354 0l5.025-5.025a.25.25 0 0 0 0-.354l-6.25-6.25a.25.25 0 0 0-.177-.073H2.75a.25.25 0 0 0-.25.25ZM6 5a1 1 0 1 1 0 2 1 1 0 0 1 0-2Z',
    tags: 'M1 7.775V2.75C1 1.784 1.784 1 2.75 1h5.025c.464 0 .91.184 1.238.513l6.25 6.25a1.75 1.75 0 0 1 0 2.474l-5.026 5.026a1.75 1.75 0 0 1-2.474 0l-6.25-6.25A1.752 1.752 0 0 1 1 7.775Zm1.5 0c0 .066.026.13.073.177l6.25 6.25a.25.25 0 0 0 .354 0l5.025-5.025a.25.25 0 0 0 0-.354l-6.25-6.25a.25.25 0 0 0-.177-.073H2.75a.25.25 0 0 0-.25.25ZM6 5a1 1 0 1 1 0 2 1 1 0 0 1 0-2Z',
    branches: 'M9.5 3.25a2.25 2.25 0 1 1 3 2.122V6A2.5 2.5 0 0 1 10 8.5H6a1 1 0 0 0-1 1v1.128a2.251 2.251 0 1 1-1.5 0V5.372a2.25 2.25 0 1 1 1.5 0v1.836A2.493 2.493 0 0 1 6 7h4a1 1 0 0 0 1-1v-.628A2.25 2.25 0 0 1 9.5 3.25Zm-6 0a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Zm8.25-.75a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5ZM4.25 12a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Z',
    contributors: 'M2 5.5a3.5 3.5 0 1 1 5.898 2.549 5.508 5.508 0 0 1 3.034 4.084.75.75 0 1 1-1.482.235 4 4 0 0 0-7.9 0 .75.75 0 0 1-1.482-.236A5.507 5.507 0 0 1 3.102 8.05 3.493 3.493 0 0 1 2 5.5ZM11 4a3.001 3.001 0 0 1 2.22 5.018 5.01 5.01 0 0 1 2.56 3.012.749.749 0 0 1-.885.954.752.752 0 0 1-.549-.514 3.507 3.507 0 0 0-2.522-2.372.75.75 0 0 1-.574-.73v-.352a.75.75 0 0 1 .416-.672A1.5 1.5 0 0 0 11 5.5.75.75 0 0 1 11 4Zm-5.5-.5a2 2 0 1 0-.001 3.999A2 2 0 0 0 5.5 3.5Z',
    discussions: 'M1.75 1h8.5c.966 0 1.75.784 1.75 1.75v5.5A1.75 1.75 0 0 1 10.25 10H7.061l-2.574 2.573A1.458 1.458 0 0 1 2 11.543V10h-.25A1.75 1.75 0 0 1 0 8.25v-5.5C0 1.784.784 1 1.75 1ZM1.5 2.75v5.5c0 .138.112.25.25.25h1a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h3.5a.25.25 0 0 0 .25-.25v-5.5a.25.25 0 0 0-.25-.25h-8.5a.25.25 0 0 0-.25.25Zm13 2a.25.25 0 0 0-.25-.25h-.5a.75.75 0 0 1 0-1.5h.5c.966 0 1.75.784 1.75 1.75v5.5A1.75 1.75 0 0 1 14.25 12H14v1.543a1.458 1.458 0 0 1-2.487 1.03L9.22 12.28a.749.749 0 0 1 .326-1.275.749.749 0 0 1 .734.215l2.22 2.22v-2.19a.75.75 0 0 1 .75-.75h1a.25.25 0 0 0 .25-.25Z',
    changelog: 'M0 1.75C0 .784.784 0 1.75 0h12.5C15.216 0 16 .784 16 1.75v12.5A1.75 1.75 0 0 1 14.25 16H1.75A1.75 1.75 0 0 1 0 14.25Zm1.75-.25a.25.25 0 0 0-.25.25v12.5c0 .138.112.25.25.25h12.5a.25.25 0 0 0 .25-.25V1.75a.25.25 0 0 0-.25-.25ZM3.5 4a.75.75 0 0 1 .75-.75h7.5a.75.75 0 0 1 0 1.5h-7.5A.75.75 0 0 1 3.5 4Zm.75 2.75a.75.75 0 0 0 0 1.5h7.5a.75.75 0 0 0 0-1.5Zm0 3.5a.75.75 0 0 0 0 1.5h4.5a.75.75 0 0 0 0-1.5Z',
  };
  const sectionIcon = $derived(sectionIcons[section]);
</script>

<div class="panel">
  <header class="panel-header">
    <button class="back-btn" onclick={goBack} title="Back" aria-label="Go back">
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
      <!-- Filter bar for issues -->
      <div class="filter-bar">
        <div class="filter-group">
          <button
            class="filter-btn"
            class:active={issueStateFilter === 'open'}
            onclick={() => issueStateFilter = 'open'}
          >Open</button>
          <button
            class="filter-btn"
            class:active={issueStateFilter === 'closed'}
            onclick={() => issueStateFilter = 'closed'}
          >Closed</button>
          <button
            class="filter-btn"
            class:active={issueStateFilter === 'all'}
            onclick={() => issueStateFilter = 'all'}
          >All</button>
        </div>
        <span class="filter-count">{filteredIssues.length} of {issues.length}</span>
      </div>

      <!-- Quick action error display -->
      {#if quickActionError}
        <div class="quick-action-error">
          <span>{quickActionError}</span>
          <button class="dismiss-error" onclick={() => quickActionError = null} aria-label="Dismiss error">×</button>
        </div>
      {/if}

      {#if filteredIssues.length === 0}
        <div class="empty-state">No {issueStateFilter === 'all' ? '' : issueStateFilter} issues</div>
      {:else}
        <div class="item-list">
          {#each filteredIssues as issue}
            <!-- svelte-ignore a11y_no_static_element_interactions -->
            <div
              class="item-wrapper"
              onmouseenter={() => hoveredIssueId = issue.id}
              onmouseleave={() => hoveredIssueId = null}
            >
              <button class="item" onclick={() => handleIssueClick(issue)}>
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

                <!-- Comment count (hidden when hovering) -->
                {#if issue.comments && issue.comments > 0 && hoveredIssueId !== issue.id}
                  <div class="comment-count">
                    <svg viewBox="0 0 16 16" fill="currentColor">
                      <path d="M1 2.75C1 1.784 1.784 1 2.75 1h10.5c.966 0 1.75.784 1.75 1.75v7.5A1.75 1.75 0 0 1 13.25 12H9.06l-2.573 2.573A1.458 1.458 0 0 1 4 13.543V12H2.75A1.75 1.75 0 0 1 1 10.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h2a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h4.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
                    </svg>
                    {issue.comments}
                  </div>
                {/if}

                {#if hoveredIssueId !== issue.id}
                  <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                    <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
                  </svg>
                {/if}
              </button>

              <!-- Quick actions (visible on hover, positioned absolutely) -->
              {#if hoveredIssueId === issue.id}
                <div class="quick-actions">
                  {#if quickActionLoading === issue.id}
                    <span class="spinner small" role="status" aria-label="Loading"></span>
                  {:else}
                    {#if issue.state === 'open'}
                      <button
                        class="quick-action-btn close"
                        onclick={(e) => handleQuickCloseIssue(issue, e)}
                        aria-label="Close issue"
                        title="Close issue"
                      >
                        <svg viewBox="0 0 16 16" fill="currentColor">
                          <path d="M8 16A8 8 0 1 1 8 0a8 8 0 0 1 0 16Zm3.78-9.72a.751.751 0 0 0-.018-1.042.751.751 0 0 0-1.042-.018L6.75 9.19 5.28 7.72a.751.751 0 0 0-1.042.018.751.751 0 0 0-.018 1.042l2 2a.75.75 0 0 0 1.06 0Z"/>
                        </svg>
                      </button>
                    {:else}
                      <button
                        class="quick-action-btn reopen"
                        onclick={(e) => handleQuickReopenIssue(issue, e)}
                        aria-label="Reopen issue"
                        title="Reopen issue"
                      >
                        <svg viewBox="0 0 16 16" fill="currentColor">
                          <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3ZM8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
                        </svg>
                      </button>
                    {/if}
                    <button
                      class="quick-action-btn"
                      onclick={(e) => handleCopyUrl(issue.html_url, e)}
                      aria-label="Copy URL"
                      title="Copy URL"
                    >
                      <svg viewBox="0 0 16 16" fill="currentColor">
                        <path d="M0 6.75C0 5.784.784 5 1.75 5h1.5a.75.75 0 0 1 0 1.5h-1.5a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h7.5a.25.25 0 0 0 .25-.25v-1.5a.75.75 0 0 1 1.5 0v1.5A1.75 1.75 0 0 1 9.25 16h-7.5A1.75 1.75 0 0 1 0 14.25ZM5 1.75C5 .784 5.784 0 6.75 0h7.5C15.216 0 16 .784 16 1.75v7.5A1.75 1.75 0 0 1 14.25 11h-7.5A1.75 1.75 0 0 1 5 9.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h7.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
                      </svg>
                    </button>
                    <button
                      class="quick-action-btn"
                      onclick={(e) => handleOpenInBrowser(issue.html_url, e)}
                      aria-label="Open in browser"
                      title="Open in browser"
                    >
                      <svg viewBox="0 0 16 16" fill="currentColor">
                        <path d="M3.75 2h3.5a.75.75 0 0 1 0 1.5h-3.5a.25.25 0 0 0-.25.25v8.5c0 .138.112.25.25.25h8.5a.25.25 0 0 0 .25-.25v-3.5a.75.75 0 0 1 1.5 0v3.5A1.75 1.75 0 0 1 12.25 14h-8.5A1.75 1.75 0 0 1 2 12.25v-8.5C2 2.784 2.784 2 3.75 2Zm6.854-1h4.146a.25.25 0 0 1 .25.25v4.146a.25.25 0 0 1-.427.177L13.03 4.03 9.28 7.78a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l3.75-3.75-1.543-1.543A.25.25 0 0 1 10.604 1Z"/>
                      </svg>
                    </button>
                  {/if}
                </div>
              {/if}
            </div>
          {/each}
        </div>
      {/if}
    {:else if section === 'prs'}
      <!-- Filter bar for PRs -->
      <div class="filter-bar">
        <div class="filter-group">
          <button
            class="filter-btn"
            class:active={prStateFilter === 'open'}
            onclick={() => prStateFilter = 'open'}
          >Open</button>
          <button
            class="filter-btn"
            class:active={prStateFilter === 'closed'}
            onclick={() => prStateFilter = 'closed'}
          >Closed</button>
          <button
            class="filter-btn"
            class:active={prStateFilter === 'merged'}
            onclick={() => prStateFilter = 'merged'}
          >Merged</button>
          <button
            class="filter-btn"
            class:active={prStateFilter === 'all'}
            onclick={() => prStateFilter = 'all'}
          >All</button>
        </div>
        <div class="filter-group">
          <button
            class="filter-btn small"
            class:active={prDraftFilter === 'all'}
            onclick={() => prDraftFilter = 'all'}
          >All</button>
          <button
            class="filter-btn small"
            class:active={prDraftFilter === 'ready'}
            onclick={() => prDraftFilter = 'ready'}
          >Ready</button>
          <button
            class="filter-btn small"
            class:active={prDraftFilter === 'draft'}
            onclick={() => prDraftFilter = 'draft'}
          >Draft</button>
        </div>
        <span class="filter-count">{filteredPRs.length} of {pullRequests.length}</span>
      </div>

      <!-- Quick action error display -->
      {#if quickActionError}
        <div class="quick-action-error">
          <span>{quickActionError}</span>
          <button class="dismiss-error" onclick={() => quickActionError = null} aria-label="Dismiss error">×</button>
        </div>
      {/if}

      {#if filteredPRs.length === 0}
        <div class="empty-state">No matching pull requests</div>
      {:else}
        <div class="item-list">
          {#each filteredPRs as pr}
            <!-- svelte-ignore a11y_no_static_element_interactions -->
            <div
              class="item-wrapper"
              onmouseenter={() => hoveredPRId = pr.id}
              onmouseleave={() => hoveredPRId = null}
            >
              <button class="item" onclick={() => handlePRClick(pr)}>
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
                  <!-- Branch info -->
                  {#if pr.head && pr.base}
                    <div class="branch-info">
                      <span class="branch-name">{pr.head.ref}</span>
                      <svg class="branch-arrow" viewBox="0 0 16 16" fill="currentColor">
                        <path fill-rule="evenodd" d="M8.22 2.97a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l2.97-2.97H3.75a.75.75 0 0 1 0-1.5h7.44L8.22 4.03a.75.75 0 0 1 0-1.06Z"/>
                      </svg>
                      <span class="branch-name">{pr.base.ref}</span>
                    </div>
                  {/if}
                  <!-- Labels -->
                  {#if pr.labels && pr.labels.length > 0}
                    <div class="labels">
                      {#each pr.labels.slice(0, 4) as label}
                        <span class="label" style="--label-color: #{label.color || '666'}">
                          <span class="label-dot"></span>
                          {label.name}
                        </span>
                      {/each}
                    </div>
                  {/if}
                </div>

                <!-- Comment counts and chevron (hidden when hovering) -->
                {#if hoveredPRId !== pr.id}
                  <div class="pr-stats">
                    {#if pr.review_comments && pr.review_comments > 0}
                      <div class="review-count" title="Review comments">
                        <svg viewBox="0 0 16 16" fill="currentColor">
                          <path fill-rule="evenodd" d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/>
                        </svg>
                        {pr.review_comments}
                      </div>
                    {/if}
                    {#if pr.comments && pr.comments > 0}
                      <div class="comment-count" title="Comments">
                        <svg viewBox="0 0 16 16" fill="currentColor">
                          <path d="M1 2.75C1 1.784 1.784 1 2.75 1h10.5c.966 0 1.75.784 1.75 1.75v7.5A1.75 1.75 0 0 1 13.25 12H9.06l-2.573 2.573A1.458 1.458 0 0 1 4 13.543V12H2.75A1.75 1.75 0 0 1 1 10.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h2a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h4.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
                        </svg>
                        {pr.comments}
                      </div>
                    {/if}
                  </div>
                  <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                    <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
                  </svg>
                {/if}
              </button>
              <!-- Quick actions (visible on hover, outside button to avoid nesting) -->
              {#if hoveredPRId === pr.id}
                <div class="quick-actions">
                  {#if quickActionLoading === pr.id}
                    <span class="spinner small" role="status" aria-label="Loading"></span>
                  {:else}
                    {#if pr.state === 'open' && !pr.merged_at && !pr.draft}
                      <button
                        class="quick-action-btn approve"
                        onclick={(e) => handleQuickApprovePR(pr, e)}
                        aria-label="Approve PR"
                        title="Approve PR"
                      >
                        <svg viewBox="0 0 16 16" fill="currentColor">
                          <path fill-rule="evenodd" d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/>
                        </svg>
                      </button>
                    {/if}
                    {#if pr.state === 'open' && !pr.merged_at}
                      <button
                        class="quick-action-btn close"
                        onclick={(e) => handleQuickClosePR(pr, e)}
                        aria-label="Close PR"
                        title="Close PR"
                      >
                        <svg viewBox="0 0 16 16" fill="currentColor">
                          <path d="M3.72 3.72a.75.75 0 0 1 1.06 0L8 6.94l3.22-3.22a.749.749 0 0 1 1.275.326.749.749 0 0 1-.215.734L9.06 8l3.22 3.22a.749.749 0 0 1-.326 1.275.749.749 0 0 1-.734-.215L8 9.06l-3.22 3.22a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L6.94 8 3.72 4.78a.75.75 0 0 1 0-1.06Z"/>
                        </svg>
                      </button>
                    {:else if pr.state === 'closed' && !pr.merged_at}
                      <button
                        class="quick-action-btn reopen"
                        onclick={(e) => handleQuickReopenPR(pr, e)}
                        aria-label="Reopen PR"
                        title="Reopen PR"
                      >
                        <svg viewBox="0 0 16 16" fill="currentColor">
                          <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Z"/>
                        </svg>
                      </button>
                    {/if}
                    <button
                      class="quick-action-btn"
                      onclick={(e) => handleCopyUrl(pr.html_url, e)}
                      aria-label="Copy URL"
                      title="Copy URL"
                    >
                      <svg viewBox="0 0 16 16" fill="currentColor">
                        <path d="M0 6.75C0 5.784.784 5 1.75 5h1.5a.75.75 0 0 1 0 1.5h-1.5a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h7.5a.25.25 0 0 0 .25-.25v-1.5a.75.75 0 0 1 1.5 0v1.5A1.75 1.75 0 0 1 9.25 16h-7.5A1.75 1.75 0 0 1 0 14.25ZM5 1.75C5 .784 5.784 0 6.75 0h7.5C15.216 0 16 .784 16 1.75v7.5A1.75 1.75 0 0 1 14.25 11h-7.5A1.75 1.75 0 0 1 5 9.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h7.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
                      </svg>
                    </button>
                    <button
                      class="quick-action-btn"
                      onclick={(e) => handleOpenInBrowser(pr.html_url, e)}
                      aria-label="Open in browser"
                      title="Open in browser"
                    >
                      <svg viewBox="0 0 16 16" fill="currentColor">
                        <path d="M3.75 2h3.5a.75.75 0 0 1 0 1.5h-3.5a.25.25 0 0 0-.25.25v8.5c0 .138.112.25.25.25h8.5a.25.25 0 0 0 .25-.25v-3.5a.75.75 0 0 1 1.5 0v3.5A1.75 1.75 0 0 1 12.25 14h-8.5A1.75 1.75 0 0 1 2 12.25v-8.5C2 2.784 2.784 2 3.75 2Zm6.854-1h4.146a.25.25 0 0 1 .25.25v4.146a.25.25 0 0 1-.427.177L13.03 4.03 9.28 7.78a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l3.75-3.75-1.543-1.543A.25.25 0 0 1 10.604 1Z"/>
                      </svg>
                    </button>
                  {/if}
                </div>
              {/if}
            </div>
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
    {:else if section === 'ci-runs'}
      {#if workflowRuns.length === 0}
        <div class="empty-state">No CI runs</div>
      {:else}
        <div class="item-list">
          {#each workflowRuns as run}
            <button class="item" onclick={() => handleItemClick(run.html_url)}>
              <!-- Status dot -->
              <div class="item-avatar ci-status-icon" class:status-success={run.conclusion === 'success'} class:status-failure={run.conclusion === 'failure'} class:status-pending={run.status === 'in_progress' || run.status === 'queued'} class:status-cancelled={run.conclusion === 'cancelled'}>
                <svg viewBox="0 0 16 16" fill="currentColor">
                  {#if run.conclusion === 'success'}
                    <path fill-rule="evenodd" d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/>
                  {:else if run.conclusion === 'failure'}
                    <path fill-rule="evenodd" d="M3.72 3.72a.75.75 0 0 1 1.06 0L8 6.94l3.22-3.22a.749.749 0 0 1 1.275.326.749.749 0 0 1-.215.734L9.06 8l3.22 3.22a.749.749 0 0 1-.326 1.275.749.749 0 0 1-.734-.215L8 9.06l-3.22 3.22a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L6.94 8 3.72 4.78a.75.75 0 0 1 0-1.06Z"/>
                  {:else}
                    <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Zm4.879-2.773 4.264 2.559a.25.25 0 0 1 0 .428l-4.264 2.559A.25.25 0 0 1 6 10.559V5.442a.25.25 0 0 1 .379-.215Z"/>
                  {/if}
                </svg>
              </div>

              <!-- Content -->
              <div class="item-content">
                <div class="item-title">{run.name || 'Workflow'}</div>
                <div class="item-meta">
                  {#if run.head_branch}
                    <span class="item-branch">{run.head_branch}</span>
                  {/if}
                  {#if run.event}
                    <span class="item-event">{run.event}</span>
                  {/if}
                  <span class="item-time">{formatRelativeTime(run.created_at)}</span>
                </div>
              </div>

              <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
              </svg>
            </button>
          {/each}
        </div>
      {/if}
    {:else if section === 'releases'}
      {#if releases.length === 0}
        <div class="empty-state">No releases</div>
      {:else}
        <div class="item-list">
          {#each releases as release}
            <div class="release-card" class:expanded={expandedReleases.has(release.id)}>
              <button class="item" onclick={() => handleItemClick(release.html_url)}>
                <!-- Avatar -->
                <div class="item-avatar">
                  {#if release.author?.avatar_url}
                    <img src={release.author.avatar_url} alt={release.author.login} />
                  {:else}
                    <div class="avatar-placeholder">
                      <svg viewBox="0 0 16 16" fill="currentColor">
                        <path d="M1 7.775V2.75C1 1.784 1.784 1 2.75 1h5.025c.464 0 .91.184 1.238.513l6.25 6.25a1.75 1.75 0 0 1 0 2.474l-5.026 5.026a1.75 1.75 0 0 1-2.474 0l-6.25-6.25A1.752 1.752 0 0 1 1 7.775Z"/>
                      </svg>
                    </div>
                  {/if}
                </div>

                <!-- Content -->
                <div class="item-content">
                  <div class="item-title">
                    {#if release.prerelease}<span class="prerelease-badge">Pre</span>{/if}
                    {release.name || release.tag_name}
                  </div>
                  <div class="item-meta">
                    <span class="item-tag">{release.tag_name}</span>
                    {#if release.author}
                      <span class="item-author">{release.author.login}</span>
                    {/if}
                    <span class="item-time">{formatRelativeTime(release.published_at)}</span>
                  </div>
                  {#if release.assets && release.assets.length > 0}
                    <div class="release-stats">
                      <span class="stat">
                        <svg viewBox="0 0 16 16" fill="currentColor">
                          <path d="M2.75 14A1.75 1.75 0 0 1 1 12.25v-2.5a.75.75 0 0 1 1.5 0v2.5c0 .138.112.25.25.25h10.5a.25.25 0 0 0 .25-.25v-2.5a.75.75 0 0 1 1.5 0v2.5A1.75 1.75 0 0 1 13.25 14ZM8 10a.75.75 0 0 1-.75-.75v-5.69L5.53 5.28a.749.749 0 0 1-1.275-.326.749.749 0 0 1 .215-.734l2.5-2.5a.75.75 0 0 1 1.06 0l2.5 2.5a.749.749 0 0 1-.326 1.275.749.749 0 0 1-.734-.215L7.75 3.56v5.69a.75.75 0 0 1-.75.75Z"/>
                        </svg>
                        {release.assets.length} asset{release.assets.length !== 1 ? 's' : ''}
                      </span>
                      <span class="stat">
                        <svg viewBox="0 0 16 16" fill="currentColor">
                          <path d="M2.75 14A1.75 1.75 0 0 1 1 12.25v-2.5a.75.75 0 0 1 1.5 0v2.5c0 .138.112.25.25.25h10.5a.25.25 0 0 0 .25-.25v-2.5a.75.75 0 0 1 1.5 0v2.5A1.75 1.75 0 0 1 13.25 14ZM7.25 7.689V2a.75.75 0 0 1 1.5 0v5.689l1.97-1.969a.749.749 0 1 1 1.06 1.06l-3.25 3.25a.749.749 0 0 1-1.06 0L4.22 6.78a.749.749 0 1 1 1.06-1.06l1.97 1.969Z"/>
                        </svg>
                        {release.assets.reduce((sum, a) => sum + a.download_count, 0)} downloads
                      </span>
                    </div>
                  {/if}
                </div>

                <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                  <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
                </svg>
              </button>

              <!-- Expand/collapse button for assets -->
              {#if release.assets && release.assets.length > 0}
                <button
                  class="expand-assets-btn"
                  onclick={(e) => toggleReleaseExpanded(release.id, e)}
                  title={expandedReleases.has(release.id) ? 'Hide assets' : 'Show assets'}
                >
                  <svg viewBox="0 0 16 16" fill="currentColor" class:rotated={expandedReleases.has(release.id)}>
                    <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
                  </svg>
                  <span>{expandedReleases.has(release.id) ? 'Hide' : 'Show'} assets</span>
                </button>

                <!-- Assets list (expanded) -->
                {#if expandedReleases.has(release.id)}
                  <div class="assets-list">
                    {#each release.assets as asset}
                      <button class="asset-item" onclick={() => handleItemClick(asset.browser_download_url)}>
                        <svg class="asset-icon" viewBox="0 0 16 16" fill="currentColor">
                          <path d="M3.5 1.75v11.5c0 .09.048.173.126.217a.75.75 0 0 1-.752 1.298A1.748 1.748 0 0 1 2 13.25V1.75C2 .784 2.784 0 3.75 0h5.586c.464 0 .909.185 1.237.513l2.914 2.914c.329.328.513.773.513 1.237v8.586A1.75 1.75 0 0 1 12.25 15h-.5a.75.75 0 0 1 0-1.5h.5a.25.25 0 0 0 .25-.25V4.664a.25.25 0 0 0-.073-.177L9.513 1.573a.25.25 0 0 0-.177-.073H3.75a.25.25 0 0 0-.25.25Z"/>
                          <path d="M7.25 9.75a.75.75 0 0 1 1.5 0v4.19l.72-.72a.749.749 0 0 1 1.275.326.749.749 0 0 1-.215.734l-1.75 1.75a.75.75 0 0 1-1.06 0l-1.75-1.75a.749.749 0 1 1 1.06-1.06l.72.72V9.75Z"/>
                        </svg>
                        <div class="asset-info">
                          <span class="asset-name">{asset.name}</span>
                          <span class="asset-meta">
                            {formatFileSize(asset.size)} · {asset.download_count} downloads
                          </span>
                        </div>
                        <svg class="download-icon" viewBox="0 0 16 16" fill="currentColor">
                          <path d="M2.75 14A1.75 1.75 0 0 1 1 12.25v-2.5a.75.75 0 0 1 1.5 0v2.5c0 .138.112.25.25.25h10.5a.25.25 0 0 0 .25-.25v-2.5a.75.75 0 0 1 1.5 0v2.5A1.75 1.75 0 0 1 13.25 14ZM7.25 7.689V2a.75.75 0 0 1 1.5 0v5.689l1.97-1.969a.749.749 0 1 1 1.06 1.06l-3.25 3.25a.749.749 0 0 1-1.06 0L4.22 6.78a.749.749 0 1 1 1.06-1.06l1.97 1.969Z"/>
                        </svg>
                      </button>
                    {/each}
                  </div>
                {/if}
              {/if}
            </div>
          {/each}
        </div>
      {/if}
    {:else if section === 'tags'}
      {#if tags.length === 0}
        <div class="empty-state">No tags</div>
      {:else}
        <div class="item-list">
          {#each tags as tag}
            <button class="item" onclick={() => handleItemClick(`${repo.html_url}/releases/tag/${tag.name}`)}>
              <!-- Tag icon -->
              <div class="item-avatar tag-icon">
                <svg viewBox="0 0 16 16" fill="currentColor">
                  <path d="M1 7.775V2.75C1 1.784 1.784 1 2.75 1h5.025c.464 0 .91.184 1.238.513l6.25 6.25a1.75 1.75 0 0 1 0 2.474l-5.026 5.026a1.75 1.75 0 0 1-2.474 0l-6.25-6.25A1.752 1.752 0 0 1 1 7.775Zm1.5 0c0 .066.026.13.073.177l6.25 6.25a.25.25 0 0 0 .354 0l5.025-5.025a.25.25 0 0 0 0-.354l-6.25-6.25a.25.25 0 0 0-.177-.073H2.75a.25.25 0 0 0-.25.25ZM6 5a1 1 0 1 1 0 2 1 1 0 0 1 0-2Z"/>
                </svg>
              </div>

              <!-- Content -->
              <div class="item-content">
                <div class="item-title mono">{tag.name}</div>
                <div class="item-meta">
                  <span class="item-sha">{tag.commit.sha.slice(0, 7)}</span>
                </div>
              </div>

              <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
              </svg>
            </button>
          {/each}
        </div>
      {/if}
    {:else if section === 'branches'}
      {#if branches.length === 0}
        <div class="empty-state">No branches</div>
      {:else}
        <div class="item-list">
          {#each branches as branch}
            <button class="item" onclick={() => handleItemClick(`${repo.html_url}/tree/${branch.name}`)}>
              <!-- Branch icon -->
              <div class="item-avatar branch-icon">
                <svg viewBox="0 0 16 16" fill="currentColor">
                  <path d="M9.5 3.25a2.25 2.25 0 1 1 3 2.122V6A2.5 2.5 0 0 1 10 8.5H6a1 1 0 0 0-1 1v1.128a2.251 2.251 0 1 1-1.5 0V5.372a2.25 2.25 0 1 1 1.5 0v1.836A2.493 2.493 0 0 1 6 7h4a1 1 0 0 0 1-1v-.628A2.25 2.25 0 0 1 9.5 3.25Zm-6 0a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Zm8.25-.75a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5ZM4.25 12a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Z"/>
                </svg>
              </div>

              <!-- Content -->
              <div class="item-content">
                <div class="item-title">
                  {#if branch.protected}
                    <svg class="protected-icon" viewBox="0 0 16 16" fill="currentColor">
                      <path d="M4 4a4 4 0 0 1 8 0v2h.25c.966 0 1.75.784 1.75 1.75v5.5A1.75 1.75 0 0 1 12.25 15h-8.5A1.75 1.75 0 0 1 2 13.25v-5.5C2 6.784 2.784 6 3.75 6H4Zm8.25 3.5h-8.5a.25.25 0 0 0-.25.25v5.5c0 .138.112.25.25.25h8.5a.25.25 0 0 0 .25-.25v-5.5a.25.25 0 0 0-.25-.25ZM10.5 6V4a2.5 2.5 0 1 0-5 0v2Z"/>
                    </svg>
                  {/if}
                  {branch.name}
                </div>
                <div class="item-meta">
                  <span class="item-sha">{branch.commit.sha.slice(0, 7)}</span>
                </div>
              </div>

              <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
              </svg>
            </button>
          {/each}
        </div>
      {/if}
    {:else if section === 'contributors'}
      {#if contributors.length === 0}
        <div class="empty-state">No contributors</div>
      {:else}
        <div class="item-list">
          {#each contributors as contributor}
            <button class="item" onclick={() => handleItemClick(contributor.html_url)}>
              <!-- Avatar -->
              <div class="item-avatar">
                {#if contributor.avatar_url}
                  <img src={contributor.avatar_url} alt={contributor.login} />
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
                <div class="item-title">{contributor.login}</div>
                <div class="item-meta">
                  <span class="contribution-count">{contributor.contributions} contribution{contributor.contributions !== 1 ? 's' : ''}</span>
                </div>
              </div>

              <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
              </svg>
            </button>
          {/each}
        </div>
      {/if}
    {:else if section === 'discussions'}
      {#if discussions.length === 0}
        <div class="empty-state">No discussions (or discussions not enabled)</div>
      {:else}
        <div class="item-list">
          {#each discussions as discussion}
            <button class="item" onclick={() => handleItemClick(discussion.url)}>
              <!-- Category icon -->
              <div class="item-avatar discussion-icon">
                {#if discussion.category.emoji}
                  <span class="category-emoji">{discussion.category.emoji}</span>
                {:else}
                  <svg viewBox="0 0 16 16" fill="currentColor">
                    <path d="M1.75 1h8.5c.966 0 1.75.784 1.75 1.75v5.5A1.75 1.75 0 0 1 10.25 10H7.061l-2.574 2.573A1.458 1.458 0 0 1 2 11.543V10h-.25A1.75 1.75 0 0 1 0 8.25v-5.5C0 1.784.784 1 1.75 1Z"/>
                  </svg>
                {/if}
              </div>

              <!-- Content -->
              <div class="item-content">
                <div class="item-title">
                  {#if discussion.isAnswered}
                    <svg class="answered-icon" viewBox="0 0 16 16" fill="currentColor">
                      <path fill-rule="evenodd" d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/>
                    </svg>
                  {/if}
                  {discussion.title}
                </div>
                <div class="item-meta">
                  <span class="item-number">#{discussion.number}</span>
                  <span class="discussion-category">{discussion.category.name}</span>
                  {#if discussion.author}
                    <span class="item-author">{discussion.author.login}</span>
                  {/if}
                  <span class="item-time">{formatRelativeTime(discussion.updatedAt)}</span>
                </div>
              </div>

              <!-- Comment count -->
              {#if discussion.comments.totalCount > 0}
                <div class="comment-count">
                  <svg viewBox="0 0 16 16" fill="currentColor">
                    <path d="M1 2.75C1 1.784 1.784 1 2.75 1h10.5c.966 0 1.75.784 1.75 1.75v7.5A1.75 1.75 0 0 1 13.25 12H9.06l-2.573 2.573A1.458 1.458 0 0 1 4 13.543V12H2.75A1.75 1.75 0 0 1 1 10.25Zm1.75-.25a.25.25 0 0 0-.25.25v7.5c0 .138.112.25.25.25h2a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h4.5a.25.25 0 0 0 .25-.25v-7.5a.25.25 0 0 0-.25-.25Z"/>
                  </svg>
                  {discussion.comments.totalCount}
                </div>
              {/if}

              <svg class="item-chevron" viewBox="0 0 16 16" fill="currentColor">
                <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
              </svg>
            </button>
          {/each}
        </div>
      {/if}
    {:else if section === 'changelog'}
      {#if !changelog || !changelog.found}
        <div class="empty-state">No changelog found</div>
      {:else}
        <div class="changelog-section">
          <!-- Changelog file info -->
          <div class="changelog-header">
            <span class="changelog-filename">{changelog.filename}</span>
            {#if changelog.html_url}
              {@const url = changelog.html_url}
              <button class="view-file-btn" onclick={() => handleItemClick(url)}>
                <svg viewBox="0 0 16 16" fill="currentColor">
                  <path d="M3.75 2h3.5a.75.75 0 0 1 0 1.5h-3.5a.25.25 0 0 0-.25.25v8.5c0 .138.112.25.25.25h8.5a.25.25 0 0 0 .25-.25v-3.5a.75.75 0 0 1 1.5 0v3.5A1.75 1.75 0 0 1 12.25 14h-8.5A1.75 1.75 0 0 1 2 12.25v-8.5C2 2.784 2.784 2 3.75 2Zm6.854-1h4.146a.25.25 0 0 1 .25.25v4.146a.25.25 0 0 1-.427.177L13.03 4.03 9.28 7.78a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l3.75-3.75-1.543-1.543A.25.25 0 0 1 10.604 1Z"/>
                </svg>
                View file
              </button>
            {/if}
          </div>

          <!-- Recent versions -->
          {#if changelog.entries.length > 0}
            <div class="changelog-entries">
              {#each changelog.entries as entry}
                <div class="changelog-entry">
                  <div class="entry-header">
                    <span class="entry-version">{entry.version}</span>
                    {#if entry.date}
                      <span class="entry-date">{entry.date}</span>
                    {/if}
                  </div>
                  {#if entry.changes.length > 0}
                    <ul class="entry-changes">
                      {#each entry.changes.slice(0, 5) as change}
                        <li>{change}</li>
                      {/each}
                      {#if entry.changes.length > 5}
                        <li class="more-changes">...and {entry.changes.length - 5} more</li>
                      {/if}
                    </ul>
                  {/if}
                </div>
              {/each}
            </div>
          {:else if changelog.html_url}
            {@const url = changelog.html_url}
            <div class="changelog-raw-hint">
              <p>Changelog found but couldn't parse version entries.</p>
              <button class="view-file-btn" onclick={() => handleItemClick(url)}>
                View full changelog
              </button>
            </div>
          {/if}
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

  .item-wrapper {
    position: relative;
  }

  .item-wrapper:hover .item {
    background: rgba(255, 255, 255, 0.06);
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

  /* Quick actions on hover */
  .quick-actions {
    position: absolute;
    right: 12px;
    top: 50%;
    transform: translateY(-50%);
    display: flex;
    align-items: center;
    gap: 4px;
    background: var(--bg-primary);
    padding: 4px;
    border-radius: 8px;
  }

  .quick-action-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 24px;
    height: 24px;
    padding: 0;
    background: rgba(255, 255, 255, 0.08);
    border: none;
    border-radius: 6px;
    color: var(--text-secondary);
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .quick-action-btn:hover {
    background: rgba(255, 255, 255, 0.15);
    color: var(--text-primary);
  }

  .quick-action-btn svg {
    width: 14px;
    height: 14px;
  }

  .quick-action-btn.close:hover {
    background: rgba(248, 81, 73, 0.2);
    color: var(--status-error);
  }

  .quick-action-btn.reopen:hover {
    background: rgba(46, 160, 67, 0.2);
    color: var(--status-success);
  }

  .quick-action-btn.approve:hover {
    background: rgba(46, 160, 67, 0.2);
    color: var(--status-success);
  }

  /* Quick action error banner */
  .quick-action-error {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    padding: 8px 12px;
    margin: 0 12px 8px;
    background: rgba(248, 81, 73, 0.15);
    border: 1px solid rgba(248, 81, 73, 0.3);
    border-radius: 6px;
    color: var(--status-error);
    font-size: 12px;
  }

  .dismiss-error {
    background: none;
    border: none;
    color: var(--status-error);
    cursor: pointer;
    font-size: 16px;
    line-height: 1;
    padding: 2px 6px;
    border-radius: 4px;
    opacity: 0.7;
  }

  .dismiss-error:hover {
    opacity: 1;
    background: rgba(248, 81, 73, 0.2);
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

  /* CI Status icon styles */
  .item-avatar.ci-status-icon {
    display: flex;
    align-items: center;
    justify-content: center;
    background: rgba(255, 255, 255, 0.08);
  }

  .item-avatar.ci-status-icon svg {
    width: 16px;
    height: 16px;
  }

  .item-avatar.ci-status-icon.status-success {
    background: rgba(46, 160, 67, 0.2);
  }

  .item-avatar.ci-status-icon.status-success svg {
    color: var(--status-success);
  }

  .item-avatar.ci-status-icon.status-failure {
    background: rgba(248, 81, 73, 0.2);
  }

  .item-avatar.ci-status-icon.status-failure svg {
    color: var(--status-error);
  }

  .item-avatar.ci-status-icon.status-pending {
    background: rgba(210, 153, 34, 0.2);
  }

  .item-avatar.ci-status-icon.status-pending svg {
    color: var(--status-warning);
  }

  .item-avatar.ci-status-icon.status-cancelled {
    background: rgba(110, 118, 129, 0.2);
  }

  .item-avatar.ci-status-icon.status-cancelled svg {
    color: var(--text-secondary);
  }

  .item-branch {
    font-family: var(--font-mono);
    color: var(--text-secondary);
  }

  .item-event {
    color: var(--text-secondary);
    opacity: 0.8;
  }

  .item-tag {
    font-family: var(--font-mono);
    color: var(--text-secondary);
  }

  /* Prerelease badge */
  .prerelease-badge {
    display: inline-block;
    background: rgba(210, 153, 34, 0.3);
    color: var(--status-warning);
    font-size: 10px;
    font-weight: 500;
    padding: 2px 6px;
    border-radius: 4px;
    margin-right: 6px;
    text-transform: uppercase;
    letter-spacing: 0.3px;
  }

  /* Release stats */
  .release-stats {
    display: flex;
    gap: 12px;
    margin-top: 4px;
  }

  .release-stats .stat {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    font-size: 11px;
    color: var(--text-secondary);
  }

  .release-stats .stat svg {
    width: 12px;
    height: 12px;
    opacity: 0.7;
  }

  /* Tag and branch icons */
  .item-avatar.tag-icon,
  .item-avatar.branch-icon {
    display: flex;
    align-items: center;
    justify-content: center;
    background: rgba(255, 255, 255, 0.08);
  }

  .item-avatar.tag-icon svg,
  .item-avatar.branch-icon svg {
    width: 16px;
    height: 16px;
    color: var(--text-secondary);
  }

  /* Monospace title */
  .item-title.mono {
    font-family: var(--font-mono);
  }

  /* Protected branch icon */
  .protected-icon {
    width: 12px;
    height: 12px;
    color: var(--status-warning);
    vertical-align: middle;
    margin-right: 4px;
  }

  /* Contribution count */
  .contribution-count {
    color: var(--text-secondary);
  }

  /* PR branch info */
  .branch-info {
    display: flex;
    align-items: center;
    gap: 4px;
    font-size: 11px;
    margin-top: 4px;
  }

  .branch-info .branch-name {
    font-family: var(--font-mono);
    color: var(--text-secondary);
    background: rgba(255, 255, 255, 0.06);
    padding: 2px 6px;
    border-radius: 4px;
  }

  .branch-arrow {
    width: 12px;
    height: 12px;
    color: var(--text-secondary);
    opacity: 0.6;
  }

  /* PR stats container */
  .pr-stats {
    display: flex;
    flex-direction: column;
    gap: 4px;
    margin-top: 8px;
    align-items: flex-end;
  }

  .review-count {
    display: flex;
    align-items: center;
    gap: 4px;
    font-size: 11px;
    color: var(--status-success);
  }

  .review-count svg {
    width: 12px;
    height: 12px;
  }

  /* Release card with expandable assets */
  .release-card {
    display: flex;
    flex-direction: column;
  }

  .release-card .item {
    flex: 1;
  }

  .expand-assets-btn {
    display: flex;
    align-items: center;
    gap: 6px;
    padding: 6px 12px;
    margin-left: 42px;
    background: rgba(255, 255, 255, 0.04);
    border: none;
    border-radius: 6px;
    color: var(--text-secondary);
    font-size: 11px;
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .expand-assets-btn:hover {
    background: rgba(255, 255, 255, 0.08);
    color: var(--text-primary);
  }

  .expand-assets-btn svg {
    width: 12px;
    height: 12px;
    transition: transform 0.15s ease;
  }

  .expand-assets-btn svg.rotated {
    transform: rotate(90deg);
  }

  .assets-list {
    display: flex;
    flex-direction: column;
    gap: 2px;
    margin-left: 42px;
    margin-top: 4px;
    padding: 8px;
    background: rgba(0, 0, 0, 0.2);
    border-radius: 8px;
  }

  .asset-item {
    display: flex;
    align-items: center;
    gap: 10px;
    padding: 8px 10px;
    background: transparent;
    border: none;
    border-radius: 6px;
    cursor: pointer;
    text-align: left;
    color: var(--text-primary);
    transition: background-color 0.15s ease;
  }

  .asset-item:hover {
    background: rgba(255, 255, 255, 0.06);
  }

  .asset-icon {
    width: 16px;
    height: 16px;
    color: var(--text-secondary);
    flex-shrink: 0;
  }

  .asset-info {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    gap: 2px;
  }

  .asset-name {
    font-size: 12px;
    font-weight: 500;
    color: var(--text-primary);
    word-break: break-all;
  }

  .asset-meta {
    font-size: 10px;
    color: var(--text-secondary);
  }

  .download-icon {
    width: 14px;
    height: 14px;
    color: var(--accent);
    flex-shrink: 0;
    opacity: 0.7;
  }

  .asset-item:hover .download-icon {
    opacity: 1;
  }

  /* Discussion styles */
  .item-avatar.discussion-icon {
    display: flex;
    align-items: center;
    justify-content: center;
    background: rgba(136, 87, 229, 0.15);
  }

  .item-avatar.discussion-icon svg {
    width: 16px;
    height: 16px;
    color: #8957e5;
  }

  .category-emoji {
    font-size: 16px;
  }

  .answered-icon {
    width: 12px;
    height: 12px;
    color: var(--status-success);
    vertical-align: middle;
    margin-right: 4px;
  }

  .discussion-category {
    font-size: 10px;
    padding: 2px 6px;
    border-radius: 10px;
    background: rgba(136, 87, 229, 0.2);
    color: #a371f7;
  }

  /* Filter bar styles */
  .filter-bar {
    display: flex;
    align-items: center;
    flex-wrap: wrap;
    gap: 8px;
    padding: 8px 12px;
    margin-bottom: 8px;
    background: rgba(0, 0, 0, 0.2);
    border-radius: 8px;
  }

  .filter-group {
    display: flex;
    gap: 2px;
    background: rgba(255, 255, 255, 0.05);
    border-radius: 6px;
    padding: 2px;
  }

  .filter-btn {
    padding: 4px 10px;
    background: transparent;
    border: none;
    border-radius: 4px;
    color: var(--text-secondary);
    font-size: 11px;
    font-weight: 500;
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .filter-btn:hover {
    background: rgba(255, 255, 255, 0.08);
    color: var(--text-primary);
  }

  .filter-btn.active {
    background: var(--accent);
    color: white;
  }

  .filter-btn.small {
    padding: 4px 8px;
    font-size: 10px;
  }

  .filter-count {
    margin-left: auto;
    font-size: 10px;
    color: var(--text-secondary);
    opacity: 0.8;
  }

  /* Changelog styles */
  .changelog-section {
    padding: 8px;
  }

  .changelog-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 8px 12px;
    margin-bottom: 8px;
    background: rgba(255, 255, 255, 0.04);
    border-radius: 8px;
  }

  .changelog-filename {
    font-family: var(--font-mono);
    font-size: 12px;
    color: var(--text-secondary);
  }

  .view-file-btn {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 4px 10px;
    background: rgba(88, 166, 255, 0.1);
    border: none;
    border-radius: 6px;
    color: var(--accent);
    font-size: 11px;
    cursor: pointer;
    transition: background-color 0.15s ease;
  }

  .view-file-btn:hover {
    background: rgba(88, 166, 255, 0.2);
  }

  .view-file-btn svg {
    width: 12px;
    height: 12px;
  }

  .changelog-entries {
    display: flex;
    flex-direction: column;
    gap: 12px;
  }

  .changelog-entry {
    padding: 12px;
    background: rgba(255, 255, 255, 0.04);
    border-radius: 8px;
    border-left: 3px solid var(--accent);
  }

  .entry-header {
    display: flex;
    align-items: center;
    gap: 10px;
    margin-bottom: 8px;
  }

  .entry-version {
    font-family: var(--font-mono);
    font-size: 13px;
    font-weight: 600;
    color: var(--text-primary);
    background: rgba(88, 166, 255, 0.15);
    padding: 2px 8px;
    border-radius: 4px;
  }

  .entry-date {
    font-size: 11px;
    color: var(--text-secondary);
  }

  .entry-changes {
    list-style: disc;
    margin: 0;
    padding: 0 0 0 20px;
    font-size: 12px;
    color: var(--text-secondary);
    line-height: 1.6;
  }

  .entry-changes li {
    margin-bottom: 4px;
  }

  .entry-changes li:last-child {
    margin-bottom: 0;
  }

  .more-changes {
    color: var(--text-secondary);
    opacity: 0.7;
    font-style: italic;
  }

  .changelog-raw-hint {
    text-align: center;
    padding: 20px;
    color: var(--text-secondary);
    font-size: 12px;
  }

  .changelog-raw-hint p {
    margin: 0 0 12px 0;
  }

  @media (prefers-reduced-motion: reduce) {
    .back-btn,
    .item,
    .view-all-btn {
      transition: none;
    }
  }
</style>
