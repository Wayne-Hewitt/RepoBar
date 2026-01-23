import ArgumentParser
import RepoBarCore

struct ReposCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "repos",
        abstract: "List your GitHub repositories"
    )

    @Option(name: .shortAndLong, help: "Sort by: created, updated, pushed, full_name")
    var sort: String = "pushed"

    @Option(name: .shortAndLong, help: "Number of repositories to show")
    var limit: Int = 10

    @Flag(name: .long, help: "Output as JSON")
    var json: Bool = false

    func run() async throws {
        let client = GitHubClient.shared

        let sortOption: RepoSort
        switch sort.lowercased() {
        case "created": sortOption = .created
        case "updated": sortOption = .updated
        case "full_name", "name": sortOption = .fullName
        default: sortOption = .pushed
        }

        let repos = try await client.repositories(
            sort: sortOption,
            perPage: limit
        )

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(repos)
            print(String(data: data, encoding: .utf8) ?? "[]")
        } else {
            if repos.isEmpty {
                print("No repositories found.")
                return
            }

            for repo in repos {
                let visibility = repo.`private` ? "[private]" : "[public]"
                let stars = repo.stargazersCount.map { "★\($0)" } ?? ""
                let lang = repo.language ?? ""

                print("\(repo.fullName) \(visibility) \(lang) \(stars)".trimmingCharacters(in: .whitespaces))

                if let desc = repo.description, !desc.isEmpty {
                    print("  \(desc)")
                }
            }
        }
    }
}
