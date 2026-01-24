import Foundation

/// Simple table formatter for CLI output.
public struct TableFormatter: Sendable {
    /// Column definition.
    public struct Column: Sendable {
        public let header: String
        public let alignment: Alignment
        public let minWidth: Int

        public enum Alignment: Sendable {
            case left, right, center
        }

        public init(header: String, alignment: Alignment = .left, minWidth: Int = 0) {
            self.header = header
            self.alignment = alignment
            self.minWidth = minWidth
        }
    }

    private let columns: [Column]
    private var rows: [[String]] = []

    public init(columns: [Column]) {
        self.columns = columns
    }

    /// Add a row of values.
    public mutating func addRow(_ values: [String]) {
        // Pad or truncate to match column count
        var row = values
        while row.count < columns.count {
            row.append("")
        }
        if row.count > columns.count {
            row = Array(row.prefix(columns.count))
        }
        rows.append(row)
    }

    /// Add multiple rows.
    public mutating func addRows(_ rows: [[String]]) {
        for row in rows {
            addRow(row)
        }
    }

    /// Render the table as a string.
    public func render(withHeader: Bool = true, borderStyle: BorderStyle = .simple) -> String {
        guard !columns.isEmpty else { return "" }

        // Calculate column widths
        var widths = columns.enumerated().map { index, col in
            max(col.minWidth, col.header.count)
        }

        for row in rows {
            for (index, value) in row.enumerated() where index < widths.count {
                widths[index] = max(widths[index], stripAnsi(value).count)
            }
        }

        var output: [String] = []

        // Header
        if withHeader {
            let headerRow = columns.enumerated().map { index, col in
                pad(col.header, to: widths[index], alignment: col.alignment)
            }.joined(separator: borderStyle.columnSeparator)

            output.append(headerRow)

            // Header separator
            let separator = widths.map { String(repeating: borderStyle.headerSeparatorChar, count: $0) }
                .joined(separator: borderStyle.columnSeparator)
            output.append(separator)
        }

        // Data rows
        for row in rows {
            let formattedRow = row.enumerated().map { index, value in
                pad(value, to: widths[index], alignment: columns[index].alignment)
            }.joined(separator: borderStyle.columnSeparator)
            output.append(formattedRow)
        }

        return output.joined(separator: "\n")
    }

    // MARK: - Border Styles

    public enum BorderStyle: Sendable {
        case simple      // Space-separated with dashes
        case compact     // Minimal spacing
        case pipes       // Markdown-style pipes

        var columnSeparator: String {
            switch self {
            case .simple: return "  "
            case .compact: return " "
            case .pipes: return " | "
            }
        }

        var headerSeparatorChar: Character {
            switch self {
            case .simple: return "-"
            case .compact: return "-"
            case .pipes: return "-"
            }
        }
    }

    // MARK: - Private Helpers

    private func pad(_ text: String, to width: Int, alignment: Column.Alignment) -> String {
        let visibleLength = stripAnsi(text).count
        let padding = max(0, width - visibleLength)

        switch alignment {
        case .left:
            return text + String(repeating: " ", count: padding)
        case .right:
            return String(repeating: " ", count: padding) + text
        case .center:
            let leftPad = padding / 2
            let rightPad = padding - leftPad
            return String(repeating: " ", count: leftPad) + text + String(repeating: " ", count: rightPad)
        }
    }

    /// Remove ANSI escape sequences for width calculation.
    private func stripAnsi(_ text: String) -> String {
        // Pattern matches ANSI escape sequences
        let pattern = "\u{001B}\\[[0-9;]*m"
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return text
        }
        let range = NSRange(text.startIndex..., in: text)
        return regex.stringByReplacingMatches(in: text, range: range, withTemplate: "")
    }
}

// MARK: - Convenience Extensions

extension TableFormatter {
    /// Create a table from repository data.
    public static func repositoryTable() -> TableFormatter {
        TableFormatter(columns: [
            Column(header: "Repository", minWidth: 20),
            Column(header: "Visibility", minWidth: 8),
            Column(header: "Language", minWidth: 10),
            Column(header: "Stars", alignment: .right, minWidth: 5),
            Column(header: "Updated"),
        ])
    }

    /// Create a table from issue data.
    public static func issueTable() -> TableFormatter {
        TableFormatter(columns: [
            Column(header: "#", alignment: .right, minWidth: 5),
            Column(header: "State", minWidth: 6),
            Column(header: "Title", minWidth: 30),
            Column(header: "Author", minWidth: 12),
            Column(header: "Labels"),
        ])
    }

    /// Create a table from pull request data.
    public static func pullRequestTable() -> TableFormatter {
        TableFormatter(columns: [
            Column(header: "#", alignment: .right, minWidth: 5),
            Column(header: "State", minWidth: 8),
            Column(header: "Title", minWidth: 30),
            Column(header: "Author", minWidth: 12),
            Column(header: "Branch"),
        ])
    }

    /// Create a table from local repository data.
    public static func localRepoTable() -> TableFormatter {
        TableFormatter(columns: [
            Column(header: "Repository", minWidth: 25),
            Column(header: "Branch", minWidth: 12),
            Column(header: "Status", minWidth: 10),
            Column(header: "Last Commit"),
        ])
    }
}
