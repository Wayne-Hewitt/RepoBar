<script lang="ts">
  type CIStatus = 'passing' | 'failing' | 'pending' | 'unknown';

  interface Props {
    status?: CIStatus;
  }

  let { status = 'unknown' }: Props = $props();
</script>

<span class="status-badge status-{status}" title="{status}">
  {#if status === 'passing'}
    <svg viewBox="0 0 16 16" fill="currentColor">
      <path d="M13.78 4.22a.75.75 0 0 1 0 1.06l-7.25 7.25a.75.75 0 0 1-1.06 0L2.22 9.28a.75.75 0 0 1 1.06-1.06L6 10.94l6.72-6.72a.75.75 0 0 1 1.06 0z"/>
    </svg>
  {:else if status === 'failing'}
    <svg viewBox="0 0 16 16" fill="currentColor">
      <path d="M3.72 3.72a.75.75 0 0 1 1.06 0L8 6.94l3.22-3.22a.75.75 0 1 1 1.06 1.06L9.06 8l3.22 3.22a.75.75 0 1 1-1.06 1.06L8 9.06l-3.22 3.22a.75.75 0 0 1-1.06-1.06L6.94 8 3.72 4.78a.75.75 0 0 1 0-1.06z"/>
    </svg>
  {:else if status === 'pending'}
    <svg viewBox="0 0 16 16" fill="currentColor">
      <path d="M8 4a4 4 0 1 1 0 8 4 4 0 0 1 0-8zm0-2a6 6 0 1 0 0 12A6 6 0 0 0 8 2z"/>
      <path d="M8 6a2 2 0 0 1 2 2H8V6z"/>
    </svg>
  {:else}
    <svg viewBox="0 0 16 16" fill="currentColor">
      <path d="M8 4a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM2 8a6 6 0 1 1 12 0A6 6 0 0 1 2 8z"/>
    </svg>
  {/if}
</span>

<style>
  .status-badge {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 16px;
    height: 16px;
    flex-shrink: 0;
  }

  .status-badge svg {
    width: 12px;
    height: 12px;
  }

  .status-passing {
    color: var(--status-success);
  }

  .status-failing {
    color: var(--status-error);
  }

  .status-pending {
    color: var(--status-warning);
  }

  .status-unknown {
    color: var(--status-neutral);
  }
</style>
