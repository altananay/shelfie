import Foundation
import ShelfieKit
import Testing

@testable import Shelfie

@MainActor
struct LibraryDetailViewModelTests {

  @Test
  func loadsDetailAndHydratesEditableFields() async {
    let client = FakeCatalogClient()
    client.detailResults = [
      .success(
        LibraryDetail(
          id: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!,
          provider: .tmdb,
          mediaType: .movie,
          externalId: "603",
          title: "The Matrix",
          year: 1999,
          creator: "Lana Wachowski",
          coverUrl: nil,
          rating: 8.5,
          review: "Çok iyi",
          status: .completed,
          addedAt: "2026-01-01T00:00:00Z",
          updatedAt: "2026-01-01T00:00:00Z"
        ))
    ]
    let viewModel = LibraryDetailViewModel(
      client: client,
      accessToken: "token",
      entryID: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!)

    await viewModel.load()

    #expect(viewModel.status == .completed)
    #expect(viewModel.rating == 8.5)
    #expect(viewModel.review == "Çok iyi")
    #expect(viewModel.detail?.title == "The Matrix")
  }

  @Test
  func addsTheEntryToItsRankedList() async {
    let client = FakeCatalogClient()
    let viewModel = LibraryDetailViewModel(
      client: client,
      accessToken: "token",
      entryID: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!)
    client.detailResults = [.success(.fixture)]
    client.rankedResults = [.success(RankedList(mediaType: .movie, capacity: 10, entries: []))]
    await viewModel.load()
    client.rankedResults = [.success(RankedList(mediaType: .movie, capacity: 10, entries: []))]

    await viewModel.addToRanked()

    #expect(viewModel.rankedAdded)
    #expect(client.lastRankedType == .movie)
    #expect(client.lastRankedEntryID == viewModel.entryID)
  }

  @Test
  func savesStatusRatingAndReview() async {
    let client = FakeCatalogClient()
    client.updateDetailResults = [.success(.fixture)]
    let viewModel = LibraryDetailViewModel(
      client: client,
      accessToken: "token",
      entryID: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!)
    viewModel.status = .completed
    viewModel.rating = 9.0
    viewModel.review = "Harika"

    let saved = await viewModel.save()

    #expect(saved)
    #expect(client.lastDetailStatus == .completed)
    #expect(client.lastDetailRating == 9.0)
    #expect(client.lastDetailReview == "Harika")
  }

  @Test
  func refreshesTheTokenOn401AndRetriesLoad() async {
    let client = FakeCatalogClient()
    client.detailResults = [.failure(.unauthorized), .success(.fixture)]
    let viewModel = LibraryDetailViewModel(
      client: client,
      accessToken: "expired",
      entryID: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!,
      refresh: { "fresh" })

    await viewModel.load()

    #expect(viewModel.detail != nil)
    #expect(viewModel.error == nil)
  }

  @Test
  func saveFailureSurfacesAnError() async {
    let client = FakeCatalogClient()
    client.updateDetailResults = [.failure(.server)]
    let viewModel = LibraryDetailViewModel(
      client: client,
      accessToken: "token",
      entryID: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!)

    let saved = await viewModel.save()

    #expect(saved == false)
    #expect(viewModel.error == .server)
  }

  @Test
  func trimsTheReviewBeforeSending() async {
    let client = FakeCatalogClient()
    client.updateDetailResults = [.success(.fixture)]
    let viewModel = LibraryDetailViewModel(
      client: client,
      accessToken: "token",
      entryID: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!)
    viewModel.review = "  Harika  "

    _ = await viewModel.save()

    #expect(client.lastDetailReview == "Harika")
  }

  @Test
  func addsAndDeletesPoints() async {
    let client = FakeCatalogClient()
    client.pointResults = [.success(.fixture)]
    let viewModel = LibraryDetailViewModel(
      client: client,
      accessToken: "token",
      entryID: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!)

    let added = await viewModel.addPoint(kind: .pro, text: "  Güçlü  ")
    #expect(added)
    #expect(client.lastPointKind == .pro)
    #expect(client.lastPointText == "Güçlü")
    #expect(viewModel.points.count == 1)

    let deleted = await viewModel.deletePoint(.fixture)
    #expect(deleted)
    #expect(client.deletedPointIDs == [RatingPoint.fixture.id])
    #expect(viewModel.points.isEmpty)
  }

  @Test
  func rejectsEmptyPointBeforeCallingTheClient() async {
    let client = FakeCatalogClient()
    let viewModel = LibraryDetailViewModel(
      client: client,
      accessToken: "token",
      entryID: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!)

    let added = await viewModel.addPoint(kind: .con, text: "   ")

    #expect(added == false)
    #expect(viewModel.error == .validation("Metin boş olamaz."))
    #expect(client.lastPointKind == nil)
  }

  @Test
  func clearsRatingBeforeSave() async {
    let client = FakeCatalogClient()
    client.updateDetailResults = [.success(.fixture)]
    let viewModel = LibraryDetailViewModel(
      client: client,
      accessToken: "token",
      entryID: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!)
    viewModel.rating = 8.0
    viewModel.clearRating()

    _ = await viewModel.save()

    #expect(viewModel.rating == nil)
    #expect(client.lastDetailRating == nil)
  }
}
