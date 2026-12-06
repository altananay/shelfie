import Foundation
import Observation
import ShelfieKit

@MainActor
@Observable
final class LibraryDetailViewModel {
  private let client: any CatalogProviding
  private var accessToken: String
  private let refresh: @MainActor () async -> String?
  let entryID: UUID

  private(set) var detail: LibraryDetail?
  private(set) var isLoading = false
  private(set) var isSaving = false
  private(set) var isMutatingPoint = false
  private(set) var isAddingToRanked = false
  private(set) var rankedAdded = false
  private(set) var points: [RatingPoint] = []
  private(set) var error: CatalogError?

  var status: LibraryStatus = .planned
  var rating: Double?
  var review = ""

  init(
    client: any CatalogProviding,
    accessToken: String,
    entryID: UUID,
    refresh: @escaping @MainActor () async -> String? = { nil }
  ) {
    self.client = client
    self.accessToken = accessToken
    self.entryID = entryID
    self.refresh = refresh
  }

  func load() async {
    isLoading = true
    error = nil
    defer { isLoading = false }
    do {
      let loaded = try await run { token in
        try await client.libraryDetail(id: entryID, accessToken: token)
      }
      detail = loaded
      status = loaded.status
      rating = loaded.rating
      review = loaded.review ?? ""
      points = loaded.points
      rankedAdded = false
      if let ranked = try? await run({ token in
        try await client.rankedList(mediaType: loaded.mediaType, accessToken: token)
      }) {
        rankedAdded = ranked.entries.contains { $0.id == entryID }
      }
    } catch let catalogError as CatalogError {
      error = catalogError
    } catch {
      self.error = .server
    }
  }

  func save() async -> Bool {
    isSaving = true
    error = nil
    defer { isSaving = false }
    do {
      let updated = try await run { token in
        try await client.updateDetail(
          id: entryID,
          status: status,
          rating: rating,
          review: review.trimmingCharacters(in: .whitespacesAndNewlines),
          accessToken: token)
      }
      detail = updated
      rating = updated.rating
      review = updated.review ?? ""
      return true
    } catch let catalogError as CatalogError {
      error = catalogError
      return false
    } catch {
      self.error = .server
      return false
    }
  }

  func clearRating() {
    rating = nil
  }

  func addToRanked() async {
    guard let detail, !rankedAdded else { return }
    isAddingToRanked = true
    error = nil
    defer { isAddingToRanked = false }
    do {
      _ = try await run { token in
        try await client.addRankedEntry(
          mediaType: detail.mediaType, libraryEntryID: entryID, accessToken: token)
      }
      rankedAdded = true
    } catch let catalogError as CatalogError {
      error = catalogError
    } catch {
      self.error = .server
    }
  }

  func addPoint(kind: RatingPointKind, text: String) async -> Bool {
    let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !normalized.isEmpty else {
      error = .validation("Metin boş olamaz.")
      return false
    }
    guard normalized.count <= 200 else {
      error = .validation("Metin en fazla 200 karakter olabilir.")
      return false
    }
    isMutatingPoint = true
    error = nil
    defer { isMutatingPoint = false }
    do {
      let point = try await run { token in
        try await client.addPoint(
          id: entryID, kind: kind, text: normalized, accessToken: token)
      }
      points.append(point)
      return true
    } catch let catalogError as CatalogError {
      error = catalogError
      return false
    } catch {
      self.error = .server
      return false
    }
  }

  func deletePoint(_ point: RatingPoint) async -> Bool {
    isMutatingPoint = true
    error = nil
    defer { isMutatingPoint = false }
    do {
      try await run { token in
        try await client.deletePoint(
          id: entryID, pointId: point.id, accessToken: token)
      }
      points.removeAll { $0.id == point.id }
      return true
    } catch let catalogError as CatalogError {
      error = catalogError
      return false
    } catch {
      self.error = .server
      return false
    }
  }

  private func run<T>(_ operation: (String) async throws -> T) async throws -> T {
    do {
      return try await operation(accessToken)
    } catch CatalogError.unauthorized {
      guard let refreshed = await refresh() else { throw CatalogError.unauthorized }
      accessToken = refreshed
      return try await operation(refreshed)
    }
  }
}
