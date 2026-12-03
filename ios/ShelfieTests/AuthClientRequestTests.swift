import Foundation
import ShelfieKit
import Testing

@Suite(.serialized)
struct AuthClientRequestTests {

  @Test
  func mapsAnInvalidRefreshToSessionExpired() async {
    let client = makeClient { _ in
      Self.response(status: 401, body: #"{"code":"INVALID_REFRESH"}"#)
    }

    do {
      _ = try await client.refresh(refreshToken: "stale")
      Issue.record("expected an error")
    } catch let error as AuthError {
      #expect(error == .sessionExpired)
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func loginCarriesJsonAndTheFiveSecondTimeout() async throws {
    let client = makeClient { request in
      #expect(request.timeoutInterval == 5)
      #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
      let body = String(data: Self.bodyData(request) ?? Data(), encoding: .utf8) ?? ""
      #expect(body.contains(#""identifier":"alice""#))
      return Self.response(
        status: 200,
        body: """
          {"accessToken":"a","refreshToken":"r","tokenType":"Bearer","expiresIn":900,
           "account":{"email":"alice@example.com","username":"alice"}}
          """)
    }

    _ = try await client.login(identifier: "alice", password: "password123")
  }

  @Test
  func nonValidation400sUseAGenericMessage() async {
    let client = makeClient { _ in
      Self.response(
        status: 400, body: #"{"code":"INVALID_REQUEST","detail":"raw internal"}"#)
    }

    do {
      _ = try await client.login(identifier: "alice", password: "x")
      Issue.record("expected an error")
    } catch let error as AuthError {
      #expect(error == .validation("Girdiler geçersiz."))
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  private func makeClient(
    handler: @escaping (URLRequest) throws -> (HTTPURLResponse, Data)
  ) -> AuthClient {
    AuthRequestStubURLProtocol.handler = handler
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [AuthRequestStubURLProtocol.self]
    let session = URLSession(configuration: configuration)
    return AuthClient(baseURL: URL(string: "http://example.test")!, session: session)
  }

  private static func bodyData(_ request: URLRequest) -> Data? {
    if let body = request.httpBody {
      return body
    }
    guard let stream = request.httpBodyStream else {
      return nil
    }
    stream.open()
    defer { stream.close() }
    var data = Data()
    var buffer = [UInt8](repeating: 0, count: 1024)
    while stream.hasBytesAvailable {
      let count = stream.read(&buffer, maxLength: buffer.count)
      if count <= 0 { break }
      data.append(buffer, count: count)
    }
    return data
  }

  private static func response(
    status: Int,
    body: String
  ) -> (HTTPURLResponse, Data) {
    let response = HTTPURLResponse(
      url: URL(string: "http://example.test")!,
      statusCode: status,
      httpVersion: nil,
      headerFields: nil
    )!
    return (response, Data(body.utf8))
  }
}

final class AuthRequestStubURLProtocol: URLProtocol, @unchecked Sendable {
  nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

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
