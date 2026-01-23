import Foundation

/// OAuth tokens returned from GitHub authentication.
public struct OAuthTokens: Sendable, Codable, Equatable {
    public let accessToken: String
    public let refreshToken: String?
    public let expiresAt: Date?

    public init(accessToken: String, refreshToken: String? = nil, expiresAt: Date? = nil) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
    }

    /// Creates tokens from a Personal Access Token (no refresh/expiry).
    public static func fromPAT(_ token: String) -> OAuthTokens {
        OAuthTokens(accessToken: token, refreshToken: nil, expiresAt: nil)
    }
}

/// Protocol for token storage backends.
public protocol TokenProvider: Sendable {
    func load() throws -> OAuthTokens?
    func save(_ tokens: OAuthTokens) throws
    func delete() throws
}

/// Errors that can occur during token operations.
public enum TokenError: Error, LocalizedError, Sendable {
    case notFound
    case saveFailed(String)
    case deleteFailed(String)
    case invalidToken

    public var errorDescription: String? {
        switch self {
        case .notFound:
            return "No token found"
        case .saveFailed(let reason):
            return "Failed to save token: \(reason)"
        case .deleteFailed(let reason):
            return "Failed to delete token: \(reason)"
        case .invalidToken:
            return "Invalid token format"
        }
    }
}
