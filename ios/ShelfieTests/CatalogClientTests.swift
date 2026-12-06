import Foundation
import ShelfieKit
import Testing

@Suite(.serialized)
struct CatalogClientTests {

  @Test
  func searchSendsQueryTypeAndBearer() async throws {
    let client = makeClient { request in
      CatalogStubURLProtocol.lastRequest = request
      return Self.response(
        status: 200,
        body: """
          {"items":[{"provider":"tmdb","mediaType":"movie","externalId":"603",
          "title":"The Matrix","year":1999,"creator":null,"coverUrl":null,"inLibrary":false}],
          "warnings":[]}
          """)
    }

    let response = try await client.search(
      query: "matrix", type: .movie, accessToken: "token")

    #expect(response.items.count == 1)
    #expect(response.items[0].title == "The Matrix")
    #expect(CatalogStubURLProtocol.lastRequest?.url?.path == "/v1/search")
    #expect(CatalogStubURLProtocol.lastRequest?.url?.query?.contains("q=matrix") == true)
    #expect(CatalogStubURLProtocol.lastRequest?.url?.query?.contains("type=movie") == true)
    #expect(
      CatalogStubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization")
        == "Bearer token")
  }

  @Test
  func libraryDecodesTheList() async throws {
    let client = makeClient { _ in
      Self.response(
        status: 200,
        body: """
          {"items":[{"id":"00000000-0000-0000-0000-000000000603",
          "provider":"tmdb","mediaType":"movie","externalId":"603","title":"The Matrix",
          "year":1999,"creator":null,"coverUrl":null,"status":"planned",
          "addedAt":"2026-01-01T00:00:00Z","updatedAt":"2026-01-01T00:00:00Z"}],
          "offset":0,"limit":50,"total":1}
          """)
    }

    let response = try await client.library(
      type: nil, status: .planned, rated: nil, sort: .rating, accessToken: "token")
    #expect(response.items[0].title == "The Matrix")
    #expect(response.items[0].status == .planned)
    #expect(
      CatalogStubURLProtocol.lastRequest?.url?.query?.contains("sort=rating") == true)
  }

  @Test
  func listsOverviewDecodesCounts() async throws {
    let client = makeClient { request in
      #expect(request.url?.path == "/v1/lists/overview")
      return Self.response(
        status: 200,
        body: """
          {"rated":[{"mediaType":"movie","count":4},{"mediaType":"tv","count":1},
          {"mediaType":"book","count":2},{"mediaType":"game","count":0}],
          "planned":[{"mediaType":"movie","count":0},{"mediaType":"tv","count":3},
          {"mediaType":"book","count":1},{"mediaType":"game","count":2}]}
          """)
    }

    let overview = try await client.listsOverview(accessToken: "token")
    #expect(overview.rated[0].count == 4)
    #expect(overview.planned[1].count == 3)
  }

  @Test
  func rankedListDecodesEntries() async throws {
    let client = makeClient { request in
      #expect(request.url?.path == "/v1/lists/ranked/movie")
      return Self.response(
        status: 200,
        body: """
          {"mediaType":"movie","capacity":10,"entries":[
          {"position":0,"item":{"id":"00000000-0000-0000-0000-000000000603",
          "provider":"tmdb","mediaType":"movie","externalId":"603","title":"The Matrix",
          "year":1999,"creator":null,"coverUrl":null,"rating":8.5,"status":"completed",
          "addedAt":"2026-01-01T00:00:00Z","updatedAt":"2026-01-01T00:00:00Z"}}]}
          """)
    }

    let list = try await client.rankedList(mediaType: .movie, accessToken: "token")
    #expect(list.capacity == 10)
    #expect(list.entries[0].item.title == "The Matrix")
    #expect(list.entries[0].position == 0)
  }

  @Test
  func rankedOrderSendsTheEntryIDs() async throws {
    let client = makeClient { request in
      #expect(request.httpMethod == "PUT")
      #expect(request.url?.path == "/v1/lists/ranked/movie/order")
      return Self.response(
        status: 200,
        body: #"{"mediaType":"movie","capacity":10,"entries":[]}"#)
    }

    _ = try await client.reorderRankedEntries(
      mediaType: .movie,
      entryIDs: [UUID(uuidString: "00000000-0000-0000-0000-000000000603")!],
      accessToken: "token")
  }

  @Test
  func libraryRatedFilterIsSent() async throws {
    let client = makeClient { request in
      #expect(request.url?.query?.contains("rated=true") == true)
      return Self.response(
        status: 200,
        body: """
          {"items":[{"id":"00000000-0000-0000-0000-000000000603",
          "provider":"tmdb","mediaType":"movie","externalId":"603","title":"The Matrix",
          "year":1999,"creator":null,"coverUrl":null,"rating":8.5,"status":"completed",
          "addedAt":"2026-01-01T00:00:00Z","updatedAt":"2026-01-01T00:00:00Z"}],
          "offset":0,"limit":1,"total":1}
          """)
    }

    _ = try await client.library(
      type: .movie, status: nil, rated: true, sort: .rating, offset: 0, limit: 1,
      accessToken: "token")
  }

  @Test
  func libraryDetailDecodesRatingAndReview() async throws {
    let client = makeClient { request in
      #expect(request.url?.path == "/v1/library/00000000-0000-0000-0000-000000000603")
      return Self.response(
        status: 200,
        body: """
          {"id":"00000000-0000-0000-0000-000000000603","provider":"tmdb",
          "mediaType":"movie","externalId":"603","title":"The Matrix","year":1999,
          "creator":"Lana Wachowski","coverUrl":null,"rating":8.5,"review":"Çok iyi",
          "points":[],"status":"completed","addedAt":"2026-01-01T00:00:00Z",
          "updatedAt":"2026-01-01T00:00:00Z"}
          """)
    }

    let detail = try await client.libraryDetail(
      id: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!, accessToken: "token")
    #expect(detail.rating == 8.5)
    #expect(detail.review == "Çok iyi")
  }

  @Test
  func updateDetailSendsThePUTPayload() async throws {
    let client = makeClient { request in
      #expect(request.httpMethod == "PUT")
      #expect(request.url?.path == "/v1/library/00000000-0000-0000-0000-000000000603")
      return Self.response(
        status: 200,
        body: """
          {"id":"00000000-0000-0000-0000-000000000603","provider":"tmdb",
          "mediaType":"movie","externalId":"603","title":"The Matrix","year":1999,
          "creator":null,"coverUrl":null,"rating":9.0,"review":"Harika",
          "points":[],"status":"completed","addedAt":"2026-01-01T00:00:00Z",
          "updatedAt":"2026-01-01T00:00:00Z"}
          """)
    }

    let detail = try await client.updateDetail(
      id: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!,
      status: .completed, rating: 9.0, review: "Harika", accessToken: "token")
    #expect(detail.status == .completed)
    #expect(detail.rating == 9.0)
  }

  @Test
  func addPointPostsAndDecodesThePoint() async throws {
    let client = makeClient { request in
      #expect(request.httpMethod == "POST")
      #expect(request.url?.path == "/v1/library/00000000-0000-0000-0000-000000000603/points")
      return Self.response(
        status: 200,
        body: """
          {"id":"00000000-0000-0000-0000-000000000701","kind":"pro",
          "text":"Güçlü","createdAt":"2026-01-01T00:00:00Z"}
          """)
    }

    let point = try await client.addPoint(
      id: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!,
      kind: .pro, text: "Güçlü", accessToken: "token")
    #expect(point.kind == .pro)
    #expect(point.text == "Güçlü")
  }

  @Test
  func deletePointSendsDelete() async throws {
    let client = makeClient { request in
      #expect(request.httpMethod == "DELETE")
      #expect(
        request.url?.path
          == "/v1/library/00000000-0000-0000-0000-000000000603/points/00000000-0000-0000-0000-000000000701")
      return Self.response(status: 204, body: "")
    }

    try await client.deletePoint(
      id: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!,
      pointId: UUID(uuidString: "00000000-0000-0000-0000-000000000701")!,
      accessToken: "token")
  }

  @Test
  func pointDelete404MapsToNotFound() async {
    let client = makeClient { _ in
      Self.response(
        status: 404,
        body: "{\"code\":\"NOT_FOUND\",\"detail\":\"Bulunamadı\"}")
    }

    await #expect(throws: CatalogError.notFound) {
      try await client.deletePoint(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000603")!,
        pointId: UUID(uuidString: "00000000-0000-0000-0000-000000000701")!,
        accessToken: "token")
    }
  }

  @Test
  func addDuplicateMapsToDuplicateError() async {
    let client = makeClient { _ in
      Self.response(
        status: 409, body: #"{"code":"LIBRARY_ENTRY_EXISTS","detail":"exists"}"#)
    }

    do {
      _ = try await client.add(
        provider: .tmdb, mediaType: .movie, externalId: "603", status: nil, accessToken: "token")
      Issue.record("expected duplicate")
    } catch let error as CatalogError {
      #expect(error == .duplicate)
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func providerUnavailableMapsToProviderError() async {
    let client = makeClient { _ in
      Self.response(status: 503, body: #"{"code":"PROVIDER_UNAVAILABLE"}"#)
    }

    do {
      _ = try await client.search(query: "dune", type: nil, accessToken: "token")
      Issue.record("expected provider error")
    } catch let error as CatalogError {
      #expect(error == .providerUnavailable)
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  private func makeClient(
    handler: @escaping (URLRequest) throws -> (HTTPURLResponse, Data)
  ) -> CatalogClient {
    CatalogStubURLProtocol.handler = handler
    CatalogStubURLProtocol.lastRequest = nil
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [CatalogStubURLProtocol.self]
    let session = URLSession(configuration: configuration)
    return CatalogClient(baseURL: URL(string: "http://example.test")!, session: session)
  }

  private static func response(
    status: Int, body: String, headers: [String: String] = [:]
  ) -> (HTTPURLResponse, Data) {
    let response = HTTPURLResponse(
      url: URL(string: "http://example.test")!,
      statusCode: status,
      httpVersion: nil,
      headerFields: headers
    )!
    return (response, Data(body.utf8))
  }
}

final class CatalogStubURLProtocol: URLProtocol, @unchecked Sendable {
  nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
  nonisolated(unsafe) static var lastRequest: URLRequest?

  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

  override func startLoading() {
    Self.lastRequest = request
    guard let handler = Self.handler else {
      client?.urlProtocol(self, didFailWithError: URLError(.unknown))
      return
    }
    do {
      let (response, data) = try handler(request)
      client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
      client?.urlProtocol(self, didLoad: data)
      client?.urlProtocolDidFinishLoading(self)
    } catch {
      client?.urlProtocol(self, didFailWithError: error)
    }
  }

  override func stopLoading() {}
}
