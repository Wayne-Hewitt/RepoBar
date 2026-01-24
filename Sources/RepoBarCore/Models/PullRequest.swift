import Foundation

/// GitHub pull request.
public struct PullRequest: Codable, Sendable, Identifiable {
    public let id: Int
    public let number: Int
    public let title: String
    public let body: String?
    public let state: PullRequestState
    public let user: IssueUser?
    public let labels: [IssueLabel]
    public let htmlUrl: String
    public let draft: Bool
    public let merged: Bool?
    public let mergedAt: Date?
    public let head: PullRequestRef
    public let base: PullRequestRef
    public let createdAt: Date?
    public let updatedAt: Date?
    public let closedAt: Date?

    public init(
        id: Int,
        number: Int,
        title: String,
        body: String? = nil,
        state: PullRequestState = .open,
        user: IssueUser? = nil,
        labels: [IssueLabel] = [],
        htmlUrl: String,
        draft: Bool = false,
        merged: Bool? = nil,
        mergedAt: Date? = nil,
        head: PullRequestRef,
        base: PullRequestRef,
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
        self.htmlUrl = htmlUrl
        self.draft = draft
        self.merged = merged
        self.mergedAt = mergedAt
        self.head = head
        self.base = base
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.closedAt = closedAt
    }
}

public enum PullRequestState: String, Codable, Sendable {
    case open
    case closed
    case all
}

public struct PullRequestRef: Codable, Sendable {
    public let ref: String
    public let sha: String
    public let repo: PullRequestRepo?

    public init(ref: String, sha: String, repo: PullRequestRepo? = nil) {
        self.ref = ref
        self.sha = sha
        self.repo = repo
    }
}

public struct PullRequestRepo: Codable, Sendable {
    public let id: Int
    public let name: String
    public let fullName: String

    public init(id: Int, name: String, fullName: String) {
        self.id = id
        self.name = name
        self.fullName = fullName
    }
}
