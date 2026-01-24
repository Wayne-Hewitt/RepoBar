import ArgumentParser
import RepoBarCore

/// Extension to allow RepositoryIdentifier to be used as an argument.
extension RepoBarCore.RepositoryIdentifier: ExpressibleByArgument {
    public init?(argument: String) {
        try? self.init(argument)
    }
}
