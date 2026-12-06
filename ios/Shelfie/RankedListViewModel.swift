import Foundation
import Observation
import ShelfieKit
import SwiftUI

@MainActor
@Observable
final class RankedListViewModel {
  private let client: any CatalogProviding
  private var accessToken: String
  private let refresh: @MainActor () async -> String?

  private(set) var selectedType: MediaType = .movie
  private(set) var entries: [RankedEntry] = []
  private(set) var capacity = 10
  private(set) var isLoading = false
  private(set) var isSaving = false
  private(set) var isMutating = false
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

  var title: String {
    "En Sevdiğim 10 \(selectedType.label)"
  }

  func load() async {
    isLoading = true
    error = nil
    defer { isLoading = false }
    do {
      let response = try await run { token in
        try await client.rankedList(mediaType: selectedType, accessToken: token)
      }
      entries = response.entries
      capacity = response.capacity
    } catch let catalogError as CatalogError {
      error = catalogError
    } catch {
      self.error = .server
    }
  }

  func select(_ type: MediaType) async {
    guard selectedType != type, !isMutating, !isSaving else { return }
    selectedType = type
    entries = []
    await load()
  }

  func move(from source: IndexSet, to destination: Int) {
    guard !isMutating, !isSaving else { return }
    entries.move(fromOffsets: source, toOffset: destination)
  }

  func remove(at offsets: IndexSet) async {
    guard !isMutating, !isSaving else { return }
    isMutating = true
    defer { isMutating = false }
    let removedIDs = offsets.map { entries[$0].id }
    entries.remove(atOffsets: offsets)
    do {
      for id in removedIDs {
        let response = try await run { token in
          try await client.removeRankedEntry(
            mediaType: selectedType, libraryEntryID: id, accessToken: token)
        }
        entries = response.entries
      }
    } catch let catalogError as CatalogError {
      error = catalogError
      await load()
    } catch {
      self.error = .server
      await load()
    }
  }

  func saveOrder() async {
    guard !entries.isEmpty, !isMutating, !isSaving else { return }
    isSaving = true
    error = nil
    defer { isSaving = false }
    do {
      let response = try await run { token in
        try await client.reorderRankedEntries(
          mediaType: selectedType, entryIDs: entries.map(\.id), accessToken: token)
      }
      entries = response.entries
    } catch let catalogError as CatalogError {
      error = catalogError
    } catch {
      self.error = .server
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
