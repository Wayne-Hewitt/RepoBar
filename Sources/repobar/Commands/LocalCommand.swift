import ArgumentParser
import RepoBarCore
import Foundation

struct LocalCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "local",
        abstract: "List local git repositories"
    )

    @Argument(help: "Directory to scan for repositories (defaults to current directory)")
    var directory: String?

    @Option(name: .shortAndLong, help: "Maximum directory depth to scan")
    var depth: Int = 4

    @Option(name: .shortAndLong, help: "Maximum number of repositories to show")
    var limit: Int = 20

    @Flag(name: .long, help: "Show only dirty repositories (with uncommitted changes)")
    var dirty: Bool = false

    @Flag(name: .long, help: "Output as JSON")
    var json: Bool = false

    func run() async throws {
        let scanPath: URL
        if let dir = directory {
            scanPath = URL(fileURLWithPath: dir)
        } else {
            scanPath = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        }

        // Verify directory exists
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: scanPath.path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            throw ValidationError("Directory does not exist: \(scanPath.path)")
        }

        let service = LocalGitService.shared
        var repos = try await service.scanForRepositories(in: scanPath, maxDepth: depth)

        // Filter dirty if requested
        if dirty {
            repos = repos.filter { $0.isDirty }
        }

        // Apply limit
        repos = Array(repos.prefix(limit))

        if json {
            printJSON(repos)
        } else {
            printTable(repos, scanPath: scanPath)
        }
    }

    private func printJSON(_ repos: [LocalRepository]) {
        print("[")
        for (index, repo) in repos.enumerated() {
            let comma = index < repos.count - 1 ? "," : ""
            print("  {")
            print("    \"path\": \"\(repo.path.path.replacingOccurrences(of: "\\", with: "\\\\"))\",")
            print("    \"name\": \"\(repo.name)\",")
            if let owner = repo.owner {
                print("    \"owner\": \"\(owner)\",")
            }
            print("    \"branch\": \"\(repo.branch)\",")
            print("    \"isDirty\": \(repo.isDirty),")
            print("    \"ahead\": \(repo.ahead),")
            print("    \"behind\": \(repo.behind),")
            if let remote = repo.remoteURL {
                print("    \"remoteURL\": \"\(remote)\",")
            }
            if let date = repo.lastCommitDate {
                print("    \"lastCommitDate\": \(Int(date.timeIntervalSince1970)),")
            }
            if let msg = repo.lastCommitMessage {
                let escaped = msg.replacingOccurrences(of: "\"", with: "\\\"")
                print("    \"lastCommitMessage\": \"\(escaped)\"")
            } else {
                print("    \"lastCommitMessage\": null")
            }
            print("  }\(comma)")
        }
        print("]")
    }

    private func printTable(_ repos: [LocalRepository], scanPath: URL) {
        if repos.isEmpty {
            print("No repositories found in \(scanPath.path)")
            return
        }

        print("Found \(repos.count) repositories in \(scanPath.path)\n")

        for repo in repos {
            // Repository name with status indicators
            var line = repo.fullName
            if !repo.statusIndicator.isEmpty {
                line += " \(repo.statusIndicator)"
            }
            print(line)

            // Branch
            print("  Branch: \(repo.branch)")

            // Status details
            var statusParts: [String] = []
            if repo.isDirty {
                statusParts.append("uncommitted changes")
            }
            if repo.ahead > 0 {
                statusParts.append("\(repo.ahead) ahead")
            }
            if repo.behind > 0 {
                statusParts.append("\(repo.behind) behind")
            }
            if !statusParts.isEmpty {
                print("  Status: \(statusParts.joined(separator: ", "))")
            }

            // Last commit
            if let date = repo.lastCommitDate {
                let formatter = RelativeDateTimeFormatter()
                formatter.unitsStyle = .abbreviated
                let timeAgo = formatter.localizedString(for: date, relativeTo: Date())

                if let message = repo.lastCommitMessage {
                    let truncated = message.count > 50 ? String(message.prefix(47)) + "..." : message
                    print("  Last commit: \(timeAgo) - \(truncated)")
                } else {
                    print("  Last commit: \(timeAgo)")
                }
            }

            // Path (relative to scan path if possible)
            let relativePath = repo.path.path.replacingOccurrences(of: scanPath.path, with: ".")
            print("  Path: \(relativePath)")

            print("")
        }
    }
}
