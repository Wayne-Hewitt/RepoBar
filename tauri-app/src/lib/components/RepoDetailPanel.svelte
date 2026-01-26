<script lang="ts">
  import type { Repository, CIStatusType } from '$lib/types';
  import { openUrl } from '$lib/api';
  import { navigationStore } from '$lib/stores/navigation';
  import { repoStore } from '$lib/stores/repos';
  import ContributionGraph from './ContributionGraph.svelte';

  interface Props {
    repo: Repository;
  }

  let { repo }: Props = $props();

  // Get counts from store
  let ciStatus = $derived($repoStore.ciStatuses[repo.id]?.status as CIStatusType || 'unknown');
  let openPRs = $derived($repoStore.prCounts[repo.id]?.open_prs || 0);
  let openIssues = $derived(repo.open_issues_count || 0);
  let contributions = $derived($repoStore.contributions[repo.id]);

  async function handleOpenGitHub() {
    try {
      await openUrl(repo.html_url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  async function handleOpenUrl(url: string) {
    try {
      await openUrl(url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  function handleOpenSection(section: 'issues' | 'prs' | 'commits' | 'ci-runs' | 'releases' | 'tags' | 'branches' | 'contributors' | 'discussions') {
    navigationStore.openSection(section);
  }

  function goBack() {
    navigationStore.goBack();
  }

  // Format relative time
  function formatRelativeTime(dateString: string | undefined): string {
    if (!dateString) return '';
    const date = new Date(dateString);
    const now = new Date();
    const diffMs = now.getTime() - date.getTime();
    const diffMins = Math.floor(diffMs / 60000);
    if (diffMins < 60) return `${diffMins} min. ago`;
    const diffHours = Math.floor(diffMins / 60);
    if (diffHours < 24) return `${diffHours} hr. ago`;
    const diffDays = Math.floor(diffHours / 24);
    return `${diffDays} days ago`;
  }

  // Get CI status label
  function getCIStatusLabel(status: CIStatusType): string {
    switch (status) {
      case 'passing': return 'Passing';
      case 'failing': return 'Failing';
      case 'pending': return 'In Progress';
      default: return 'No runs';
    }
  }
</script>

<div class="panel">
  <!-- Header with back button -->
  <header class="panel-header">
    <button class="back-btn" onclick={goBack} title="Back to list">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path fill-rule="evenodd" d="M7.78 12.53a.75.75 0 0 1-1.06 0L2.47 8.28a.75.75 0 0 1 0-1.06l4.25-4.25a.751.751 0 0 1 1.042.018.751.751 0 0 1 .018 1.042L4.81 7h7.44a.75.75 0 0 1 0 1.5H4.81l2.97 2.97a.75.75 0 0 1 0 1.06Z"/>
      </svg>
    </button>
    <span class="panel-title">{repo.name}</span>
  </header>

  <div class="panel-content">
    <!-- Quick Actions -->
    <section class="quick-actions">
      <button class="action-row" onclick={handleOpenGitHub}>
        <svg class="action-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M3.75 2h3.5a.75.75 0 0 1 0 1.5h-3.5a.25.25 0 0 0-.25.25v8.5c0 .138.112.25.25.25h8.5a.25.25 0 0 0 .25-.25v-3.5a.75.75 0 0 1 1.5 0v3.5A1.75 1.75 0 0 1 12.25 14h-8.5A1.75 1.75 0 0 1 2 12.25v-8.5C2 2.784 2.784 2 3.75 2Zm6.854-1h4.146a.25.25 0 0 1 .25.25v4.146a.25.25 0 0 1-.427.177L13.03 4.03 9.28 7.78a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l3.75-3.75-1.543-1.543A.25.25 0 0 1 10.604 1Z"/>
        </svg>
        <span class="action-text">Open {repo.full_name} in GitHub</span>
      </button>
    </section>

    <!-- Branch Status -->
    <section class="branch-section">
      <div class="branch-row">
        <svg class="branch-check" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/>
        </svg>
        <span class="branch-name">{repo.default_branch || 'main'}</span>
        <span class="branch-status">Up to date</span>
      </div>
      <div class="upstream-info">
        Upstream origin/{repo.default_branch || 'main'} · Fetched {formatRelativeTime(repo.pushed_at)}
      </div>
    </section>

    <!-- Menu Items -->
    <section class="menu-section">
      <!-- Issues -->
      <button class="menu-row" onclick={() => handleOpenSection('issues')}>
        <svg class="menu-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z"/>
          <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
        </svg>
        <span class="menu-label">Issues</span>
        {#if openIssues > 0}
          <span class="menu-badge">{openIssues}</span>
        {/if}
        <svg class="menu-chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>

      <!-- Pull Requests -->
      <button class="menu-row" onclick={() => handleOpenSection('prs')}>
        <svg class="menu-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354ZM3.75 2.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm0 9.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm8.25.75a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Z"/>
        </svg>
        <span class="menu-label">Pull Requests</span>
        {#if openPRs > 0}
          <span class="menu-badge">{openPRs}</span>
        {/if}
        <svg class="menu-chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>

      <!-- Releases -->
      <button class="menu-row" onclick={() => handleOpenSection('releases')}>
        <svg class="menu-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M1 7.775V2.75C1 1.784 1.784 1 2.75 1h5.025c.464 0 .91.184 1.238.513l6.25 6.25a1.75 1.75 0 0 1 0 2.474l-5.026 5.026a1.75 1.75 0 0 1-2.474 0l-6.25-6.25A1.752 1.752 0 0 1 1 7.775Zm1.5 0c0 .066.026.13.073.177l6.25 6.25a.25.25 0 0 0 .354 0l5.025-5.025a.25.25 0 0 0 0-.354l-6.25-6.25a.25.25 0 0 0-.177-.073H2.75a.25.25 0 0 0-.25.25ZM6 5a1 1 0 1 1 0 2 1 1 0 0 1 0-2Z"/>
        </svg>
        <span class="menu-label">Releases</span>
        <svg class="menu-chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>

      <!-- CI Runs -->
      <button class="menu-row" onclick={() => handleOpenSection('ci-runs')}>
        <svg class="menu-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Zm4.879-2.773 4.264 2.559a.25.25 0 0 1 0 .428l-4.264 2.559A.25.25 0 0 1 6 10.559V5.442a.25.25 0 0 1 .379-.215Z"/>
        </svg>
        <span class="menu-label">CI Runs</span>
        <svg class="menu-chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>

      <!-- Tags -->
      <button class="menu-row" onclick={() => handleOpenSection('tags')}>
        <svg class="menu-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M1 7.775V2.75C1 1.784 1.784 1 2.75 1h5.025c.464 0 .91.184 1.238.513l6.25 6.25a1.75 1.75 0 0 1 0 2.474l-5.026 5.026a1.75 1.75 0 0 1-2.474 0l-6.25-6.25A1.752 1.752 0 0 1 1 7.775Zm1.5 0c0 .066.026.13.073.177l6.25 6.25a.25.25 0 0 0 .354 0l5.025-5.025a.25.25 0 0 0 0-.354l-6.25-6.25a.25.25 0 0 0-.177-.073H2.75a.25.25 0 0 0-.25.25ZM6 5a1 1 0 1 1 0 2 1 1 0 0 1 0-2Z"/>
        </svg>
        <span class="menu-label">Tags</span>
        <svg class="menu-chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>

      <!-- Branches -->
      <button class="menu-row" onclick={() => handleOpenSection('branches')}>
        <svg class="menu-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M9.5 3.25a2.25 2.25 0 1 1 3 2.122V6A2.5 2.5 0 0 1 10 8.5H6a1 1 0 0 0-1 1v1.128a2.251 2.251 0 1 1-1.5 0V5.372a2.25 2.25 0 1 1 1.5 0v1.836A2.493 2.493 0 0 1 6 7h4a1 1 0 0 0 1-1v-.628A2.25 2.25 0 0 1 9.5 3.25Zm-6 0a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Zm8.25-.75a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5ZM4.25 12a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Z"/>
        </svg>
        <span class="menu-label">Branches</span>
        <svg class="menu-chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>

      <!-- Contributors -->
      <button class="menu-row" onclick={() => handleOpenSection('contributors')}>
        <svg class="menu-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M2 5.5a3.5 3.5 0 1 1 5.898 2.549 5.508 5.508 0 0 1 3.034 4.084.75.75 0 1 1-1.482.235 4 4 0 0 0-7.9 0 .75.75 0 0 1-1.482-.236A5.507 5.507 0 0 1 3.102 8.05 3.493 3.493 0 0 1 2 5.5ZM11 4a3.001 3.001 0 0 1 2.22 5.018 5.01 5.01 0 0 1 2.56 3.012.749.749 0 0 1-.885.954.752.752 0 0 1-.549-.514 3.507 3.507 0 0 0-2.522-2.372.75.75 0 0 1-.574-.73v-.352a.75.75 0 0 1 .416-.672A1.5 1.5 0 0 0 11 5.5.75.75 0 0 1 11 4Zm-5.5-.5a2 2 0 1 0-.001 3.999A2 2 0 0 0 5.5 3.5Z"/>
        </svg>
        <span class="menu-label">Contributors</span>
        <svg class="menu-chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>

      <!-- Discussions -->
      <button class="menu-row" onclick={() => handleOpenSection('discussions')}>
        <svg class="menu-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M1.75 1h8.5c.966 0 1.75.784 1.75 1.75v5.5A1.75 1.75 0 0 1 10.25 10H7.061l-2.574 2.573A1.458 1.458 0 0 1 2 11.543V10h-.25A1.75 1.75 0 0 1 0 8.25v-5.5C0 1.784.784 1 1.75 1ZM1.5 2.75v5.5c0 .138.112.25.25.25h1a.75.75 0 0 1 .75.75v2.19l2.72-2.72a.749.749 0 0 1 .53-.22h3.5a.25.25 0 0 0 .25-.25v-5.5a.25.25 0 0 0-.25-.25h-8.5a.25.25 0 0 0-.25.25Zm13 2a.25.25 0 0 0-.25-.25h-.5a.75.75 0 0 1 0-1.5h.5c.966 0 1.75.784 1.75 1.75v5.5A1.75 1.75 0 0 1 14.25 12H14v1.543a1.458 1.458 0 0 1-2.487 1.03L9.22 12.28a.749.749 0 0 1 .326-1.275.749.749 0 0 1 .734.215l2.22 2.22v-2.19a.75.75 0 0 1 .75-.75h1a.25.25 0 0 0 .25-.25Z"/>
        </svg>
        <span class="menu-label">Discussions</span>
        <svg class="menu-chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>
    </section>

    <!-- Contribution Graph -->
    {#if contributions && contributions.weeks.length > 0}
      <section class="contribution-section">
        <ContributionGraph
          weeks={contributions.weeks}
          totalCommits={contributions.total_commits}
        />
      </section>
    {/if}

    <!-- Open Commits Section -->
    <section class="commits-section">
      <button class="section-header" onclick={() => handleOpenSection('commits')}>
        <svg class="section-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M1.643 3.143.427 1.927A.25.25 0 0 1 .604 1.5h3.646a.25.25 0 0 1 .177.427L3.21 3.143a.25.25 0 0 1-.354 0ZM6.5 5a.75.75 0 0 0 0 1.5h7a.75.75 0 0 0 0-1.5h-7ZM3.5 8a.75.75 0 0 0 0 1.5h10a.75.75 0 0 0 0-1.5h-10ZM.75 11a.75.75 0 0 0 0 1.5h12.5a.75.75 0 0 0 0-1.5H.75Z"/>
        </svg>
        <span class="section-title">Open Commits</span>
        <svg class="section-chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>
    </section>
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

  .panel-title {
    flex: 1;
    font-weight: 600;
    font-size: 14px;
    color: var(--text-primary);
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }

  .panel-content {
    flex: 1;
    overflow-y: auto;
    padding: 8px;
  }

  /* Quick Actions */
  .quick-actions {
    margin-bottom: 8px;
  }

  .action-row {
    display: flex;
    align-items: center;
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

  .action-row:hover {
    background: rgba(255, 255, 255, 0.06);
  }

  .action-icon {
    width: 14px;
    height: 14px;
    color: var(--text-secondary);
  }

  .action-text {
    font-size: 13px;
  }

  /* Branch Section */
  .branch-section {
    padding: 10px 12px;
    margin-bottom: 8px;
    background: rgba(255, 255, 255, 0.04);
    border-radius: 8px;
  }

  .branch-row {
    display: flex;
    align-items: center;
    gap: 6px;
    margin-bottom: 4px;
  }

  .branch-check {
    width: 14px;
    height: 14px;
    color: var(--status-success);
  }

  .branch-name {
    font-size: 13px;
    font-weight: 500;
    color: var(--text-primary);
  }

  .branch-status {
    font-size: 12px;
    color: var(--text-secondary);
  }

  .upstream-info {
    font-size: 11px;
    color: var(--text-secondary);
    padding-left: 20px;
  }

  /* Menu Section */
  .menu-section {
    margin-bottom: 8px;
  }

  .menu-row {
    display: flex;
    align-items: center;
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

  .menu-row:hover {
    background: rgba(255, 255, 255, 0.06);
  }

  .menu-icon {
    width: 16px;
    height: 16px;
    color: var(--text-secondary);
    flex-shrink: 0;
  }

  .menu-label {
    flex: 1;
    font-size: 13px;
  }

  .menu-badge {
    background: var(--accent);
    color: white;
    font-size: 11px;
    font-weight: 600;
    padding: 2px 8px;
    border-radius: 10px;
    min-width: 20px;
    text-align: center;
  }

  .menu-chevron {
    width: 12px;
    height: 12px;
    color: var(--text-secondary);
    opacity: 0.6;
    flex-shrink: 0;
  }

  /* Contribution Section */
  .contribution-section {
    margin-bottom: 8px;
    padding: 0 4px;
  }

  /* Commits Section */
  .commits-section {
    margin-bottom: 8px;
  }

  .section-header {
    display: flex;
    align-items: center;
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

  .section-header:hover {
    background: rgba(255, 255, 255, 0.06);
  }

  .section-icon {
    width: 14px;
    height: 14px;
    color: var(--text-secondary);
  }

  .section-title {
    flex: 1;
    font-size: 12px;
    font-weight: 500;
    color: var(--text-secondary);
  }

  .section-chevron {
    width: 12px;
    height: 12px;
    color: var(--text-secondary);
    opacity: 0.6;
  }

  @media (prefers-reduced-motion: reduce) {
    .back-btn,
    .action-row,
    .menu-row,
    .section-header {
      transition: none;
    }
  }
</style>
