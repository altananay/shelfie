import Foundation

public enum MediaType: String, Codable, CaseIterable, Sendable {
  case movie
  case tv
  case book
  case game

  public var label: String {
    switch self {
    case .movie: "Film"
    case .tv: "Dizi"
    case .book: "Kitap"
    case .game: "Oyun"
    }
  }
}

public enum MetadataProvider: String, Codable, Sendable {
  case tmdb
  case openLibrary = "open_library"
  case rawg

  public var label: String {
    switch self {
    case .tmdb: "TMDB"
    case .openLibrary: "Open Library"
    case .rawg: "RAWG"
    }
  }
}

public enum LibraryStatus: String, Codable, CaseIterable, Sendable {
  case planned
  case inProgress = "in_progress"
  case completed
  case dropped

  public var label: String {
    switch self {
    case .planned: "Planlandı"
    case .inProgress: "Devam ediyor"
    case .completed: "Bitirdim"
    case .dropped: "Bıraktım"
    }
  }
}

public struct SearchItem: Codable, Identifiable, Sendable, Equatable {
  public let provider: MetadataProvider
  public let mediaType: MediaType
  public let externalId: String
  public let title: String
  public let year: Int?
  public let creator: String?
  public let coverUrl: String?
  public let inLibrary: Bool

  public var id: String { "\(provider.rawValue)|\(mediaType.rawValue)|\(externalId)" }

  public init(
    provider: MetadataProvider,
    mediaType: MediaType,
    externalId: String,
    title: String,
    year: Int?,
    creator: String?,
    coverUrl: String?,
    inLibrary: Bool
  ) {
    self.provider = provider
    self.mediaType = mediaType
    self.externalId = externalId
    self.title = title
    self.year = year
    self.creator = creator
    self.coverUrl = coverUrl
    self.inLibrary = inLibrary
  }
}

public struct SearchResponse: Codable, Sendable {
  public let items: [SearchItem]
  public let warnings: [String]

  public init(items: [SearchItem], warnings: [String]) {
    self.items = items
    self.warnings = warnings
  }
}

public struct LibraryItem: Codable, Identifiable, Sendable, Equatable {
  public let id: UUID
  public let provider: MetadataProvider
  public let mediaType: MediaType
  public let externalId: String
  public let title: String
  public let year: Int?
  public let creator: String?
  public let coverUrl: String?
  public let status: LibraryStatus
  public let addedAt: String
  public let updatedAt: String

  public init(
    id: UUID,
    provider: MetadataProvider,
    mediaType: MediaType,
    externalId: String,
    title: String,
    year: Int?,
    creator: String?,
    coverUrl: String?,
    status: LibraryStatus,
    addedAt: String,
    updatedAt: String
  ) {
    self.id = id
    self.provider = provider
    self.mediaType = mediaType
    self.externalId = externalId
    self.title = title
    self.year = year
    self.creator = creator
    self.coverUrl = coverUrl
    self.status = status
    self.addedAt = addedAt
    self.updatedAt = updatedAt
  }
}

public struct LibraryListResponse: Codable, Sendable {
  public let items: [LibraryItem]
  public let offset: Int
  public let limit: Int
  public let total: Int

  public init(items: [LibraryItem], offset: Int, limit: Int, total: Int) {
    self.items = items
    self.offset = offset
    self.limit = limit
    self.total = total
  }
}

public enum CatalogError: Error, Sendable, Equatable {
  case unauthorized
  case duplicate
  case providerUnavailable
  case validation(String)
  case unreachable
  case server
}
