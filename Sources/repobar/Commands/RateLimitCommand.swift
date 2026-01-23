import ArgumentParser
import RepoBarCore

struct RateLimitCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "rate-limit",
        abstract: "Show GitHub API rate limit status"
    )

    @Flag(name: .long, help: "Output as JSON")
    var json: Bool = false

    func run() async throws {
        let client = GitHubClient.shared

        // Make a simple request to get rate limit info
        _ = try await client.currentUser()

        let status = await client.rateLimitStatus()

        if json {
            let output: [String: Any?] = [
                "remaining": status.remaining,
                "total": status.total,
                "resetAt": status.resetAt?.timeIntervalSince1970,
            ]
            // Simple JSON output
            print("{")
            print("  \"remaining\": \(status.remaining ?? 0),")
            print("  \"total\": \(status.total ?? 0),")
            if let resetAt = status.resetAt {
                print("  \"resetAt\": \(Int(resetAt.timeIntervalSince1970))")
            } else {
                print("  \"resetAt\": null")
            }
            print("}")
        } else {
            print("GitHub API Rate Limit")
            print("=====================")

            if let remaining = status.remaining, let total = status.total {
                print("Remaining: \(remaining) / \(total)")

                if let percent = status.percentUsed {
                    print("Used: \(String(format: "%.1f", percent))%")
                }

                if status.isLow {
                    print("\nWarning: Rate limit is low!")
                }
            } else {
                print("Rate limit info not available (no API requests made yet)")
            }

            if let resetAt = status.resetAt {
                let formatter = DateFormatter()
                formatter.dateStyle = .none
                formatter.timeStyle = .medium
                print("Resets at: \(formatter.string(from: resetAt))")

                let remaining = resetAt.timeIntervalSinceNow
                if remaining > 0 {
                    let minutes = Int(remaining / 60)
                    let seconds = Int(remaining) % 60
                    print("Time until reset: \(minutes)m \(seconds)s")
                }
            }
        }
    }
}
