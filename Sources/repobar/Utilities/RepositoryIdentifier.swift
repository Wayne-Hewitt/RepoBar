import ArgumentParser

/// Parsed repository identifier (owner/name).
struct RepositoryIdentifier {
    let owner: String
    let name: String

    init(_ input: String) throws {
        let parts = input.split(separator: "/", maxSplits: 1)
        guard parts.count == 2 else {
            throw ValidationError("Repository must be in owner/name format (e.g., apple/swift)")
        }
        self.owner = String(parts[0])
        self.name = String(parts[1])
    }
}
