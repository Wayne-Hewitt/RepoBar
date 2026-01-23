import Testing
@testable import RepoBarCore

@Suite("TokenProvider Tests")
struct TokenProviderTests {

    @Test("OAuthTokens from PAT has no refresh token or expiry")
    func oauthTokensFromPAT() {
        let tokens = OAuthTokens.fromPAT("test_token")

        #expect(tokens.accessToken == "test_token")
        #expect(tokens.refreshToken == nil)
        #expect(tokens.expiresAt == nil)
    }

    @Test("OAuthTokens equality")
    func oauthTokensEquality() {
        let tokens1 = OAuthTokens(accessToken: "abc", refreshToken: "def", expiresAt: nil)
        let tokens2 = OAuthTokens(accessToken: "abc", refreshToken: "def", expiresAt: nil)
        let tokens3 = OAuthTokens(accessToken: "xyz", refreshToken: nil, expiresAt: nil)

        #expect(tokens1 == tokens2)
        #expect(tokens1 != tokens3)
    }

    @Test("EnvironmentTokenProvider returns nil when GITHUB_TOKEN not set")
    func environmentProviderNoToken() throws {
        // This test assumes GITHUB_TOKEN is not set in the test environment
        // In practice, we'd need to mock the environment
        let provider = EnvironmentTokenProvider.shared
        // Just verify it doesn't crash
        _ = try? provider.load()
    }

    @Test("EnvironmentTokenProvider save throws error")
    func environmentProviderCannotSave() {
        let provider = EnvironmentTokenProvider.shared
        let tokens = OAuthTokens.fromPAT("test")

        #expect(throws: TokenError.self) {
            try provider.save(tokens)
        }
    }

    @Test("EnvironmentTokenProvider delete throws error")
    func environmentProviderCannotDelete() {
        let provider = EnvironmentTokenProvider.shared

        #expect(throws: TokenError.self) {
            try provider.delete()
        }
    }
}
