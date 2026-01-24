import Foundation

/// GitHub release.
public struct Release: Codable, Sendable, Identifiable {
    public let id: Int
    public let tagName: String
    public let name: String?
    public let body: String?
    public let draft: Bool
    public let prerelease: Bool
    public let htmlUrl: String
    public let tarballUrl: String?
    public let zipballUrl: String?
    public let author: IssueUser?
    public let assets: [ReleaseAsset]
    public let createdAt: Date?
    public let publishedAt: Date?

    public init(
        id: Int,
        tagName: String,
        name: String? = nil,
        body: String? = nil,
        draft: Bool = false,
        prerelease: Bool = false,
        htmlUrl: String,
        tarballUrl: String? = nil,
        zipballUrl: String? = nil,
        author: IssueUser? = nil,
        assets: [ReleaseAsset] = [],
        createdAt: Date? = nil,
        publishedAt: Date? = nil
    ) {
        self.id = id
        self.tagName = tagName
        self.name = name
        self.body = body
        self.draft = draft
        self.prerelease = prerelease
        self.htmlUrl = htmlUrl
        self.tarballUrl = tarballUrl
        self.zipballUrl = zipballUrl
        self.author = author
        self.assets = assets
        self.createdAt = createdAt
        self.publishedAt = publishedAt
    }
}

public struct ReleaseAsset: Codable, Sendable, Identifiable {
    public let id: Int
    public let name: String
    public let label: String?
    public let contentType: String
    public let size: Int
    public let downloadCount: Int
    public let browserDownloadUrl: String
    public let createdAt: Date?
    public let updatedAt: Date?

    public init(
        id: Int,
        name: String,
        label: String? = nil,
        contentType: String,
        size: Int,
        downloadCount: Int,
        browserDownloadUrl: String,
        createdAt: Date? = nil,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.label = label
        self.contentType = contentType
        self.size = size
        self.downloadCount = downloadCount
        self.browserDownloadUrl = browserDownloadUrl
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
