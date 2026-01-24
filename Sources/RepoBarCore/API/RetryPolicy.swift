import Foundation

/// Configuration for retry behavior with exponential backoff.
public struct RetryPolicy: Sendable {
    /// Maximum number of retry attempts.
    public let maxRetries: Int

    /// Base delay between retries in seconds.
    public let baseDelay: TimeInterval

    /// Maximum delay between retries in seconds.
    public let maxDelay: TimeInterval

    /// Multiplier for exponential backoff.
    public let multiplier: Double

    /// Whether to add jitter to prevent thundering herd.
    public let jitter: Bool

    /// Default retry policy: 3 retries, 1s base delay, 30s max, 2x multiplier.
    public static let `default` = RetryPolicy(
        maxRetries: 3,
        baseDelay: 1.0,
        maxDelay: 30.0,
        multiplier: 2.0,
        jitter: true
    )

    /// No retries - fail immediately on first error.
    public static let none = RetryPolicy(
        maxRetries: 0,
        baseDelay: 0,
        maxDelay: 0,
        multiplier: 1.0,
        jitter: false
    )

    /// Aggressive retry for important operations.
    public static let aggressive = RetryPolicy(
        maxRetries: 5,
        baseDelay: 0.5,
        maxDelay: 60.0,
        multiplier: 2.0,
        jitter: true
    )

    public init(
        maxRetries: Int,
        baseDelay: TimeInterval,
        maxDelay: TimeInterval,
        multiplier: Double,
        jitter: Bool
    ) {
        self.maxRetries = max(0, maxRetries)
        self.baseDelay = max(0, baseDelay)
        self.maxDelay = max(baseDelay, maxDelay)
        self.multiplier = max(1.0, multiplier)
        self.jitter = jitter
    }

    /// Calculate delay for a given attempt number (0-indexed).
    public func delay(forAttempt attempt: Int) -> TimeInterval {
        guard attempt > 0 else { return 0 }

        // Calculate exponential delay
        let exponentialDelay = baseDelay * pow(multiplier, Double(attempt - 1))
        var delay = min(exponentialDelay, maxDelay)

        // Add jitter (0-25% of delay)
        if jitter {
            let jitterRange = delay * 0.25
            delay += Double.random(in: 0...jitterRange)
        }

        return delay
    }

    /// Check if an error is retryable.
    public func shouldRetry(error: Error, attempt: Int) -> Bool {
        guard attempt < maxRetries else { return false }

        // Retry on network errors
        if let urlError = error as? URLError {
            switch urlError.code {
            case .timedOut,
                 .cannotConnectToHost,
                 .networkConnectionLost,
                 .dnsLookupFailed,
                 .notConnectedToInternet,
                 .secureConnectionFailed:
                return true
            default:
                return false
            }
        }

        // Retry on server errors (5xx)
        if let githubError = error as? GitHubError {
            switch githubError {
            case .httpError(let statusCode):
                return statusCode >= 500 && statusCode < 600
            case .networkError:
                return true
            default:
                return false
            }
        }

        return false
    }

    /// Check if an HTTP status code is retryable.
    public func shouldRetry(statusCode: Int, attempt: Int) -> Bool {
        guard attempt < maxRetries else { return false }

        // Retry on server errors and rate limiting (with backoff)
        switch statusCode {
        case 500, 502, 503, 504:
            return true
        case 429: // Too Many Requests
            return true
        default:
            return false
        }
    }
}
