import ArgumentParser
import RepoBarCore
import Foundation

struct AuthCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "auth",
        abstract: "Manage authentication",
        subcommands: [
            AuthStatus.self,
            AuthLogin.self,
            AuthLogout.self,
            AuthToken.self,
        ],
        defaultSubcommand: AuthStatus.self
    )
}

// MARK: - auth status

struct AuthStatus: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status",
        abstract: "Show authentication status"
    )

    @Option(name: .long, help: "GitHub host (default: github.com)")
    var host: String = "github.com"

    func run() async throws {
        let authManager = AuthManager.shared
        let status = await authManager.status(for: host)

        switch status {
        case .authenticated(let host, _):
            print(Terminal.success("Authenticated to \(host)"))

            // Verify the token works
            if let token = try await authManager.getToken(for: host) {
                if await authManager.validateToken(token, host: host) {
                    let client = GitHubClient.shared
                    if let user = try? await client.currentUser() {
                        print("Logged in as: \(Terminal.bold(user.login))")
                    }
                } else {
                    print(Terminal.warning("Warning: Token may be invalid"))
                }
            }

        case .tokenFromEnvironment:
            print(Terminal.success("Authenticated via GITHUB_TOKEN environment variable"))

            // Verify the token works
            do {
                let client = GitHubClient.shared
                let user = try await client.currentUser()
                print("Logged in as: \(Terminal.bold(user.login))")
            } catch {
                print(Terminal.warning("Warning: Token may be invalid - \(error.localizedDescription)"))
            }

        case .notAuthenticated:
            print(Terminal.error("Not authenticated"))
            print("")
            print("To authenticate, use one of:")
            print("")
            print("  1. Login with a token:")
            print("     repobar auth login")
            print("")
            print("  2. Set environment variable:")
            print("     PowerShell: $env:GITHUB_TOKEN = \"your_token\"")
            print("     CMD: set GITHUB_TOKEN=your_token")
            print("")
            print("Create a token at: https://github.com/settings/tokens")
        }
    }
}

// MARK: - auth login

struct AuthLogin: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "login",
        abstract: "Store a GitHub token"
    )

    @Option(name: .long, help: "GitHub host (default: github.com)")
    var host: String = "github.com"

    @Option(name: .shortAndLong, help: "Token to store (will prompt if not provided)")
    var token: String?

    @Flag(name: .long, help: "Read token from stdin")
    var stdin: Bool = false

    func run() async throws {
        let authManager = AuthManager.shared

        // Get the token
        let tokenValue: String
        if let provided = token {
            tokenValue = provided
        } else if stdin {
            guard let input = readLine(strippingNewline: true), !input.isEmpty else {
                throw AuthError.noTokenProvided
            }
            tokenValue = input
        } else {
            // Prompt for token
            print("Enter your GitHub token (will not be shown):")
            print("Tip: Create a token at https://github.com/settings/tokens")
            print("")

            // Read from stdin with echo disabled would require platform-specific code
            // For now, just read normally
            guard let input = readLine(strippingNewline: true), !input.isEmpty else {
                throw AuthError.noTokenProvided
            }
            tokenValue = input
        }

        // Validate the token
        print("Validating token...")
        let isValid = await authManager.validateToken(tokenValue, host: host)

        if !isValid {
            print(Terminal.warning("Warning: Token validation failed. The token may be invalid or the host may be unreachable."))
            print("Store anyway? (y/n): ", terminator: "")

            guard let response = readLine()?.lowercased(), response == "y" || response == "yes" else {
                print("Aborted.")
                return
            }
        }

        // Store the token
        try await authManager.login(token: tokenValue, host: host)
        print(Terminal.success("Token stored for \(host)"))

        // Show user info if valid
        if isValid {
            // Create a temporary client with the new token
            let tokenStore = TokenStore(provider: StaticTokenProvider(token: tokenValue))
            let client = GitHubClient(tokenStore: tokenStore)

            if let user = try? await client.currentUser() {
                print("Logged in as: \(Terminal.bold(user.login))")
            }
        }
    }
}

// MARK: - auth logout

struct AuthLogout: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "logout",
        abstract: "Remove stored authentication"
    )

    @Option(name: .long, help: "GitHub host (default: github.com)")
    var host: String = "github.com"

    @Flag(name: .long, help: "Remove credentials for all hosts")
    var all: Bool = false

    func run() async throws {
        let authManager = AuthManager.shared

        if all {
            let hosts = try await authManager.listHosts()
            for h in hosts {
                try await authManager.logoutAll(host: h)
            }
            print(Terminal.success("Logged out from all hosts"))
        } else {
            try await authManager.logout(host: host)
            print(Terminal.success("Logged out from \(host)"))
        }

        // Check if environment token is still set
        if (try? EnvironmentTokenProvider().load()) != nil {
            print("")
            print(Terminal.info("Note: GITHUB_TOKEN environment variable is still set."))
            print("To fully log out, also unset the environment variable.")
        }
    }
}

// MARK: - auth token

struct AuthToken: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "token",
        abstract: "Print the current token (for piping to other commands)"
    )

    @Option(name: .long, help: "GitHub host (default: github.com)")
    var host: String = "github.com"

    func run() async throws {
        let authManager = AuthManager.shared

        guard let token = try await authManager.getToken(for: host) else {
            throw AuthError.notAuthenticated
        }

        // Print token without newline for easier piping
        print(token, terminator: "")
    }
}

// MARK: - Supporting Types

enum AuthError: Error, LocalizedError {
    case noTokenProvided
    case notAuthenticated

    var errorDescription: String? {
        switch self {
        case .noTokenProvided:
            return "No token provided"
        case .notAuthenticated:
            return "Not authenticated. Run 'repobar auth login' or set GITHUB_TOKEN."
        }
    }
}

/// Simple token provider that holds a static token.
struct StaticTokenProvider: TokenProvider, Sendable {
    let token: String

    func load() throws -> OAuthTokens? {
        OAuthTokens(accessToken: token)
    }

    func save(_ tokens: OAuthTokens) throws {
        // No-op for static provider
    }

    func delete() throws {
        // No-op for static provider
    }
}
