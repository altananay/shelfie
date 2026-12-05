import Foundation
import Observation
import ShelfieKit

@MainActor
@Observable
final class LibraryViewModel {
  private let client: any CatalogProviding
  private var accessToken: String
  private let refresh: @MainActor () async -> String?

  private(set) var items: [ShelfieKit.LibraryItem] = []
  private(set) var total = 0
  private var nextOffset = 0
  private var requestGeneration = 0
  private(set) var isLoading = false
  private(set) var error: CatalogError?
  var typeFilter: MediaType?
  var statusFilter: LibraryStatus?
  var sort: LibrarySort = .added

  init(
    client: any CatalogProviding,
    accessToken: String,
    refresh: @escaping @MainActor () async -> String? = { nil }
  ) {
    self.client = client
    self.accessToken = accessToken
    self.refresh = refresh
  }

  func load() async {
    requestGeneration += 1
    let generation = requestGeneration
    isLoading = true
    error = nil
    do {
      let response = try await run { token in
        try await client.library(
          type: typeFilter, status: statusFilter, rated: nil, sort: sort, offset: 0, limit: 50,
          accessToken: token)
      }
      guard generation == requestGeneration else { return }
      items = response.items
      total = response.total
      nextOffset = response.offset + response.items.count
    } catch let catalogError as CatalogError {
      guard generation == requestGeneration else { return }
      error = catalogError
    } catch {
      guard generation == requestGeneration else { return }
      self.error = .server
    }
    if generation == requestGeneration {
      isLoading = false
    }
  }

  var hasMore: Bool {
    items.count < total
  }

  func loadMore() async {
    guard hasMore, !isLoading else { return }
    requestGeneration += 1
    let generation = requestGeneration
    isLoading = true
    error = nil
    do {
      let response = try await run { token in
        try await client.library(
          type: typeFilter, status: statusFilter, rated: nil, sort: sort, offset: nextOffset,
          limit: 50, accessToken: token)
      }
      guard generation == requestGeneration else { return }
      items.append(contentsOf: response.items)
      total = response.total
      nextOffset = response.offset + response.items.count
    } catch let catalogError as CatalogError {
      guard generation == requestGeneration else { return }
      error = catalogError
    } catch {
      guard generation == requestGeneration else { return }
      self.error = .server
    }
    if generation == requestGeneration {
      isLoading = false
    }
  }

  func updateStatus(_ item: ShelfieKit.LibraryItem, to status: LibraryStatus) async {
    do {
      let updated = try await run { token in
        try await client.updateStatus(id: item.id, status: status, accessToken: token)
      }
      if statusFilter != nil && updated.status != statusFilter {
        items.removeAll { $0.id == item.id }
        total = max(0, total - 1)
      } else if let index = items.firstIndex(where: { $0.id == item.id }) {
        items[index] = updated
      }
    } catch let catalogError as CatalogError {
      error = catalogError
    } catch {
      self.error = .server
    }
  }

  func clearFilters() {
    typeFilter = nil
    statusFilter = nil
  }

  func makeDetailViewModel(entryID: UUID) -> LibraryDetailViewModel {
    LibraryDetailViewModel(
      client: client, accessToken: accessToken, entryID: entryID, refresh: refresh)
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
