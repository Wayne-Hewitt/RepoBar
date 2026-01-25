<script lang="ts">
  import type { Repository, CIStatusType } from '$lib/types';
  import { openUrl } from '$lib/api';
  import { navigationStore } from '$lib/stores/navigation';
  import { repoStore } from '$lib/stores/repos';
  import StatusBadge from './StatusBadge.svelte';

  interface Props {
    repo: Repository;
  }

  let { repo }: Props = $props();

  // Get counts from store
  let ciStatus = $derived($repoStore.ciStatuses[repo.id]?.status as CIStatusType || 'unknown');
  let ciUrl = $derived($repoStore.ciStatuses[repo.id]?.html_url);
  let openPRs = $derived($repoStore.prCounts[repo.id]?.open_prs || 0);
  let openIssues = $derived(repo.open_issues_count || 0);

  async function handleOpenGitHub() {
    try {
      await openUrl(repo.html_url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  async function handleOpenSection(section: 'issues' | 'prs' | 'commits', url: string) {
    navigationStore.openSection(section);
  }

  async function handleOpenCIRuns() {
    if (ciUrl) {
      try {
        await openUrl(ciUrl);
      } catch (err) {
        console.error('Failed to open CI URL:', err);
      }
    }
  }

  function goBack() {
    navigationStore.goBack();
  }
</script>

<div class="panel">
  <header class="panel-header">
    <button class="back-btn" onclick={goBack} title="Back to list">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path fill-rule="evenodd" d="M7.78 12.53a.75.75 0 0 1-1.06 0L2.47 8.28a.75.75 0 0 1 0-1.06l4.25-4.25a.751.751 0 0 1 1.042.018.751.751 0 0 1 .018 1.042L4.81 7h7.44a.75.75 0 0 1 0 1.5H4.81l2.97 2.97a.75.75 0 0 1 0 1.06Z"/>
      </svg>
    </button>
    <span class="panel-title truncate">{repo.name}</span>
    <StatusBadge status={ciStatus} />
  </header>

  <div class="panel-content">
    <!-- Open in GitHub -->
    <button class="action-btn primary" onclick={handleOpenGitHub}>
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path d="M8 0c4.42 0 8 3.58 8 8a8.013 8.013 0 0 1-5.45 7.59c-.4.08-.55-.17-.55-.38 0-.27.01-1.13.01-2.2 0-.75-.25-1.23-.54-1.48 1.78-.2 3.65-.88 3.65-3.95 0-.88-.31-1.59-.82-2.15.08-.2.36-1.02-.08-2.12 0 0-.67-.22-2.2.82-.64-.18-1.32-.27-2-.27-.68 0-1.36.09-2 .27-1.53-1.03-2.2-.82-2.2-.82-.44 1.1-.16 1.92-.08 2.12-.51.56-.82 1.28-.82 2.15 0 3.06 1.86 3.75 3.64 3.95-.23.2-.44.55-.51 1.07-.46.21-1.61.55-2.33-.66-.15-.24-.6-.83-1.23-.82-.67.01-.27.38.01.53.34.19.73.9.82 1.13.16.45.68 1.31 2.69.94 0 .67.01 1.3.01 1.49 0 .21-.15.45-.55.38A7.995 7.995 0 0 1 0 8c0-4.42 3.58-8 8-8Z"/>
      </svg>
      Open {repo.full_name} in GitHub
    </button>

    <!-- Sections -->
    <div class="sections">
      <button class="section-btn" onclick={() => handleOpenSection('issues', `${repo.html_url}/issues`)}>
        <svg viewBox="0 0 16 16" fill="currentColor">
          <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z"/>
          <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
        </svg>
        <span class="section-label">Issues</span>
        {#if openIssues > 0}
          <span class="section-count">{openIssues}</span>
        {/if}
        <svg class="chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>

      <button class="section-btn" onclick={() => handleOpenSection('prs', `${repo.html_url}/pulls`)}>
        <svg viewBox="0 0 16 16" fill="currentColor">
          <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354ZM3.75 2.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm0 9.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm8.25.75a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Z"/>
        </svg>
        <span class="section-label">Pull Requests</span>
        {#if openPRs > 0}
          <span class="section-count">{openPRs}</span>
        {/if}
        <svg class="chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>

      <button class="section-btn" onclick={() => handleOpenSection('commits', `${repo.html_url}/commits`)}>
        <svg viewBox="0 0 16 16" fill="currentColor">
          <path d="M11.93 8.5a4.002 4.002 0 0 1-7.86 0H.75a.75.75 0 0 1 0-1.5h3.32a4.002 4.002 0 0 1 7.86 0h3.32a.75.75 0 0 1 0 1.5Zm-1.43-.75a2.5 2.5 0 1 0-5 0 2.5 2.5 0 0 0 5 0Z"/>
        </svg>
        <span class="section-label">Commits</span>
        <svg class="chevron" viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>

      {#if ciUrl}
        <button class="section-btn" onclick={handleOpenCIRuns}>
          <svg viewBox="0 0 16 16" fill="currentColor">
            <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Zm4.879-2.773 4.264 2.559a.25.25 0 0 1 0 .428l-4.264 2.559A.25.25 0 0 1 6 10.559V5.442a.25.25 0 0 1 .379-.215Z"/>
          </svg>
          <span class="section-label">CI Runs</span>
          <svg class="chevron" viewBox="0 0 16 16" fill="currentColor">
            <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
          </svg>
        </button>
      {/if}
    </div>

    <!-- Repo Info -->
    <div class="repo-info">
      {#if repo.description}
        <p class="description">{repo.description}</p>
      {/if}

      <div class="stats">
        {#if repo.language}
          <span class="stat">
            <span class="lang-dot"></span>
            {repo.language}
          </span>
        {/if}
        {#if repo.stargazers_count}
          <span class="stat">
            <svg viewBox="0 0 16 16" fill="currentColor">
              <path d="M8 .25a.75.75 0 0 1 .673.418l1.882 3.815 4.21.612a.75.75 0 0 1 .416 1.279l-3.046 2.97.719 4.192a.75.75 0 0 1-1.088.791L8 12.347l-3.766 1.98a.75.75 0 0 1-1.088-.79l.72-4.194L.818 6.374a.75.75 0 0 1 .416-1.28l4.21-.611L7.327.668A.75.75 0 0 1 8 .25z"/>
            </svg>
            {repo.stargazers_count}
          </span>
        {/if}
        {#if repo.forks_count}
          <span class="stat">
            <svg viewBox="0 0 16 16" fill="currentColor">
              <path d="M5 5.372v.878c0 .414.336.75.75.75h4.5a.75.75 0 0 0 .75-.75v-.878a2.25 2.25 0 1 1 1.5 0v.878a2.25 2.25 0 0 1-2.25 2.25h-1.5v2.128a2.251 2.251 0 1 1-1.5 0V8.5h-1.5A2.25 2.25 0 0 1 3.5 6.25v-.878a2.25 2.25 0 1 1 1.5 0ZM5 3.25a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Zm6.75.75a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5Zm-3 8.75a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Z"/>
            </svg>
            {repo.forks_count}
          </span>
        {/if}
      </div>
    </div>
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

  .panel-title {
    flex: 1;
    font-weight: 600;
    font-size: 14px;
    color: var(--text-primary);
  }

  .panel-content {
    flex: 1;
    overflow-y: auto;
    padding: var(--space-md);
  }

  .action-btn {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    width: 100%;
    padding: var(--space-sm) var(--space-md);
    background: transparent;
    border: 1px solid var(--border);
    border-radius: var(--radius-md);
    color: var(--text-primary);
    font-size: 13px;
    cursor: pointer;
    transition: background-color 0.1s ease, border-color 0.1s ease;
  }

  .action-btn:hover {
    background: var(--bg-hover);
    border-color: var(--accent);
  }

  .action-btn.primary {
    background: var(--accent);
    border-color: var(--accent);
    color: white;
  }

  .action-btn.primary:hover {
    background: var(--accent-hover, #2188ff);
  }

  .action-btn svg {
    width: 16px;
    height: 16px;
    flex-shrink: 0;
  }

  .sections {
    margin-top: var(--space-md);
    display: flex;
    flex-direction: column;
    gap: 2px;
  }

  .section-btn {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    width: 100%;
    padding: var(--space-sm) var(--space-md);
    background: transparent;
    border: none;
    border-radius: var(--radius-sm);
    color: var(--text-primary);
    font-size: 13px;
    cursor: pointer;
    transition: background-color 0.1s ease;
    text-align: left;
  }

  .section-btn:hover {
    background: var(--bg-hover);
  }

  .section-btn svg {
    width: 16px;
    height: 16px;
    color: var(--text-secondary);
    flex-shrink: 0;
  }

  .section-label {
    flex: 1;
  }

  .section-count {
    background: var(--accent);
    color: white;
    font-size: 11px;
    font-weight: 500;
    padding: 2px 6px;
    border-radius: 10px;
    min-width: 20px;
    text-align: center;
  }

  .chevron {
    width: 12px !important;
    height: 12px !important;
    color: var(--text-secondary) !important;
  }

  .repo-info {
    margin-top: var(--space-lg);
    padding-top: var(--space-md);
    border-top: 1px solid var(--border);
  }

  .description {
    font-size: 12px;
    color: var(--text-secondary);
    margin: 0 0 var(--space-sm);
    line-height: 1.4;
  }

  .stats {
    display: flex;
    flex-wrap: wrap;
    gap: var(--space-md);
  }

  .stat {
    display: flex;
    align-items: center;
    gap: 4px;
    font-size: 12px;
    color: var(--text-secondary);
  }

  .stat svg {
    width: 14px;
    height: 14px;
  }

  .lang-dot {
    width: 10px;
    height: 10px;
    border-radius: 50%;
    background: var(--accent);
  }

  .truncate {
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }

  @media (prefers-reduced-motion: reduce) {
    .back-btn,
    .action-btn,
    .section-btn {
      transition: none;
    }
  }
</style>
