import { writable, derived } from 'svelte/store';
import type { Repository, User, RepoBarError, CIStatus, ContributionData, PRCounts, LocalRepoStatus, TrafficStats } from '../types';
import { getRepos, getUser, checkAuth, setTrayState, getCIStatus, getContributions, getPRCounts, scanLocalRepos, getTrafficStats } from '../api';

// Settings storage key
const SETTINGS_KEY = 'repobar_settings';

// Get settings from localStorage
function getSettings() {
  try {
    const stored = localStorage.getItem(SETTINGS_KEY);
    if (stored) {
      return JSON.parse(stored);
    }
  } catch {
    // Ignore errors
  }
  return {
    repoLimit: 20,
    sortBy: 'updated',
    showPrivateRepos: true,
    showForkedRepos: true,
    enableLocalRepoScanning: true,
    localProjectDirs: [],
  };
}

// Store state interface
interface RepoStoreState {
  repos: Repository[];
  user: User | null;
  isLoading: boolean;
  error: RepoBarError | null;
  lastUpdated: Date | null;
  authenticated: boolean;
  ciStatuses: Record<number, CIStatus>;  // Map of repo_id -> CI status
  contributions: Record<number, ContributionData>;  // Map of repo_id -> contribution data
  prCounts: Record<number, PRCounts>;  // Map of repo_id -> PR counts
  localRepoStatuses: Record<string, LocalRepoStatus>;  // Map of full_name -> local status
  trafficStats: Record<number, TrafficStats>;  // Map of repo_id -> traffic stats
}

// Initial state
const initialState: RepoStoreState = {
  repos: [],
  user: null,
  isLoading: false,
  error: null,
  lastUpdated: null,
  authenticated: false,
  ciStatuses: {},
  contributions: {},
  prCounts: {},
  localRepoStatuses: {},
  trafficStats: {},
};

// Create the store
function createRepoStore() {
  const { subscribe, set, update } = writable<RepoStoreState>(initialState);

  return {
    subscribe,

    /**
     * Load repositories and user data
     */
    async refresh(): Promise<void> {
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

        // Get settings for limit and filtering
        const settings = getSettings();
        const limit = settings.repoLimit || 20;

        // Fetch repos and user in parallel
        const [allRepos, user] = await Promise.all([
          getRepos(limit),
          getUser(),
        ]);

        // Apply filters based on settings
        let repos = allRepos;
        if (!settings.showPrivateRepos) {
          repos = repos.filter(r => !r.private);
        }
        if (!settings.showForkedRepos) {
          repos = repos.filter(r => !r.fork);
        }

        // Apply sorting
        if (settings.sortBy === 'name') {
          repos = [...repos].sort((a, b) => a.name.localeCompare(b.name));
        } else if (settings.sortBy === 'stars') {
          repos = [...repos].sort((a, b) => (b.stargazers_count || 0) - (a.stargazers_count || 0));
        }
        // 'updated' is the default from the API, no additional sorting needed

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

        // Fetch CI statuses, contributions, PR counts, and traffic stats in the background (don't block UI)
        fetchCIStatuses(repos);
        fetchContributions(repos);
        fetchPRCounts(repos);
        fetchTrafficStats(repos);

        // Scan for local repos if enabled
        if (settings.enableLocalRepoScanning && settings.localProjectDirs?.length > 0) {
          fetchLocalRepoStatuses(repos, settings.localProjectDirs);
        }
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

    /**
     * Update CI status for a repository
     */
    setCIStatus(repoId: number, status: CIStatus): void {
      update(state => ({
        ...state,
        ciStatuses: { ...state.ciStatuses, [repoId]: status },
      }));
    },

    /**
     * Update contribution data for a repository
     */
    setContributions(repoId: number, data: ContributionData): void {
      update(state => ({
        ...state,
        contributions: { ...state.contributions, [repoId]: data },
      }));
    },

    /**
     * Update PR counts for a repository
     */
    setPRCounts(repoId: number, data: PRCounts): void {
      update(state => ({
        ...state,
        prCounts: { ...state.prCounts, [repoId]: data },
      }));
    },

    /**
     * Update local repo status for a repository (keyed by full_name)
     */
    setLocalRepoStatus(fullName: string, status: LocalRepoStatus): void {
      update(state => ({
        ...state,
        localRepoStatuses: { ...state.localRepoStatuses, [fullName]: status },
      }));
    },

    /**
     * Update traffic stats for a repository
     */
    setTrafficStats(repoId: number, stats: TrafficStats): void {
      update(state => ({
        ...state,
        trafficStats: { ...state.trafficStats, [repoId]: stats },
      }));
    },
  };
}

// Helper function to fetch CI statuses for all repos
async function fetchCIStatuses(repos: Repository[]): Promise<void> {
  // Limit concurrent requests to avoid rate limiting
  const batchSize = 5;

  for (let i = 0; i < repos.length; i += batchSize) {
    const batch = repos.slice(i, i + batchSize);

    await Promise.all(
      batch.map(async (repo) => {
        try {
          const [owner, name] = repo.full_name.split('/');
          const status = await getCIStatus(owner, name, repo.id);
          repoStore.setCIStatus(repo.id, status);
        } catch (err) {
          // Silently ignore CI status fetch errors
          console.debug(`Failed to fetch CI status for ${repo.full_name}:`, err);
        }
      })
    );
  }
}

// Helper function to fetch contribution data for top repos
async function fetchContributions(repos: Repository[]): Promise<void> {
  // Only fetch for top 3 most recently pushed repos to avoid too many requests
  const topRepos = repos.slice(0, 3);

  for (const repo of topRepos) {
    try {
      const [owner, name] = repo.full_name.split('/');
      const data = await getContributions(owner, name, repo.id);
      repoStore.setContributions(repo.id, data);
    } catch (err) {
      console.debug(`Failed to fetch contributions for ${repo.full_name}:`, err);
    }
  }
}

// Helper function to fetch PR counts for all repos
async function fetchPRCounts(repos: Repository[]): Promise<void> {
  // Limit concurrent requests to avoid rate limiting
  const batchSize = 5;

  for (let i = 0; i < repos.length; i += batchSize) {
    const batch = repos.slice(i, i + batchSize);

    await Promise.all(
      batch.map(async (repo) => {
        try {
          const [owner, name] = repo.full_name.split('/');
          const counts = await getPRCounts(owner, name, repo.id);
          repoStore.setPRCounts(repo.id, counts);
        } catch (err) {
          // Silently ignore PR count fetch errors
          console.debug(`Failed to fetch PR counts for ${repo.full_name}:`, err);
        }
      })
    );
  }
}

// Helper function to fetch traffic stats for repos (only for repos with push access)
async function fetchTrafficStats(repos: Repository[]): Promise<void> {
  // Only fetch for first 5 repos to avoid rate limiting
  // Traffic stats require push access, so many will fail
  const topRepos = repos.slice(0, 5);

  for (const repo of topRepos) {
    try {
      const [owner, name] = repo.full_name.split('/');
      const stats = await getTrafficStats(owner, name, repo.id);
      repoStore.setTrafficStats(repo.id, stats);
    } catch (err) {
      console.debug(`Failed to fetch traffic stats for ${repo.full_name}:`, err);
    }
  }
}

// Helper function to fetch local repo statuses
async function fetchLocalRepoStatuses(repos: Repository[], directories: string[]): Promise<void> {
  try {
    // Get list of GitHub repo full names to match against
    const githubRepos = repos.map(r => r.full_name);

    // Scan directories for local repos
    const result = await scanLocalRepos(directories, githubRepos);

    // Update store with each found local repo status
    for (const [fullName, status] of Object.entries(result.repos)) {
      repoStore.setLocalRepoStatus(fullName, status);
    }

    if (result.errors.length > 0) {
      console.debug('Local repo scan errors:', result.errors);
    }
  } catch (err) {
    console.debug('Failed to scan local repos:', err);
  }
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
