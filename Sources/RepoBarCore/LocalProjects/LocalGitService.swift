import Foundation
import Logging

/// Service for interacting with local git repositories via the git CLI.
public actor LocalGitService {
    public static let shared = LocalGitService()

    private let logger = Logger(label: "com.repobar.localgit")

    public init() {}

    // MARK: - Git Status

    /// Get the status of a git repository.
    public func status(at path: URL) async throws -> GitStatus {
        let branch = try await currentBranch(at: path)
        let isDirty = try await hasUncommittedChanges(at: path)
        let ahead = try await commitsAhead(at: path)
        let behind = try await commitsBehind(at: path)
        let remoteURL = try await remoteOriginURL(at: path)

        return GitStatus(
            path: path,
            branch: branch,
            isDirty: isDirty,
            ahead: ahead,
            behind: behind,
            remoteURL: remoteURL
        )
    }

    /// Get the current branch name.
    public func currentBranch(at path: URL) async throws -> String {
        let result = try await runGit(["rev-parse", "--abbrev-ref", "HEAD"], at: path)
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Check if there are uncommitted changes.
    public func hasUncommittedChanges(at path: URL) async throws -> Bool {
        let result = try await runGit(["status", "--porcelain"], at: path)
        return !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Get number of commits ahead of remote.
    public func commitsAhead(at path: URL) async throws -> Int {
        do {
            let result = try await runGit(["rev-list", "--count", "@{upstream}..HEAD"], at: path)
            return Int(result.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        } catch {
            // No upstream configured
            return 0
        }
    }

    /// Get number of commits behind remote.
    public func commitsBehind(at path: URL) async throws -> Int {
        do {
            let result = try await runGit(["rev-list", "--count", "HEAD..@{upstream}"], at: path)
            return Int(result.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        } catch {
            // No upstream configured
            return 0
        }
    }

    /// Get the remote origin URL.
    public func remoteOriginURL(at path: URL) async throws -> String? {
        do {
            let result = try await runGit(["remote", "get-url", "origin"], at: path)
            let url = result.trimmingCharacters(in: .whitespacesAndNewlines)
            return url.isEmpty ? nil : url
        } catch {
            return nil
        }
    }

    /// Get the last commit date.
    public func lastCommitDate(at path: URL) async throws -> Date? {
        let result = try await runGit(["log", "-1", "--format=%ct"], at: path)
        guard let timestamp = Double(result.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            return nil
        }
        return Date(timeIntervalSince1970: timestamp)
    }

    /// Get the last commit message (first line).
    public func lastCommitMessage(at path: URL) async throws -> String? {
        let result = try await runGit(["log", "-1", "--format=%s"], at: path)
        let message = result.trimmingCharacters(in: .whitespacesAndNewlines)
        return message.isEmpty ? nil : message
    }

    // MARK: - Repository Discovery

    /// Check if a directory is a git repository.
    public func isGitRepository(at path: URL) -> Bool {
        let gitDir = path.appendingPathComponent(".git")
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: gitDir.path, isDirectory: &isDirectory)
            && isDirectory.boolValue
    }

    /// Scan a directory for git repositories up to a maximum depth.
    public func scanForRepositories(
        in directory: URL,
        maxDepth: Int = 4,
        concurrencyLimit: Int = 8
    ) async throws -> [LocalRepository] {
        logger.info("Scanning for repositories in \(directory.path) (maxDepth: \(maxDepth))")

        let gitDirs = try findGitDirectories(in: directory, maxDepth: maxDepth)
        logger.info("Found \(gitDirs.count) potential repositories")

        var repositories: [LocalRepository] = []

        // Process in batches to limit concurrency
        for batch in gitDirs.chunked(into: concurrencyLimit) {
            let batchResults = await withTaskGroup(of: LocalRepository?.self) { group in
                for gitDir in batch {
                    group.addTask {
                        do {
                            return try await self.buildLocalRepository(at: gitDir)
                        } catch {
                            self.logger.warning("Failed to get status for \(gitDir.path): \(error)")
                            return nil
                        }
                    }
                }

                var results: [LocalRepository] = []
                for await result in group {
                    if let repo = result {
                        results.append(repo)
                    }
                }
                return results
            }
            repositories.append(contentsOf: batchResults)
        }

        // Sort by last commit date (most recent first)
        repositories.sort { ($0.lastCommitDate ?? .distantPast) > ($1.lastCommitDate ?? .distantPast) }

        return repositories
    }

    // MARK: - Private Helpers

    private func buildLocalRepository(at path: URL) async throws -> LocalRepository {
        let status = try await status(at: path)
        let lastCommitDate = try await lastCommitDate(at: path)
        let lastCommitMessage = try await lastCommitMessage(at: path)

        // Extract owner/name from remote URL or path
        let (owner, name) = parseRepositoryIdentity(from: status.remoteURL, path: path)

        return LocalRepository(
            path: path,
            name: name,
            owner: owner,
            branch: status.branch,
            isDirty: status.isDirty,
            ahead: status.ahead,
            behind: status.behind,
            remoteURL: status.remoteURL,
            lastCommitDate: lastCommitDate,
            lastCommitMessage: lastCommitMessage
        )
    }

    private func parseRepositoryIdentity(from remoteURL: String?, path: URL) -> (owner: String?, name: String) {
        // Try to parse from remote URL first
        if let url = remoteURL {
            // Handle SSH format: git@github.com:owner/repo.git
            if url.contains("@") && url.contains(":") {
                let parts = url.split(separator: ":")
                if parts.count >= 2 {
                    let pathPart = String(parts[1])
                        .replacingOccurrences(of: ".git", with: "")
                    let components = pathPart.split(separator: "/")
                    if components.count >= 2 {
                        return (String(components[0]), String(components[1]))
                    }
                }
            }

            // Handle HTTPS format: https://github.com/owner/repo.git
            if let urlObj = URL(string: url) {
                let pathComponents = urlObj.pathComponents.filter { $0 != "/" }
                if pathComponents.count >= 2 {
                    let name = pathComponents[1].replacingOccurrences(of: ".git", with: "")
                    return (pathComponents[0], name)
                }
            }
        }

        // Fallback: try to extract from local path (ghq-style: ~/ghq/github.com/owner/repo)
        let pathComponents = path.pathComponents
        if pathComponents.count >= 2 {
            let name = pathComponents[pathComponents.count - 1]
            let owner = pathComponents[pathComponents.count - 2]
            // Check if owner looks like a hostname (contains dot) - if so, skip it
            if !owner.contains(".") {
                return (owner, name)
            }
            return (nil, name)
        }

        return (nil, path.lastPathComponent)
    }

    private func findGitDirectories(in directory: URL, maxDepth: Int) throws -> [URL] {
        var gitDirs: [URL] = []
        let fileManager = FileManager.default

        func scan(dir: URL, depth: Int) {
            guard depth <= maxDepth else { return }

            // Check if this directory is a git repo
            if isGitRepository(at: dir) {
                gitDirs.append(dir)
                return // Don't scan inside git repos
            }

            // Scan subdirectories
            guard let contents = try? fileManager.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else { return }

            for item in contents {
                var isDirectory: ObjCBool = false
                if fileManager.fileExists(atPath: item.path, isDirectory: &isDirectory),
                   isDirectory.boolValue {
                    scan(dir: item, depth: depth + 1)
                }
            }
        }

        scan(dir: directory, depth: 0)
        return gitDirs
    }

    private func runGit(_ arguments: [String], at path: URL) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            let pipe = Pipe()

            process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            process.arguments = arguments
            process.currentDirectoryURL = path
            process.standardOutput = pipe
            process.standardError = pipe

            // Try Windows path if Unix path doesn't exist
            #if os(Windows)
            process.executableURL = URL(fileURLWithPath: "C:\\Program Files\\Git\\bin\\git.exe")
            #endif

            do {
                try process.run()
                process.waitUntilExit()

                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""

                if process.terminationStatus == 0 {
                    continuation.resume(returning: output)
                } else {
                    continuation.resume(throwing: LocalGitError.commandFailed(
                        command: "git \(arguments.joined(separator: " "))",
                        exitCode: Int(process.terminationStatus),
                        output: output
                    ))
                }
            } catch {
                continuation.resume(throwing: LocalGitError.gitNotFound)
            }
        }
    }
}

// MARK: - Supporting Types

public struct GitStatus: Sendable {
    public let path: URL
    public let branch: String
    public let isDirty: Bool
    public let ahead: Int
    public let behind: Int
    public let remoteURL: String?

    public var hasRemote: Bool { remoteURL != nil }
    public var needsPush: Bool { ahead > 0 }
    public var needsPull: Bool { behind > 0 }
}

public struct LocalRepository: Sendable, Identifiable {
    public var id: String { path.path }

    public let path: URL
    public let name: String
    public let owner: String?
    public let branch: String
    public let isDirty: Bool
    public let ahead: Int
    public let behind: Int
    public let remoteURL: String?
    public let lastCommitDate: Date?
    public let lastCommitMessage: String?

    public var fullName: String {
        if let owner = owner {
            return "\(owner)/\(name)"
        }
        return name
    }

    public var statusIndicator: String {
        var indicators: [String] = []
        if isDirty { indicators.append("*") }
        if ahead > 0 { indicators.append("↑\(ahead)") }
        if behind > 0 { indicators.append("↓\(behind)") }
        return indicators.joined()
    }
}

public enum LocalGitError: Error, LocalizedError {
    case gitNotFound
    case notARepository
    case commandFailed(command: String, exitCode: Int, output: String)

    public var errorDescription: String? {
        switch self {
        case .gitNotFound:
            return "Git executable not found. Make sure git is installed and in PATH."
        case .notARepository:
            return "Not a git repository"
        case .commandFailed(let cmd, let code, let output):
            return "Git command failed: \(cmd) (exit \(code))\n\(output)"
        }
    }
}

// MARK: - Array Extension

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
