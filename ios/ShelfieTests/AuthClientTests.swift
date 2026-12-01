import Foundation
import ShelfieKit
import Testing

@Suite(.serialized)
struct AuthClientTests {

  @Test
  func loginPostsToTheLoginPathAndDecodesTokens() async throws {
    let client = makeClient { request in
      AuthStubURLProtocol.lastRequest = request
      return Self.response(
        status: 200,
        body: """
          {"accessToken":"a","refreshToken":"r","tokenType":"Bearer","expiresIn":900,
           "account":{"email":"alice@example.com","username":"alice"}}
          """)
    }

    let tokens = try await client.login(identifier: "alice", password: "password123")

    #expect(AuthStubURLProtocol.lastRequest?.url?.path == "/v1/auth/login")
    #expect(tokens.account.username == "alice")
    #expect(tokens.accessToken == "a")
  }

  @Test
  func mapsInvalidCredentialsToAGenericError() async {
    let client = makeClient { _ in
      Self.response(status: 401, body: #"{"code":"INVALID_CREDENTIALS","detail":"bad"}"#)
    }

    do {
      _ = try await client.login(identifier: "alice", password: "wrong")
      Issue.record("expected an error")
    } catch let error as AuthError {
      #expect(error == .invalidCredentials)
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func mapsRateLimitingAndTheRetryHeader() async {
    let client = makeClient { _ in
      Self.response(
        status: 429,
        body: #"{"code":"RATE_LIMITED","detail":"slow down"}"#,
        headers: ["Retry-After": "12"]
      )
    }

    do {
      _ = try await client.login(identifier: "alice", password: "wrong")
      Issue.record("expected an error")
    } catch let error as AuthError {
      #expect(error == .rateLimited(retryAfter: 12))
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func deleteAccountSendsTheBearerToken() async throws {
    let client = makeClient { request in
      AuthStubURLProtocol.lastRequest = request
      return Self.response(status: 204, body: "")
    }

    try await client.deleteAccount(accessToken: "access")

    #expect(AuthStubURLProtocol.lastRequest?.httpMethod == "DELETE")
    #expect(AuthStubURLProtocol.lastRequest?.url?.path == "/v1/account")
    #expect(
      AuthStubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization") == "Bearer access")
  }

  @Test
  func statusDecodesTheAccountExistenceFlag() async throws {
    let client = makeClient { _ in
      Self.response(status: 200, body: #"{"accountExists":true}"#)
    }

    let exists = try await client.status()
    #expect(exists)
  }

  private func makeClient(
    handler: @escaping (URLRequest) throws -> (HTTPURLResponse, Data)
  ) -> AuthClient {
    AuthStubURLProtocol.handler = handler
    AuthStubURLProtocol.lastRequest = nil
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [AuthStubURLProtocol.self]
    let session = URLSession(configuration: configuration)
    return AuthClient(baseURL: URL(string: "http://example.test")!, session: session)
  }

  private static func response(
    status: Int,
    body: String,
    headers: [String: String] = [:]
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

final class AuthStubURLProtocol: URLProtocol, @unchecked Sendable {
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
