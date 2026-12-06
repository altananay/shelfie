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

public enum RatingPointKind: String, Codable, CaseIterable, Sendable {
  case pro
  case con

  public var label: String {
    switch self {
    case .pro: "Artı"
    case .con: "Eksi"
    }
  }

  public var placeholder: String {
    switch self {
    case .pro: "Artı ekle"
    case .con: "Eksi ekle"
    }
  }
}

public struct RatingPoint: Codable, Identifiable, Sendable, Equatable {
  public let id: UUID
  public let kind: RatingPointKind
  public let text: String
  public let createdAt: String

  public init(id: UUID, kind: RatingPointKind, text: String, createdAt: String) {
    self.id = id
    self.kind = kind
    self.text = text
    self.createdAt = createdAt
  }
}

public enum LibrarySort: String, CaseIterable, Sendable {
  case added
  case rating

  public var label: String {
    switch self {
    case .added: "Yeniye göre"
    case .rating: "Puana göre"
    }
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
  public let rating: Double?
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
    rating: Double?,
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
    self.rating = rating
    self.status = status
    self.addedAt = addedAt
    self.updatedAt = updatedAt
  }
}

public struct LibraryDetail: Codable, Identifiable, Sendable, Equatable {
  public let id: UUID
  public let provider: MetadataProvider
  public let mediaType: MediaType
  public let externalId: String
  public let title: String
  public let year: Int?
  public let creator: String?
  public let coverUrl: String?
  public let rating: Double?
  public let review: String?
  public let points: [RatingPoint]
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
    rating: Double?,
    review: String?,
    points: [RatingPoint] = [],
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
    self.rating = rating
    self.review = review
    self.points = points
    self.status = status
    self.addedAt = addedAt
    self.updatedAt = updatedAt
  }
}

public struct ListCount: Codable, Identifiable, Sendable, Equatable {
  public let mediaType: MediaType
  public let count: Int

  public var id: MediaType { mediaType }

  public init(mediaType: MediaType, count: Int) {
    self.mediaType = mediaType
    self.count = count
  }
}

public struct RankedEntry: Codable, Identifiable, Sendable, Equatable {
  public let position: Int
  public let item: LibraryItem

  public var id: UUID { item.id }

  public init(position: Int, item: LibraryItem) {
    self.position = position
    self.item = item
  }
}

public struct RankedList: Codable, Sendable, Equatable {
  public let mediaType: MediaType
  public let capacity: Int
  public let entries: [RankedEntry]

  public init(mediaType: MediaType, capacity: Int, entries: [RankedEntry]) {
    self.mediaType = mediaType
    self.capacity = capacity
    self.entries = entries
  }
}

public struct ListsOverview: Codable, Sendable, Equatable {
  public let rated: [ListCount]
  public let planned: [ListCount]

  public init(rated: [ListCount], planned: [ListCount]) {
    self.rated = rated
    self.planned = planned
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
  case notFound
  case unreachable
  case server
}
