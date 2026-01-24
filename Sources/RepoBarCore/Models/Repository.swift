import Foundation

/// GitHub repository.
public struct Repository: Codable, Sendable, Identifiable {
    public let id: Int
    public let name: String
    public let fullName: String
    public let owner: RepositoryOwner
    public let htmlUrl: String
    public let description: String?
    public let fork: Bool
    public let url: String
    public let createdAt: Date?
    public let updatedAt: Date?
    public let pushedAt: Date?
    public let homepage: String?
    public let size: Int?
    public let stargazersCount: Int?
    public let watchersCount: Int?
    public let language: String?
    public let forksCount: Int?
    public let openIssuesCount: Int?
    public let defaultBranch: String?
    public let visibility: String?
    public let `private`: Bool

    public init(
        id: Int,
        name: String,
        fullName: String,
        owner: RepositoryOwner,
        htmlUrl: String,
        description: String? = nil,
        fork: Bool = false,
        url: String,
        createdAt: Date? = nil,
        updatedAt: Date? = nil,
        pushedAt: Date? = nil,
        homepage: String? = nil,
        size: Int? = nil,
        stargazersCount: Int? = nil,
        watchersCount: Int? = nil,
        language: String? = nil,
        forksCount: Int? = nil,
        openIssuesCount: Int? = nil,
        defaultBranch: String? = nil,
        visibility: String? = nil,
        `private`: Bool = false
    ) {
        self.id = id
        self.name = name
        self.fullName = fullName
        self.owner = owner
        self.htmlUrl = htmlUrl
        self.description = description
        self.fork = fork
        self.url = url
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.pushedAt = pushedAt
        self.homepage = homepage
        self.size = size
        self.stargazersCount = stargazersCount
        self.watchersCount = watchersCount
        self.language = language
        self.forksCount = forksCount
        self.openIssuesCount = openIssuesCount
        self.defaultBranch = defaultBranch
        self.visibility = visibility
        self.`private` = `private`
    }
}

/// Repository owner (user or organization).
public struct RepositoryOwner: Codable, Sendable, Identifiable {
    public let id: Int
    public let login: String
    public let avatarUrl: String?
    public let htmlUrl: String?

    public init(id: Int, login: String, avatarUrl: String? = nil, htmlUrl: String? = nil) {
        self.id = id
        self.login = login
        self.avatarUrl = avatarUrl
        self.htmlUrl = htmlUrl
    }
}
