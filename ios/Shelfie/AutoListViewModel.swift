import Foundation
import Observation
import ShelfieKit

@MainActor
@Observable
final class AutoListViewModel {
  private let client: any CatalogProviding
  private var accessToken: String
  private let refresh: @MainActor () async -> String?
  private var nextOffset = 0
  private var requestGeneration = 0

  let filter: AutoListFilter
  private(set) var items: [ShelfieKit.LibraryItem] = []
  private(set) var total = 0
  private(set) var isLoading = false
  private(set) var error: CatalogError?

  init(
    client: any CatalogProviding,
    accessToken: String,
    filter: AutoListFilter,
    refresh: @escaping @MainActor () async -> String? = { nil }
  ) {
    self.client = client
    self.accessToken = accessToken
    self.filter = filter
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
          type: filter.mediaType,
          status: filter.status,
          rated: filter.ratedFilter,
          sort: filter.sort,
          offset: 0,
          limit: 50,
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
          type: filter.mediaType,
          status: filter.status,
          rated: filter.ratedFilter,
          sort: filter.sort,
          offset: nextOffset,
          limit: 50,
          accessToken: token)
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

  func makeDetailViewModel(entryID: UUID) -> LibraryDetailViewModel {
    LibraryDetailViewModel(
      client: client,
      accessToken: accessToken,
      entryID: entryID,
      refresh: refresh)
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
