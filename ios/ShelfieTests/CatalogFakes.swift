import Foundation
import ShelfieKit

extension SearchItem {
  static let fixture = SearchItem(
    provider: .tmdb,
    mediaType: .movie,
    externalId: "603",
    title: "The Matrix",
    year: 1999,
    creator: "Lana Wachowski",
    coverUrl: nil,
    inLibrary: false
  )
}

extension LibraryItem {
  static let fixture = LibraryItem(
    id: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!,
    provider: .tmdb,
    mediaType: .movie,
    externalId: "603",
    title: "The Matrix",
    year: 1999,
    creator: "Lana Wachowski",
    coverUrl: nil,
    rating: nil,
    status: .planned,
    addedAt: "2026-01-01T00:00:00Z",
    updatedAt: "2026-01-01T00:00:00Z"
  )
}

extension RatingPoint {
  static let fixture = RatingPoint(
    id: UUID(uuidString: "00000000-0000-0000-0000-000000000701")!,
    kind: .pro,
    text: "Güçlü",
    createdAt: "2026-01-01T00:00:00Z"
  )
}

extension LibraryDetail {
  static let fixture = LibraryDetail(
    id: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!,
    provider: .tmdb,
    mediaType: .movie,
    externalId: "603",
    title: "The Matrix",
    year: 1999,
    creator: "Lana Wachowski",
    coverUrl: nil,
    rating: nil,
    review: nil,
    status: .planned,
    addedAt: "2026-01-01T00:00:00Z",
    updatedAt: "2026-01-01T00:00:00Z"
  )
}

final class FailingSaveStore: RefreshTokenStore, @unchecked Sendable {
  var token: String?
  var failSaves = false
  var clearCount = 0

  func save(_ token: String) throws {
    if failSaves {
      throw NSError(domain: "test", code: 1)
    }
    self.token = token
  }

  func load() throws -> String? { token }

  func clear() throws {
    token = nil
    clearCount += 1
  }
}

final class FakeCatalogClient: CatalogProviding, @unchecked Sendable {
  var searchResults: [Result<SearchResponse, CatalogError>] = [
    .success(SearchResponse(items: [.fixture], warnings: []))
  ]
  var libraryResults: [Result<LibraryListResponse, CatalogError>] = [
    .success(LibraryListResponse(items: [.fixture], offset: 0, limit: 50, total: 1))
  ]
  var addResults: [Result<LibraryItem, CatalogError>] = [.success(.fixture)]
  var updateResults: [Result<LibraryItem, CatalogError>] = [.success(.fixture)]
  var detailResults: [Result<LibraryDetail, CatalogError>] = [.success(.fixture)]
  var updateDetailResults: [Result<LibraryDetail, CatalogError>] = [.success(.fixture)]
  var pointResults: [Result<RatingPoint, CatalogError>] = [.success(.fixture)]
  var deletePointFails: CatalogError?
  var rankedResults: [Result<RankedList, CatalogError>] = [
    .success(RankedList(mediaType: .movie, capacity: 10, entries: []))
  ]
  var listsOverviewResults: [Result<ListsOverview, CatalogError>] = [
    .success(
      ListsOverview(
        rated: MediaType.allCases.map { ListCount(mediaType: $0, count: 0) },
        planned: MediaType.allCases.map { ListCount(mediaType: $0, count: 0) }))
  ]
  var searchThrowsCancellation = false
  var libraryDelays: [Duration?] = []
  var manualLibraryResponses = false
  private var pendingLibrary: [(result: LibraryListResponse, continuation: CheckedContinuation<LibraryListResponse, Error>)] = []

  private(set) var lastSearchType: MediaType?
  private(set) var searchCalls = 0
  private(set) var lastLibraryType: MediaType?
  private(set) var lastLibraryStatus: LibraryStatus?
  private(set) var lastLibrarySort: LibrarySort?
  private(set) var lastLibraryRated: Bool?
  private(set) var libraryCalls = 0
  private(set) var addCalls = 0
  private(set) var lastAddStatus: LibraryStatus?
  private(set) var lastAddAccessToken: String?
  private(set) var lastDetailStatus: LibraryStatus?
  private(set) var lastDetailRating: Double?
  private(set) var lastDetailReview: String?
  private(set) var lastPointKind: RatingPointKind?
  private(set) var lastPointText: String?
  private(set) var deletedPointIDs: [UUID] = []
  private(set) var lastRankedType: MediaType?
  private(set) var lastRankedEntryID: UUID?
  private(set) var lastRankedOrder: [UUID] = []

  func search(
    query: String, type: MediaType?, limit: Int, accessToken: String
  ) async throws -> SearchResponse {
    lastSearchType = type
    searchCalls += 1
    if searchThrowsCancellation {
      throw CancellationError()
    }
    return try pop(&searchResults)
  }

  func library(
    type: MediaType?, status: LibraryStatus?, rated: Bool?, sort: LibrarySort, offset: Int,
    limit: Int, accessToken: String
  ) async throws -> LibraryListResponse {
    lastLibraryType = type
    lastLibraryStatus = status
    lastLibraryRated = rated
    lastLibrarySort = sort
    libraryCalls += 1
    let result = try pop(&libraryResults)
    if manualLibraryResponses {
      return try await withCheckedThrowingContinuation { continuation in
        pendingLibrary.append((result, continuation))
      }
    }
    let delay = libraryDelays.isEmpty ? nil : libraryDelays.removeFirst()
    if let delay {
      try? await Task.sleep(for: delay)
    }
    return result
  }

  func listsOverview(accessToken: String) async throws -> ListsOverview {
    try pop(&listsOverviewResults)
  }

  func rankedList(mediaType: MediaType, accessToken: String) async throws -> RankedList {
    lastRankedType = mediaType
    return try pop(&rankedResults)
  }

  func addRankedEntry(
    mediaType: MediaType, libraryEntryID: UUID, accessToken: String
  ) async throws -> RankedList {
    lastRankedType = mediaType
    lastRankedEntryID = libraryEntryID
    return try pop(&rankedResults)
  }

  func removeRankedEntry(
    mediaType: MediaType, libraryEntryID: UUID, accessToken: String
  ) async throws -> RankedList {
    lastRankedType = mediaType
    lastRankedEntryID = libraryEntryID
    return try pop(&rankedResults)
  }

  func reorderRankedEntries(
    mediaType: MediaType, entryIDs: [UUID], accessToken: String
  ) async throws -> RankedList {
    lastRankedType = mediaType
    lastRankedOrder = entryIDs
    return try pop(&rankedResults)
  }

  func libraryDetail(id: UUID, accessToken: String) async throws -> LibraryDetail {
    try pop(&detailResults)
  }

  func updateDetail(
    id: UUID, status: LibraryStatus, rating: Double?, review: String?, accessToken: String
  ) async throws -> LibraryDetail {
    lastDetailStatus = status
    lastDetailRating = rating
    lastDetailReview = review
    let item = try pop(&updateDetailResults)
    return LibraryDetail(
      id: item.id,
      provider: item.provider,
      mediaType: item.mediaType,
      externalId: item.externalId,
      title: item.title,
      year: item.year,
      creator: item.creator,
      coverUrl: item.coverUrl,
      rating: rating,
      review: review,
      status: status,
      addedAt: item.addedAt,
      updatedAt: item.updatedAt
    )
  }

  func addPoint(
    id: UUID, kind: RatingPointKind, text: String, accessToken: String
  ) async throws -> RatingPoint {
    lastPointKind = kind
    lastPointText = text
    return try pop(&pointResults)
  }

  func deletePoint(id: UUID, pointId: UUID, accessToken: String) async throws {
    if let deletePointFails {
      throw deletePointFails
    }
    deletedPointIDs.append(pointId)
  }

  func add(
    provider: MetadataProvider, mediaType: MediaType, externalId: String,
    status: LibraryStatus?, accessToken: String
  ) async throws -> LibraryItem {
    addCalls += 1
    lastAddStatus = status
    lastAddAccessToken = accessToken
    var item = try pop(&addResults)
    if let status {
      item = LibraryItem(
        id: item.id, provider: item.provider, mediaType: item.mediaType,
        externalId: item.externalId, title: item.title, year: item.year,
        creator: item.creator, coverUrl: item.coverUrl, rating: item.rating, status: status,
        addedAt: item.addedAt, updatedAt: item.updatedAt)
    }
    return item
  }

  func updateStatus(
    id: UUID, status: LibraryStatus, accessToken: String
  ) async throws -> LibraryItem {
    var item = try pop(&updateResults)
    item = LibraryItem(
      id: item.id,
      provider: item.provider,
      mediaType: item.mediaType,
      externalId: item.externalId,
      title: item.title,
      year: item.year,
      creator: item.creator,
      coverUrl: item.coverUrl,
      rating: item.rating,
      status: status,
      addedAt: item.addedAt,
      updatedAt: item.updatedAt
    )
    return item
  }

  var pendingLibraryCount: Int { pendingLibrary.count }

  func resumeLibrary(at index: Int) {
    guard index < pendingLibrary.count else { return }
    let pending = pendingLibrary[index]
    pending.continuation.resume(returning: pending.result)
  }

  private func pop<T>(_ results: inout [Result<T, CatalogError>]) throws -> T {
    guard !results.isEmpty else { throw CatalogError.server }
    return try results.removeFirst().get()
  }
}
