import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Manages authentication state and credential storage.
/// Supports multiple GitHub hosts and accounts.
public actor AuthManager {
    /// Shared singleton instance.
    public static let shared = AuthManager()

    private let credentialProvider: any CredentialProvider
    private let environmentProvider: EnvironmentTokenProvider

    /// Authentication status.
    public enum AuthStatus: Sendable, Equatable {
        case authenticated(host: String, account: String)
        case tokenFromEnvironment
        case notAuthenticated
    }

    /// Initialize with default providers.
    public init() {
        #if os(Windows)
        self.credentialProvider = WindowsCredentialProvider()
        #else
        // Fall back to file-based storage on non-Windows platforms
        // In a full implementation, macOS would use Keychain
        self.credentialProvider = FileCredentialProvider()
        #endif
        self.environmentProvider = EnvironmentTokenProvider()
    }

    /// Initialize with custom credential provider (for testing).
    public init(credentialProvider: any CredentialProvider) {
        self.credentialProvider = credentialProvider
        self.environmentProvider = EnvironmentTokenProvider()
    }

    // MARK: - Token Access

    /// Get the current access token, checking environment first, then stored credentials.
    public func getToken(for host: String = "github.com") async throws -> String? {
        // Environment variable takes precedence
        if let envToken = try environmentProvider.load()?.accessToken {
            return envToken
        }

        // Check stored credentials
        let service = CredentialService.service(for: host)
        return try await credentialProvider.retrieve(
            service: service,
            account: CredentialService.defaultAccount
        )
    }

    /// Get the current authentication status.
    public func status(for host: String = "github.com") async -> AuthStatus {
        // Check environment first
        if (try? environmentProvider.load()?.accessToken) != nil {
            return .tokenFromEnvironment
        }

        // Check stored credentials
        let service = CredentialService.service(for: host)
        if let _ = try? await credentialProvider.retrieve(
            service: service,
            account: CredentialService.defaultAccount
        ) {
            return .authenticated(host: host, account: CredentialService.defaultAccount)
        }

        return .notAuthenticated
    }

    // MARK: - Login / Logout

    /// Store a token for a given host.
    public func login(token: String, host: String = "github.com", account: String? = nil) async throws {
        let service = CredentialService.service(for: host)
        let accountName = account ?? CredentialService.defaultAccount

        try await credentialProvider.store(
            service: service,
            account: accountName,
            token: token
        )
    }

    /// Remove stored credentials for a host.
    public func logout(host: String = "github.com", account: String? = nil) async throws {
        let service = CredentialService.service(for: host)
        let accountName = account ?? CredentialService.defaultAccount

        try await credentialProvider.delete(
            service: service,
            account: accountName
        )
    }

    /// Remove all stored credentials for a host.
    public func logoutAll(host: String = "github.com") async throws {
        let service = CredentialService.service(for: host)
        let accounts = try await credentialProvider.listAccounts(service: service)

        for account in accounts {
            try await credentialProvider.delete(service: service, account: account)
        }
    }

    // MARK: - Account Management

    /// List all authenticated hosts.
    public func listHosts() async throws -> [String] {
        // This is a simplified implementation
        // A full implementation would enumerate stored credentials
        var hosts: [String] = []

        // Check default host
        let defaultService = CredentialService.service(for: "github.com")
        if let _ = try? await credentialProvider.retrieve(
            service: defaultService,
            account: CredentialService.defaultAccount
        ) {
            hosts.append("github.com")
        }

        return hosts
    }

    /// List all accounts for a host.
    public func listAccounts(for host: String = "github.com") async throws -> [String] {
        let service = CredentialService.service(for: host)
        return try await credentialProvider.listAccounts(service: service)
    }

    // MARK: - Token Validation

    /// Validate a token by making a test API call.
    public func validateToken(_ token: String, host: String = "github.com") async -> Bool {
        let apiHost = host == "github.com"
            ? URL(string: "https://api.github.com")!
            : URL(string: "https://\(host)/api/v3")!

        var request = URLRequest(url: apiHost.appendingPathComponent("/user"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                return httpResponse.statusCode == 200
            }
        } catch {
            // Token is invalid or network error
        }

        return false
    }
}
