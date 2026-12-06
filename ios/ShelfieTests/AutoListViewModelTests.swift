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
  func paginatesTheAutoList() async {
    let first = ShelfieKit.LibraryItem.fixture
    let second = ShelfieKit.LibraryItem(
      id: UUID(uuidString: "00000000-0000-0000-0000-000000000604")!,
      provider: .tmdb,
      mediaType: .movie,
      externalId: "604",
      title: "Second",
      year: 2000,
      creator: nil,
      coverUrl: nil,
      rating: 7.0,
      status: .completed,
      addedAt: "2026-01-02T00:00:00Z",
      updatedAt: "2026-01-02T00:00:00Z")
    let client = FakeCatalogClient()
    client.libraryResults = [
      .success(LibraryListResponse(items: [first], offset: 0, limit: 1, total: 2)),
      .success(LibraryListResponse(items: [second], offset: 1, limit: 1, total: 2)),
    ]
    let viewModel = AutoListViewModel(
      client: client,
      accessToken: "token",
      filter: AutoListFilter(kind: .rated, mediaType: .movie))

    await viewModel.load()
    #expect(viewModel.hasMore)
    await viewModel.loadMore()
    #expect(viewModel.items.map(\.title) == ["The Matrix", "Second"])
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
