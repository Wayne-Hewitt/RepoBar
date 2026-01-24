import ArgumentParser
import RepoBarCore

struct CacheCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "cache",
        abstract: "Manage the API response cache",
        subcommands: [
            StatsCommand.self,
            ClearCommand.self,
        ],
        defaultSubcommand: StatsCommand.self
    )

    struct StatsCommand: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "stats",
            abstract: "Show cache statistics"
        )

        @Flag(name: .long, help: "Output as JSON")
        var json: Bool = false

        func run() async throws {
            let client = GitHubClient.shared
            let stats = await client.cacheStats()

            if json {
                print("{")
                print("  \"entries\": \(stats.entryCount),")
                print("  \"maxEntries\": \(stats.maxEntries),")
                print("  \"maxAgeSeconds\": \(Int(stats.maxAge)),")
                print("  \"utilizationPercent\": \(String(format: "%.1f", stats.utilizationPercent))")
                print("}")
            } else {
                print("Response Cache Statistics")
                print("=========================")
                print("Cached entries: \(stats.entryCount) / \(stats.maxEntries)")
                print("Utilization: \(String(format: "%.1f", stats.utilizationPercent))%")
                print("Max age: \(Int(stats.maxAge)) seconds")

                if stats.entryCount == 0 {
                    print("\nCache is empty. Make some API requests to populate it.")
                } else {
                    print("\nCached responses will be used for conditional requests.")
                    print("This reduces API calls and preserves rate limit.")
                }
            }
        }
    }

    struct ClearCommand: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "clear",
            abstract: "Clear all cached responses"
        )

        @Flag(name: .long, help: "Skip confirmation prompt")
        var force: Bool = false

        func run() async throws {
            let client = GitHubClient.shared
            let stats = await client.cacheStats()

            if stats.entryCount == 0 {
                print("Cache is already empty.")
                return
            }

            if !force {
                print("This will clear \(stats.entryCount) cached response(s).")
                print("Are you sure? [y/N] ", terminator: "")

                guard let response = readLine()?.lowercased(),
                      response == "y" || response == "yes" else {
                    print("Cancelled.")
                    return
                }
            }

            await client.clearCache()
            print("Cache cleared successfully.")
        }
    }
}
