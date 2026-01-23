import Foundation
#if os(Windows)
import WinSDK
#endif

/// File-based credential storage as a fallback for platforms without native credential APIs.
/// Stores credentials in a JSON file with basic encoding (not encrypted).
/// WARNING: This is less secure than platform-native credential storage.
public actor FileCredentialProvider: CredentialProvider {
    private let credentialsPath: URL
    private var credentials: [String: [String: String]] = [:] // [service: [account: token]]

    /// Initialize with default credentials path.
    public init() {
        self.credentialsPath = FileCredentialProvider.defaultCredentialsPath()
        self.credentials = [:]

        // Load existing credentials
        if let loaded = try? FileCredentialProvider.loadFromDisk(path: credentialsPath) {
            self.credentials = loaded
        }
    }

    /// Initialize with custom path (for testing).
    public init(credentialsPath: URL) {
        self.credentialsPath = credentialsPath
        self.credentials = [:]

        if let loaded = try? FileCredentialProvider.loadFromDisk(path: credentialsPath) {
            self.credentials = loaded
        }
    }

    public func store(service: String, account: String, token: String) async throws {
        if credentials[service] == nil {
            credentials[service] = [:]
        }
        credentials[service]?[account] = token
        try save()
    }

    public func retrieve(service: String, account: String) async throws -> String? {
        return credentials[service]?[account]
    }

    public func delete(service: String, account: String) async throws {
        credentials[service]?[account] = nil

        // Clean up empty service dictionaries
        if credentials[service]?.isEmpty == true {
            credentials[service] = nil
        }

        try save()
    }

    public func listAccounts(service: String) async throws -> [String] {
        return Array(credentials[service]?.keys ?? [:].keys)
    }

    // MARK: - Private

    private func save() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        do {
            let data = try encoder.encode(credentials)

            // Create directory if needed
            let directory = credentialsPath.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

            // Write with restricted permissions
            try data.write(to: credentialsPath, options: .atomic)

            #if os(Windows)
            // On Windows, use icacls to restrict file access to current user only
            // This provides equivalent protection to Unix 0o600 permissions
            restrictWindowsFilePermissions(credentialsPath)
            #else
            // Set file permissions on Unix
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: credentialsPath.path
            )
            #endif
        } catch {
            throw CredentialError.storeFailed(error.localizedDescription)
        }
    }

    private static func loadFromDisk(path: URL) throws -> [String: [String: String]] {
        let data = try Data(contentsOf: path)
        let decoder = JSONDecoder()
        return try decoder.decode([String: [String: String]].self, from: data)
    }

    private static func defaultCredentialsPath() -> URL {
        #if os(Windows)
        if let appData = ProcessInfo.processInfo.environment["APPDATA"] {
            return URL(fileURLWithPath: appData)
                .appendingPathComponent("repobar")
                .appendingPathComponent("credentials.json")
        }
        #endif

        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config")
            .appendingPathComponent("repobar")
            .appendingPathComponent("credentials.json")
    }

    #if os(Windows)
    /// Restrict Windows file permissions to current user only.
    /// Uses icacls command to set owner-only access.
    private func restrictWindowsFilePermissions(_ path: URL) {
        // Use icacls to:
        // 1. Disable inheritance (/inheritance:r)
        // 2. Grant full control to current user only
        let username = ProcessInfo.processInfo.environment["USERNAME"] ?? ""
        guard !username.isEmpty else { return }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "C:\\Windows\\System32\\icacls.exe")
        process.arguments = [
            path.path,
            "/inheritance:r",           // Remove inherited permissions
            "/grant:r",                 // Replace existing permissions
            "\(username):(F)"           // Full control for current user only
        ]

        // Run silently - we don't want to fail the save if this fails
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        try? process.run()
        process.waitUntilExit()
    }
    #endif
}
