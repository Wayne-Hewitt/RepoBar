import ArgumentParser
import RepoBarCore

struct AuthCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "auth",
        abstract: "Check authentication status"
    )

    func run() async throws {
        let tokenStore = TokenStore.shared

        if await tokenStore.hasToken() {
            print("Authenticated via GITHUB_TOKEN environment variable")

            // Verify the token works
            do {
                let client = GitHubClient.shared
                let user = try await client.currentUser()
                print("Logged in as: \(user.login)")
            } catch {
                print("Warning: Token may be invalid - \(error.localizedDescription)")
            }
        } else {
            print("Not authenticated")
            print("")
            print("Set your GitHub token:")
            print("  PowerShell: $env:GITHUB_TOKEN = \"your_token\"")
            print("  CMD: set GITHUB_TOKEN=your_token")
            print("")
            print("Create a token at: https://github.com/settings/tokens")
        }
    }
}
