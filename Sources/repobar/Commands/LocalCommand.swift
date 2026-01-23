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

        // Verify directory exists using cross-platform approach
        let isDirectory = (try? scanPath.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
        guard isDirectory else {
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
        // Use proper JSON encoding with Encodable wrapper
        let jsonRepos = repos.map { LocalRepositoryJSON(from: $0) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        do {
            let data = try encoder.encode(jsonRepos)
            if let jsonString = String(data: data, encoding: .utf8) {
                print(jsonString)
            }
        } catch {
            // Fallback to empty array on encoding error
            print("[]")
        }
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

// MARK: - JSON Encoding Helper

/// Encodable wrapper for LocalRepository to ensure proper JSON encoding.
private struct LocalRepositoryJSON: Encodable {
    let path: String
    let name: String
    let owner: String?
    let branch: String
    let isDirty: Bool
    let ahead: Int
    let behind: Int
    let remoteURL: String?
    let lastCommitDate: Int?
    let lastCommitMessage: String?

    init(from repo: LocalRepository) {
        self.path = repo.path.path
        self.name = repo.name
        self.owner = repo.owner
        self.branch = repo.branch
        self.isDirty = repo.isDirty
        self.ahead = repo.ahead
        self.behind = repo.behind
        self.remoteURL = repo.remoteURL
        self.lastCommitDate = repo.lastCommitDate.map { Int($0.timeIntervalSince1970) }
        self.lastCommitMessage = repo.lastCommitMessage
    }
}
