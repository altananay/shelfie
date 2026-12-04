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
    #expect(viewModel.items[0].status == .completed)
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
  func shortSearchClearsResults() async {
    let client = FakeCatalogClient()
    let viewModel = SearchViewModel(client: client, accessToken: "token")
    viewModel.query = "d"

    await viewModel.search()

    #expect(viewModel.items.isEmpty)
    #expect(!viewModel.canSearch)
  }
}
