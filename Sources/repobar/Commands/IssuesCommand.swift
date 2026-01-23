import ArgumentParser
import RepoBarCore

struct IssuesCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "issues",
        abstract: "List issues for a repository"
    )

    @Argument(help: "Repository in owner/name format")
    var repository: String

    @Option(name: .shortAndLong, help: "Filter by state: open, closed, all")
    var state: String = "open"

    @Option(name: .shortAndLong, help: "Number of issues to show")
    var limit: Int = 10

    @Flag(name: .long, help: "Output as JSON")
    var json: Bool = false

    func run() async throws {
        let parts = repository.split(separator: "/", maxSplits: 1)
        guard parts.count == 2 else {
            throw ValidationError("Repository must be in owner/name format (e.g., apple/swift)")
        }

        let owner = String(parts[0])
        let name = String(parts[1])

        let issueState: IssueState?
        switch state.lowercased() {
        case "open": issueState = .open
        case "closed": issueState = .closed
        case "all": issueState = nil
        default: issueState = .open
        }

        let client = GitHubClient.shared
        let issues = try await client.issues(
            owner: owner,
            name: name,
            state: issueState,
            perPage: limit
        )

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(issues)
            print(String(data: data, encoding: .utf8) ?? "[]")
        } else {
            if issues.isEmpty {
                print("No issues found.")
                return
            }

            for issue in issues {
                let stateIcon = issue.state == .open ? "[open]" : "[closed]"
                let labels = issue.labels.isEmpty ? "" : " [\(issue.labels.map(\.name).joined(separator: ", "))]"
                print("#\(issue.number) \(stateIcon) \(issue.title)\(labels)")

                if let user = issue.user {
                    print("  by @\(user.login)")
                }
            }
        }
    }
}
