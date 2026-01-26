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
  let appVersion = $state<string>('1.9.0');

  // Load app version from Tauri
  getVersion().then(v => {
    appVersion = v;
  }).catch(() => {
    // Fallback to hardcoded version
    appVersion = '1.9.0';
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
  };
}

export const settingsStore = createSettingsStore();
