import Foundation

/// Protocol for credential storage backends.
/// Implementations can use system keychains, credential managers, or file-based storage.
public protocol CredentialProvider: Sendable {
    /// Store a credential for the given service and account.
    func store(service: String, account: String, token: String) async throws

    /// Retrieve a credential for the given service and account.
    func retrieve(service: String, account: String) async throws -> String?

    /// Delete a credential for the given service and account.
    func delete(service: String, account: String) async throws

    /// List all accounts for a given service.
    func listAccounts(service: String) async throws -> [String]
}

/// Errors from credential operations.
public enum CredentialError: Error, LocalizedError, Sendable {
    case storeFailed(String)
    case retrieveFailed(String)
    case deleteFailed(String)
    case notFound
    case unsupportedPlatform
    case invalidData

    public var errorDescription: String? {
        switch self {
        case .storeFailed(let reason):
            return "Failed to store credential: \(reason)"
        case .retrieveFailed(let reason):
            return "Failed to retrieve credential: \(reason)"
        case .deleteFailed(let reason):
            return "Failed to delete credential: \(reason)"
        case .notFound:
            return "Credential not found"
        case .unsupportedPlatform:
            return "Credential storage not supported on this platform"
        case .invalidData:
            return "Invalid credential data"
        }
    }
}

/// Service identifiers for RepoBar credentials.
public enum CredentialService {
    /// Default service identifier.
    public static let defaultService = "com.repobar"

    /// Service identifier for a specific GitHub host.
    public static func service(for host: String) -> String {
        "com.repobar.\(host)"
    }

    /// Default account name for single-account use.
    public static let defaultAccount = "github-token"
}
