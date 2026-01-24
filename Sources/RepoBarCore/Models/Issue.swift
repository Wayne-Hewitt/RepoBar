import Foundation

/// GitHub issue.
public struct Issue: Codable, Sendable, Identifiable {
    public let id: Int
    public let number: Int
    public let title: String
    public let body: String?
    public let state: IssueState
    public let user: IssueUser?
    public let labels: [IssueLabel]
    public let assignees: [IssueUser]
    public let milestone: IssueMilestone?
    public let htmlUrl: String
    public let commentsCount: Int?
    public let createdAt: Date?
    public let updatedAt: Date?
    public let closedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, number, title, body, state, user, labels, assignees, milestone
        case htmlUrl, createdAt, updatedAt, closedAt
        case commentsCount = "comments"
    }

    public init(
        id: Int,
        number: Int,
        title: String,
        body: String? = nil,
        state: IssueState = .open,
        user: IssueUser? = nil,
        labels: [IssueLabel] = [],
        assignees: [IssueUser] = [],
        milestone: IssueMilestone? = nil,
        htmlUrl: String,
        commentsCount: Int? = nil,
        createdAt: Date? = nil,
        updatedAt: Date? = nil,
        closedAt: Date? = nil
    ) {
        self.id = id
        self.number = number
        self.title = title
        self.body = body
        self.state = state
        self.user = user
        self.labels = labels
        self.assignees = assignees
        self.milestone = milestone
        self.htmlUrl = htmlUrl
        self.commentsCount = commentsCount
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.closedAt = closedAt
    }
}

public enum IssueState: String, Codable, Sendable {
    case open
    case closed
    case all
}

public struct IssueUser: Codable, Sendable, Identifiable {
    public let id: Int
    public let login: String
    public let avatarUrl: String?

    public init(id: Int, login: String, avatarUrl: String? = nil) {
        self.id = id
        self.login = login
        self.avatarUrl = avatarUrl
    }
}

public struct IssueLabel: Codable, Sendable, Identifiable {
    public let id: Int
    public let name: String
    public let color: String?
    public let description: String?

    public init(id: Int, name: String, color: String? = nil, description: String? = nil) {
        self.id = id
        self.name = name
        self.color = color
        self.description = description
    }
}

public struct IssueMilestone: Codable, Sendable, Identifiable {
    public let id: Int
    public let number: Int
    public let title: String
    public let state: String?

    public init(id: Int, number: Int, title: String, state: String? = nil) {
        self.id = id
        self.number = number
        self.title = title
        self.state = state
    }
}
