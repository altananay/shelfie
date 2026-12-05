import Foundation
import ShelfieKit
import Testing

@testable import Shelfie

@MainActor
struct ListsViewModelTests {

  @Test
  func loadsCountsAndExposesThemByType() async {
    let client = FakeCatalogClient()
    client.listsOverviewResults = [
      .success(
        ListsOverview(
          rated: [
            ListCount(mediaType: .movie, count: 2),
            ListCount(mediaType: .tv, count: 1),
            ListCount(mediaType: .book, count: 0),
            ListCount(mediaType: .game, count: 0),
          ],
          planned: [
            ListCount(mediaType: .movie, count: 0),
            ListCount(mediaType: .tv, count: 3),
            ListCount(mediaType: .book, count: 0),
            ListCount(mediaType: .game, count: 0),
          ]))
    ]
    let viewModel = ListsViewModel(client: client, accessToken: "token")

    await viewModel.load()

    #expect(viewModel.count(for: .rated, mediaType: .movie) == 2)
    #expect(viewModel.count(for: .planned, mediaType: .tv) == 3)
  }

  @Test
  func makesAFilteredListViewModel() {
    let viewModel = ListsViewModel(client: FakeCatalogClient(), accessToken: "token")
    let filter = AutoListFilter(kind: .planned, mediaType: .book)
    let list = viewModel.makeListViewModel(filter)

    #expect(list.filter == filter)
    #expect(list.filter.status == .planned)
    #expect(list.filter.ratedFilter == nil)
    #expect(list.filter.sort == .added)
  }
}
