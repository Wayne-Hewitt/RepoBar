<script lang="ts">
  import { notificationStore } from '$lib/stores/notifications.svelte';

  interface Props {
    onclick: () => void;
  }

  let { onclick }: Props = $props();

  let unreadCount = $derived(notificationStore.unreadCount);
</script>

<button
  class="notification-bell"
  onclick={onclick}
  aria-label={unreadCount > 0 ? `${unreadCount} unread notifications` : 'Notifications'}
  title={unreadCount > 0 ? `${unreadCount} unread notifications` : 'Notifications'}
>
  <svg class="bell-icon" viewBox="0 0 16 16" fill="currentColor">
    <path d="M8 16a2 2 0 0 0 1.985-1.75c.017-.137-.097-.25-.235-.25h-3.5c-.138 0-.252.113-.235.25A2 2 0 0 0 8 16ZM3 5a5 5 0 0 1 10 0v2.947c0 .05.015.098.042.139l1.703 2.555A1.519 1.519 0 0 1 13.482 13H2.518a1.516 1.516 0 0 1-1.263-2.36l1.703-2.554A.255.255 0 0 0 3 7.947Zm5-3.5A3.5 3.5 0 0 0 4.5 5v2.947c0 .346-.102.683-.294.97l-1.703 2.556a.017.017 0 0 0-.003.01l.001.006c0 .002.002.004.004.006l.006.004.007.001h10.964l.007-.001.006-.004.004-.006.001-.007a.017.017 0 0 0-.003-.01l-1.703-2.554a1.745 1.745 0 0 1-.294-.97V5A3.5 3.5 0 0 0 8 1.5Z"/>
  </svg>
  {#if unreadCount > 0}
    <span class="badge" aria-hidden="true">
      {unreadCount > 99 ? '99+' : unreadCount}
    </span>
  {/if}
</button>

<style>
  .notification-bell {
    position: relative;
    display: flex;
    align-items: center;
    justify-content: center;
    width: 28px;
    height: 28px;
    padding: 0;
    background: transparent;
    border: none;
    border-radius: 6px;
    color: var(--text-secondary);
    cursor: pointer;
    transition: background-color 0.15s ease, color 0.15s ease;
  }

  .notification-bell:hover {
    background: rgba(255, 255, 255, 0.08);
    color: var(--text-primary);
  }

  .bell-icon {
    width: 16px;
    height: 16px;
  }

  .badge {
    position: absolute;
    top: 2px;
    right: 2px;
    min-width: 14px;
    height: 14px;
    padding: 0 4px;
    background: var(--status-error);
    border-radius: 7px;
    color: white;
    font-size: 9px;
    font-weight: 600;
    line-height: 14px;
    text-align: center;
  }
</style>
