import { writable, derived } from 'svelte/store';
import type { Repository, User, RepoBarError } from '../types';
import { getRepos, getUser, checkAuth, setTrayState } from '../api';

// Store state interface
interface RepoStoreState {
  repos: Repository[];
  user: User | null;
  isLoading: boolean;
  error: RepoBarError | null;
  lastUpdated: Date | null;
  authenticated: boolean;
}

// Initial state
const initialState: RepoStoreState = {
  repos: [],
  user: null,
  isLoading: false,
  error: null,
  lastUpdated: null,
  authenticated: false,
};

// Create the store
function createRepoStore() {
  const { subscribe, set, update } = writable<RepoStoreState>(initialState);

  return {
    subscribe,

    /**
     * Load repositories and user data
     */
    async refresh(limit: number = 10): Promise<void> {
      update(state => ({ ...state, isLoading: true, error: null }));
      await setTrayState('syncing');

      try {
        // Check auth first
        const authStatus = await checkAuth();

        if (!authStatus.authenticated) {
          update(state => ({
            ...state,
            isLoading: false,
            authenticated: false,
            repos: [],
            user: null,
          }));
          await setTrayState('error');
          return;
        }

        // Fetch repos and user in parallel
        const [repos, user] = await Promise.all([
          getRepos(limit),
          getUser(),
        ]);

        update(state => ({
          ...state,
          repos,
          user,
          isLoading: false,
          error: null,
          lastUpdated: new Date(),
          authenticated: true,
        }));

        await setTrayState('default');
      } catch (err) {
        const error = err as RepoBarError;

        update(state => ({
          ...state,
          isLoading: false,
          error,
          // Keep stale data on error
        }));

        // Set appropriate tray state
        if (error.type === 'NetworkError') {
          await setTrayState('offline');
        } else {
          await setTrayState('error');
        }
      }
    },

    /**
     * Clear all data (on logout)
     */
    clear(): void {
      set(initialState);
    },

    /**
     * Set authentication status
     */
    setAuthenticated(authenticated: boolean): void {
      update(state => ({ ...state, authenticated }));
    },
  };
}

// Export singleton store
export const repoStore = createRepoStore();

// Derived store for relative time since last update
export const lastUpdatedText = derived(
  repoStore,
  ($store) => {
    if (!$store.lastUpdated) return null;

    const now = new Date();
    const diff = now.getTime() - $store.lastUpdated.getTime();
    const minutes = Math.floor(diff / 60000);

    if (minutes < 1) return 'Just now';
    if (minutes === 1) return '1 min ago';
    if (minutes < 60) return `${minutes} mins ago`;

    const hours = Math.floor(minutes / 60);
    if (hours === 1) return '1 hour ago';
    return `${hours} hours ago`;
  }
);
