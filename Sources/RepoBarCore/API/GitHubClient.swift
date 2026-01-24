import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Logging

/// Lightweight GitHub REST API client.
public actor GitHubClient {
    public static let shared = GitHubClient()

    private let logger = Logger(label: "com.repobar.github")
    private let tokenStore: TokenStore
    private var apiHost: URL
    private let cache: ResponseCache
    private let retryPolicy: RetryPolicy

    // Rate limit tracking
    private var rateLimitRemaining: Int?
    private var rateLimitTotal: Int?
    private var rateLimitReset: Date?

    public init(
        tokenStore: TokenStore = .shared,
        apiHost: URL = URL(string: "https://api.github.com")!,
        cache: ResponseCache = .shared,
        retryPolicy: RetryPolicy = .default
    ) {
        self.tokenStore = tokenStore
        self.apiHost = apiHost
        self.cache = cache
        self.retryPolicy = retryPolicy
    }

    /// Create a client configured from user settings.
    public static func fromSettings() async -> GitHubClient {
        let settings = await SettingsStore.shared.current()
        let host = URL(string: "https://\(settings.apiHost)") ?? URL(string: "https://api.github.com")!
        return GitHubClient(apiHost: host)
    }

    // MARK: - Configuration

    public func setAPIHost(_ host: URL) {
        guard host.scheme?.lowercased() == "https",
              host.host != nil else {
            logger.warning("Rejected invalid API host: \(host)")
            return
        }
        self.apiHost = host
        logger.info("API host set to \(host)")
    }

    // MARK: - Rate Limit Info

    /// Get current rate limit status.
    public func rateLimitStatus() -> RateLimitStatus {
        RateLimitStatus(
            remaining: rateLimitRemaining,
            total: rateLimitTotal,
            resetAt: rateLimitReset
        )
    }

    // MARK: - Cache Management

    /// Get cache statistics.
    public func cacheStats() async -> CacheStats {
        await cache.stats()
    }

    /// Clear the response cache.
    public func clearCache() async {
        await cache.clear()
        logger.info("Response cache cleared")
    }

    // MARK: - User API

    /// Fetch the authenticated user's profile.
    public func currentUser() async throws -> User {
        try await request(endpoint: "/user")
    }

    // MARK: - Repository API

    /// Fetch repositories for the authenticated user.
    public func repositories(
        sort: RepoSort = .pushed,
        direction: SortDirection = .desc,
        perPage: Int = 30,
        page: Int = 1
    ) async throws -> [Repository] {
        let (repos, _): ([Repository], PaginationInfo) = try await requestWithPagination(
            endpoint: "/user/repos",
            queryItems: [
                URLQueryItem(name: "sort", value: sort.rawValue),
                URLQueryItem(name: "direction", value: direction.rawValue),
                URLQueryItem(name: "per_page", value: String(min(perPage, 100))),
                URLQueryItem(name: "page", value: String(page)),
            ]
        )
        return repos
    }

    /// Fetch repositories with pagination info.
    public func repositoriesPaginated(
        sort: RepoSort = .pushed,
        direction: SortDirection = .desc,
        perPage: Int = 30,
        page: Int = 1
    ) async throws -> PaginatedResponse<Repository> {
        let (repos, pagination): ([Repository], PaginationInfo) = try await requestWithPagination(
            endpoint: "/user/repos",
            queryItems: [
                URLQueryItem(name: "sort", value: sort.rawValue),
                URLQueryItem(name: "direction", value: direction.rawValue),
                URLQueryItem(name: "per_page", value: String(min(perPage, 100))),
                URLQueryItem(name: "page", value: String(page)),
            ]
        )
        return PaginatedResponse(items: repos, pagination: pagination)
    }

    /// Fetch a specific repository.
    public func repository(owner: String, name: String) async throws -> Repository {
        try validateOwnerAndName(owner: owner, name: name)
        return try await request(endpoint: "/repos/\(owner)/\(name)")
    }

    // MARK: - Issues API

    /// Fetch issues for a repository.
    public func issues(
        owner: String,
        name: String,
        state: IssueState = .open,
        sort: IssueSort = .created,
        direction: SortDirection = .desc,
        perPage: Int = 30,
        page: Int = 1
    ) async throws -> [Issue] {
        let response = try await issuesPaginated(
            owner: owner, name: name, state: state, sort: sort,
            direction: direction, perPage: perPage, page: page
        )
        return response.items
    }

    /// Fetch issues with pagination info.
    public func issuesPaginated(
        owner: String,
        name: String,
        state: IssueState = .open,
        sort: IssueSort = .created,
        direction: SortDirection = .desc,
        perPage: Int = 30,
        page: Int = 1
    ) async throws -> PaginatedResponse<Issue> {
        try validateOwnerAndName(owner: owner, name: name)

        let queryItems = [
            URLQueryItem(name: "state", value: state.rawValue),
            URLQueryItem(name: "sort", value: sort.rawValue),
            URLQueryItem(name: "direction", value: direction.rawValue),
            URLQueryItem(name: "per_page", value: String(max(1, min(perPage, 100)))),
            URLQueryItem(name: "page", value: String(max(1, page))),
        ]

        let (issues, pagination): ([Issue], PaginationInfo) = try await requestWithPagination(
            endpoint: "/repos/\(owner)/\(name)/issues",
            queryItems: queryItems
        )
        return PaginatedResponse(items: issues, pagination: pagination)
    }

    // MARK: - Pull Requests API

    /// Fetch pull requests for a repository.
    public func pullRequests(
        owner: String,
        name: String,
        state: PullRequestState = .open,
        sort: PullRequestSort = .created,
        direction: SortDirection = .desc,
        perPage: Int = 30,
        page: Int = 1
    ) async throws -> [PullRequest] {
        let response = try await pullRequestsPaginated(
            owner: owner, name: name, state: state, sort: sort,
            direction: direction, perPage: perPage, page: page
        )
        return response.items
    }

    /// Fetch pull requests with pagination info.
    public func pullRequestsPaginated(
        owner: String,
        name: String,
        state: PullRequestState = .open,
        sort: PullRequestSort = .created,
        direction: SortDirection = .desc,
        perPage: Int = 30,
        page: Int = 1
    ) async throws -> PaginatedResponse<PullRequest> {
        try validateOwnerAndName(owner: owner, name: name)

        let queryItems = [
            URLQueryItem(name: "state", value: state.rawValue),
            URLQueryItem(name: "sort", value: sort.rawValue),
            URLQueryItem(name: "direction", value: direction.rawValue),
            URLQueryItem(name: "per_page", value: String(max(1, min(perPage, 100)))),
            URLQueryItem(name: "page", value: String(max(1, page))),
        ]

        let (prs, pagination): ([PullRequest], PaginationInfo) = try await requestWithPagination(
            endpoint: "/repos/\(owner)/\(name)/pulls",
            queryItems: queryItems
        )
        return PaginatedResponse(items: prs, pagination: pagination)
    }

    // MARK: - Releases API

    /// Fetch releases for a repository.
    public func releases(
        owner: String,
        name: String,
        perPage: Int = 30,
        page: Int = 1
    ) async throws -> [Release] {
        let response = try await releasesPaginated(
            owner: owner, name: name, perPage: perPage, page: page
        )
        return response.items
    }

    /// Fetch releases with pagination info.
    public func releasesPaginated(
        owner: String,
        name: String,
        perPage: Int = 30,
        page: Int = 1
    ) async throws -> PaginatedResponse<Release> {
        try validateOwnerAndName(owner: owner, name: name)

        let (releases, pagination): ([Release], PaginationInfo) = try await requestWithPagination(
            endpoint: "/repos/\(owner)/\(name)/releases",
            queryItems: [
                URLQueryItem(name: "per_page", value: String(max(1, min(perPage, 100)))),
                URLQueryItem(name: "page", value: String(max(1, page))),
            ]
        )
        return PaginatedResponse(items: releases, pagination: pagination)
    }

    /// Fetch the latest release for a repository.
    public func latestRelease(owner: String, name: String) async throws -> Release? {
        try validateOwnerAndName(owner: owner, name: name)
        do {
            return try await request(endpoint: "/repos/\(owner)/\(name)/releases/latest")
        } catch GitHubError.notFound {
            return nil
        }
    }

    // MARK: - Internal Helpers

    private func validateOwnerAndName(owner: String, name: String) throws {
        guard !owner.isEmpty, !name.isEmpty,
              !owner.contains("/"), !name.contains("/") else {
            throw GitHubError.invalidRequest("Invalid owner or repository name")
        }
    }

    private func request<T: Decodable>(endpoint: String) async throws -> T {
        let url = apiHost.appendingPathComponent(endpoint)
        return try await request(url: url)
    }

    private func requestWithPagination<T: Decodable>(
        endpoint: String,
        queryItems: [URLQueryItem]
    ) async throws -> (T, PaginationInfo) {
        guard var components = URLComponents(string: "\(apiHost)\(endpoint)") else {
            throw GitHubError.malformedURL
        }
        components.queryItems = queryItems
        guard let url = components.url else {
            throw GitHubError.malformedURL
        }
        return try await requestWithPagination(url: url)
    }

    private func request<T: Decodable>(url: URL) async throws -> T {
        let (result, _): (T, PaginationInfo) = try await requestWithPagination(url: url)
        return result
    }

    private func requestWithPagination<T: Decodable>(url: URL) async throws -> (T, PaginationInfo) {
        guard let token = await tokenStore.accessToken() else {
            throw GitHubError.unauthorized
        }

        var attempt = 0
        var lastError: Error?

        while attempt <= retryPolicy.maxRetries {
            if attempt > 0 {
                let delay = retryPolicy.delay(forAttempt: attempt)
                logger.info("Retry attempt \(attempt) after \(String(format: "%.1f", delay))s delay")
                try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }

            do {
                let result: (T, PaginationInfo) = try await executeRequest(url: url, token: token)
                return result
            } catch {
                lastError = error

                // Check if we should retry
                if retryPolicy.shouldRetry(error: error, attempt: attempt) {
                    attempt += 1
                    continue
                }

                // Not retryable, throw immediately
                throw error
            }
        }

        // Exhausted retries
        throw lastError ?? GitHubError.networkError("Request failed after \(retryPolicy.maxRetries) retries")
    }

    private func executeRequest<T: Decodable>(url: URL, token: String) async throws -> (T, PaginationInfo) {
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")

        // Add ETag for conditional request if we have a cached version
        if let cachedEtag = await cache.etag(for: url) {
            request.setValue(cachedEtag, forHTTPHeaderField: "If-None-Match")
        }

        logger.debug("GET \(url)")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            throw GitHubError.networkError(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GitHubError.invalidResponse
        }

        // Update rate limit tracking
        updateRateLimits(from: httpResponse)

        // Parse pagination from Link header
        let pagination = PaginationInfo.parse(
            linkHeader: httpResponse.value(forHTTPHeaderField: "Link")
        )

        switch httpResponse.statusCode {
        case 304:
            // Not Modified - use cached response
            if let cached = await cache.get(for: url) {
                logger.debug("Using cached response for \(url)")
                let decoder = JSONDecoder()
                decoder.keyDecodingStrategy = .convertFromSnakeCase
                decoder.dateDecodingStrategy = .iso8601
                let result = try decoder.decode(T.self, from: cached.data)
                return (result, pagination)
            }
            // Cache miss despite 304 - shouldn't happen, but fall through to error
            throw GitHubError.invalidResponse

        case 200...299:
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            decoder.dateDecodingStrategy = .iso8601
            let result = try decoder.decode(T.self, from: data)

            // Cache the response if we have an ETag
            if let etag = httpResponse.value(forHTTPHeaderField: "ETag") {
                await cache.set(data: data, etag: etag, for: url)
                logger.debug("Cached response for \(url) with ETag \(etag)")
            }

            return (result, pagination)

        case 401:
            throw GitHubError.unauthorized

        case 403:
            if let resetAt = rateLimitReset, rateLimitRemaining == 0 {
                throw GitHubError.rateLimited(resetAt: resetAt)
            }
            throw GitHubError.forbidden

        case 404:
            throw GitHubError.notFound

        case 429:
            // Rate limited - check Retry-After header
            if let retryAfter = httpResponse.value(forHTTPHeaderField: "Retry-After"),
               let seconds = Double(retryAfter) {
                let resetAt = Date().addingTimeInterval(seconds)
                throw GitHubError.rateLimited(resetAt: resetAt)
            }
            throw GitHubError.rateLimited(resetAt: rateLimitReset ?? Date().addingTimeInterval(60))

        case 500...599:
            throw GitHubError.httpError(statusCode: httpResponse.statusCode)

        default:
            throw GitHubError.httpError(statusCode: httpResponse.statusCode)
        }
    }

    private func updateRateLimits(from response: HTTPURLResponse) {
        if let remaining = response.value(forHTTPHeaderField: "X-RateLimit-Remaining"),
           let remainingInt = Int(remaining) {
            rateLimitRemaining = remainingInt
        }
        if let total = response.value(forHTTPHeaderField: "X-RateLimit-Limit"),
           let totalInt = Int(total) {
            rateLimitTotal = totalInt
        }
        if let reset = response.value(forHTTPHeaderField: "X-RateLimit-Reset"),
           let resetDouble = Double(reset) {
            rateLimitReset = Date(timeIntervalSince1970: resetDouble)
        }

        if let remaining = rateLimitRemaining, remaining < 100 {
            logger.warning("Rate limit low: \(remaining) remaining")
        }
    }
}

// MARK: - Supporting Types

public struct RateLimitStatus: Sendable {
    public let remaining: Int?
    public let total: Int?
    public let resetAt: Date?

    public var isLow: Bool {
        guard let remaining = remaining else { return false }
        return remaining < 100
    }

    public var percentUsed: Double? {
        guard let remaining = remaining, let total = total, total > 0 else { return nil }
        return Double(total - remaining) / Double(total) * 100
    }
}

public enum GitHubError: Error, LocalizedError, Sendable {
    case unauthorized
    case forbidden
    case notFound
    case rateLimited(resetAt: Date)
    case httpError(statusCode: Int)
    case invalidResponse
    case malformedURL
    case invalidRequest(String)
    case networkError(String)

    public var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "Not authenticated. Set GITHUB_TOKEN environment variable."
        case .forbidden:
            return "Access forbidden"
        case .notFound:
            return "Resource not found"
        case .rateLimited(let resetAt):
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            return "Rate limited until \(formatter.string(from: resetAt))"
        case .httpError(let code):
            return "HTTP error \(code)"
        case .invalidResponse:
            return "Invalid response from server"
        case .malformedURL:
            return "Failed to construct request URL"
        case .invalidRequest(let reason):
            return "Invalid request: \(reason)"
        case .networkError(let reason):
            return "Network error: \(reason)"
        }
    }
}

public enum RepoSort: String, Sendable {
    case created, updated, pushed, fullName = "full_name"
}

public enum IssueSort: String, Sendable {
    case created, updated, comments
}

public enum PullRequestSort: String, Sendable {
    case created, updated, popularity, longRunning = "long-running"
}

public enum SortDirection: String, Sendable {
    case asc, desc
}
