import Foundation
import ShelfieKit
import Testing

@testable import Shelfie

@MainActor
struct RankedListViewModelTests {

  @Test
  func loadsAndSavesANewOrder() async {
    let client = FakeCatalogClient()
    let first = RankedEntry(position: 0, item: .fixture)
    let second = RankedEntry(position: 1, item: secondItem)
    client.rankedResults = [
      .success(RankedList(mediaType: .movie, capacity: 10, entries: [first, second])),
      .success(RankedList(mediaType: .movie, capacity: 10, entries: [second, first])),
    ]
    let viewModel = RankedListViewModel(client: client, accessToken: "token")

    await viewModel.load()
    viewModel.move(from: IndexSet(integer: 0), to: 2)
    await viewModel.saveOrder()

    #expect(client.lastRankedType == .movie)
    #expect(client.lastRankedOrder == [second.id, first.id])
    #expect(viewModel.entries.map(\.id) == [second.id, first.id])
  }

  @Test
  func removesAnEntryImmediately() async {
    let client = FakeCatalogClient()
    let entry = RankedEntry(position: 0, item: .fixture)
    client.rankedResults = [
      .success(RankedList(mediaType: .movie, capacity: 10, entries: [entry])),
      .success(RankedList(mediaType: .movie, capacity: 10, entries: [])),
    ]
    let viewModel = RankedListViewModel(client: client, accessToken: "token")
    await viewModel.load()

    await viewModel.remove(at: IndexSet(integer: 0))

    #expect(client.lastRankedEntryID == entry.id)
    #expect(viewModel.entries.isEmpty)
  }

  private var secondItem: ShelfieKit.LibraryItem {
    ShelfieKit.LibraryItem(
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
  }
}
