import Foundation

public protocol HealthProviding: Sendable {
  func check() async throws -> HealthResponse
}

public struct HealthClient: HealthProviding {
  public static let defaultBaseURL = URL(string: "http://127.0.0.1:8080")!

  private let baseURL: URL
  private let session: URLSession

  public init(baseURL: URL = HealthClient.defaultBaseURL, session: URLSession = .shared) {
    self.baseURL = baseURL
    self.session = session
  }

  public func check() async throws -> HealthResponse {
    var request = URLRequest(url: baseURL.appending(path: "v1/health"))
    request.timeoutInterval = 5
    request.cachePolicy = .reloadIgnoringLocalCacheData

    let data: Data
    let response: URLResponse
    do {
      (data, response) = try await session.data(for: request)
    } catch {
      throw HealthError.unreachable
    }

    guard let http = response as? HTTPURLResponse else {
      throw HealthError.unreachable
    }

    let health = try? JSONDecoder().decode(HealthResponse.self, from: data)
    switch http.statusCode {
    case 200:
      // The contract says 200 means healthy; stay defensive if a body disagrees.
      guard let health, health.isUp else { throw HealthError.unhealthy(health) }
      return health
    case 503:
      throw HealthError.unhealthy(health)
    default:
      throw HealthError.unhealthy(health)
    }
  }
}
