import Foundation

/// Pagination information parsed from GitHub API Link headers.
public struct PaginationInfo: Sendable {
    public let nextPage: Int?
    public let prevPage: Int?
    public let lastPage: Int?
    public let firstPage: Int?

    public var hasNextPage: Bool { nextPage != nil }
    public var hasPrevPage: Bool { prevPage != nil }

    public init(
        nextPage: Int? = nil,
        prevPage: Int? = nil,
        lastPage: Int? = nil,
        firstPage: Int? = nil
    ) {
        self.nextPage = nextPage
        self.prevPage = prevPage
        self.lastPage = lastPage
        self.firstPage = firstPage
    }

    /// Parse pagination from GitHub API Link header.
    /// Example: `<https://api.github.com/user/repos?page=2>; rel="next", <https://api.github.com/user/repos?page=5>; rel="last"`
    public static func parse(linkHeader: String?) -> PaginationInfo {
        guard let header = linkHeader else {
            return PaginationInfo()
        }

        var nextPage: Int?
        var prevPage: Int?
        var lastPage: Int?
        var firstPage: Int?

        let links = header.components(separatedBy: ",")
        for link in links {
            let parts = link.components(separatedBy: ";")
            guard parts.count >= 2 else { continue }

            let urlPart = parts[0].trimmingCharacters(in: .whitespaces)
            let relPart = parts[1].trimmingCharacters(in: .whitespaces)

            // Extract URL from <...>
            guard urlPart.hasPrefix("<"), urlPart.hasSuffix(">") else { continue }
            let urlString = String(urlPart.dropFirst().dropLast())

            // Extract rel type
            guard relPart.hasPrefix("rel=\""), relPart.hasSuffix("\"") else { continue }
            let rel = String(relPart.dropFirst(5).dropLast())

            // Parse page number from URL
            guard let url = URL(string: urlString),
                  let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                  let pageItem = components.queryItems?.first(where: { $0.name == "page" }),
                  let pageString = pageItem.value,
                  let page = Int(pageString) else { continue }

            switch rel {
            case "next": nextPage = page
            case "prev": prevPage = page
            case "last": lastPage = page
            case "first": firstPage = page
            default: break
            }
        }

        return PaginationInfo(
            nextPage: nextPage,
            prevPage: prevPage,
            lastPage: lastPage,
            firstPage: firstPage
        )
    }
}

/// A paginated response containing items and pagination info.
public struct PaginatedResponse<T: Sendable>: Sendable {
    public let items: [T]
    public let pagination: PaginationInfo

    public init(items: [T], pagination: PaginationInfo) {
        self.items = items
        self.pagination = pagination
    }
}
