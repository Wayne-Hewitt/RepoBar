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
            `private`: isPrivate,
            owner: Owner(
                id: 12345,
                login: "testuser",
                avatarUrl: "https://avatars.githubusercontent.com/u/12345"
            ),
            description: description,
            fork: false,
            htmlUrl: "https://github.com/\(fullName)",
            cloneUrl: "https://github.com/\(fullName).git",
            sshUrl: "git@github.com:\(fullName).git",
            defaultBranch: "main",
            language: language,
            stargazersCount: stars,
            forksCount: forks,
            openIssuesCount: openIssues,
            createdAt: Date(timeIntervalSince1970: 1600000000),
            updatedAt: Date(timeIntervalSince1970: 1700000000),
            pushedAt: Date(timeIntervalSince1970: 1700000000)
        )
    }

    // MARK: - Issues

    static func issue(
        id: Int = 1,
        number: Int = 42,
        title: String = "Test Issue",
        state: IssueState = .open,
        body: String? = "This is a test issue",
        labels: [Label] = []
    ) -> Issue {
        Issue(
            id: id,
            number: number,
            title: title,
            state: state,
            user: Owner(id: 12345, login: "testuser", avatarUrl: "https://avatars.githubusercontent.com/u/12345"),
            body: body,
            labels: labels,
            assignees: [],
            commentsCount: 3,
            htmlUrl: "https://github.com/testuser/test-repo/issues/\(number)",
            createdAt: Date(timeIntervalSince1970: 1700000000),
            updatedAt: Date(timeIntervalSince1970: 1700000000),
            closedAt: state == .closed ? Date(timeIntervalSince1970: 1700000000) : nil
        )
    }

    static func label(name: String = "bug", color: String = "d73a4a", description: String? = nil) -> Label {
        Label(id: 1, name: name, color: color, description: description)
    }

    // MARK: - Pull Requests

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
            state: state,
            user: Owner(id: 12345, login: "testuser", avatarUrl: "https://avatars.githubusercontent.com/u/12345"),
            body: body,
            htmlUrl: "https://github.com/testuser/test-repo/pull/\(number)",
            createdAt: Date(timeIntervalSince1970: 1700000000),
            updatedAt: Date(timeIntervalSince1970: 1700000000),
            closedAt: nil,
            mergedAt: nil,
            draft: draft,
            head: BranchRef(ref: "feature-branch", sha: "abc123"),
            base: BranchRef(ref: "main", sha: "def456")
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
            author: Owner(id: 12345, login: "testuser", avatarUrl: "https://avatars.githubusercontent.com/u/12345"),
            htmlUrl: "https://github.com/testuser/test-repo/releases/tag/\(tagName)",
            publishedAt: Date(timeIntervalSince1970: 1700000000),
            createdAt: Date(timeIntervalSince1970: 1700000000)
        )
    }
}
