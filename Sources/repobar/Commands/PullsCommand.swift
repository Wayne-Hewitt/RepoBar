import ArgumentParser
import RepoBarCore

struct PullsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "pulls",
        abstract: "List pull requests for a repository"
    )

    @Argument(help: "Repository in owner/name format")
    var repository: String

    @Option(name: .shortAndLong, help: "Filter by state: open, closed, all")
    var state: String = "open"

    @Option(name: .shortAndLong, help: "Number of pull requests to show")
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

        let prState: PullRequestState?
        switch state.lowercased() {
        case "open": prState = .open
        case "closed": prState = .closed
        case "all": prState = nil
        default: prState = .open
        }

        let client = GitHubClient.shared
        let pulls = try await client.pullRequests(
            owner: owner,
            name: name,
            state: prState,
            perPage: limit
        )

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(pulls)
            print(String(data: data, encoding: .utf8) ?? "[]")
        } else {
            if pulls.isEmpty {
                print("No pull requests found.")
                return
            }

            for pr in pulls {
                var status = pr.state == .open ? "[open]" : "[closed]"
                if pr.draft {
                    status = "[draft]"
                }
                if pr.merged == true {
                    status = "[merged]"
                }

                let labels = pr.labels.isEmpty ? "" : " [\(pr.labels.map(\.name).joined(separator: ", "))]"
                print("#\(pr.number) \(status) \(pr.title)\(labels)")
                print("  \(pr.head.ref) -> \(pr.base.ref)")

                if let user = pr.user {
                    print("  by @\(user.login)")
                }
            }
        }
    }
}
