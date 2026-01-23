import Foundation
import Logging

/// Lightweight GitHub REST API client.
public actor GitHubClient {
    public static let shared = GitHubClient()

    private let logger = Logger(label: "com.repobar.github")
    private let tokenStore: TokenStore
    private var apiHost: URL

    public init(
        tokenStore: TokenStore = .shared,
        apiHost: URL = URL(string: "https://api.github.com")!
    ) {
        self.tokenStore = tokenStore
        self.apiHost = apiHost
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

    // MARK: - API Methods

    /// Fetch the authenticated user's profile.
    public func currentUser() async throws -> User {
        try await request(endpoint: "/user")
    }

    /// Fetch repositories for the authenticated user.
    public func repositories(
        sort: RepoSort = .pushed,
        direction: SortDirection = .desc,
        perPage: Int = 30,
        page: Int = 1
    ) async throws -> [Repository] {
        guard var components = URLComponents(string: "\(apiHost)/user/repos") else {
            throw GitHubError.malformedURL
        }
        components.queryItems = [
            URLQueryItem(name: "sort", value: sort.rawValue),
            URLQueryItem(name: "direction", value: direction.rawValue),
            URLQueryItem(name: "per_page", value: String(min(perPage, 100))),
            URLQueryItem(name: "page", value: String(page)),
        ]
        guard let url = components.url else {
            throw GitHubError.malformedURL
        }
        return try await request(url: url)
    }

    /// Fetch a specific repository.
    public func repository(owner: String, name: String) async throws -> Repository {
        guard !owner.isEmpty, !name.isEmpty,
              !owner.contains("/"), !name.contains("/") else {
            throw GitHubError.invalidRequest("Invalid owner or repository name")
        }
        try await request(endpoint: "/repos/\(owner)/\(name)")
    }

    // MARK: - Internal

    private func request<T: Decodable>(endpoint: String) async throws -> T {
        let url = apiHost.appendingPathComponent(endpoint)
        return try await request(url: url)
    }

    private func request<T: Decodable>(url: URL) async throws -> T {
        guard let token = await tokenStore.accessToken() else {
            throw GitHubError.unauthorized
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")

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

        switch httpResponse.statusCode {
        case 200...299:
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(T.self, from: data)
        case 401:
            throw GitHubError.unauthorized
        case 403:
            if let resetHeader = httpResponse.value(forHTTPHeaderField: "X-RateLimit-Reset"),
               let resetTime = Double(resetHeader) {
                throw GitHubError.rateLimited(resetAt: Date(timeIntervalSince1970: resetTime))
            }
            throw GitHubError.forbidden
        case 404:
            throw GitHubError.notFound
        default:
            throw GitHubError.httpError(statusCode: httpResponse.statusCode)
        }
    }
}

// MARK: - Supporting Types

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

public enum SortDirection: String, Sendable {
    case asc, desc
}
