import Foundation

/// Actor that manages persistent settings storage.
public actor SettingsStore {
    /// Shared singleton instance.
    public static let shared = SettingsStore()

    /// Current settings.
    private var settings: Settings

    /// Path to the config file.
    private let configPath: URL

    /// Errors that can occur during settings operations.
    public enum SettingsError: Error, LocalizedError, Sendable {
        case invalidValue(key: String, expected: String)
        case unknownKey(String)
        case fileWriteError(Error)
        case fileReadError(Error)

        public var errorDescription: String? {
            switch self {
            case .invalidValue(let key, let expected):
                return "Invalid value for '\(key)'. Expected: \(expected)"
            case .unknownKey(let key):
                return "Unknown setting: '\(key)'. Use 'config list' to see available settings."
            case .fileWriteError(let error):
                return "Failed to write config: \(error.localizedDescription)"
            case .fileReadError(let error):
                return "Failed to read config: \(error.localizedDescription)"
            }
        }
    }

    /// Initialize with default config path.
    public init() {
        self.configPath = SettingsStore.defaultConfigPath()
        self.settings = Settings.default

        // Load existing settings synchronously during init
        if let loaded = try? SettingsStore.loadFromDisk(path: configPath) {
            self.settings = loaded
        }
    }

    /// Initialize with custom config path (for testing).
    public init(configPath: URL) {
        self.configPath = configPath
        self.settings = Settings.default

        if let loaded = try? SettingsStore.loadFromDisk(path: configPath) {
            self.settings = loaded
        }
    }

    // MARK: - Public API

    /// Get current settings.
    public func current() -> Settings {
        settings
    }

    /// Get a specific setting value as a string.
    public func get(_ key: SettingKey) -> String {
        switch key {
        case .apiHost:
            return settings.apiHost
        case .defaultFormat:
            return settings.defaultFormat
        case .colorEnabled:
            return String(settings.colorEnabled)
        case .defaultLimit:
            return String(settings.defaultLimit)
        case .localRepoPaths:
            return settings.localRepoPaths.joined(separator: ", ")
        case .defaultFilters:
            return settings.defaultFilters.joined(separator: ", ")
        case .maxScanDepth:
            return String(settings.maxScanDepth)
        case .enterpriseHost:
            return settings.enterpriseHost ?? ""
        }
    }

    /// Set a setting value from a string.
    public func set(_ key: SettingKey, value: String) throws {
        switch key {
        case .apiHost:
            settings.apiHost = value

        case .defaultFormat:
            let valid = ["table", "json", "csv", "plain"]
            guard valid.contains(value.lowercased()) else {
                throw SettingsError.invalidValue(key: key.rawValue, expected: valid.joined(separator: ", "))
            }
            settings.defaultFormat = value.lowercased()

        case .colorEnabled:
            guard let bool = parseBool(value) else {
                throw SettingsError.invalidValue(key: key.rawValue, expected: "true/false")
            }
            settings.colorEnabled = bool

        case .defaultLimit:
            guard let int = Int(value), int > 0, int <= 100 else {
                throw SettingsError.invalidValue(key: key.rawValue, expected: "integer 1-100")
            }
            settings.defaultLimit = int

        case .localRepoPaths:
            settings.localRepoPaths = parseArray(value)

        case .defaultFilters:
            settings.defaultFilters = parseArray(value)

        case .maxScanDepth:
            guard let int = Int(value), int > 0, int <= 10 else {
                throw SettingsError.invalidValue(key: key.rawValue, expected: "integer 1-10")
            }
            settings.maxScanDepth = int

        case .enterpriseHost:
            settings.enterpriseHost = value.isEmpty ? nil : value
        }

        try save()
    }

    /// Unset a setting (reset to default).
    public func unset(_ key: SettingKey) throws {
        let defaults = Settings.default
        switch key {
        case .apiHost:
            settings.apiHost = defaults.apiHost
        case .defaultFormat:
            settings.defaultFormat = defaults.defaultFormat
        case .colorEnabled:
            settings.colorEnabled = defaults.colorEnabled
        case .defaultLimit:
            settings.defaultLimit = defaults.defaultLimit
        case .localRepoPaths:
            settings.localRepoPaths = defaults.localRepoPaths
        case .defaultFilters:
            settings.defaultFilters = defaults.defaultFilters
        case .maxScanDepth:
            settings.maxScanDepth = defaults.maxScanDepth
        case .enterpriseHost:
            settings.enterpriseHost = defaults.enterpriseHost
        }
        try save()
    }

    /// Add a value to an array setting.
    public func add(_ key: SettingKey, value: String) throws {
        switch key {
        case .localRepoPaths:
            if !settings.localRepoPaths.contains(value) {
                settings.localRepoPaths.append(value)
            }
        case .defaultFilters:
            if !settings.defaultFilters.contains(value) {
                settings.defaultFilters.append(value)
            }
        default:
            throw SettingsError.invalidValue(key: key.rawValue, expected: "array type (local_repo_paths, default_filters)")
        }
        try save()
    }

    /// Remove a value from an array setting.
    public func remove(_ key: SettingKey, value: String) throws {
        switch key {
        case .localRepoPaths:
            settings.localRepoPaths.removeAll { $0 == value }
        case .defaultFilters:
            settings.defaultFilters.removeAll { $0 == value }
        default:
            throw SettingsError.invalidValue(key: key.rawValue, expected: "array type (local_repo_paths, default_filters)")
        }
        try save()
    }

    /// Reset all settings to defaults.
    public func reset() throws {
        settings = Settings.default
        try save()
    }

    /// Get the config file path.
    public func getConfigPath() -> URL {
        configPath
    }

    // MARK: - Private Helpers

    private func save() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        do {
            let data = try encoder.encode(settings)

            // Create directory if needed
            let directory = configPath.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

            try data.write(to: configPath)
        } catch {
            throw SettingsError.fileWriteError(error)
        }
    }

    private static func loadFromDisk(path: URL) throws -> Settings {
        let data = try Data(contentsOf: path)
        let decoder = JSONDecoder()
        return try decoder.decode(Settings.self, from: data)
    }

    private static func defaultConfigPath() -> URL {
        #if os(Windows)
        // Use %APPDATA%\repobar\config.json on Windows
        if let appData = ProcessInfo.processInfo.environment["APPDATA"] {
            return URL(fileURLWithPath: appData)
                .appendingPathComponent("repobar")
                .appendingPathComponent("config.json")
        }
        // Fallback to user home
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config")
            .appendingPathComponent("repobar")
            .appendingPathComponent("config.json")
        #else
        // Use ~/.config/repobar/config.json on Unix
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config")
            .appendingPathComponent("repobar")
            .appendingPathComponent("config.json")
        #endif
    }

    private func parseBool(_ value: String) -> Bool? {
        switch value.lowercased() {
        case "true", "yes", "1", "on":
            return true
        case "false", "no", "0", "off":
            return false
        default:
            return nil
        }
    }

    private func parseArray(_ value: String) -> [String] {
        value.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
}
