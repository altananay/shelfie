import Foundation
import Observation
import ShelfieKit

@MainActor
@Observable
final class ListsViewModel {
  private let client: any CatalogProviding
  private var accessToken: String
  private let refresh: @MainActor () async -> String?

  private(set) var overview: ListsOverview?
  private(set) var isLoading = false
  private(set) var error: CatalogError?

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
    isLoading = true
    error = nil
    defer { isLoading = false }
    do {
      overview = try await run { token in
        try await client.listsOverview(accessToken: token)
      }
    } catch let catalogError as CatalogError {
      error = catalogError
    } catch {
      self.error = .server
    }
  }

  func count(for kind: AutoListKind, mediaType: MediaType) -> Int {
    let counts = kind == .rated ? overview?.rated : overview?.planned
    return counts?.first { $0.mediaType == mediaType }?.count ?? 0
  }

  func makeListViewModel(_ filter: AutoListFilter) -> AutoListViewModel {
    AutoListViewModel(
      client: client, accessToken: accessToken, filter: filter, refresh: refresh)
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
