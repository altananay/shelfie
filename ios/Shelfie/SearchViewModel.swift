import Foundation
import Observation
import ShelfieKit

@MainActor
@Observable
final class SearchViewModel {
  private let client: any CatalogProviding
  private var accessToken: String
  private let refresh: @MainActor () async -> String?

  var query = ""
  var typeFilter: MediaType?
  private(set) var items: [SearchItem] = []
  private(set) var warnings: [String] = []
  private(set) var isSearching = false
  private(set) var error: CatalogError?
  private(set) var addingID: String?

  init(
    client: any CatalogProviding,
    accessToken: String,
    refresh: @escaping @MainActor () async -> String? = { nil }
  ) {
    self.client = client
    self.accessToken = accessToken
    self.refresh = refresh
  }

  var canSearch: Bool {
    query.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
  }

  func clearIfNeeded() {
    if !canSearch {
      items = []
      warnings = []
      error = nil
    }
  }

  func search() async {
    guard canSearch else {
      clearIfNeeded()
      return
    }
    isSearching = true
    error = nil
    warnings = []
    defer { isSearching = false }
    do {
      let response = try await run { token in
        try await client.search(
          query: query.trimmingCharacters(in: .whitespacesAndNewlines),
          type: typeFilter,
          limit: 20,
          accessToken: token)
      }
      items = response.items
      warnings = response.warnings
    } catch is CancellationError {
      return
    } catch let catalogError as CatalogError {
      items = []
      error = catalogError
    } catch {
      items = []
      self.error = .server
    }
  }

  func add(_ item: SearchItem, status: LibraryStatus? = nil) async -> Bool {
    addingID = item.id
    error = nil
    defer { addingID = nil }
    do {
      _ = try await run { token in
        try await client.add(
          provider: item.provider,
          mediaType: item.mediaType,
          externalId: item.externalId,
          status: status,
          accessToken: token)
      }
      markInLibrary(item)
      return true
    } catch let catalogError as CatalogError {
      if catalogError == .duplicate {
        markInLibrary(item)
      } else {
        error = catalogError
      }
      return false
    } catch {
      self.error = .server
      return false
    }
  }

  private func markInLibrary(_ item: SearchItem) {
    guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
    let existing = items[index]
    items[index] = SearchItem(
      provider: existing.provider,
      mediaType: existing.mediaType,
      externalId: existing.externalId,
      title: existing.title,
      year: existing.year,
      creator: existing.creator,
      coverUrl: existing.coverUrl,
      inLibrary: true)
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
