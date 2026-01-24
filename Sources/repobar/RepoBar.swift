import ArgumentParser
import RepoBarCore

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
        ],
        defaultSubcommand: ReposCommand.self
    )
}
