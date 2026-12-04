import Foundation
import ShelfieKit
import Testing

@testable import Shelfie

@MainActor
struct CatalogViewModelTests {

  @Test
  func searchStoresItemsAndWarnings() async {
    let client = FakeCatalogClient()
    client.searchResults = [
      .success(SearchResponse(items: [.fixture], warnings: ["RAWG: anahtar yok"]))
    ]
    let viewModel = SearchViewModel(client: client, accessToken: "token")
    viewModel.query = "matrix"
    viewModel.typeFilter = .movie

    await viewModel.search()

    #expect(viewModel.items.count == 1)
    #expect(viewModel.warnings == ["RAWG: anahtar yok"])
    #expect(client.lastSearchType == .movie)
  }

  @Test
  func addMarksTheItemInTheLibrary() async {
    let client = FakeCatalogClient()
    let viewModel = SearchViewModel(client: client, accessToken: "token")
    viewModel.query = "matrix"
    await viewModel.search()

    let added = await viewModel.add(viewModel.items[0])

    #expect(added)
    #expect(viewModel.items[0].inLibrary)
    #expect(client.addCalls == 1)
  }

  @Test
  func addCarriesAnExplicitStatus() async {
    let client = FakeCatalogClient()
    let viewModel = SearchViewModel(client: client, accessToken: "token")
    viewModel.query = "matrix"
    await viewModel.search()

    let added = await viewModel.add(viewModel.items[0], status: .completed)

    #expect(added)
    #expect(client.lastAddStatus == .completed)
  }

  @Test
  func duplicateAddStillMarksInLibrary() async {
    let client = FakeCatalogClient()
    client.addResults = [.failure(.duplicate)]
    let viewModel = SearchViewModel(client: client, accessToken: "token")
    viewModel.query = "matrix"
    await viewModel.search()

    let added = await viewModel.add(viewModel.items[0])

    #expect(added == false)
    #expect(viewModel.items[0].inLibrary)
    #expect(viewModel.error == nil)
  }

  @Test
  func libraryLoadsWithFiltersAndUpdatesStatus() async {
    let client = FakeCatalogClient()
    let viewModel = LibraryViewModel(client: client, accessToken: "token")
    viewModel.typeFilter = .movie
    viewModel.statusFilter = .planned

    await viewModel.load()

    #expect(viewModel.items.count == 1)
    #expect(client.lastLibraryType == .movie)
    #expect(client.lastLibraryStatus == .planned)

    await viewModel.updateStatus(viewModel.items[0], to: .completed)
    #expect(viewModel.items.isEmpty)
    #expect(viewModel.total == 0)
  }

  @Test
  func unauthorizedTriggersOneRefreshAndRetry() async {
    let client = FakeCatalogClient()
    client.libraryResults = [
      .failure(.unauthorized),
      .success(LibraryListResponse(items: [.fixture], offset: 0, limit: 50, total: 1)),
    ]
    let viewModel = LibraryViewModel(
      client: client,
      accessToken: "expired",
      refresh: { "fresh" })

    await viewModel.load()

    #expect(viewModel.items.count == 1)
    #expect(client.lastLibraryType == nil)
  }

  @Test
  func cancelledSearchDoesNotSurfaceAnError() async {
    let client = FakeCatalogClient()
    client.searchThrowsCancellation = true
    let viewModel = SearchViewModel(client: client, accessToken: "token")
    viewModel.query = "matrix"

    await viewModel.search()

    #expect(viewModel.error == nil)
    #expect(viewModel.items.isEmpty)
  }

  @Test
  func staleLibraryResponseDoesNotReplaceTheNewFilter() async {
    let client = FakeCatalogClient()
    let secondItem = LibraryItem(
      id: UUID(uuidString: "00000000-0000-0000-0000-000000000605")!,
      provider: .tmdb,
      mediaType: .tv,
      externalId: "605",
      title: "Severance",
      year: 2022,
      creator: nil,
      coverUrl: nil,
      rating: nil,
      status: .planned,
      addedAt: "2026-01-03T00:00:00Z",
      updatedAt: "2026-01-03T00:00:00Z"
    )
    client.libraryResults = [
      .success(LibraryListResponse(items: [.fixture], offset: 0, limit: 50, total: 1)),
      .success(LibraryListResponse(items: [secondItem], offset: 0, limit: 50, total: 1)),
    ]
    client.manualLibraryResponses = true
    let viewModel = LibraryViewModel(client: client, accessToken: "token")

    let first = Task { await viewModel.load() }
    while client.pendingLibraryCount < 1 {
      await Task.yield()
    }
    viewModel.typeFilter = .tv
    let second = Task { await viewModel.load() }
    while client.pendingLibraryCount < 2 {
      await Task.yield()
    }
    client.resumeLibrary(at: 1)
    await second.value
    client.resumeLibrary(at: 0)
    await first.value

    #expect(client.lastLibraryType == .tv)
    #expect(viewModel.items.first?.title == "Severance")
  }

  @Test
  func staleLoadMoreDoesNotAppendAfterAFilterChange() async {
    let client = FakeCatalogClient()
    let firstPage = LibraryListResponse(items: [.fixture], offset: 0, limit: 50, total: 2)
    let secondPage = LibraryItem(
      id: UUID(uuidString: "00000000-0000-0000-0000-000000000606")!,
      provider: .tmdb,
      mediaType: .tv,
      externalId: "606",
      title: "Stale page",
      year: 2020,
      creator: nil,
      coverUrl: nil,
      rating: nil,
      status: .planned,
      addedAt: "2026-01-04T00:00:00Z",
      updatedAt: "2026-01-04T00:00:00Z"
    )
    let filteredPage = LibraryItem(
      id: UUID(uuidString: "00000000-0000-0000-0000-000000000607")!,
      provider: .tmdb,
      mediaType: .tv,
      externalId: "607",
      title: "New filter",
      year: 2023,
      creator: nil,
      coverUrl: nil,
      rating: nil,
      status: .planned,
      addedAt: "2026-01-05T00:00:00Z",
      updatedAt: "2026-01-05T00:00:00Z"
    )
    client.libraryResults = [
      .success(firstPage),
      .success(LibraryListResponse(items: [secondPage], offset: 1, limit: 50, total: 2)),
      .success(LibraryListResponse(items: [filteredPage], offset: 0, limit: 50, total: 1)),
    ]
    let viewModel = LibraryViewModel(client: client, accessToken: "token")

    await viewModel.load()
    client.manualLibraryResponses = true
    let more = Task { await viewModel.loadMore() }
    while client.pendingLibraryCount < 1 {
      await Task.yield()
    }
    viewModel.typeFilter = .tv
    let filtered = Task { await viewModel.load() }
    while client.pendingLibraryCount < 2 {
      await Task.yield()
    }
    client.resumeLibrary(at: 1)
    await filtered.value
    client.resumeLibrary(at: 0)
    await more.value

    #expect(viewModel.items.first?.title == "New filter")
    #expect(viewModel.items.count == 1)
  }

  @Test
  func libraryLoadsTheNextPage() async {
    let client = FakeCatalogClient()
    client.libraryResults = [
      .success(LibraryListResponse(items: [.fixture], offset: 0, limit: 1, total: 2)),
      .success(
        LibraryListResponse(
          items: [
            LibraryItem(
              id: UUID(uuidString: "00000000-0000-0000-0000-000000000604")!,
              provider: .tmdb,
              mediaType: .movie,
              externalId: "604",
              title: "The Matrix Reloaded",
              year: 2003,
              creator: nil,
              coverUrl: nil,
              rating: nil,
              status: .planned,
              addedAt: "2026-01-02T00:00:00Z",
              updatedAt: "2026-01-02T00:00:00Z"
            )
          ],
          offset: 1,
          limit: 1,
          total: 2
        ))
    ]
    let viewModel = LibraryViewModel(client: client, accessToken: "token")

    await viewModel.load()
    #expect(viewModel.hasMore)
    await viewModel.loadMore()

    #expect(viewModel.items.count == 2)
    #expect(!viewModel.hasMore)
  }

  @Test
  func shortSearchClearsResults() async {
    let client = FakeCatalogClient()
    let viewModel = SearchViewModel(client: client, accessToken: "token")
    viewModel.query = "d"

    await viewModel.search()

    #expect(viewModel.items.isEmpty)
    #expect(!viewModel.canSearch)
    #expect(client.searchCalls == 0)
  }
}
