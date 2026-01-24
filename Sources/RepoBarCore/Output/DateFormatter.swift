import Foundation

/// Cross-platform relative date formatting.
/// `RelativeDateTimeFormatter` is not available on Windows, so we provide our own implementation.
public struct RelativeDateFormatter: Sendable {
    public enum Style: Sendable {
        case abbreviated  // "5m ago", "2d ago"
        case full         // "5 minutes ago", "2 days ago"
    }

    public let style: Style

    public init(style: Style = .abbreviated) {
        self.style = style
    }

    public func string(for date: Date, relativeTo now: Date = Date()) -> String {
        let interval = now.timeIntervalSince(date)

        // Future dates
        if interval < 0 {
            return formatInterval(-interval, future: true)
        }

        return formatInterval(interval, future: false)
    }

    private func formatInterval(_ interval: TimeInterval, future: Bool) -> String {
        let seconds = Int(interval)
        let minutes = seconds / 60
        let hours = minutes / 60
        let days = hours / 24
        let weeks = days / 7
        let months = days / 30
        let years = days / 365

        let suffix = future ? "" : " ago"

        switch style {
        case .abbreviated:
            if seconds < 60 {
                return "now"
            } else if minutes < 60 {
                return "\(minutes)m\(suffix)"
            } else if hours < 24 {
                return "\(hours)h\(suffix)"
            } else if days < 7 {
                return "\(days)d\(suffix)"
            } else if weeks < 5 {
                return "\(weeks)w\(suffix)"
            } else if months < 12 {
                return "\(months)mo\(suffix)"
            } else {
                return "\(years)y\(suffix)"
            }

        case .full:
            if seconds < 60 {
                return "just now"
            } else if minutes == 1 {
                return future ? "in 1 minute" : "1 minute ago"
            } else if minutes < 60 {
                return future ? "in \(minutes) minutes" : "\(minutes) minutes ago"
            } else if hours == 1 {
                return future ? "in 1 hour" : "1 hour ago"
            } else if hours < 24 {
                return future ? "in \(hours) hours" : "\(hours) hours ago"
            } else if days == 1 {
                return future ? "tomorrow" : "yesterday"
            } else if days < 7 {
                return future ? "in \(days) days" : "\(days) days ago"
            } else if weeks == 1 {
                return future ? "in 1 week" : "1 week ago"
            } else if weeks < 5 {
                return future ? "in \(weeks) weeks" : "\(weeks) weeks ago"
            } else if months == 1 {
                return future ? "in 1 month" : "1 month ago"
            } else if months < 12 {
                return future ? "in \(months) months" : "\(months) months ago"
            } else if years == 1 {
                return future ? "in 1 year" : "1 year ago"
            } else {
                return future ? "in \(years) years" : "\(years) years ago"
            }
        }
    }
}

// MARK: - Convenience

extension Date {
    /// Format this date relative to now.
    public func relativeString(style: RelativeDateFormatter.Style = .abbreviated) -> String {
        RelativeDateFormatter(style: style).string(for: self)
    }
}
