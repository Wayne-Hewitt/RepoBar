<script lang="ts">
  import { onMount, onDestroy } from 'svelte';
  import { listen, type UnlistenFn } from '@tauri-apps/api/event';
  import { repoStore } from '$lib/stores/repos';
  import { checkAuth, openUrl } from '$lib/api';
  import Header from '$lib/components/Header.svelte';
  import RepoList from '$lib/components/RepoList.svelte';
  import Footer from '$lib/components/Footer.svelte';
  import Welcome from '$lib/components/Welcome.svelte';
  import Settings from '$lib/components/Settings.svelte';

  let showSettings = $state(false);
  let isInitializing = $state(true);
  let selectedIndex = $state(-1);

  let unlistenRefresh: UnlistenFn | null = null;
  let unlistenSettings: UnlistenFn | null = null;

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

    // Don't handle if not authenticated
    if (!$repoStore.authenticated) return;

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
          openSelectedRepo();
        }
        break;

      case 'Escape':
        event.preventDefault();
        // Clear selection or close window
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

  async function openSelectedRepo() {
    const repos = $repoStore.repos;
    if (selectedIndex >= 0 && selectedIndex < repos.length) {
      try {
        await openUrl(repos[selectedIndex].html_url);
      } catch (err) {
        console.error('Failed to open URL:', err);
      }
    }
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
    <!-- Main App -->
    <div class="main-content fade-in">
      <Header />
      <RepoList {selectedIndex} />
      <Footer onSettingsClick={handleSettingsClick} />
    </div>

    {#if showSettings}
      <div class="slide-in">
        <Settings onClose={handleSettingsClose} />
      </div>
    {/if}
  {/if}
</div>

<style>
  .main-content {
    display: contents;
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
        transform: translateX(10px);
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
