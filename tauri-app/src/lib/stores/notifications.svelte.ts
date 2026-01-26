import { getNotifications, markNotificationRead, markAllNotificationsRead } from '$lib/api';
import type { GitHubNotification } from '$lib/types';

interface NotificationState {
  notifications: GitHubNotification[];
  unreadCount: number;
  loading: boolean;
  error: string | null;
  lastFetched: Date | null;
}

function createNotificationStore() {
  let notifications = $state<GitHubNotification[]>([]);
  let loading = $state(false);
  let error = $state<string | null>(null);
  let lastFetched = $state<Date | null>(null);
  let pollInterval: ReturnType<typeof setInterval> | null = null;

  const unreadCount = $derived(notifications.filter(n => n.unread).length);

  return {
    get notifications() { return notifications; },
    get unreadCount() { return unreadCount; },
    get loading() { return loading; },
    get error() { return error; },
    get lastFetched() { return lastFetched; },

    /**
     * Fetch notifications from GitHub
     */
    async fetchNotifications(showAll: boolean = false) {
      loading = true;
      error = null;

      try {
        notifications = await getNotifications(showAll);
        lastFetched = new Date();
      } catch (err) {
        console.error('Failed to fetch notifications:', err);
        error = err instanceof Error ? err.message : 'Failed to fetch notifications';
      } finally {
        loading = false;
      }
    },

    /**
     * Mark a single notification as read
     */
    async markAsRead(notificationId: string) {
      try {
        const result = await markNotificationRead(notificationId);
        if (result.success) {
          // Update local state
          notifications = notifications.map(n =>
            n.id === notificationId ? { ...n, unread: false } : n
          );
        }
        return result;
      } catch (err) {
        console.error('Failed to mark notification as read:', err);
        return {
          success: false,
          message: err instanceof Error ? err.message : 'Failed to mark as read'
        };
      }
    },

    /**
     * Mark all notifications as read
     */
    async markAllAsRead() {
      try {
        const result = await markAllNotificationsRead();
        if (result.success) {
          // Update local state
          notifications = notifications.map(n => ({ ...n, unread: false }));
        }
        return result;
      } catch (err) {
        console.error('Failed to mark all notifications as read:', err);
        return {
          success: false,
          message: err instanceof Error ? err.message : 'Failed to mark all as read'
        };
      }
    },

    /**
     * Start polling for notifications (every 5 minutes)
     */
    startPolling(intervalMs: number = 5 * 60 * 1000) {
      // Stop any existing polling
      this.stopPolling();

      // Fetch immediately
      this.fetchNotifications();

      // Set up interval
      pollInterval = setInterval(() => {
        this.fetchNotifications();
      }, intervalMs);
    },

    /**
     * Stop polling for notifications
     */
    stopPolling() {
      if (pollInterval) {
        clearInterval(pollInterval);
        pollInterval = null;
      }
    },

    /**
     * Reset store state
     */
    reset() {
      notifications = [];
      loading = false;
      error = null;
      lastFetched = null;
      this.stopPolling();
    }
  };
}

export const notificationStore = createNotificationStore();
