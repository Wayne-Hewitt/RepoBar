<script lang="ts">
  import type { WeeklyCommitActivity } from '$lib/types';

  interface Props {
    weeks: WeeklyCommitActivity[];
    totalCommits: number;
  }

  let { weeks, totalCommits }: Props = $props();

  // Get last 12 weeks of data (or all if less)
  let displayWeeks = $derived(weeks.slice(-12));

  // Find the max commits in a single day for scaling
  let maxCommits = $derived(
    Math.max(1, ...displayWeeks.flatMap(w => w.days))
  );

  // Get intensity level (0-4) based on commit count
  function getIntensity(commits: number): number {
    if (commits === 0) return 0;
    const ratio = commits / maxCommits;
    if (ratio < 0.25) return 1;
    if (ratio < 0.5) return 2;
    if (ratio < 0.75) return 3;
    return 4;
  }

  // Format date from unix timestamp
  function formatDate(timestamp: number, dayOffset: number): string {
    const date = new Date((timestamp + dayOffset * 86400) * 1000);
    return date.toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
  }

  // Day names for accessibility
  const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
</script>

{#if displayWeeks.length > 0}
  <div class="contribution-graph">
    <div class="graph-header">
      <span class="graph-title">Activity</span>
      <span class="commit-count">{totalCommits} commits</span>
    </div>
    <div class="graph-grid">
      {#each displayWeeks as week, weekIndex}
        <div class="week-column">
          {#each week.days as commits, dayIndex}
            <div
              class="day-cell intensity-{getIntensity(commits)}"
              title="{commits} commits on {formatDate(week.week, dayIndex)} ({dayNames[dayIndex]})"
            ></div>
          {/each}
        </div>
      {/each}
    </div>
    <div class="graph-legend">
      <span class="legend-label">Less</span>
      <div class="legend-cells">
        <div class="day-cell intensity-0"></div>
        <div class="day-cell intensity-1"></div>
        <div class="day-cell intensity-2"></div>
        <div class="day-cell intensity-3"></div>
        <div class="day-cell intensity-4"></div>
      </div>
      <span class="legend-label">More</span>
    </div>
  </div>
{/if}

<style>
  .contribution-graph {
    padding: var(--space-sm);
    background-color: var(--bg-secondary);
    border-radius: var(--radius-md);
    border: 1px solid rgba(255, 255, 255, 0.1);
  }

  .graph-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: var(--space-sm);
  }

  .graph-title {
    font-size: 11px;
    font-weight: 500;
    color: var(--text-secondary);
    text-transform: uppercase;
    letter-spacing: 0.5px;
  }

  .commit-count {
    font-size: 11px;
    color: var(--text-secondary);
  }

  .graph-grid {
    display: flex;
    gap: 2px;
    justify-content: flex-end;
  }

  .week-column {
    display: flex;
    flex-direction: column;
    gap: 2px;
  }

  .day-cell {
    width: 10px;
    height: 10px;
    border-radius: 2px;
    transition: transform 0.1s ease;
  }

  .day-cell:hover {
    transform: scale(1.2);
  }

  .intensity-0 {
    background-color: rgba(255, 255, 255, 0.05);
  }

  .intensity-1 {
    background-color: rgba(56, 139, 253, 0.3);
  }

  .intensity-2 {
    background-color: rgba(56, 139, 253, 0.5);
  }

  .intensity-3 {
    background-color: rgba(56, 139, 253, 0.7);
  }

  .intensity-4 {
    background-color: rgba(56, 139, 253, 1);
  }

  .graph-legend {
    display: flex;
    align-items: center;
    justify-content: flex-end;
    gap: var(--space-xs);
    margin-top: var(--space-sm);
  }

  .legend-label {
    font-size: 9px;
    color: var(--text-secondary);
  }

  .legend-cells {
    display: flex;
    gap: 2px;
  }

  .legend-cells .day-cell {
    width: 8px;
    height: 8px;
  }

  .legend-cells .day-cell:hover {
    transform: none;
  }

  /* Respect reduced motion */
  @media (prefers-reduced-motion: reduce) {
    .day-cell {
      transition: none;
    }
  }
</style>
