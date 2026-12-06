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
  private var requestGeneration = 0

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
    requestGeneration += 1
    let generation = requestGeneration
    isLoading = true
    error = nil
    do {
      let response = try await run { token in
        try await client.rankedList(mediaType: selectedType, accessToken: token)
      }
      guard generation == requestGeneration else { return }
      entries = response.entries
      capacity = response.capacity
    } catch is CancellationError {
      if generation == requestGeneration {
        isLoading = false
      }
      return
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

  func select(_ type: MediaType) async {
    guard selectedType != type, !isMutating, !isSaving, !isLoading else { return }
    selectedType = type
    entries = []
    await load()
  }

  func move(from source: IndexSet, to destination: Int) {
    guard !isMutating, !isSaving, !isLoading else { return }
    entries.move(fromOffsets: source, toOffset: destination)
  }

  func remove(at offsets: IndexSet) async {
    guard !isMutating, !isSaving, !isLoading else { return }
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
    guard !entries.isEmpty, !isMutating, !isSaving, !isLoading else { return }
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
