import Foundation

/// Central token storage that delegates to platform-specific providers.
public actor TokenStore {
    public static let shared = TokenStore()

    private let provider: TokenProvider

    public init(provider: TokenProvider = EnvironmentTokenProvider.shared) {
        self.provider = provider
    }

    /// Load stored tokens.
    public func load() throws -> OAuthTokens? {
        try provider.load()
    }

    /// Save tokens to storage.
    public func save(_ tokens: OAuthTokens) throws {
        try provider.save(tokens)
    }

    /// Delete stored tokens.
    public func delete() throws {
        try provider.delete()
    }

    /// Check if a valid token is available.
    public func hasToken() -> Bool {
        do {
            return try load() != nil
        } catch {
            return false
        }
    }

    /// Get the access token string, or nil if not available.
    public func accessToken() -> String? {
        try? load()?.accessToken
    }
}
