import ArgumentParser
import RepoBarCore

struct RepoCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "repo",
        abstract: "Show details for a specific repository"
    )

    @Argument(help: "Repository in owner/name format")
    var repository: String

    @Flag(name: .long, help: "Output as JSON")
    var json: Bool = false

    func run() async throws {
        let parts = repository.split(separator: "/", maxSplits: 1)
        guard parts.count == 2 else {
            throw ValidationError("Repository must be in owner/name format (e.g., apple/swift)")
        }

        let owner = String(parts[0])
        let name = String(parts[1])

        let client = GitHubClient.shared
        let repo = try await client.repository(owner: owner, name: name)

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(repo)
            print(String(data: data, encoding: .utf8) ?? "{}")
        } else {
            print("\(repo.fullName)")
            print(String(repeating: "=", count: repo.fullName.count))

            if let desc = repo.description, !desc.isEmpty {
                print("\n\(desc)")
            }

            print("")
            let visibility = repo.`private` ? "Private" : "Public"
            print("Visibility: \(visibility)")

            if let lang = repo.language {
                print("Language: \(lang)")
            }

            if let stars = repo.stargazersCount {
                print("Stars: \(stars)")
            }

            if let forks = repo.forksCount {
                print("Forks: \(forks)")
            }

            if let issues = repo.openIssuesCount {
                print("Open Issues: \(issues)")
            }

            if let branch = repo.defaultBranch {
                print("Default Branch: \(branch)")
            }

            if let pushed = repo.pushedAt {
                let formatter = RelativeDateTimeFormatter()
                formatter.unitsStyle = .full
                print("Last Push: \(formatter.localizedString(for: pushed, relativeTo: Date()))")
            }

            print("\nURL: \(repo.htmlUrl)")
        }
    }
}
