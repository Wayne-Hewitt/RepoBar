import { getVersion } from '@tauri-apps/api/app';

// Section types for repo detail menu
export type SectionId = 'issues' | 'prs' | 'releases' | 'ci-runs' | 'tags' | 'branches' | 'contributors' | 'discussions' | 'commits' | 'changelog';

// Section configuration
export interface SectionConfig {
  id: SectionId;
  label: string;
  visible: boolean;
}

// Default section order and visibility
// Note: Commits is rendered separately at the bottom, not in the main menu
export const DEFAULT_SECTIONS: SectionConfig[] = [
  { id: 'issues', label: 'Issues', visible: true },
  { id: 'prs', label: 'Pull Requests', visible: true },
  { id: 'releases', label: 'Releases', visible: true },
  { id: 'ci-runs', label: 'CI Runs', visible: true },
  { id: 'tags', label: 'Tags', visible: true },
  { id: 'branches', label: 'Branches', visible: true },
  { id: 'contributors', label: 'Contributors', visible: true },
  { id: 'discussions', label: 'Discussions', visible: true },
  { id: 'changelog', label: 'Changelog', visible: true },
];

// Filter types for repository list (Phase 16)
export type RepoFilter = 'all' | 'pinned' | 'local';

// Sort options for repository list (Phase 16)
export type SortOption = 'updated' | 'name' | 'stars' | 'pushed';

// Settings types
export interface AppSettings {
  repoLimit: number;
  sortBy: SortOption;
  showPrivateRepos: boolean;
  showForkedRepos: boolean;
  startWithWindows: boolean;
  // Local repo settings
  enableLocalRepoScanning: boolean;
  localProjectDirs: string[];
  // Repo management settings
  pinnedRepos: string[];  // Array of repo full_names (e.g., "owner/repo")
  hiddenRepos: string[];  // Array of repo full_names
  showHiddenRepos: boolean;  // Toggle to show/hide hidden repos in list
  // Menu customization (Phase 14)
  sectionOrder: SectionConfig[];
  // Filter settings (Phase 16)
  repoFilter: RepoFilter;
  // Update settings (Phase 18)
  checkForUpdatesEnabled: boolean;
  // Notification settings (Phase 23)
  notificationsEnabled: boolean;
  notificationPollInterval: number;  // in minutes
}

// Default settings
const defaultSettings: AppSettings = {
  repoLimit: 20,
  sortBy: 'updated',
  showPrivateRepos: true,
  showForkedRepos: true,
  startWithWindows: false,
  // Local repo settings
  enableLocalRepoScanning: true,
  localProjectDirs: [],
  // Repo management settings
  pinnedRepos: [],
  hiddenRepos: [],
  showHiddenRepos: false,
  // Menu customization (Phase 14)
  sectionOrder: [...DEFAULT_SECTIONS],
  // Filter settings (Phase 16)
  repoFilter: 'all',
  // Update settings (Phase 18)
  checkForUpdatesEnabled: true,
  // Notification settings (Phase 23)
  notificationsEnabled: true,
  notificationPollInterval: 5,  // 5 minutes
};

// Storage key
const SETTINGS_KEY = 'repobar_settings';

// Create reactive settings store
function createSettingsStore() {
  // Load settings from localStorage
  function loadSettings(): AppSettings {
    try {
      const stored = localStorage.getItem(SETTINGS_KEY);
      if (stored) {
        const parsed = JSON.parse(stored) as Partial<AppSettings>;
        const merged = { ...defaultSettings, ...parsed };

        // Ensure sectionOrder includes all sections (in case new ones were added)
        if (parsed.sectionOrder) {
          const existingIds = parsed.sectionOrder.map(s => s.id);
          const missingSections = DEFAULT_SECTIONS.filter(s => !existingIds.includes(s.id));
          if (missingSections.length > 0) {
            merged.sectionOrder = [...parsed.sectionOrder, ...missingSections];
          }
        }

        return merged;
      }
    } catch (err) {
      console.error('Failed to load settings:', err);
    }
    return { ...defaultSettings };
  }

  // Save settings to localStorage
  function saveSettings(settings: AppSettings) {
    try {
      localStorage.setItem(SETTINGS_KEY, JSON.stringify(settings));
    } catch (err) {
      console.error('Failed to save settings:', err);
    }
  }

  // Svelte 5 runes compatible store
  let settings = $state<AppSettings>(loadSettings());
  let appVersion = $state<string>('1.10.0');

  // Load app version from Tauri
  getVersion().then(v => {
    appVersion = v;
  }).catch(() => {
    // Fallback to hardcoded version
    appVersion = '1.10.0';
  });

  return {
    get settings() { return settings; },
    get appVersion() { return appVersion; },

    updateSetting<K extends keyof AppSettings>(key: K, value: AppSettings[K]) {
      settings = { ...settings, [key]: value };
      saveSettings(settings);
    },

    resetToDefaults() {
      settings = { ...defaultSettings };
      saveSettings(settings);
    },

    // Pin/Unpin repos
    pinRepo(fullName: string) {
      if (!settings.pinnedRepos.includes(fullName)) {
        settings = { ...settings, pinnedRepos: [...settings.pinnedRepos, fullName] };
        saveSettings(settings);
      }
    },

    unpinRepo(fullName: string) {
      settings = { ...settings, pinnedRepos: settings.pinnedRepos.filter(r => r !== fullName) };
      saveSettings(settings);
    },

    isPinned(fullName: string): boolean {
      return settings.pinnedRepos.includes(fullName);
    },

    // Hide/Unhide repos
    hideRepo(fullName: string) {
      if (!settings.hiddenRepos.includes(fullName)) {
        settings = { ...settings, hiddenRepos: [...settings.hiddenRepos, fullName] };
        saveSettings(settings);
      }
    },

    unhideRepo(fullName: string) {
      settings = { ...settings, hiddenRepos: settings.hiddenRepos.filter(r => r !== fullName) };
      saveSettings(settings);
    },

    isHidden(fullName: string): boolean {
      return settings.hiddenRepos.includes(fullName);
    },

    // Section management (Phase 14)
    getSections(): SectionConfig[] {
      // Ensure we have all sections (in case new ones were added)
      const existingIds = settings.sectionOrder.map(s => s.id);
      const missingSections = DEFAULT_SECTIONS.filter(s => !existingIds.includes(s.id));
      if (missingSections.length > 0) {
        return [...settings.sectionOrder, ...missingSections];
      }
      return settings.sectionOrder;
    },

    getVisibleSections(): SectionConfig[] {
      return this.getSections().filter(s => s.visible);
    },

    setSectionVisibility(sectionId: SectionId, visible: boolean) {
      const sections = this.getSections();
      const updated = sections.map(s =>
        s.id === sectionId ? { ...s, visible } : s
      );
      settings = { ...settings, sectionOrder: updated };
      saveSettings(settings);
    },

    reorderSections(fromIndex: number, toIndex: number) {
      const sections = [...this.getSections()];
      const [moved] = sections.splice(fromIndex, 1);
      sections.splice(toIndex, 0, moved);
      settings = { ...settings, sectionOrder: sections };
      saveSettings(settings);
    },

    resetSectionOrder() {
      settings = { ...settings, sectionOrder: [...DEFAULT_SECTIONS] };
      saveSettings(settings);
    },
  };
}

export const settingsStore = createSettingsStore();
