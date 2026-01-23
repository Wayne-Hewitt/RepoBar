import Foundation

/// Supported output formats for CLI commands.
public enum OutputFormat: String, CaseIterable, Sendable {
    case table
    case json
    case csv
    case plain  // Simple text output

    /// Parse from string, defaulting to table.
    public init(from string: String) {
        self = OutputFormat(rawValue: string.lowercased()) ?? .table
    }

    /// All format names for help text.
    public static var allNames: String {
        allCases.map(\.rawValue).joined(separator: ", ")
    }
}

/// CSV formatter for data export.
public struct CSVFormatter: Sendable {
    private var rows: [[String]] = []
    private let headers: [String]

    public init(headers: [String]) {
        self.headers = headers
    }

    /// Add a row of values.
    public mutating func addRow(_ values: [String]) {
        rows.append(values)
    }

    /// Render as CSV string.
    public func render(includeHeader: Bool = true) -> String {
        var output: [String] = []

        if includeHeader {
            output.append(formatRow(headers))
        }

        for row in rows {
            output.append(formatRow(row))
        }

        return output.joined(separator: "\n")
    }

    private func formatRow(_ values: [String]) -> String {
        values.map { escapeCSV($0) }.joined(separator: ",")
    }

    private func escapeCSV(_ value: String) -> String {
        // If value contains comma, quote, newline, or carriage return, wrap in quotes (per RFC 4180)
        if value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r") {
            let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return value
    }
}

// MARK: - Repository CSV

extension CSVFormatter {
    /// Create CSV formatter for repositories.
    public static func repositoryCSV() -> CSVFormatter {
        CSVFormatter(headers: [
            "name", "full_name", "visibility", "language", "stars",
            "forks", "issues", "url", "description", "updated_at"
        ])
    }

    /// Create CSV formatter for issues.
    public static func issueCSV() -> CSVFormatter {
        CSVFormatter(headers: [
            "number", "state", "title", "author", "labels",
            "comments", "url", "created_at", "updated_at"
        ])
    }

    /// Create CSV formatter for pull requests.
    public static func pullRequestCSV() -> CSVFormatter {
        CSVFormatter(headers: [
            "number", "state", "title", "author", "draft",
            "head", "base", "url", "created_at", "updated_at"
        ])
    }

    /// Create CSV formatter for local repositories.
    public static func localRepoCSV() -> CSVFormatter {
        CSVFormatter(headers: [
            "name", "owner", "path", "branch", "dirty",
            "ahead", "behind", "remote_url", "last_commit"
        ])
    }
}
