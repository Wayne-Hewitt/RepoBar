import { writable } from 'svelte/store';
import type { Repository, Issue, PullRequest } from '../types';

export type ViewType = 'list' | 'repo-detail' | 'issues' | 'prs' | 'commits' | 'ci-runs' | 'releases' | 'tags' | 'branches' | 'contributors' | 'discussions' | 'changelog' | 'issue-detail' | 'pr-detail';

export type SectionType = 'issues' | 'prs' | 'commits' | 'ci-runs' | 'releases' | 'tags' | 'branches' | 'contributors' | 'discussions' | 'changelog';

interface NavigationState {
  currentView: ViewType;
  selectedRepo: Repository | null;
  selectedIssue: Issue | null;
  selectedPR: PullRequest | null;
  viewStack: ViewType[];
}

const initialState: NavigationState = {
  currentView: 'list',
  selectedRepo: null,
  selectedIssue: null,
  selectedPR: null,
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
     * Navigate to issue detail view
     */
    openIssueDetail(issue: Issue): void {
      update(state => ({
        ...state,
        currentView: 'issue-detail',
        selectedIssue: issue,
        viewStack: [...state.viewStack, 'issue-detail'],
      }));
    },

    /**
     * Navigate to PR detail view
     */
    openPRDetail(pr: PullRequest): void {
      update(state => ({
        ...state,
        currentView: 'pr-detail',
        selectedPR: pr,
        viewStack: [...state.viewStack, 'pr-detail'],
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
          // Clear selectedIssue if navigating away from issue-detail
          selectedIssue: newView === 'issue-detail' ? state.selectedIssue : null,
          // Clear selectedPR if navigating away from pr-detail
          selectedPR: newView === 'pr-detail' ? state.selectedPR : null,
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
