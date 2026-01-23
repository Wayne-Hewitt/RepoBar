import ArgumentParser
import RepoBarCore
import Foundation

struct ConfigCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "config",
        abstract: "View and modify RepoBar configuration",
        subcommands: [
            ConfigList.self,
            ConfigGet.self,
            ConfigSet.self,
            ConfigUnset.self,
            ConfigAdd.self,
            ConfigRemove.self,
            ConfigReset.self,
            ConfigPath.self,
        ],
        defaultSubcommand: ConfigList.self
    )
}

// MARK: - config list

struct ConfigList: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list",
        abstract: "List all configuration settings"
    )

    @Flag(name: .long, help: "Output as JSON")
    var json: Bool = false

    func run() async throws {
        let store = SettingsStore.shared
        let settings = await store.current()

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? encoder.encode(settings),
               let jsonString = String(data: data, encoding: .utf8) {
                print(jsonString)
            }
            return
        }

        print(Terminal.bold("RepoBar Configuration"))
        print("")

        var table = TableFormatter(columns: [
            .init(header: "Setting", minWidth: 20),
            .init(header: "Value", minWidth: 30),
            .init(header: "Type"),
        ])

        for key in SettingKey.allCases {
            let value = await store.get(key)
            let displayValue = value.isEmpty ? Terminal.dim("(not set)") : value
            table.addRow([key.rawValue, displayValue, Terminal.dim(key.valueType)])
        }

        print(table.render())
        print("")
        print(Terminal.dim("Config file: \(await store.getConfigPath().path)"))
    }
}

// MARK: - config get

struct ConfigGet: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "get",
        abstract: "Get a configuration value"
    )

    @Argument(help: "Setting name (use 'config list' to see available settings)")
    var key: String

    func run() async throws {
        guard let settingKey = SettingKey(rawValue: key) else {
            throw SettingsStore.SettingsError.unknownKey(key)
        }

        let value = await SettingsStore.shared.get(settingKey)
        if value.isEmpty {
            print(Terminal.dim("(not set)"))
        } else {
            print(value)
        }
    }
}

// MARK: - config set

struct ConfigSet: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "set",
        abstract: "Set a configuration value"
    )

    @Argument(help: "Setting name")
    var key: String

    @Argument(help: "Value to set")
    var value: String

    func run() async throws {
        guard let settingKey = SettingKey(rawValue: key) else {
            throw SettingsStore.SettingsError.unknownKey(key)
        }

        try await SettingsStore.shared.set(settingKey, value: value)
        print(Terminal.success("Set \(key) = \(value)"))
    }
}

// MARK: - config unset

struct ConfigUnset: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "unset",
        abstract: "Reset a configuration value to its default"
    )

    @Argument(help: "Setting name")
    var key: String

    func run() async throws {
        guard let settingKey = SettingKey(rawValue: key) else {
            throw SettingsStore.SettingsError.unknownKey(key)
        }

        try await SettingsStore.shared.unset(settingKey)
        print(Terminal.success("Reset \(key) to default"))
    }
}

// MARK: - config add

struct ConfigAdd: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "add",
        abstract: "Add a value to an array setting"
    )

    @Argument(help: "Setting name (local_repo_paths or default_filters)")
    var key: String

    @Argument(help: "Value to add")
    var value: String

    func run() async throws {
        guard let settingKey = SettingKey(rawValue: key) else {
            throw SettingsStore.SettingsError.unknownKey(key)
        }

        try await SettingsStore.shared.add(settingKey, value: value)
        print(Terminal.success("Added '\(value)' to \(key)"))
    }
}

// MARK: - config remove

struct ConfigRemove: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "remove",
        abstract: "Remove a value from an array setting"
    )

    @Argument(help: "Setting name (local_repo_paths or default_filters)")
    var key: String

    @Argument(help: "Value to remove")
    var value: String

    func run() async throws {
        guard let settingKey = SettingKey(rawValue: key) else {
            throw SettingsStore.SettingsError.unknownKey(key)
        }

        try await SettingsStore.shared.remove(settingKey, value: value)
        print(Terminal.success("Removed '\(value)' from \(key)"))
    }
}

// MARK: - config reset

struct ConfigReset: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "reset",
        abstract: "Reset all settings to defaults"
    )

    @Flag(name: .shortAndLong, help: "Skip confirmation prompt")
    var force: Bool = false

    func run() async throws {
        if !force {
            print(Terminal.warning("This will reset all settings to defaults."))
            print("Use --force to confirm.")
            return
        }

        try await SettingsStore.shared.reset()
        print(Terminal.success("All settings reset to defaults"))
    }
}

// MARK: - config path

struct ConfigPath: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "path",
        abstract: "Show the config file path"
    )

    func run() async throws {
        let path = await SettingsStore.shared.getConfigPath()
        print(path.path)
    }
}
