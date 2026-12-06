import Foundation

public protocol CatalogProviding: Sendable {
  func search(
    query: String, type: MediaType?, limit: Int, accessToken: String
  ) async throws -> SearchResponse
  func library(
    type: MediaType?, status: LibraryStatus?, rated: Bool?, sort: LibrarySort, offset: Int,
    limit: Int, accessToken: String
  ) async throws -> LibraryListResponse
  func listsOverview(accessToken: String) async throws -> ListsOverview
  func rankedList(mediaType: MediaType, accessToken: String) async throws -> RankedList
  func addRankedEntry(
    mediaType: MediaType, libraryEntryID: UUID, accessToken: String
  ) async throws -> RankedList
  func removeRankedEntry(
    mediaType: MediaType, libraryEntryID: UUID, accessToken: String
  ) async throws -> RankedList
  func reorderRankedEntries(
    mediaType: MediaType, entryIDs: [UUID], accessToken: String
  ) async throws -> RankedList
  func libraryDetail(id: UUID, accessToken: String) async throws -> LibraryDetail
  func updateDetail(
    id: UUID, status: LibraryStatus, rating: Double?, review: String?, accessToken: String
  ) async throws -> LibraryDetail
  func addPoint(
    id: UUID, kind: RatingPointKind, text: String, accessToken: String
  ) async throws -> RatingPoint
  func deletePoint(id: UUID, pointId: UUID, accessToken: String) async throws
  func add(
    provider: MetadataProvider, mediaType: MediaType, externalId: String,
    status: LibraryStatus?, accessToken: String
  ) async throws -> LibraryItem
  func updateStatus(
    id: UUID, status: LibraryStatus, accessToken: String
  ) async throws -> LibraryItem
}

public struct CatalogClient: CatalogProviding {
  private struct Problem: Decodable {
    let code: String?
    let detail: String?
  }

  private struct AddBody: Encodable {
    let provider: MetadataProvider
    let mediaType: MediaType
    let externalId: String
    let status: LibraryStatus?
  }

  private struct StatusBody: Encodable {
    let status: LibraryStatus
  }

  private struct DetailBody: Encodable {
    let status: LibraryStatus
    let rating: Double?
    let review: String?
  }

  private struct PointBody: Encodable {
    let kind: RatingPointKind
    let text: String
  }

  private struct RankedOrderBody: Encodable {
    let entryIds: [UUID]
  }

  private let baseURL: URL
  private let session: URLSession

  public init(baseURL: URL = AppConfig.apiBaseURL, session: URLSession = .shared) {
    self.baseURL = baseURL
    self.session = session
  }

  public func search(
    query: String, type: MediaType?, limit: Int = 20, accessToken: String
  ) async throws -> SearchResponse {
    var components = URLComponents(
      url: baseURL.appending(path: "v1/search"), resolvingAgainstBaseURL: false)!
    components.queryItems = [
      URLQueryItem(name: "q", value: query),
      URLQueryItem(name: "type", value: type?.rawValue ?? "all"),
      URLQueryItem(name: "limit", value: String(limit)),
    ]
    let (data, _) = try await send(url: components.url!, accessToken: accessToken)
    do {
      return try JSONDecoder().decode(SearchResponse.self, from: data)
    } catch {
      throw CatalogError.server
    }
  }

  public func library(
    type: MediaType?, status: LibraryStatus?, rated: Bool? = nil, sort: LibrarySort = .added,
    offset: Int = 0, limit: Int = 50, accessToken: String
  ) async throws -> LibraryListResponse {
    var components = URLComponents(
      url: baseURL.appending(path: "v1/library"), resolvingAgainstBaseURL: false)!
    var items = [
      URLQueryItem(name: "offset", value: String(offset)),
      URLQueryItem(name: "limit", value: String(limit)),
      URLQueryItem(name: "sort", value: sort.rawValue),
    ]
    if let type { items.append(URLQueryItem(name: "type", value: type.rawValue)) }
    if let status { items.append(URLQueryItem(name: "status", value: status.rawValue)) }
    if let rated { items.append(URLQueryItem(name: "rated", value: String(rated))) }
    components.queryItems = items
    let (data, _) = try await send(url: components.url!, accessToken: accessToken)
    do {
      return try JSONDecoder().decode(LibraryListResponse.self, from: data)
    } catch {
      throw CatalogError.server
    }
  }

  public func listsOverview(accessToken: String) async throws -> ListsOverview {
    let (data, _) = try await send(
      url: baseURL.appending(path: "v1/lists/overview"), accessToken: accessToken)
    do {
      return try JSONDecoder().decode(ListsOverview.self, from: data)
    } catch {
      throw CatalogError.server
    }
  }

  public func rankedList(
    mediaType: MediaType, accessToken: String
  ) async throws -> RankedList {
    let (data, _) = try await send(
      url: baseURL.appending(path: "v1/lists/ranked/\(mediaType.rawValue)"),
      accessToken: accessToken)
    return try decodeRanked(data)
  }

  public func addRankedEntry(
    mediaType: MediaType, libraryEntryID: UUID, accessToken: String
  ) async throws -> RankedList {
    let (data, _) = try await send(
      url: baseURL.appending(
        path: "v1/lists/ranked/\(mediaType.rawValue)/entries/\(libraryEntryID.uuidString)"),
      method: "POST", accessToken: accessToken)
    return try decodeRanked(data)
  }

  public func removeRankedEntry(
    mediaType: MediaType, libraryEntryID: UUID, accessToken: String
  ) async throws -> RankedList {
    let (data, _) = try await send(
      url: baseURL.appending(
        path: "v1/lists/ranked/\(mediaType.rawValue)/entries/\(libraryEntryID.uuidString)"),
      method: "DELETE", accessToken: accessToken)
    return try decodeRanked(data)
  }

  public func reorderRankedEntries(
    mediaType: MediaType, entryIDs: [UUID], accessToken: String
  ) async throws -> RankedList {
    let body = try JSONEncoder().encode(RankedOrderBody(entryIds: entryIDs))
    let (data, _) = try await send(
      url: baseURL.appending(path: "v1/lists/ranked/\(mediaType.rawValue)/order"),
      method: "PUT", body: body, accessToken: accessToken)
    return try decodeRanked(data)
  }

  private func decodeRanked(_ data: Data) throws -> RankedList {
    do {
      return try JSONDecoder().decode(RankedList.self, from: data)
    } catch {
      throw CatalogError.server
    }
  }

  public func libraryDetail(id: UUID, accessToken: String) async throws -> LibraryDetail {
    let (data, _) = try await send(
      url: baseURL.appending(path: "v1/library/\(id.uuidString)"),
      accessToken: accessToken)
    do {
      return try JSONDecoder().decode(LibraryDetail.self, from: data)
    } catch {
      throw CatalogError.server
    }
  }

  public func updateDetail(
    id: UUID, status: LibraryStatus, rating: Double?, review: String?, accessToken: String
  ) async throws -> LibraryDetail {
    let body = try JSONEncoder().encode(
      DetailBody(status: status, rating: rating, review: review))
    let (data, _) = try await send(
      url: baseURL.appending(path: "v1/library/\(id.uuidString)"),
      method: "PUT", body: body, accessToken: accessToken)
    do {
      return try JSONDecoder().decode(LibraryDetail.self, from: data)
    } catch {
      throw CatalogError.server
    }
  }

  public func addPoint(
    id: UUID, kind: RatingPointKind, text: String, accessToken: String
  ) async throws -> RatingPoint {
    let body = try JSONEncoder().encode(PointBody(kind: kind, text: text))
    let (data, _) = try await send(
      url: baseURL.appending(path: "v1/library/\(id.uuidString)/points"),
      method: "POST", body: body, accessToken: accessToken)
    do {
      return try JSONDecoder().decode(RatingPoint.self, from: data)
    } catch {
      throw CatalogError.server
    }
  }

  public func deletePoint(id: UUID, pointId: UUID, accessToken: String) async throws {
    _ = try await send(
      url: baseURL.appending(
        path: "v1/library/\(id.uuidString)/points/\(pointId.uuidString)"),
      method: "DELETE", accessToken: accessToken)
  }

  public func add(
    provider: MetadataProvider, mediaType: MediaType, externalId: String,
    status: LibraryStatus?, accessToken: String
  ) async throws -> LibraryItem {
    let body = try JSONEncoder().encode(
      AddBody(provider: provider, mediaType: mediaType, externalId: externalId, status: status))
    let (data, _) = try await send(
      url: baseURL.appending(path: "v1/library"),
      method: "POST", body: body, accessToken: accessToken)
    do {
      return try JSONDecoder().decode(LibraryItem.self, from: data)
    } catch {
      throw CatalogError.server
    }
  }

  public func updateStatus(
    id: UUID, status: LibraryStatus, accessToken: String
  ) async throws -> LibraryItem {
    let body = try JSONEncoder().encode(StatusBody(status: status))
    let (data, _) = try await send(
      url: baseURL.appending(path: "v1/library/\(id.uuidString)"),
      method: "PATCH", body: body, accessToken: accessToken)
    do {
      return try JSONDecoder().decode(LibraryItem.self, from: data)
    } catch {
      throw CatalogError.server
    }
  }

  private func send(
    url: URL, method: String = "GET", body: Data? = nil, accessToken: String
  ) async throws -> (Data, HTTPURLResponse) {
    var request = URLRequest(url: url)
    request.httpMethod = method
    request.timeoutInterval = 5
    request.cachePolicy = .reloadIgnoringLocalCacheData
    request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
    if let body {
      request.httpBody = body
      request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    }

    let data: Data
    let response: URLResponse
    do {
      (data, response) = try await session.data(for: request)
    } catch is CancellationError {
      throw CancellationError()
    } catch let error as URLError where error.code == .cancelled {
      throw CancellationError()
    } catch {
      throw CatalogError.unreachable
    }
    guard let http = response as? HTTPURLResponse else {
      throw CatalogError.unreachable
    }
    guard (200..<300).contains(http.statusCode) else {
      throw mapError(status: http.statusCode, data: data)
    }
    return (data, http)
  }

  private func mapError(status: Int, data: Data) -> CatalogError {
    let problem = try? JSONDecoder().decode(Problem.self, from: data)
    switch status {
    case 401, 403:
      return .unauthorized
    case 409:
      if problem?.code == "LIBRARY_ENTRY_EXISTS" {
        return .duplicate
      }
      if problem?.code == "RATING_POINT_EXISTS" {
        return .validation(problem?.detail ?? "Bu madde zaten ekli.")
      }
      if problem?.code == "RANKED_LIST_CONFLICT" {
        return .validation(problem?.detail ?? "En İyiler listesi güncellenemedi.")
      }
      return .server
    case 404:
      return .notFound
    case 503:
      return .providerUnavailable
    case 400:
      return .validation(problem?.detail ?? "Girdiler geçersiz.")
    default:
      return .server
    }
  }
}
