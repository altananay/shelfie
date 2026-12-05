import Foundation
import ShelfieKit
import Testing

@testable import Shelfie

@MainActor
struct AutoListViewModelTests {

  @Test
  func ratedListSendsTheRatedRatingFilter() async {
    let client = FakeCatalogClient()
    client.libraryResults = [
      .success(
        LibraryListResponse(items: [.fixture], offset: 0, limit: 50, total: 1))
    ]
    let viewModel = AutoListViewModel(
      client: client,
      accessToken: "token",
      filter: AutoListFilter(kind: .rated, mediaType: .movie))

    await viewModel.load()

    #expect(client.lastLibraryType == .movie)
    #expect(client.lastLibraryStatus == nil)
    #expect(client.lastLibraryRated == true)
    #expect(client.lastLibrarySort == .rating)
    #expect(viewModel.items.count == 1)
  }

  @Test
  func plannedListSendsPlannedAndNewestSort() async {
    let client = FakeCatalogClient()
    client.libraryResults = [
      .success(
        LibraryListResponse(items: [.fixture], offset: 0, limit: 50, total: 1))
    ]
    let viewModel = AutoListViewModel(
      client: client,
      accessToken: "token",
      filter: AutoListFilter(kind: .planned, mediaType: .tv))

    await viewModel.load()

    #expect(client.lastLibraryStatus == .planned)
    #expect(client.lastLibraryRated == nil)
    #expect(client.lastLibrarySort == .added)
  }
}
