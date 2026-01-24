import Foundation

/// User-configurable settings for RepoBar.
public struct Settings: Codable, Sendable, Equatable {
    /// GitHub API host (default: api.github.com)
    public var apiHost: String

    /// Default output format for commands
    public var defaultFormat: String

    /// Whether to show colors in output
    public var colorEnabled: Bool

    /// Default number of items to display
    public var defaultLimit: Int

    /// Paths to scan for local repositories
    public var localRepoPaths: [String]

    /// Repository filters (e.g., ["owner:myorg", "language:swift"])
    public var defaultFilters: [String]

    /// Maximum depth when scanning for repositories
    public var maxScanDepth: Int

    /// GitHub Enterprise host (optional, for --host flag)
    public var enterpriseHost: String?

    public init(
        apiHost: String = "api.github.com",
        defaultFormat: String = "table",
        colorEnabled: Bool = true,
        defaultLimit: Int = 10,
        localRepoPaths: [String] = [],
        defaultFilters: [String] = [],
        maxScanDepth: Int = 3,
        enterpriseHost: String? = nil
    ) {
        self.apiHost = apiHost
        self.defaultFormat = defaultFormat
        self.colorEnabled = colorEnabled
        self.defaultLimit = defaultLimit
        self.localRepoPaths = localRepoPaths
        self.defaultFilters = defaultFilters
        self.maxScanDepth = maxScanDepth
        self.enterpriseHost = enterpriseHost
    }

    /// Default settings.
    public static let `default` = Settings()
}

// MARK: - Setting Keys

/// Keys for individual settings (used with config command).
public enum SettingKey: String, CaseIterable, Sendable {
    case apiHost = "api_host"
    case defaultFormat = "default_format"
    case colorEnabled = "color_enabled"
    case defaultLimit = "default_limit"
    case localRepoPaths = "local_repo_paths"
    case defaultFilters = "default_filters"
    case maxScanDepth = "max_scan_depth"
    case enterpriseHost = "enterprise_host"

    /// Human-readable description.
    public var description: String {
        switch self {
        case .apiHost: return "GitHub API host"
        case .defaultFormat: return "Default output format (table, json, csv, plain)"
        case .colorEnabled: return "Enable colored output"
        case .defaultLimit: return "Default number of items to show"
        case .localRepoPaths: return "Paths to scan for local repositories"
        case .defaultFilters: return "Default repository filters"
        case .maxScanDepth: return "Maximum depth for repository scanning"
        case .enterpriseHost: return "GitHub Enterprise host"
        }
    }

    /// Type of value expected.
    public var valueType: String {
        switch self {
        case .apiHost, .defaultFormat, .enterpriseHost:
            return "string"
        case .colorEnabled:
            return "boolean"
        case .defaultLimit, .maxScanDepth:
            return "integer"
        case .localRepoPaths, .defaultFilters:
            return "array"
        }
    }
}
