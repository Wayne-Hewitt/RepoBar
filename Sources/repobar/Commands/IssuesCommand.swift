import ArgumentParser
import RepoBarCore
import Foundation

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

        let repo = try RepositoryIdentifier(repository)

        let issueState: IssueState
        switch state.lowercased() {
        case "open": issueState = .open
        case "closed": issueState = .closed
        case "all": issueState = .all
        default:
            if !quiet {
                print(Terminal.warning("Warning: Invalid state '\(state)'. Using 'open'. Valid: open, closed, all"))
            }
            issueState = .open
        }

        let client = GitHubClient.shared
        let issues = try await client.issues(
            owner: repo.owner,
            name: repo.name,
            state: issueState,
            perPage: limit
        )

        let outputFormat = json ? .json : OutputFormat(from: format)

        switch outputFormat {
        case .json:
            printJSON(issues)
        case .csv:
            printCSV(issues)
        case .table:
            printTable(issues, repo: repo)
        case .plain:
            printPlain(issues)
        }
    }

    private func printJSON(_ issues: [Issue]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(issues),
           let jsonString = String(data: data, encoding: .utf8) {
            print(jsonString)
        } else {
            print("[]")
        }
    }

    private func printCSV(_ issues: [Issue]) {
        var csv = CSVFormatter.issueCSV()
        let dateFormatter = ISO8601DateFormatter()

        for issue in issues {
            csv.addRow([
                String(issue.number),
                issue.state.rawValue,
                issue.title,
                issue.user?.login ?? "",
                issue.labels.map(\.name).joined(separator: "; "),
                String(issue.commentsCount ?? 0),
                issue.htmlUrl,
                issue.createdAt.map { dateFormatter.string(from: $0) } ?? "",
                issue.updatedAt.map { dateFormatter.string(from: $0) } ?? "",
            ])
        }

        print(csv.render())
    }

    private func printTable(_ issues: [Issue], repo: RepositoryIdentifier) {
        if issues.isEmpty {
            print(quiet ? "" : "No issues found.")
            return
        }

        var table = TableFormatter.issueTable()

        for issue in issues {
            let stateIcon: String
            switch issue.state {
            case .open:
                stateIcon = Terminal.green("open")
            case .closed:
                stateIcon = Terminal.red("closed")
            case .all:
                stateIcon = Terminal.dim("all")
            }

            let labels = issue.labels.isEmpty
                ? Terminal.dim("-")
                : Terminal.cyan(issue.labels.map(\.name).joined(separator: ", "))

            let title = issue.title.count > 40
                ? String(issue.title.prefix(37)) + "..."
                : issue.title

            table.addRow([
                Terminal.dim("#\(issue.number)"),
                stateIcon,
                title,
                Terminal.dim("@\(issue.user?.login ?? "-")"),
                labels,
            ])
        }

        if !quiet {
            print(Terminal.bold("Issues for \(repo.owner)/\(repo.name)"))
            print("")
        }
        print(table.render())
    }

    private func printPlain(_ issues: [Issue]) {
        if issues.isEmpty {
            if !quiet { print("No issues found.") }
            return
        }

        for issue in issues {
            if quiet {
                print("#\(issue.number)")
            } else {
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
