<script lang="ts">
  import type { CIStatusType } from '$lib/types';

  interface Props {
    status?: CIStatusType;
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
  {:else if status === 'cancelled'}
    <svg viewBox="0 0 16 16" fill="currentColor">
      <path d="M4.47.22A.749.749 0 0 1 5 0h6c.199 0 .389.079.53.22l4.25 4.25c.141.14.22.331.22.53v6a.749.749 0 0 1-.22.53l-4.25 4.25A.749.749 0 0 1 11 16H5a.749.749 0 0 1-.53-.22L.22 11.53A.749.749 0 0 1 0 11V5c0-.199.079-.389.22-.53Zm.84 1.28L1.5 5.31v5.38l3.81 3.81h5.38l3.81-3.81V5.31L10.69 1.5ZM8 4a.75.75 0 0 1 .75.75v3.5a.75.75 0 0 1-1.5 0v-3.5A.75.75 0 0 1 8 4Zm0 8a1 1 0 1 1 0-2 1 1 0 0 1 0 2Z"/>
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

  .status-cancelled {
    color: var(--status-neutral);
  }
</style>
