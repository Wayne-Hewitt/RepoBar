import { writable } from 'svelte/store';
import type { Repository } from '../types';

export type ViewType = 'list' | 'repo-detail' | 'issues' | 'prs' | 'commits' | 'ci-runs' | 'releases' | 'tags' | 'branches' | 'contributors' | 'discussions' | 'changelog';

export type SectionType = 'issues' | 'prs' | 'commits' | 'ci-runs' | 'releases' | 'tags' | 'branches' | 'contributors' | 'discussions' | 'changelog';

interface NavigationState {
  currentView: ViewType;
  selectedRepo: Repository | null;
  viewStack: ViewType[];
}

const initialState: NavigationState = {
  currentView: 'list',
  selectedRepo: null,
  viewStack: ['list'],
};

function createNavigationStore() {
  const { subscribe, set, update } = writable<NavigationState>(initialState);

  return {
    subscribe,

    /**
     * Navigate to repo detail view
     */
    openRepo(repo: Repository): void {
      update(state => ({
        ...state,
        currentView: 'repo-detail',
        selectedRepo: repo,
        viewStack: [...state.viewStack, 'repo-detail'],
      }));
    },

    /**
     * Navigate to a section (issues, prs, commits, ci-runs, releases, tags, branches, contributors)
     */
    openSection(section: SectionType): void {
      update(state => ({
        ...state,
        currentView: section,
        viewStack: [...state.viewStack, section],
      }));
    },

    /**
     * Go back one level
     */
    goBack(): void {
      update(state => {
        if (state.viewStack.length <= 1) {
          return initialState;
        }
        const newStack = state.viewStack.slice(0, -1);
        const newView = newStack[newStack.length - 1];
        return {
          ...state,
          currentView: newView,
          viewStack: newStack,
          // Clear selectedRepo if going back to list
          selectedRepo: newView === 'list' ? null : state.selectedRepo,
        };
      });
    },

    /**
     * Reset to initial state
     */
    reset(): void {
      set(initialState);
    },
  };
}

export const navigationStore = createNavigationStore();
