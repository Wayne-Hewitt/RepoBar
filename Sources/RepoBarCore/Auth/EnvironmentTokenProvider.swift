import Foundation

/// Token provider that reads from environment variables.
/// Used on Windows as the primary authentication method.
///
/// Note: Uses @unchecked Sendable because this class has no mutable state
/// and ProcessInfo.processInfo.environment is thread-safe.
public final class EnvironmentTokenProvider: TokenProvider, @unchecked Sendable {
    public static let shared = EnvironmentTokenProvider()

    /// Environment variable name for the GitHub token.
    public static let tokenEnvVar = "GITHUB_TOKEN"

    private init() {}

    public func load() throws -> OAuthTokens? {
        guard let token = ProcessInfo.processInfo.environment[Self.tokenEnvVar],
              !token.isEmpty else {
            return nil
        }
        return OAuthTokens.fromPAT(token)
    }

    public func save(_ tokens: OAuthTokens) throws {
        // Environment variables are read-only at runtime.
        // Users must set GITHUB_TOKEN in their shell profile.
        throw TokenError.saveFailed("Environment variables cannot be modified at runtime. Set \(Self.tokenEnvVar) in your shell profile.")
    }

    public func delete() throws {
        throw TokenError.deleteFailed("Environment variables cannot be modified at runtime. Unset \(Self.tokenEnvVar) in your shell profile.")
    }
}
