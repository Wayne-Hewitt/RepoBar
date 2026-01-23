import ArgumentParser
import RepoBarCore

struct UserCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "user",
        abstract: "Show authenticated user info"
    )

    @Flag(name: .long, help: "Output as JSON")
    var json: Bool = false

    func run() async throws {
        let client = GitHubClient.shared
        let user = try await client.currentUser()

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(user)
            print(String(data: data, encoding: .utf8) ?? "{}")
        } else {
            print("Username: \(user.login)")
            if let name = user.name {
                print("Name: \(name)")
            }
            if let email = user.email {
                print("Email: \(email)")
            }
            if let repos = user.publicRepos {
                print("Public repos: \(repos)")
            }
            if let followers = user.followers {
                print("Followers: \(followers)")
            }
            print("URL: \(user.htmlUrl)")
        }
    }
}
