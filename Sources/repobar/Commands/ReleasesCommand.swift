import ArgumentParser
import RepoBarCore

struct ReleasesCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "releases",
        abstract: "List releases for a repository"
    )

    @Argument(help: "Repository in owner/name format")
    var repository: String

    @Option(name: .shortAndLong, help: "Number of releases to show")
    var limit: Int = 10

    @Flag(name: .long, help: "Show only the latest release")
    var latest: Bool = false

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

        if latest {
            guard let release = try await client.latestRelease(owner: owner, name: name) else {
                print("No releases found.")
                return
            }

            if json {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                encoder.dateEncodingStrategy = .iso8601
                let data = try encoder.encode(release)
                print(String(data: data, encoding: .utf8) ?? "{}")
            } else {
                printRelease(release, detailed: true)
            }
        } else {
            let releases = try await client.releases(
                owner: owner,
                name: name,
                perPage: limit
            )

            if json {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                encoder.dateEncodingStrategy = .iso8601
                let data = try encoder.encode(releases)
                print(String(data: data, encoding: .utf8) ?? "[]")
            } else {
                if releases.isEmpty {
                    print("No releases found.")
                    return
                }

                for release in releases {
                    printRelease(release, detailed: false)
                }
            }
        }
    }

    private func printRelease(_ release: Release, detailed: Bool) {
        var tags: [String] = []
        if release.prerelease {
            tags.append("prerelease")
        }
        if release.draft {
            tags.append("draft")
        }
        let tagStr = tags.isEmpty ? "" : " [\(tags.joined(separator: ", "))]"

        let displayName = release.name ?? release.tagName
        print("\(release.tagName) - \(displayName)\(tagStr)")

        if detailed {
            if let published = release.publishedAt {
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                formatter.timeStyle = .short
                print("Published: \(formatter.string(from: published))")
            }

            if let body = release.body, !body.isEmpty {
                print("\n\(body)")
            }

            if !release.assets.isEmpty {
                print("\nAssets:")
                for asset in release.assets {
                    let size = ByteCountFormatter.string(fromByteCount: Int64(asset.size), countStyle: .file)
                    print("  - \(asset.name) (\(size), \(asset.downloadCount) downloads)")
                }
            }

            print("\nURL: \(release.htmlUrl)")
        } else {
            if let published = release.publishedAt {
                let formatter = RelativeDateTimeFormatter()
                formatter.unitsStyle = .abbreviated
                print("  \(formatter.localizedString(for: published, relativeTo: Date()))")
            }
        }
    }
}
