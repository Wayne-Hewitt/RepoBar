import Testing
import Foundation
@testable import RepoBarCore

/// Tests for GitHubClient using mocked HTTP responses.
@Suite("GitHubClient Tests")
struct GitHubClientTests {

    /// Mock token provider for testing.
    actor MockTokenStore {
        private var token: String?

        init(token: String? = "test-token") {
            self.token = token
        }

        func accessToken() async -> String? {
            return token
        }

        func setToken(_ newToken: String?) {
            token = newToken
        }
    }

    // Note: These tests demonstrate the test structure.
    // Full integration tests would require setting up a mock URLSession.

    @Test("RepositoryIdentifier parses valid format")
    func repositoryIdentifierValid() throws {
        let id = try RepositoryIdentifier("owner/repo")
        #expect(id.owner == "owner")
        #expect(id.name == "repo")
    }

    @Test("RepositoryIdentifier handles complex names")
    func repositoryIdentifierComplex() throws {
        let id = try RepositoryIdentifier("my-org/my-repo-name")
        #expect(id.owner == "my-org")
        #expect(id.name == "my-repo-name")
    }

    @Test("RepositoryIdentifier rejects invalid format")
    func repositoryIdentifierInvalid() {
        #expect(throws: (any Error).self) {
            _ = try RepositoryIdentifier("invalid")
        }

        #expect(throws: (any Error).self) {
            _ = try RepositoryIdentifier("too/many/slashes")
        }

        #expect(throws: (any Error).self) {
            _ = try RepositoryIdentifier("")
        }
    }

    @Test("RepositoryIdentifier full name format")
    func repositoryIdentifierFullName() throws {
        let id = try RepositoryIdentifier("apple/swift")
        #expect(id.fullName == "apple/swift")
    }
}

@Suite("Rate Limit Status Tests")
struct RateLimitStatusTests {

    @Test("RateLimitStatus calculates percent used correctly")
    func percentUsed() {
        let status = RateLimitStatus(remaining: 4000, total: 5000, resetAt: nil)
        #expect(status.percentUsed == 20.0)
    }

    @Test("RateLimitStatus identifies low limits")
    func isLow() {
        let lowStatus = RateLimitStatus(remaining: 50, total: 5000, resetAt: nil)
        let okStatus = RateLimitStatus(remaining: 500, total: 5000, resetAt: nil)

        #expect(lowStatus.isLow == true)
        #expect(okStatus.isLow == false)
    }

    @Test("RateLimitStatus handles nil values")
    func nilValues() {
        let status = RateLimitStatus(remaining: nil, total: nil, resetAt: nil)
        #expect(status.percentUsed == nil)
        #expect(status.isLow == false)
    }
}

@Suite("GitHub Error Tests")
struct GitHubErrorTests {

    @Test("GitHubError has descriptive messages")
    func errorDescriptions() {
        #expect(GitHubError.unauthorized.errorDescription?.contains("GITHUB_TOKEN") == true)
        #expect(GitHubError.notFound.errorDescription?.contains("not found") == true)
        #expect(GitHubError.forbidden.errorDescription?.contains("forbidden") == true)
        #expect(GitHubError.httpError(statusCode: 500).errorDescription?.contains("500") == true)
    }

    @Test("Rate limit error includes reset time")
    func rateLimitError() {
        let resetDate = Date(timeIntervalSince1970: 1700000000)
        let error = GitHubError.rateLimited(resetAt: resetDate)
        #expect(error.errorDescription?.contains("Rate limited") == true)
    }
}

@Suite("Sort Types Tests")
struct SortTypesTests {

    @Test("RepoSort raw values are correct")
    func repoSortRawValues() {
        #expect(RepoSort.created.rawValue == "created")
        #expect(RepoSort.updated.rawValue == "updated")
        #expect(RepoSort.pushed.rawValue == "pushed")
        #expect(RepoSort.fullName.rawValue == "full_name")
    }

    @Test("IssueState raw values are correct")
    func issueStateRawValues() {
        #expect(IssueState.open.rawValue == "open")
        #expect(IssueState.closed.rawValue == "closed")
        #expect(IssueState.all.rawValue == "all")
    }

    @Test("PullRequestState raw values are correct")
    func pullRequestStateRawValues() {
        #expect(PullRequestState.open.rawValue == "open")
        #expect(PullRequestState.closed.rawValue == "closed")
        #expect(PullRequestState.all.rawValue == "all")
    }

    @Test("SortDirection raw values are correct")
    func sortDirectionRawValues() {
        #expect(SortDirection.asc.rawValue == "asc")
        #expect(SortDirection.desc.rawValue == "desc")
    }
}

@Suite("Pagination Info Tests")
struct PaginationInfoTests {

    @Test("PaginationInfo parses Link header")
    func parseLinkHeader() {
        let linkHeader = """
        <https://api.github.com/repos?page=2>; rel="next", \
        <https://api.github.com/repos?page=5>; rel="last", \
        <https://api.github.com/repos?page=1>; rel="first"
        """

        let info = PaginationInfo.parse(linkHeader: linkHeader)

        #expect(info.nextPage == 2)
        #expect(info.lastPage == 5)
        #expect(info.hasNextPage == true)
    }

    @Test("PaginationInfo handles missing Link header")
    func noLinkHeader() {
        let info = PaginationInfo.parse(linkHeader: nil)

        #expect(info.nextPage == nil)
        #expect(info.lastPage == nil)
        #expect(info.hasNextPage == false)
    }

    @Test("PaginationInfo handles last page")
    func lastPage() {
        let linkHeader = """
        <https://api.github.com/repos?page=1>; rel="first", \
        <https://api.github.com/repos?page=4>; rel="prev"
        """

        let info = PaginationInfo.parse(linkHeader: linkHeader)

        #expect(info.nextPage == nil)
        #expect(info.hasNextPage == false)
    }
}

@Suite("Retry Policy Tests")
struct RetryPolicyTests {

    @Test("Default retry policy has correct values")
    func defaultPolicy() {
        let policy = RetryPolicy.default
        #expect(policy.maxRetries == 3)
        #expect(policy.baseDelay == 1.0)
        #expect(policy.maxDelay == 30.0)
        #expect(policy.multiplier == 2.0)
        #expect(policy.jitter == true)
    }

    @Test("None policy has zero retries")
    func nonePolicy() {
        let policy = RetryPolicy.none
        #expect(policy.maxRetries == 0)
    }

    @Test("Delay increases exponentially")
    func exponentialDelay() {
        let policy = RetryPolicy(
            maxRetries: 5,
            baseDelay: 1.0,
            maxDelay: 100.0,
            multiplier: 2.0,
            jitter: false
        )

        #expect(policy.delay(forAttempt: 0) == 0)
        #expect(policy.delay(forAttempt: 1) == 1.0)
        #expect(policy.delay(forAttempt: 2) == 2.0)
        #expect(policy.delay(forAttempt: 3) == 4.0)
        #expect(policy.delay(forAttempt: 4) == 8.0)
    }

    @Test("Delay respects maximum")
    func maxDelay() {
        let policy = RetryPolicy(
            maxRetries: 10,
            baseDelay: 1.0,
            maxDelay: 5.0,
            multiplier: 2.0,
            jitter: false
        )

        #expect(policy.delay(forAttempt: 10) == 5.0)
    }

    @Test("Should retry on server errors")
    func retryOnServerError() {
        let policy = RetryPolicy.default

        #expect(policy.shouldRetry(statusCode: 500, attempt: 0) == true)
        #expect(policy.shouldRetry(statusCode: 502, attempt: 0) == true)
        #expect(policy.shouldRetry(statusCode: 503, attempt: 0) == true)
        #expect(policy.shouldRetry(statusCode: 504, attempt: 0) == true)
        #expect(policy.shouldRetry(statusCode: 429, attempt: 0) == true)
    }

    @Test("Should not retry on client errors")
    func noRetryOnClientError() {
        let policy = RetryPolicy.default

        #expect(policy.shouldRetry(statusCode: 400, attempt: 0) == false)
        #expect(policy.shouldRetry(statusCode: 401, attempt: 0) == false)
        #expect(policy.shouldRetry(statusCode: 403, attempt: 0) == false)
        #expect(policy.shouldRetry(statusCode: 404, attempt: 0) == false)
    }

    @Test("Should not retry after max attempts")
    func noRetryAfterMax() {
        let policy = RetryPolicy.default

        #expect(policy.shouldRetry(statusCode: 500, attempt: 3) == false)
        #expect(policy.shouldRetry(statusCode: 500, attempt: 10) == false)
    }
}

@Suite("Response Cache Tests")
struct ResponseCacheTests {

    @Test("Cache stores and retrieves data")
    func storeAndRetrieve() async {
        let cache = ResponseCache(maxEntries: 10, maxAge: 60)
        let url = URL(string: "https://api.github.com/test")!
        let data = "test data".data(using: .utf8)!
        let etag = "W/\"abc123\""

        await cache.set(data: data, etag: etag, for: url)

        let cached = await cache.get(for: url)
        #expect(cached?.data == data)
        #expect(cached?.etag == etag)
    }

    @Test("Cache returns nil for missing entries")
    func missingEntry() async {
        let cache = ResponseCache()
        let url = URL(string: "https://api.github.com/missing")!

        let cached = await cache.get(for: url)
        #expect(cached == nil)
    }

    @Test("Cache returns etag even for expired entries")
    func etagForExpired() async {
        let cache = ResponseCache(maxEntries: 10, maxAge: 0) // Immediate expiry
        let url = URL(string: "https://api.github.com/test")!
        let data = "test".data(using: .utf8)!
        let etag = "W/\"xyz\""

        await cache.set(data: data, etag: etag, for: url)

        // Data should be nil (expired), but etag should still be available
        let cachedEtag = await cache.etag(for: url)
        #expect(cachedEtag == etag)
    }

    @Test("Cache respects max entries with LRU eviction")
    func lruEviction() async {
        let cache = ResponseCache(maxEntries: 2, maxAge: 60)

        let url1 = URL(string: "https://api.github.com/1")!
        let url2 = URL(string: "https://api.github.com/2")!
        let url3 = URL(string: "https://api.github.com/3")!

        await cache.set(data: Data(), etag: "1", for: url1)
        await cache.set(data: Data(), etag: "2", for: url2)
        await cache.set(data: Data(), etag: "3", for: url3)

        // url1 should be evicted (LRU)
        let cached1 = await cache.get(for: url1)
        let cached2 = await cache.get(for: url2)
        let cached3 = await cache.get(for: url3)

        #expect(cached1 == nil)
        #expect(cached2 != nil)
        #expect(cached3 != nil)
    }

    @Test("Cache clear removes all entries")
    func clearCache() async {
        let cache = ResponseCache()
        let url = URL(string: "https://api.github.com/test")!

        await cache.set(data: Data(), etag: "test", for: url)
        await cache.clear()

        let cached = await cache.get(for: url)
        #expect(cached == nil)
    }

    @Test("Cache stats reports correctly")
    func cacheStats() async {
        let cache = ResponseCache(maxEntries: 100, maxAge: 300)

        await cache.set(data: Data(), etag: "1", for: URL(string: "https://test/1")!)
        await cache.set(data: Data(), etag: "2", for: URL(string: "https://test/2")!)

        let stats = await cache.stats()
        #expect(stats.entryCount == 2)
        #expect(stats.maxEntries == 100)
        #expect(stats.utilizationPercent == 2.0)
    }
}
