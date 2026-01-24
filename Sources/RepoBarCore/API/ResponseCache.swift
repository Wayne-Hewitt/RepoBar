import Foundation

/// In-memory cache for GitHub API responses using ETags.
/// Reduces API calls by returning cached data when server returns 304 Not Modified.
public actor ResponseCache {
    /// Shared singleton instance.
    public static let shared = ResponseCache()

    /// Cache entry containing response data and metadata.
    struct CacheEntry {
        let data: Data
        let etag: String
        let cachedAt: Date
    }

    /// Maximum number of entries to keep in cache.
    private let maxEntries: Int

    /// Maximum age of cache entries in seconds (default: 5 minutes).
    private let maxAge: TimeInterval

    /// Cache storage keyed by URL string.
    private var cache: [String: CacheEntry] = [:]

    /// Order of keys for LRU eviction.
    private var accessOrder: [String] = []

    public init(maxEntries: Int = 100, maxAge: TimeInterval = 300) {
        self.maxEntries = maxEntries
        self.maxAge = maxAge
    }

    /// Get cached data and ETag for a URL.
    /// Returns nil if no cache entry exists or entry has expired.
    public func get(for url: URL) -> (data: Data, etag: String)? {
        let key = url.absoluteString

        guard let entry = cache[key] else {
            return nil
        }

        // Check if entry has expired
        if Date().timeIntervalSince(entry.cachedAt) > maxAge {
            cache.removeValue(forKey: key)
            accessOrder.removeAll { $0 == key }
            return nil
        }

        // Update access order for LRU
        updateAccessOrder(key)

        return (entry.data, entry.etag)
    }

    /// Get just the ETag for conditional requests.
    public func etag(for url: URL) -> String? {
        let key = url.absoluteString
        guard let entry = cache[key] else { return nil }

        // Return ETag even if expired - server will validate
        return entry.etag
    }

    /// Store response data with ETag.
    public func set(data: Data, etag: String, for url: URL) {
        let key = url.absoluteString

        // Remove old entry if exists
        if cache[key] != nil {
            accessOrder.removeAll { $0 == key }
        }

        // Evict oldest entries if at capacity
        while cache.count >= maxEntries, let oldestKey = accessOrder.first {
            cache.removeValue(forKey: oldestKey)
            accessOrder.removeFirst()
        }

        // Store new entry
        cache[key] = CacheEntry(data: data, etag: etag, cachedAt: Date())
        accessOrder.append(key)
    }

    /// Clear all cached entries.
    public func clear() {
        cache.removeAll()
        accessOrder.removeAll()
    }

    /// Remove a specific entry.
    public func remove(for url: URL) {
        let key = url.absoluteString
        cache.removeValue(forKey: key)
        accessOrder.removeAll { $0 == key }
    }

    /// Get cache statistics.
    public func stats() -> CacheStats {
        CacheStats(
            entryCount: cache.count,
            maxEntries: maxEntries,
            maxAge: maxAge
        )
    }

    private func updateAccessOrder(_ key: String) {
        accessOrder.removeAll { $0 == key }
        accessOrder.append(key)
    }
}

/// Cache statistics for monitoring.
public struct CacheStats: Sendable {
    public let entryCount: Int
    public let maxEntries: Int
    public let maxAge: TimeInterval

    public var utilizationPercent: Double {
        guard maxEntries > 0 else { return 0 }
        return Double(entryCount) / Double(maxEntries) * 100
    }
}
