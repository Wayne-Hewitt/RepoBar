<script lang="ts">
  import { settingsStore, type RepoFilter, type SortOption } from '$lib/stores/settings.svelte';
  import { repoStore } from '$lib/stores/repos';

  // Get counts for filter badges
  let pinnedCount = $derived(settingsStore.settings.pinnedRepos.length);
  let localCount = $derived(Object.keys($repoStore.localRepoStatuses).length);

  const filters: { id: RepoFilter; label: string; getCount?: () => number }[] = [
    { id: 'all', label: 'All' },
    { id: 'pinned', label: 'Pinned', getCount: () => pinnedCount },
    { id: 'local', label: 'Local', getCount: () => localCount },
  ];

  const sortOptions: { id: SortOption; label: string }[] = [
    { id: 'updated', label: 'Activity' },
    { id: 'pushed', label: 'Recently Pushed' },
    { id: 'stars', label: 'Stars' },
    { id: 'name', label: 'Name' },
  ];

  function setFilter(filter: RepoFilter) {
    settingsStore.updateSetting('repoFilter', filter);
  }

  function setSort(event: Event) {
    const target = event.target as HTMLSelectElement;
    settingsStore.updateSetting('sortBy', target.value as SortOption);
  }
</script>

<div class="filter-bar">
  <div class="filter-pills" role="tablist" aria-label="Repository filters">
    {#each filters as filter}
      {@const count = filter.getCount?.()}
      {@const isActive = settingsStore.settings.repoFilter === filter.id}
      {@const isDisabled = filter.id === 'local' && localCount === 0}
      <button
        class="filter-pill"
        class:active={isActive}
        onclick={() => setFilter(filter.id)}
        disabled={isDisabled}
        role="tab"
        aria-selected={isActive}
        aria-label="{filter.label}{count !== undefined && count > 0 ? ` (${count})` : ''}"
      >
        {filter.label}
        {#if count !== undefined && count > 0}
          <span class="badge" aria-hidden="true">{count}</span>
        {/if}
      </button>
    {/each}
  </div>

  <div class="sort-dropdown">
    <label for="sort-select" class="sort-label">Sort:</label>
    <select
      id="sort-select"
      class="sort-select"
      value={settingsStore.settings.sortBy}
      onchange={setSort}
    >
      {#each sortOptions as option}
        <option value={option.id}>{option.label}</option>
      {/each}
    </select>
  </div>
</div>

<style>
  .filter-bar {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: var(--space-sm) var(--space-md);
    border-bottom: 1px solid rgba(255, 255, 255, 0.1);
    gap: var(--space-md);
    flex-shrink: 0;
  }

  .filter-pills {
    display: flex;
    gap: var(--space-xs);
  }

  .filter-pill {
    display: flex;
    align-items: center;
    gap: var(--space-xs);
    padding: 4px 10px;
    font-size: 12px;
    font-weight: 500;
    background-color: transparent;
    border: 1px solid rgba(255, 255, 255, 0.2);
    border-radius: var(--radius-full);
    color: var(--text-secondary);
    transition: all 0.15s ease;
  }

  .filter-pill:hover:not(:disabled) {
    background-color: var(--bg-hover);
    color: var(--text-primary);
  }

  .filter-pill.active {
    background-color: var(--accent);
    border-color: var(--accent);
    color: var(--bg-primary);
  }

  .filter-pill.active:hover {
    background-color: var(--accent-hover);
    border-color: var(--accent-hover);
  }

  .filter-pill:disabled {
    opacity: 0.4;
    cursor: not-allowed;
  }

  .badge {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    min-width: 16px;
    height: 16px;
    padding: 0 4px;
    font-size: 10px;
    font-weight: 600;
    background-color: rgba(255, 255, 255, 0.2);
    border-radius: var(--radius-full);
  }

  .filter-pill.active .badge {
    background-color: rgba(0, 0, 0, 0.2);
  }

  .sort-dropdown {
    display: flex;
    align-items: center;
    gap: var(--space-xs);
  }

  .sort-label {
    font-size: 12px;
    color: var(--text-secondary);
  }

  .sort-select {
    font-size: 12px;
    padding: 4px 8px;
    background-color: var(--bg-secondary);
    border: 1px solid rgba(255, 255, 255, 0.2);
    border-radius: var(--radius-sm);
    color: var(--text-primary);
    cursor: pointer;
    outline: none;
  }

  .sort-select:hover {
    border-color: rgba(255, 255, 255, 0.3);
  }

  .sort-select:focus {
    border-color: var(--accent);
  }

  .sort-select option {
    background-color: var(--bg-secondary);
    color: var(--text-primary);
  }
</style>
