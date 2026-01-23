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
