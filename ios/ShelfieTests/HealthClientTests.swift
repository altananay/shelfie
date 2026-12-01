import Foundation
import ShelfieKit
import Testing

@Suite(.serialized)
struct HealthClientTests {

  @Test
  func decodesAHealthyResponse() async throws {
    let client = makeClient { _ in
      Self.response(status: 200, body: #"{"status":"UP","components":{"app":"UP","db":"UP"}}"#)
    }

    let health = try await client.check()

    #expect(health.isUp)
    #expect(health.components.db == "UP")
  }

  @Test
  func throwsUnhealthyOn503WithTheBodyDecoded() async {
    let client = makeClient { _ in
      Self.response(
        status: 503, body: #"{"status":"DOWN","components":{"app":"UP","db":"DOWN"}}"#)
    }

    do {
      _ = try await client.check()
      Issue.record("expected an unhealthy error")
    } catch let error as HealthError {
      let expected = HealthResponse(
        status: "DOWN", components: .init(app: "UP", db: "DOWN"))
      #expect(error == .unhealthy(expected))
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func requestsTheHealthPathWithAFiveSecondTimeout() async throws {
    let client = makeClient { request in
      StubURLProtocol.lastRequest = request
      return Self.response(status: 200, body: #"{"status":"UP","components":{"app":"UP","db":"UP"}}"#)
    }

    _ = try await client.check()

    #expect(StubURLProtocol.lastRequest?.url?.path == "/v1/health")
    #expect(StubURLProtocol.lastRequest?.timeoutInterval == 5)
  }

  @Test
  func treatsA200WithADownStatusAsUnhealthy() async {
    let client = makeClient { _ in
      Self.response(
        status: 200, body: #"{"status":"DOWN","components":{"app":"UP","db":"DOWN"}}"#)
    }

    do {
      _ = try await client.check()
      Issue.record("expected an unhealthy error")
    } catch let error as HealthError {
      let expected = HealthResponse(
        status: "DOWN", components: .init(app: "UP", db: "DOWN"))
      #expect(error == .unhealthy(expected))
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func throwsUnreachableOnNetworkFailure() async {
    let client = makeClient { _ in
      throw URLError(.notConnectedToInternet)
    }

    do {
      _ = try await client.check()
      Issue.record("expected an unreachable error")
    } catch let error as HealthError {
      #expect(error == .unreachable)
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  private func makeClient(
    handler: @escaping (URLRequest) throws -> (HTTPURLResponse, Data)
  ) -> HealthClient {
    StubURLProtocol.handler = handler
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubURLProtocol.self]
    let session = URLSession(configuration: configuration)
    return HealthClient(baseURL: URL(string: "http://example.test")!, session: session)
  }

  private static func response(status: Int, body: String) -> (HTTPURLResponse, Data) {
    let response = HTTPURLResponse(
      url: URL(string: "http://example.test/v1/health")!,
      statusCode: status,
      httpVersion: nil,
      headerFields: ["Content-Type": "application/json"]
    )!
    return (response, Data(body.utf8))
  }
}

final class StubURLProtocol: URLProtocol, @unchecked Sendable {
  nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
  nonisolated(unsafe) static var lastRequest: URLRequest?

  override class func canInit(with request: URLRequest) -> Bool { true }

  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

  override func startLoading() {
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
