<script lang="ts">
  import { onMount, onDestroy } from 'svelte';
  import { listen, type UnlistenFn } from '@tauri-apps/api/event';
  import { repoStore } from '$lib/stores/repos';
  import { navigationStore } from '$lib/stores/navigation';
  import { settingsStore } from '$lib/stores/settings.svelte';
  import { notificationStore } from '$lib/stores/notifications.svelte';
  import { checkAuth, openUrl } from '$lib/api';
  import Header from '$lib/components/Header.svelte';
  import FilterBar from '$lib/components/FilterBar.svelte';
  import RepoList from '$lib/components/RepoList.svelte';
  import Footer from '$lib/components/Footer.svelte';
  import Welcome from '$lib/components/Welcome.svelte';
  import Settings from '$lib/components/Settings.svelte';
  import ContributionGraph from '$lib/components/ContributionGraph.svelte';
  import RepoDetailPanel from '$lib/components/RepoDetailPanel.svelte';
  import SectionPanel from '$lib/components/SectionPanel.svelte';
  import IssueDetailPanel from '$lib/components/IssueDetailPanel.svelte';
  import PRDetailPanel from '$lib/components/PRDetailPanel.svelte';
  import ActivityFeed from '$lib/components/ActivityFeed.svelte';
  import KeyboardHelp from '$lib/components/KeyboardHelp.svelte';
  import NotificationPanel from '$lib/components/NotificationPanel.svelte';
  import type { WeeklyCommitActivity } from '$lib/types';

  let showSettings = $state(false);
  let showHelp = $state(false);
  let showNotifications = $state(false);
  let isInitializing = $state(true);
  let selectedIndex = $state(-1);

  let unlistenRefresh: UnlistenFn | null = null;
  let unlistenSettings: UnlistenFn | null = null;

  // Get current navigation state
  let currentView = $derived($navigationStore.currentView);
  let selectedRepo = $derived($navigationStore.selectedRepo);
  let selectedIssue = $derived($navigationStore.selectedIssue);
  let selectedPR = $derived($navigationStore.selectedPR);

  // Aggregate contribution data from all repos
  let aggregatedContributions = $derived.by(() => {
    const contributions = Object.values($repoStore.contributions);
    if (contributions.length === 0) {
      return { weeks: [] as WeeklyCommitActivity[], totalCommits: 0 };
    }

    // Merge weekly data from all repos
    const weekMap = new Map<number, WeeklyCommitActivity>();

    for (const contrib of contributions) {
      for (const week of contrib.weeks) {
        const existing = weekMap.get(week.week);
        if (existing) {
          // Add days together
          existing.days = existing.days.map((d, i) => d + week.days[i]);
          existing.total += week.total;
        } else {
          weekMap.set(week.week, { ...week, days: [...week.days] });
        }
      }
    }

    // Sort by week timestamp and get the result
    const weeks = Array.from(weekMap.values()).sort((a, b) => a.week - b.week);
    const totalCommits = contributions.reduce((sum, c) => sum + c.total_commits, 0);

    return { weeks, totalCommits };
  });

  // Filtered repos for keyboard navigation (must match RepoList filtering logic)
  let filteredRepos = $derived.by(() => {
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

    // Sort pinned repos to the top (only in 'all' filter)
    if (settings.repoFilter === 'all') {
      const pinned = repos.filter(r => settings.pinnedRepos.includes(r.full_name));
      const unpinned = repos.filter(r => !settings.pinnedRepos.includes(r.full_name));
      return [...pinned, ...unpinned];
    }

    return repos;
  });

  // Check auth and load data on mount
  onMount(async () => {
    try {
      // Set up Tauri event listeners
      unlistenRefresh = await listen('refresh', async () => {
        await repoStore.refresh();
      });

      unlistenSettings = await listen('open-settings', () => {
        showSettings = true;
      });

      // Check auth status
      const auth = await checkAuth();
      if (auth.authenticated) {
        repoStore.setAuthenticated(true);
        await repoStore.refresh();
        // Start polling for notifications if enabled
        if (settingsStore.settings.notificationsEnabled) {
          const pollInterval = settingsStore.settings.notificationPollInterval * 60 * 1000;
          notificationStore.startPolling(pollInterval);
        }
      }
    } catch (err) {
      console.error('Failed to initialize:', err);
    } finally {
      isInitializing = false;
    }
  });

  onDestroy(() => {
    unlistenRefresh?.();
    unlistenSettings?.();
    notificationStore.stopPolling();
  });

  function handleSettingsClick() {
    showSettings = true;
  }

  function handleSettingsClose() {
    showSettings = false;
  }

  function handleHelpClose() {
    showHelp = false;
  }

  function handleNotificationClick() {
    showNotifications = true;
  }

  function handleNotificationsClose() {
    showNotifications = false;
  }

  // Keyboard navigation
  function handleKeyDown(event: KeyboardEvent) {
    // Don't handle keys when Help overlay is open (it has its own handler)
    if (showHelp) {
      return;
    }

    // Don't handle keys when Settings is open
    if (showSettings) {
      if (event.key === 'Escape') {
        showSettings = false;
        event.preventDefault();
      }
      return;
    }

    // Don't handle keys when Notifications is open
    if (showNotifications) {
      if (event.key === 'Escape') {
        showNotifications = false;
        event.preventDefault();
      }
      return;
    }

    // Global shortcuts that work from any view
    if (event.key === '?') {
      event.preventDefault();
      showHelp = true;
      return;
    }

    // Handle back navigation with Escape or Backspace
    if (currentView !== 'list') {
      if (event.key === 'Escape' || event.key === 'Backspace') {
        event.preventDefault();
        navigationStore.goBack();
        return;
      }
    }

    // Don't handle if not authenticated
    if (!$repoStore.authenticated) return;

    // Global shortcuts that work when authenticated
    if (event.key === 'r' || event.key === 'R') {
      // Don't trigger if typing in an input
      if (event.target instanceof HTMLInputElement || event.target instanceof HTMLTextAreaElement) {
        return;
      }
      event.preventDefault();
      repoStore.refresh();
      return;
    }

    if (event.key === 's' || event.key === 'S') {
      // Don't trigger if typing in an input
      if (event.target instanceof HTMLInputElement || event.target instanceof HTMLTextAreaElement) {
        return;
      }
      event.preventDefault();
      showSettings = true;
      return;
    }

    if (event.key === '/') {
      // Don't trigger if already typing in an input
      if (event.target instanceof HTMLInputElement || event.target instanceof HTMLTextAreaElement) {
        return;
      }
      event.preventDefault();
      // Focus the search input
      const searchInput = document.querySelector('input[type="search"], input[placeholder*="Search"]') as HTMLInputElement;
      searchInput?.focus();
      return;
    }

    // Only handle list navigation when on the list view
    if (currentView !== 'list') return;

    // Use filtered repos for navigation (matches RepoList display)
    const repoCount = filteredRepos.length;

    switch (event.key) {
      case 'ArrowDown':
        event.preventDefault();
        if (repoCount > 0) {
          selectedIndex = Math.min(selectedIndex + 1, repoCount - 1);
          scrollSelectedIntoView();
        }
        break;

      case 'ArrowUp':
        event.preventDefault();
        if (repoCount > 0) {
          selectedIndex = Math.max(selectedIndex - 1, 0);
          scrollSelectedIntoView();
        }
        break;

      case 'Enter':
        event.preventDefault();
        if (selectedIndex >= 0 && selectedIndex < repoCount) {
          navigationStore.openRepo(filteredRepos[selectedIndex]);
        }
        break;

      case 'Escape':
        event.preventDefault();
        // Clear selection
        if (selectedIndex >= 0) {
          selectedIndex = -1;
        }
        break;

      case 'Home':
        event.preventDefault();
        if (repoCount > 0) {
          selectedIndex = 0;
          scrollSelectedIntoView();
        }
        break;

      case 'End':
        event.preventDefault();
        if (repoCount > 0) {
          selectedIndex = repoCount - 1;
          scrollSelectedIntoView();
        }
        break;
    }
  }

  function scrollSelectedIntoView() {
    // Use requestAnimationFrame to ensure DOM is updated
    requestAnimationFrame(() => {
      const selectedElement = document.querySelector(`[data-repo-index="${selectedIndex}"]`);
      selectedElement?.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
    });
  }
</script>

<svelte:window on:keydown={handleKeyDown} />

<div class="app">
  {#if isInitializing}
    <!-- Initial loading state -->
    <div class="initializing fade-in">
      <span class="spinner"></span>
      <span class="init-text">Loading...</span>
    </div>
  {:else if !$repoStore.authenticated}
    <!-- Welcome/Setup Screen -->
    <div class="fade-in">
      <Welcome />
    </div>
  {:else}
    <!-- Main App with Navigation -->
    <div class="nav-container">
      <!-- List View -->
      <div class="view-panel" class:active={currentView === 'list'} class:hidden={currentView !== 'list'}>
        <Header onNotificationClick={settingsStore.settings.notificationsEnabled ? handleNotificationClick : undefined} />
        <FilterBar />
        <ActivityFeed />
        {#if aggregatedContributions.weeks.length > 0}
          <div class="contribution-section">
            <ContributionGraph
              weeks={aggregatedContributions.weeks}
              totalCommits={aggregatedContributions.totalCommits}
            />
          </div>
        {/if}
        <RepoList {selectedIndex} />
        <Footer onSettingsClick={handleSettingsClick} onHelpClick={() => showHelp = true} />
      </div>

      <!-- Repo Detail View -->
      {#if currentView === 'repo-detail' && selectedRepo}
        <div class="view-panel slide-in">
          <RepoDetailPanel repo={selectedRepo} />
        </div>
      {/if}

      <!-- Section Views (Issues, PRs, Commits, CI Runs, Releases, Tags, Branches, Contributors, Discussions, Changelog) -->
      {#if (currentView === 'issues' || currentView === 'prs' || currentView === 'commits' || currentView === 'ci-runs' || currentView === 'releases' || currentView === 'tags' || currentView === 'branches' || currentView === 'contributors' || currentView === 'discussions' || currentView === 'changelog') && selectedRepo}
        <div class="view-panel slide-in">
          <SectionPanel repo={selectedRepo} section={currentView} />
        </div>
      {/if}

      <!-- Issue Detail View (Phase 20) -->
      {#if currentView === 'issue-detail' && selectedRepo && selectedIssue}
        <div class="view-panel slide-in">
          <IssueDetailPanel repo={selectedRepo} issue={selectedIssue} />
        </div>
      {/if}

      <!-- PR Detail View (Phase 21) -->
      {#if currentView === 'pr-detail' && selectedRepo && selectedPR}
        <div class="view-panel slide-in">
          <PRDetailPanel repo={selectedRepo} pr={selectedPR} />
        </div>
      {/if}
    </div>

    {#if showSettings}
      <div class="overlay slide-in">
        <Settings onClose={handleSettingsClose} />
      </div>
    {/if}

    {#if showNotifications}
      <div class="overlay slide-in">
        <NotificationPanel onClose={handleNotificationsClose} />
      </div>
    {/if}

    {#if showHelp}
      <KeyboardHelp onClose={handleHelpClose} />
    {/if}
  {/if}
</div>

<style>
  .nav-container {
    position: relative;
    width: 100%;
    height: 100%;
    overflow: hidden;
  }

  .view-panel {
    position: absolute;
    top: 0;
    left: 0;
    right: 0;
    bottom: 0;
    display: flex;
    flex-direction: column;
    background: var(--bg-primary);
  }

  .view-panel.hidden {
    visibility: hidden;
    pointer-events: none;
  }

  .view-panel.active {
    visibility: visible;
    pointer-events: auto;
  }

  .overlay {
    position: absolute;
    top: 0;
    left: 0;
    right: 0;
    bottom: 0;
    z-index: 100;
  }

  .contribution-section {
    padding: 0 var(--space-md);
    flex-shrink: 0;
  }

  .initializing {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    height: 100vh;
    gap: var(--space-md);
  }

  .init-text {
    color: var(--text-secondary);
    font-size: 13px;
  }

  /* Animations */
  @media (prefers-reduced-motion: no-preference) {
    .fade-in {
      animation: fadeIn 0.15s ease-out;
    }

    .slide-in {
      animation: slideIn 0.2s ease-out;
    }

    @keyframes fadeIn {
      from {
        opacity: 0;
      }
      to {
        opacity: 1;
      }
    }

    @keyframes slideIn {
      from {
        opacity: 0;
        transform: translateX(20px);
      }
      to {
        opacity: 1;
        transform: translateX(0);
      }
    }
  }

  /* Respect reduced motion preference */
  @media (prefers-reduced-motion: reduce) {
    .fade-in,
    .slide-in {
      animation: none;
    }
  }
</style>
