import Testing
import Foundation
@testable import RepoBarCore

@Suite("Settings Tests")
struct SettingsTests {

    @Test("Default settings have correct values")
    func defaultSettings() {
        let settings = Settings.default
        #expect(settings.apiHost == "api.github.com")
        #expect(settings.defaultFormat == "table")
        #expect(settings.colorEnabled == true)
        #expect(settings.defaultLimit == 10)
        #expect(settings.localRepoPaths.isEmpty)
        #expect(settings.defaultFilters.isEmpty)
        #expect(settings.maxScanDepth == 3)
        #expect(settings.enterpriseHost == nil)
    }

    @Test("Settings can be initialized with custom values")
    func customSettings() {
        let settings = Settings(
            apiHost: "github.enterprise.com/api/v3",
            defaultFormat: "json",
            colorEnabled: false,
            defaultLimit: 25,
            localRepoPaths: ["/home/user/projects"],
            defaultFilters: ["language:swift"],
            maxScanDepth: 5,
            enterpriseHost: "github.enterprise.com"
        )
        #expect(settings.apiHost == "github.enterprise.com/api/v3")
        #expect(settings.defaultFormat == "json")
        #expect(settings.colorEnabled == false)
        #expect(settings.defaultLimit == 25)
        #expect(settings.localRepoPaths == ["/home/user/projects"])
        #expect(settings.defaultFilters == ["language:swift"])
        #expect(settings.maxScanDepth == 5)
        #expect(settings.enterpriseHost == "github.enterprise.com")
    }

    @Test("Settings are Codable")
    func codable() throws {
        let original = Settings(
            apiHost: "custom.api.com",
            defaultFormat: "csv",
            colorEnabled: false,
            defaultLimit: 50
        )

        let encoder = JSONEncoder()
        let data = try encoder.encode(original)

        let decoder = JSONDecoder()
        let decoded = try decoder.decode(Settings.self, from: data)

        #expect(decoded == original)
    }
}

@Suite("SettingKey Tests")
struct SettingKeyTests {

    @Test("All keys have descriptions")
    func keyDescriptions() {
        for key in SettingKey.allCases {
            #expect(!key.description.isEmpty)
        }
    }

    @Test("All keys have value types")
    func keyValueTypes() {
        let validTypes = ["string", "boolean", "integer", "array"]
        for key in SettingKey.allCases {
            #expect(validTypes.contains(key.valueType))
        }
    }

    @Test("Keys have correct raw values")
    func keyRawValues() {
        #expect(SettingKey.apiHost.rawValue == "api_host")
        #expect(SettingKey.defaultFormat.rawValue == "default_format")
        #expect(SettingKey.colorEnabled.rawValue == "color_enabled")
        #expect(SettingKey.defaultLimit.rawValue == "default_limit")
        #expect(SettingKey.localRepoPaths.rawValue == "local_repo_paths")
        #expect(SettingKey.defaultFilters.rawValue == "default_filters")
        #expect(SettingKey.maxScanDepth.rawValue == "max_scan_depth")
        #expect(SettingKey.enterpriseHost.rawValue == "enterprise_host")
    }
}

@Suite("SettingsStore Tests")
struct SettingsStoreTests {

    @Test("SettingsStore can be created with custom path")
    func customPath() async {
        let tempDir = FileManager.default.temporaryDirectory
        let configPath = tempDir.appendingPathComponent("test-config-\(UUID().uuidString).json")

        let store = SettingsStore(configPath: configPath)
        let settings = await store.current()

        // Should have default settings
        #expect(settings == Settings.default)

        // Cleanup
        try? FileManager.default.removeItem(at: configPath)
    }

    @Test("SettingsStore can set and get values")
    func setAndGet() async throws {
        let tempDir = FileManager.default.temporaryDirectory
        let configPath = tempDir.appendingPathComponent("test-config-\(UUID().uuidString).json")

        let store = SettingsStore(configPath: configPath)

        // Set a value
        try await store.set(.defaultFormat, value: "json")

        // Get the value
        let value = await store.get(.defaultFormat)
        #expect(value == "json")

        // Cleanup
        try? FileManager.default.removeItem(at: configPath)
    }

    @Test("SettingsStore validates format values")
    func validateFormat() async {
        let tempDir = FileManager.default.temporaryDirectory
        let configPath = tempDir.appendingPathComponent("test-config-\(UUID().uuidString).json")

        let store = SettingsStore(configPath: configPath)

        // Valid formats should work
        do {
            try await store.set(.defaultFormat, value: "table")
            try await store.set(.defaultFormat, value: "json")
            try await store.set(.defaultFormat, value: "csv")
            try await store.set(.defaultFormat, value: "plain")
        } catch {
            Issue.record("Valid format threw error: \(error)")
        }

        // Invalid format should throw
        do {
            try await store.set(.defaultFormat, value: "xml")
            Issue.record("Expected error for invalid format")
        } catch {
            // Expected
        }

        // Cleanup
        try? FileManager.default.removeItem(at: configPath)
    }

    @Test("SettingsStore validates integer values")
    func validateIntegers() async {
        let tempDir = FileManager.default.temporaryDirectory
        let configPath = tempDir.appendingPathComponent("test-config-\(UUID().uuidString).json")

        let store = SettingsStore(configPath: configPath)

        // Valid limit
        do {
            try await store.set(.defaultLimit, value: "50")
            let value = await store.get(.defaultLimit)
            #expect(value == "50")
        } catch {
            Issue.record("Valid limit threw error: \(error)")
        }

        // Invalid limit (too high)
        do {
            try await store.set(.defaultLimit, value: "200")
            Issue.record("Expected error for limit > 100")
        } catch {
            // Expected
        }

        // Invalid limit (not a number)
        do {
            try await store.set(.defaultLimit, value: "abc")
            Issue.record("Expected error for non-numeric limit")
        } catch {
            // Expected
        }

        // Cleanup
        try? FileManager.default.removeItem(at: configPath)
    }

    @Test("SettingsStore can add and remove array values")
    func arrayOperations() async throws {
        let tempDir = FileManager.default.temporaryDirectory
        let configPath = tempDir.appendingPathComponent("test-config-\(UUID().uuidString).json")

        let store = SettingsStore(configPath: configPath)

        // Add paths
        try await store.add(.localRepoPaths, value: "/path/one")
        try await store.add(.localRepoPaths, value: "/path/two")

        let paths = await store.get(.localRepoPaths)
        #expect(paths.contains("/path/one"))
        #expect(paths.contains("/path/two"))

        // Remove a path
        try await store.remove(.localRepoPaths, value: "/path/one")
        let updatedPaths = await store.get(.localRepoPaths)
        #expect(!updatedPaths.contains("/path/one"))
        #expect(updatedPaths.contains("/path/two"))

        // Cleanup
        try? FileManager.default.removeItem(at: configPath)
    }

    @Test("SettingsStore can reset to defaults")
    func reset() async throws {
        let tempDir = FileManager.default.temporaryDirectory
        let configPath = tempDir.appendingPathComponent("test-config-\(UUID().uuidString).json")

        let store = SettingsStore(configPath: configPath)

        // Modify settings
        try await store.set(.defaultFormat, value: "json")
        try await store.set(.defaultLimit, value: "50")

        // Reset
        try await store.reset()

        // Should be back to defaults
        let settings = await store.current()
        #expect(settings == Settings.default)

        // Cleanup
        try? FileManager.default.removeItem(at: configPath)
    }

    @Test("SettingsStore persists to disk")
    func persistence() async throws {
        let tempDir = FileManager.default.temporaryDirectory
        let configPath = tempDir.appendingPathComponent("test-config-\(UUID().uuidString).json")

        // Create store and set value
        let store1 = SettingsStore(configPath: configPath)
        try await store1.set(.defaultFormat, value: "csv")

        // Create new store with same path - should load persisted value
        let store2 = SettingsStore(configPath: configPath)
        let value = await store2.get(.defaultFormat)
        #expect(value == "csv")

        // Cleanup
        try? FileManager.default.removeItem(at: configPath)
    }
}
