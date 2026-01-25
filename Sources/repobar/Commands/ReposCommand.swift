import ArgumentParser
import RepoBarCore
import Foundation

struct ReposCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "repos",
        abstract: "List your GitHub repositories"
    )

    @Option(name: .shortAndLong, help: "Sort by: created, updated, pushed, full_name")
    var sort: String = "pushed"

    @Option(name: .shortAndLong, help: "Number of repositories to show")
    var limit: Int = 10

    @Option(name: .shortAndLong, help: "Output format: table, json, csv, plain")
    var format: String = "table"

    @Flag(name: .long, help: "Output as JSON (shorthand for --format json)")
    var json: Bool = false

    @Flag(name: .shortAndLong, help: "Quiet mode - minimal output for scripting")
    var quiet: Bool = false

    @Flag(name: .long, help: "Disable colored output")
    var noColor: Bool = false

    func run() async throws {
        if noColor {
            Terminal.setColorEnabled(false)
        }

        // Check if authenticated, offer setup if not
        if !(await isAuthenticated()) {
            print("")
            print(Terminal.warning("You're not logged in to GitHub yet."))
            print("")
            print("Would you like to set up RepoBar now? (y/n): ", terminator: "")
            fflush(stdout)

            if let response = readLine()?.lowercased(), response == "y" || response == "yes" {
                try await SetupCommand.runSetupWizard()

                // Check if setup was successful
                if await isAuthenticated() {
                    print("")
                    print("Now fetching your repositories...")
                    print("")
                } else {
                    return
                }
            } else {
                print("")
                print("To use RepoBar, you need to authenticate:")
                print("  • Run: repobar setup")
                print("  • Or set: GITHUB_TOKEN environment variable")
                print("")
                return
            }
        }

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

        let outputFormat = json ? .json : OutputFormat(from: format)

        switch outputFormat {
        case .json:
            printJSON(repos)
        case .csv:
            printCSV(repos)
        case .table:
            printTable(repos)
        case .plain:
            printPlain(repos)
        }
    }

    private func printJSON(_ repos: [Repository]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(repos),
           let jsonString = String(data: data, encoding: .utf8) {
            print(jsonString)
        } else {
            print("[]")
        }
    }

    private func printCSV(_ repos: [Repository]) {
        var csv = CSVFormatter.repositoryCSV()
        let dateFormatter = ISO8601DateFormatter()

        for repo in repos {
            csv.addRow([
                repo.name,
                repo.fullName,
                repo.`private` ? "private" : "public",
                repo.language ?? "",
                String(repo.stargazersCount ?? 0),
                String(repo.forksCount ?? 0),
                String(repo.openIssuesCount ?? 0),
                repo.htmlUrl,
                repo.description ?? "",
                repo.updatedAt.map { dateFormatter.string(from: $0) } ?? "",
            ])
        }

        print(csv.render())
    }

    private func printTable(_ repos: [Repository]) {
        if repos.isEmpty {
            print(quiet ? "" : "No repositories found.")
            return
        }

        var table = TableFormatter.repositoryTable()

        for repo in repos {
            let visibility = repo.`private`
                ? Terminal.yellow("[private]")
                : Terminal.dim("[public]")

            let stars = repo.stargazersCount.map { "★\($0)" } ?? ""
            let starsColored = (repo.stargazersCount ?? 0) > 0
                ? Terminal.yellow(stars)
                : Terminal.dim(stars)

            let language = repo.language ?? ""
            let languageColored = language.isEmpty ? Terminal.dim("-") : Terminal.cyan(language)

            let updated = formatRelativeDate(repo.pushedAt)

            table.addRow([
                Terminal.bold(repo.fullName),
                visibility,
                languageColored,
                starsColored,
                Terminal.dim(updated),
            ])
        }

        if !quiet {
            print(Terminal.bold("Your Repositories"))
            print("")
        }
        print(table.render())
    }

    private func printPlain(_ repos: [Repository]) {
        if repos.isEmpty {
            if !quiet { print("No repositories found.") }
            return
        }

        for repo in repos {
            if quiet {
                print(repo.fullName)
            } else {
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

    private func formatRelativeDate(_ date: Date?) -> String {
        guard let date = date else { return "-" }
        return date.relativeString(style: .abbreviated)
    }
}
