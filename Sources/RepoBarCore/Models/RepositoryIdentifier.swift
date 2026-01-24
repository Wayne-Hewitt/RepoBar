import Foundation

/// Error for repository identifier parsing.
public enum RepositoryIdentifierError: Error, LocalizedError, Sendable {
    case invalidFormat(String)

    public var errorDescription: String? {
        switch self {
        case .invalidFormat(let input):
            return "Invalid repository format: '\(input)'. Expected owner/name format (e.g., apple/swift)"
        }
    }
}

/// Parsed repository identifier (owner/name).
public struct RepositoryIdentifier: Sendable, Equatable {
    public let owner: String
    public let name: String

    /// Full name in owner/name format.
    public var fullName: String {
        "\(owner)/\(name)"
    }

    public init(_ input: String) throws {
        let parts = input.split(separator: "/", maxSplits: 1)
        guard parts.count == 2,
              !parts[0].isEmpty,
              !parts[1].isEmpty else {
            throw RepositoryIdentifierError.invalidFormat(input)
        }

        // Validate no additional slashes in name
        guard !parts[1].contains("/") else {
            throw RepositoryIdentifierError.invalidFormat(input)
        }

        self.owner = String(parts[0])
        self.name = String(parts[1])
    }

    public init(owner: String, name: String) {
        self.owner = owner
        self.name = name
    }
}
