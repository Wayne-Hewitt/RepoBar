import Foundation
@testable import RepoBarCore

/// Mock data generators for testing.
enum MockData {

    // MARK: - Users

    static func user(
        id: Int = 12345,
        login: String = "testuser",
        name: String? = "Test User",
        email: String? = "test@example.com",
        avatarUrl: String = "https://avatars.githubusercontent.com/u/12345",
        bio: String? = "Test bio"
    ) -> User {
        User(
            id: id,
            login: login,
            name: name,
            email: email,
            avatarUrl: avatarUrl,
            htmlUrl: "https://github.com/\(login)",
            publicRepos: 10,
            followers: 100,
            following: 50,
            bio: bio,
            company: "Test Corp",
            location: "Test City"
        )
    }

    // MARK: - Repositories

    static func repositoryOwner(
        id: Int = 12345,
        login: String = "testuser",
        avatarUrl: String? = "https://avatars.githubusercontent.com/u/12345"
    ) -> RepositoryOwner {
        RepositoryOwner(id: id, login: login, avatarUrl: avatarUrl)
    }

    static func repository(
        id: Int = 1,
        name: String = "test-repo",
        fullName: String = "testuser/test-repo",
        isPrivate: Bool = false,
        description: String? = "A test repository",
        language: String? = "Swift",
        stars: Int = 42,
        forks: Int = 10,
        openIssues: Int = 5
    ) -> Repository {
        Repository(
            id: id,
            name: name,
            fullName: fullName,
            owner: repositoryOwner(),
            htmlUrl: "https://github.com/\(fullName)",
            description: description,
            fork: false,
            url: "https://api.github.com/repos/\(fullName)",
            createdAt: Date(timeIntervalSince1970: 1600000000),
            updatedAt: Date(timeIntervalSince1970: 1700000000),
            pushedAt: Date(timeIntervalSince1970: 1700000000),
            stargazersCount: stars,
            language: language,
            forksCount: forks,
            openIssuesCount: openIssues,
            defaultBranch: "main",
            private: isPrivate
        )
    }

    // MARK: - Issues

    static func issueUser(
        id: Int = 12345,
        login: String = "testuser",
        avatarUrl: String? = "https://avatars.githubusercontent.com/u/12345"
    ) -> IssueUser {
        IssueUser(id: id, login: login, avatarUrl: avatarUrl)
    }

    static func issueLabel(
        id: Int = 1,
        name: String = "bug",
        color: String? = "d73a4a",
        description: String? = nil
    ) -> IssueLabel {
        IssueLabel(id: id, name: name, color: color, description: description)
    }

    static func issue(
        id: Int = 1,
        number: Int = 42,
        title: String = "Test Issue",
        state: IssueState = .open,
        body: String? = "This is a test issue",
        labels: [IssueLabel] = []
    ) -> Issue {
        Issue(
            id: id,
            number: number,
            title: title,
            body: body,
            state: state,
            user: issueUser(),
            labels: labels,
            htmlUrl: "https://github.com/testuser/test-repo/issues/\(number)",
            commentsCount: 3,
            createdAt: Date(timeIntervalSince1970: 1700000000),
            updatedAt: Date(timeIntervalSince1970: 1700000000),
            closedAt: state == .closed ? Date(timeIntervalSince1970: 1700000000) : nil
        )
    }

    // MARK: - Pull Requests

    static func pullRequestRef(
        ref: String = "feature-branch",
        sha: String = "abc123def456"
    ) -> PullRequestRef {
        PullRequestRef(ref: ref, sha: sha)
    }

    static func pullRequest(
        id: Int = 1,
        number: Int = 123,
        title: String = "Test PR",
        state: PullRequestState = .open,
        body: String? = "This is a test PR",
        draft: Bool = false
    ) -> PullRequest {
        PullRequest(
            id: id,
            number: number,
            title: title,
            body: body,
            state: state,
            user: issueUser(),
            htmlUrl: "https://github.com/testuser/test-repo/pull/\(number)",
            draft: draft,
            head: pullRequestRef(ref: "feature-branch", sha: "abc123"),
            base: pullRequestRef(ref: "main", sha: "def456"),
            createdAt: Date(timeIntervalSince1970: 1700000000),
            updatedAt: Date(timeIntervalSince1970: 1700000000)
        )
    }

    // MARK: - Releases

    static func release(
        id: Int = 1,
        tagName: String = "v1.0.0",
        name: String? = "Version 1.0.0",
        prerelease: Bool = false,
        draft: Bool = false
    ) -> Release {
        Release(
            id: id,
            tagName: tagName,
            name: name,
            body: "Release notes for \(tagName)",
            draft: draft,
            prerelease: prerelease,
            htmlUrl: "https://github.com/testuser/test-repo/releases/tag/\(tagName)",
            author: issueUser(),
            createdAt: Date(timeIntervalSince1970: 1700000000),
            publishedAt: Date(timeIntervalSince1970: 1700000000)
        )
    }
}
