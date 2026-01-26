import { getVersion } from '@tauri-apps/api/app';

// Settings types
export interface AppSettings {
  repoLimit: number;
  sortBy: 'updated' | 'name' | 'stars';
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
        return { ...defaultSettings, ...JSON.parse(stored) };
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
  };
}

export const settingsStore = createSettingsStore();
