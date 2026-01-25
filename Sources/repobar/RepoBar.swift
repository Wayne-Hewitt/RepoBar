import ArgumentParser
import RepoBarCore
import Foundation

@main
struct RepoBar: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "repobar",
        abstract: "GitHub repository management from the command line",
        version: RepoBarCore.version,
        subcommands: [
            ReposCommand.self,
            RepoCommand.self,
            IssuesCommand.self,
            PullsCommand.self,
            ReleasesCommand.self,
            LocalCommand.self,
            UserCommand.self,
            AuthCommand.self,
            RateLimitCommand.self,
            CacheCommand.self,
            ConfigCommand.self,
            SetupCommand.self,
        ],
        defaultSubcommand: ReposCommand.self
    )
}

// MARK: - Setup Command (First-run experience)

struct SetupCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "setup",
        abstract: "Interactive setup wizard for first-time users"
    )

    func run() async throws {
        try await SetupCommand.runSetupWizard()
    }

    static func runSetupWizard() async throws {
        print("")
        print("╔════════════════════════════════════════════════════════════╗")
        print("║                                                            ║")
        print("║   Welcome to RepoBar - GitHub Repository Manager           ║")
        print("║                                                            ║")
        print("╚════════════════════════════════════════════════════════════╝")
        print("")
        print("To use RepoBar, you need a GitHub Personal Access Token.")
        print("")
        print("How to get a token:")
        print("  1. Go to: https://github.com/settings/tokens")
        print("  2. Click 'Generate new token (classic)'")
        print("  3. Give it a name (e.g., 'RepoBar')")
        print("  4. Select scopes: 'repo' (for private repos) or 'public_repo'")
        print("  5. Click 'Generate token' and copy it")
        print("")
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        print("")
        print("Paste your GitHub token here and press Enter:")
        print("(The token will be stored securely in Windows Credential Manager)")
        print("")
        print("> ", terminator: "")

        // Flush stdout to ensure prompt is shown
        fflush(stdout)

        guard let token = readLine(strippingNewline: true), !token.isEmpty else {
            print("")
            print(Terminal.error("No token provided. Setup cancelled."))
            print("")
            print("You can run setup again anytime with: repobar setup")
            return
        }

        print("")
        print("Validating token...")

        let authManager = AuthManager.shared
        let isValid = await authManager.validateToken(token, host: "github.com")

        if !isValid {
            print(Terminal.warning("⚠ Token validation failed."))
            print("")
            print("This could mean:")
            print("  • The token is incorrect or expired")
            print("  • GitHub is temporarily unreachable")
            print("")
            print("Would you like to store it anyway? (y/n): ", terminator: "")
            fflush(stdout)

            guard let response = readLine()?.lowercased(), response == "y" || response == "yes" else {
                print("")
                print("Setup cancelled. Run 'repobar setup' to try again.")
                return
            }
        }

        // Store the token
        do {
            try await authManager.login(token: token, host: "github.com")
            print("")
            print(Terminal.success("✓ Token stored successfully!"))

            // Show user info
            if isValid {
                let tokenStore = TokenStore(provider: StaticTokenProvider(token: token))
                let client = GitHubClient(tokenStore: tokenStore)
                if let user = try? await client.currentUser() {
                    print("")
                    print("  Logged in as: \(Terminal.bold(user.login))")
                    if let name = user.name {
                        print("  Name: \(name)")
                    }
                }
            }

            print("")
            print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
            print("")
            print("You're all set! Try these commands:")
            print("")
            print("  repobar repos          List your repositories")
            print("  repobar user           Show your profile")
            print("  repobar --help         See all commands")
            print("")

        } catch {
            print("")
            print(Terminal.error("Failed to store token: \(error.localizedDescription)"))
            print("")
            print("You can try again with: repobar setup")
        }
    }
}

// Helper to check if user is authenticated
func isAuthenticated() async -> Bool {
    let authManager = AuthManager.shared
    let status = await authManager.status(for: "github.com")
    switch status {
    case .authenticated, .tokenFromEnvironment:
        return true
    case .notAuthenticated:
        return false
    }
}
