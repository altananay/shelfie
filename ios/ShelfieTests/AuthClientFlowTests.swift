import Foundation
import ShelfieKit
import Testing

@Suite(.serialized)
struct AuthClientFlowTests {

  @Test
  func setupPostsAndDecodesTheAccount() async throws {
    let client = makeClient { request in
      AuthFlowStubURLProtocol.lastRequest = request
      return Self.response(
        status: 201,
        body: """
          {"accessToken":"a","refreshToken":"r","tokenType":"Bearer","expiresIn":900,
           "account":{"email":"alice@example.com","username":"alice"}}
          """)
    }

    let tokens = try await client.setup(
      email: "alice@example.com", username: "alice", password: "password123")

    #expect(AuthFlowStubURLProtocol.lastRequest?.url?.path == "/v1/auth/setup")
    #expect(AuthFlowStubURLProtocol.lastRequest?.httpMethod == "POST")
    #expect(tokens.account.email == "alice@example.com")
  }

  @Test
  func refreshPostsTheRefreshToken() async throws {
    let client = makeClient { request in
      AuthFlowStubURLProtocol.lastRequest = request
      return Self.response(
        status: 200,
        body: """
          {"accessToken":"a2","refreshToken":"r2","tokenType":"Bearer","expiresIn":900,
           "account":{"email":"alice@example.com","username":"alice"}}
          """)
    }

    let tokens = try await client.refresh(refreshToken: "r1")

    #expect(AuthFlowStubURLProtocol.lastRequest?.url?.path == "/v1/auth/refresh")
    #expect(tokens.refreshToken == "r2")
  }

  @Test
  func logoutSendsTheBearerToken() async throws {
    let client = makeClient { request in
      AuthFlowStubURLProtocol.lastRequest = request
      return Self.response(status: 204, body: "")
    }

    try await client.logout(accessToken: "access")

    #expect(AuthFlowStubURLProtocol.lastRequest?.httpMethod == "POST")
    #expect(AuthFlowStubURLProtocol.lastRequest?.url?.path == "/v1/auth/logout")
    #expect(
      AuthFlowStubURLProtocol.lastRequest?.value(forHTTPHeaderField: "Authorization")
        == "Bearer access")
  }

  @Test
  func accountDecodesTheProfile() async throws {
    let client = makeClient { request in
      AuthFlowStubURLProtocol.lastRequest = request
      return Self.response(
        status: 200, body: #"{"email":"alice@example.com","username":"alice"}"#)
    }

    let account = try await client.account(accessToken: "access")

    #expect(AuthFlowStubURLProtocol.lastRequest?.httpMethod == "GET")
    #expect(AuthFlowStubURLProtocol.lastRequest?.url?.path == "/v1/account")
    #expect(account.username == "alice")
  }

  @Test
  func mapsAccountExists() async {
    let client = makeClient { _ in
      Self.response(status: 409, body: #"{"code":"ACCOUNT_EXISTS"}"#)
    }

    do {
      _ = try await client.setup(email: "a@b.com", username: "alice", password: "password123")
      Issue.record("expected an error")
    } catch let error as AuthError {
      #expect(error == .accountExists)
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func mapsValidationDetails() async {
    let client = makeClient { _ in
      Self.response(
        status: 400,
        body: #"{"code":"VALIDATION_FAILED","detail":"Kötü girdi."}"#)
    }

    do {
      _ = try await client.login(identifier: "alice", password: "x")
      Issue.record("expected an error")
    } catch let error as AuthError {
      #expect(error == .validation("Kötü girdi."))
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func mapsServerAndNetworkFailures() async {
    let server = makeClient { _ in
      Self.response(status: 500, body: "")
    }
    do {
      _ = try await server.login(identifier: "alice", password: "password123")
      Issue.record("expected an error")
    } catch let error as AuthError {
      #expect(error == .server)
    } catch {
      Issue.record("unexpected error: \(error)")
    }

    let network = makeClient { _ in
      throw URLError(.cannotConnectToHost)
    }
    do {
      _ = try await network.login(identifier: "alice", password: "password123")
      Issue.record("expected an error")
    } catch let error as AuthError {
      #expect(error == .unreachable)
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  @Test
  func mapsTheDefaultUnauthorizedCode() async {
    let client = makeClient { _ in
      Self.response(status: 401, body: #"{"code":"UNAUTHORIZED"}"#)
    }

    do {
      _ = try await client.account(accessToken: "expired")
      Issue.record("expected an error")
    } catch let error as AuthError {
      #expect(error == .unauthorized)
    } catch {
      Issue.record("unexpected error: \(error)")
    }
  }

  private func makeClient(
    handler: @escaping (URLRequest) throws -> (HTTPURLResponse, Data)
  ) -> AuthClient {
    AuthFlowStubURLProtocol.handler = handler
    AuthFlowStubURLProtocol.lastRequest = nil
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [AuthFlowStubURLProtocol.self]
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

final class AuthFlowStubURLProtocol: URLProtocol, @unchecked Sendable {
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
