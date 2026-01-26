<script lang="ts">
  import { onMount, onDestroy } from 'svelte';
  import { listen, type UnlistenFn } from '@tauri-apps/api/event';
  import { repoStore } from '$lib/stores/repos';
  import { navigationStore } from '$lib/stores/navigation';
  import { checkAuth, openUrl } from '$lib/api';
  import Header from '$lib/components/Header.svelte';
  import RepoList from '$lib/components/RepoList.svelte';
  import Footer from '$lib/components/Footer.svelte';
  import Welcome from '$lib/components/Welcome.svelte';
  import Settings from '$lib/components/Settings.svelte';
  import ContributionGraph from '$lib/components/ContributionGraph.svelte';
  import RepoDetailPanel from '$lib/components/RepoDetailPanel.svelte';
  import SectionPanel from '$lib/components/SectionPanel.svelte';
  import ActivityFeed from '$lib/components/ActivityFeed.svelte';
  import type { WeeklyCommitActivity } from '$lib/types';

  let showSettings = $state(false);
  let isInitializing = $state(true);
  let selectedIndex = $state(-1);

  let unlistenRefresh: UnlistenFn | null = null;
  let unlistenSettings: UnlistenFn | null = null;

  // Get current navigation state
  let currentView = $derived($navigationStore.currentView);
  let selectedRepo = $derived($navigationStore.selectedRepo);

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
  });

  function handleSettingsClick() {
    showSettings = true;
  }

  function handleSettingsClose() {
    showSettings = false;
  }

  // Keyboard navigation
  function handleKeyDown(event: KeyboardEvent) {
    // Don't handle keys when Settings is open
    if (showSettings) {
      if (event.key === 'Escape') {
        showSettings = false;
        event.preventDefault();
      }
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

    // Only handle list navigation when on the list view
    if (currentView !== 'list') return;

    const repos = $repoStore.repos;
    const repoCount = repos.length;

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
          navigationStore.openRepo(repos[selectedIndex]);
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
        <Header />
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
        <Footer onSettingsClick={handleSettingsClick} />
      </div>

      <!-- Repo Detail View -->
      {#if currentView === 'repo-detail' && selectedRepo}
        <div class="view-panel slide-in">
          <RepoDetailPanel repo={selectedRepo} />
        </div>
      {/if}

      <!-- Section Views (Issues, PRs, Commits, CI Runs, Releases, Tags, Branches, Contributors) -->
      {#if (currentView === 'issues' || currentView === 'prs' || currentView === 'commits' || currentView === 'ci-runs' || currentView === 'releases' || currentView === 'tags' || currentView === 'branches' || currentView === 'contributors') && selectedRepo}
        <div class="view-panel slide-in">
          <SectionPanel repo={selectedRepo} section={currentView} />
        </div>
      {/if}
    </div>

    {#if showSettings}
      <div class="overlay slide-in">
        <Settings onClose={handleSettingsClose} />
      </div>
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
