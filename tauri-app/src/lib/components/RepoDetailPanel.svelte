<script lang="ts">
  import type { Repository, CIStatusType } from '$lib/types';
  import { openUrl } from '$lib/api';
  import { navigationStore } from '$lib/stores/navigation';
  import { repoStore } from '$lib/stores/repos';

  interface Props {
    repo: Repository;
  }

  let { repo }: Props = $props();

  // Get counts from store
  let ciStatus = $derived($repoStore.ciStatuses[repo.id]?.status as CIStatusType || 'unknown');
  let ciUrl = $derived($repoStore.ciStatuses[repo.id]?.html_url);
  let openPRs = $derived($repoStore.prCounts[repo.id]?.open_prs || 0);
  let openIssues = $derived(repo.open_issues_count || 0);

  // Collapsible section states
  let sectionsOpen = $state({
    overview: true,
    code: true,
    activity: true,
    releases: false
  });

  function toggleSection(section: keyof typeof sectionsOpen) {
    sectionsOpen[section] = !sectionsOpen[section];
  }

  async function handleOpenGitHub() {
    try {
      await openUrl(repo.html_url);
    } catch (err) {
      console.error('Failed to open URL:', err);
    }
  }

  function handleOpenSection(section: 'issues' | 'prs' | 'commits') {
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

  async function handleOpenReleases() {
    try {
      await openUrl(`${repo.html_url}/releases`);
    } catch (err) {
      console.error('Failed to open releases:', err);
    }
  }

  function goBack() {
    navigationStore.goBack();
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

<div class="panel">
  <!-- Header -->
  <header class="panel-header glass-card">
    <button class="back-btn" onclick={goBack} title="Back to list">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path fill-rule="evenodd" d="M7.78 12.53a.75.75 0 0 1-1.06 0L2.47 8.28a.75.75 0 0 1 0-1.06l4.25-4.25a.751.751 0 0 1 1.042.018.751.751 0 0 1 .018 1.042L4.81 7h7.44a.75.75 0 0 1 0 1.5H4.81l2.97 2.97a.75.75 0 0 1 0 1.06Z"/>
      </svg>
    </button>
    <span class="panel-title">{repo.name}</span>
    <button class="external-link" onclick={handleOpenGitHub} title="Open in GitHub">
      <svg viewBox="0 0 16 16" fill="currentColor">
        <path d="M3.75 2h3.5a.75.75 0 0 1 0 1.5h-3.5a.25.25 0 0 0-.25.25v8.5c0 .138.112.25.25.25h8.5a.25.25 0 0 0 .25-.25v-3.5a.75.75 0 0 1 1.5 0v3.5A1.75 1.75 0 0 1 12.25 14h-8.5A1.75 1.75 0 0 1 2 12.25v-8.5C2 2.784 2.784 2 3.75 2Zm6.854-1h4.146a.25.25 0 0 1 .25.25v4.146a.25.25 0 0 1-.427.177L13.03 4.03 9.28 7.78a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042l3.75-3.75-1.543-1.543A.25.25 0 0 1 10.604 1Z"/>
      </svg>
    </button>
  </header>

  <div class="panel-content">
    <!-- Overview Section -->
    <section class="section glass-card">
      <button class="section-header" onclick={() => toggleSection('overview')}>
        <span class="section-title">Overview</span>
        <svg class="chevron" class:open={sectionsOpen.overview} viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>
      {#if sectionsOpen.overview}
        <div class="section-content">
          {#if repo.description}
            <p class="description">{repo.description}</p>
          {/if}

          <!-- Stats pills row -->
          <div class="stats-pills">
            <!-- CI Status -->
            <span class="stat-pill {getCIStatusClass(ciStatus)}">
              {#if ciStatus === 'success'}
                <svg viewBox="0 0 16 16" fill="currentColor"><path d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.751.751 0 0 1 .018-1.042.751.751 0 0 1 1.042-.018L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0Z"/></svg>
              {:else if ciStatus === 'failure'}
                <svg viewBox="0 0 16 16" fill="currentColor"><path d="M3.72 3.72a.75.75 0 0 1 1.06 0L8 6.94l3.22-3.22a.749.749 0 0 1 1.275.326.749.749 0 0 1-.215.734L9.06 8l3.22 3.22a.749.749 0 0 1-.326 1.275.749.749 0 0 1-.734-.215L8 9.06l-3.22 3.22a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L6.94 8 3.72 4.78a.75.75 0 0 1 0-1.06Z"/></svg>
              {:else}
                <svg viewBox="0 0 16 16" fill="currentColor"><path d="M0 8a8 8 0 1 1 16 0A8 8 0 0 1 0 8Zm8-6.5a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13Z"/></svg>
              {/if}
              {getCIStatusLabel(ciStatus)}
            </span>

            <!-- Issues -->
            <span class="stat-pill accent">
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z"/>
                <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
              </svg>
              {openIssues}
            </span>

            <!-- PRs -->
            <span class="stat-pill accent">
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354ZM3.75 2.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm0 9.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm8.25.75a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Z"/>
              </svg>
              {openPRs}
            </span>

            <!-- Stars -->
            {#if repo.stargazers_count}
              <span class="stat-pill">
                <svg viewBox="0 0 16 16" fill="currentColor">
                  <path d="M8 .25a.75.75 0 0 1 .673.418l1.882 3.815 4.21.612a.75.75 0 0 1 .416 1.279l-3.046 2.97.719 4.192a.75.75 0 0 1-1.088.791L8 12.347l-3.766 1.98a.75.75 0 0 1-1.088-.79l.72-4.194L.818 6.374a.75.75 0 0 1 .416-1.28l4.21-.611L7.327.668A.75.75 0 0 1 8 .25z"/>
                </svg>
                {repo.stargazers_count}
              </span>
            {/if}

            <!-- Forks -->
            {#if repo.forks_count}
              <span class="stat-pill">
                <svg viewBox="0 0 16 16" fill="currentColor">
                  <path d="M5 5.372v.878c0 .414.336.75.75.75h4.5a.75.75 0 0 0 .75-.75v-.878a2.25 2.25 0 1 1 1.5 0v.878a2.25 2.25 0 0 1-2.25 2.25h-1.5v2.128a2.251 2.251 0 1 1-1.5 0V8.5h-1.5A2.25 2.25 0 0 1 3.5 6.25v-.878a2.25 2.25 0 1 1 1.5 0ZM5 3.25a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Zm6.75.75a.75.75 0 1 0 0-1.5.75.75 0 0 0 0 1.5Zm-3 8.75a.75.75 0 1 0-1.5 0 .75.75 0 0 0 1.5 0Z"/>
                </svg>
                {repo.forks_count}
              </span>
            {/if}
          </div>

          <!-- Language -->
          {#if repo.language}
            <div class="language-row">
              <span class="lang-dot {getLangClass(repo.language)}"></span>
              <span>{repo.language}</span>
            </div>
          {/if}
        </div>
      {/if}
    </section>

    <!-- Code Section -->
    <section class="section glass-card">
      <button class="section-header" onclick={() => toggleSection('code')}>
        <svg class="section-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M4.72 3.22a.75.75 0 0 1 1.06 1.06L2.06 8l3.72 3.72a.75.75 0 1 1-1.06 1.06L.47 8.53a.75.75 0 0 1 0-1.06l4.25-4.25Zm6.56 0a.75.75 0 1 0-1.06 1.06L13.94 8l-3.72 3.72a.75.75 0 1 0 1.06 1.06l4.25-4.25a.75.75 0 0 0 0-1.06l-4.25-4.25Z"/>
        </svg>
        <span class="section-title">Code</span>
        <svg class="chevron" class:open={sectionsOpen.code} viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>
      {#if sectionsOpen.code}
        <div class="section-content">
          <button class="row-btn" onclick={() => handleOpenSection('prs')}>
            <div class="row-icon accent-bg">
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M1.5 3.25a2.25 2.25 0 1 1 3 2.122v5.256a2.251 2.251 0 1 1-1.5 0V5.372A2.25 2.25 0 0 1 1.5 3.25Zm5.677-.177L9.573.677A.25.25 0 0 1 10 .854V2.5h1A2.5 2.5 0 0 1 13.5 5v5.628a2.251 2.251 0 1 1-1.5 0V5a1 1 0 0 0-1-1h-1v1.646a.25.25 0 0 1-.427.177L7.177 3.427a.25.25 0 0 1 0-.354ZM3.75 2.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm0 9.5a.75.75 0 1 0 0 1.5.75.75 0 0 0 0-1.5Zm8.25.75a.75.75 0 1 0 1.5 0 .75.75 0 0 0-1.5 0Z"/>
              </svg>
            </div>
            <div class="row-content">
              <span class="row-title">Pull Requests</span>
              <span class="row-subtitle">{openPRs} open</span>
            </div>
            {#if openPRs > 0}
              <span class="row-count">{openPRs}</span>
            {/if}
            <svg class="row-chevron" viewBox="0 0 16 16" fill="currentColor">
              <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
            </svg>
          </button>

          <button class="row-btn" onclick={() => handleOpenSection('issues')}>
            <div class="row-icon accent-bg">
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M8 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z"/>
                <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Z"/>
              </svg>
            </div>
            <div class="row-content">
              <span class="row-title">Issues</span>
              <span class="row-subtitle">{openIssues} open</span>
            </div>
            {#if openIssues > 0}
              <span class="row-count">{openIssues}</span>
            {/if}
            <svg class="row-chevron" viewBox="0 0 16 16" fill="currentColor">
              <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
            </svg>
          </button>
        </div>
      {/if}
    </section>

    <!-- Activity Section -->
    <section class="section glass-card">
      <button class="section-header" onclick={() => toggleSection('activity')}>
        <svg class="section-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M11.93 8.5a4.002 4.002 0 0 1-7.86 0H.75a.75.75 0 0 1 0-1.5h3.32a4.002 4.002 0 0 1 7.86 0h3.32a.75.75 0 0 1 0 1.5Zm-1.43-.75a2.5 2.5 0 1 0-5 0 2.5 2.5 0 0 0 5 0Z"/>
        </svg>
        <span class="section-title">Activity</span>
        <svg class="chevron" class:open={sectionsOpen.activity} viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>
      {#if sectionsOpen.activity}
        <div class="section-content">
          <button class="row-btn" onclick={() => handleOpenSection('commits')}>
            <div class="row-icon">
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M11.93 8.5a4.002 4.002 0 0 1-7.86 0H.75a.75.75 0 0 1 0-1.5h3.32a4.002 4.002 0 0 1 7.86 0h3.32a.75.75 0 0 1 0 1.5Zm-1.43-.75a2.5 2.5 0 1 0-5 0 2.5 2.5 0 0 0 5 0Z"/>
              </svg>
            </div>
            <div class="row-content">
              <span class="row-title">Commits</span>
              <span class="row-subtitle">Recent activity</span>
            </div>
            <svg class="row-chevron" viewBox="0 0 16 16" fill="currentColor">
              <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
            </svg>
          </button>

          {#if ciUrl}
            <button class="row-btn" onclick={handleOpenCIRuns}>
              <div class="row-icon {getCIStatusClass(ciStatus)}-bg">
                <svg viewBox="0 0 16 16" fill="currentColor">
                  <path d="M8 0a8 8 0 1 1 0 16A8 8 0 0 1 8 0ZM1.5 8a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0Zm4.879-2.773 4.264 2.559a.25.25 0 0 1 0 .428l-4.264 2.559A.25.25 0 0 1 6 10.559V5.442a.25.25 0 0 1 .379-.215Z"/>
                </svg>
              </div>
              <div class="row-content">
                <span class="row-title">Workflow Runs</span>
                <span class="row-subtitle">{getCIStatusLabel(ciStatus)}</span>
              </div>
              <svg class="row-chevron" viewBox="0 0 16 16" fill="currentColor">
                <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
              </svg>
            </button>
          {/if}
        </div>
      {/if}
    </section>

    <!-- Releases Section -->
    <section class="section glass-card">
      <button class="section-header" onclick={() => toggleSection('releases')}>
        <svg class="section-icon" viewBox="0 0 16 16" fill="currentColor">
          <path d="M1 7.775V2.75C1 1.784 1.784 1 2.75 1h5.025c.464 0 .91.184 1.238.513l6.25 6.25a1.75 1.75 0 0 1 0 2.474l-5.026 5.026a1.75 1.75 0 0 1-2.474 0l-6.25-6.25A1.752 1.752 0 0 1 1 7.775Zm1.5 0c0 .066.026.13.073.177l6.25 6.25a.25.25 0 0 0 .354 0l5.025-5.025a.25.25 0 0 0 0-.354l-6.25-6.25a.25.25 0 0 0-.177-.073H2.75a.25.25 0 0 0-.25.25ZM6 5a1 1 0 1 1 0 2 1 1 0 0 1 0-2Z"/>
        </svg>
        <span class="section-title">Releases</span>
        <svg class="chevron" class:open={sectionsOpen.releases} viewBox="0 0 16 16" fill="currentColor">
          <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
        </svg>
      </button>
      {#if sectionsOpen.releases}
        <div class="section-content">
          <button class="row-btn" onclick={handleOpenReleases}>
            <div class="row-icon">
              <svg viewBox="0 0 16 16" fill="currentColor">
                <path d="M1 7.775V2.75C1 1.784 1.784 1 2.75 1h5.025c.464 0 .91.184 1.238.513l6.25 6.25a1.75 1.75 0 0 1 0 2.474l-5.026 5.026a1.75 1.75 0 0 1-2.474 0l-6.25-6.25A1.752 1.752 0 0 1 1 7.775Zm1.5 0c0 .066.026.13.073.177l6.25 6.25a.25.25 0 0 0 .354 0l5.025-5.025a.25.25 0 0 0 0-.354l-6.25-6.25a.25.25 0 0 0-.177-.073H2.75a.25.25 0 0 0-.25.25ZM6 5a1 1 0 1 1 0 2 1 1 0 0 1 0-2Z"/>
              </svg>
            </div>
            <div class="row-content">
              <span class="row-title">Releases</span>
              <span class="row-subtitle">View all releases</span>
            </div>
            <svg class="row-chevron" viewBox="0 0 16 16" fill="currentColor">
              <path fill-rule="evenodd" d="M6.22 3.22a.75.75 0 0 1 1.06 0l4.25 4.25a.75.75 0 0 1 0 1.06l-4.25 4.25a.751.751 0 0 1-1.042-.018.751.751 0 0 1-.018-1.042L9.94 8 6.22 4.28a.75.75 0 0 1 0-1.06Z"/>
            </svg>
          </button>
        </div>
      {/if}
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
    gap: var(--space-sm);
    padding: var(--space-sm) var(--space-md);
    margin: var(--space-sm);
    border-radius: var(--radius-lg) !important;
  }

  .back-btn {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 28px;
    height: 28px;
    padding: 0;
    background: rgba(255, 255, 255, 0.1);
    border: none;
    border-radius: var(--radius-sm);
    color: var(--text-secondary);
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .back-btn:hover {
    background: rgba(255, 255, 255, 0.15);
    color: var(--text-primary);
  }

  .back-btn svg {
    width: 16px;
    height: 16px;
  }

  .panel-title {
    flex: 1;
    font-weight: 600;
    font-size: 15px;
    color: var(--text-primary);
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }

  .external-link {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 28px;
    height: 28px;
    padding: 0;
    background: transparent;
    border: none;
    border-radius: var(--radius-sm);
    color: var(--text-secondary);
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .external-link:hover {
    background: rgba(88, 166, 255, 0.1);
    color: var(--accent);
  }

  .external-link svg {
    width: 14px;
    height: 14px;
  }

  .panel-content {
    flex: 1;
    overflow-y: auto;
    padding: 0 var(--space-sm) var(--space-sm);
    display: flex;
    flex-direction: column;
    gap: var(--space-sm);
  }

  .section {
    padding: 0;
    overflow: hidden;
  }

  .section-header {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    width: 100%;
    padding: var(--space-sm) var(--space-md);
    background: transparent;
    border: none;
    cursor: pointer;
    text-align: left;
    color: var(--text-primary);
    transition: background-color 0.15s ease;
  }

  .section-header:hover {
    background: rgba(255, 255, 255, 0.05);
  }

  .section-icon {
    width: 16px;
    height: 16px;
    color: var(--text-secondary);
  }

  .section-title {
    flex: 1;
    font-weight: 600;
    font-size: 13px;
  }

  .chevron {
    width: 12px;
    height: 12px;
    color: var(--text-secondary);
    transition: transform 0.2s ease;
  }

  .chevron.open {
    transform: rotate(90deg);
  }

  .section-content {
    padding: 0 var(--space-sm) var(--space-sm);
  }

  .description {
    font-size: 12px;
    color: var(--text-secondary);
    margin: 0 0 var(--space-sm);
    line-height: 1.5;
    padding: 0 var(--space-xs);
  }

  .stats-pills {
    display: flex;
    flex-wrap: wrap;
    gap: 6px;
    padding: 0 var(--space-xs);
    margin-bottom: var(--space-sm);
  }

  .stats-pills .stat-pill svg {
    width: 10px;
    height: 10px;
  }

  .language-row {
    display: flex;
    align-items: center;
    gap: var(--space-xs);
    padding: 0 var(--space-xs);
    font-size: 12px;
    color: var(--text-secondary);
  }

  .row-btn {
    display: flex;
    align-items: center;
    gap: var(--space-sm);
    width: 100%;
    padding: var(--space-sm);
    background: rgba(255, 255, 255, 0.03);
    border: 1px solid rgba(255, 255, 255, 0.06);
    border-radius: var(--radius-md);
    cursor: pointer;
    text-align: left;
    color: var(--text-primary);
    transition: background-color 0.15s ease, border-color 0.15s ease;
    margin-bottom: 4px;
  }

  .row-btn:last-child {
    margin-bottom: 0;
  }

  .row-btn:hover {
    background: rgba(255, 255, 255, 0.06);
    border-color: rgba(255, 255, 255, 0.1);
  }

  .row-icon {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 28px;
    height: 28px;
    border-radius: 50%;
    background: rgba(255, 255, 255, 0.08);
    flex-shrink: 0;
  }

  .row-icon svg {
    width: 14px;
    height: 14px;
    color: var(--text-secondary);
  }

  .row-icon.accent-bg {
    background: rgba(88, 166, 255, 0.15);
  }

  .row-icon.accent-bg svg {
    color: var(--accent);
  }

  .row-icon.success-bg {
    background: rgba(34, 197, 94, 0.15);
  }

  .row-icon.success-bg svg {
    color: var(--status-success);
  }

  .row-icon.error-bg {
    background: rgba(239, 68, 68, 0.15);
  }

  .row-icon.error-bg svg {
    color: var(--status-error);
  }

  .row-icon.warning-bg {
    background: rgba(234, 179, 8, 0.15);
  }

  .row-icon.warning-bg svg {
    color: var(--status-warning);
  }

  .row-icon.neutral-bg {
    background: rgba(107, 114, 128, 0.15);
  }

  .row-icon.neutral-bg svg {
    color: var(--text-secondary);
  }

  .row-content {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    gap: 1px;
  }

  .row-title {
    font-size: 13px;
    font-weight: 500;
  }

  .row-subtitle {
    font-size: 11px;
    color: var(--text-secondary);
  }

  .row-count {
    background: var(--accent);
    color: white;
    font-size: 10px;
    font-weight: 600;
    padding: 2px 6px;
    border-radius: 10px;
    min-width: 18px;
    text-align: center;
  }

  .row-chevron {
    width: 12px;
    height: 12px;
    color: var(--text-secondary);
    flex-shrink: 0;
  }

  @media (prefers-reduced-motion: reduce) {
    .back-btn,
    .external-link,
    .section-header,
    .row-btn,
    .chevron {
      transition: none;
    }
  }
</style>
