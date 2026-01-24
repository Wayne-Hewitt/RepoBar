import Foundation

/// GitHub user profile.
public struct User: Codable, Sendable, Identifiable {
    public let id: Int
    public let login: String
    public let name: String?
    public let email: String?
    public let avatarUrl: String?
    public let htmlUrl: String
    public let publicRepos: Int?
    public let publicGists: Int?
    public let followers: Int?
    public let following: Int?
    public let createdAt: Date?
    public let updatedAt: Date?

    public init(
        id: Int,
        login: String,
        name: String? = nil,
        email: String? = nil,
        avatarUrl: String? = nil,
        htmlUrl: String,
        publicRepos: Int? = nil,
        publicGists: Int? = nil,
        followers: Int? = nil,
        following: Int? = nil,
        createdAt: Date? = nil,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.login = login
        self.name = name
        self.email = email
        self.avatarUrl = avatarUrl
        self.htmlUrl = htmlUrl
        self.publicRepos = publicRepos
        self.publicGists = publicGists
        self.followers = followers
        self.following = following
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
