import Foundation

public protocol AuthProviding: Sendable {
  func status() async throws -> Bool
  func setup(email: String, username: String, password: String) async throws -> TokenPair
  func login(identifier: String, password: String) async throws -> TokenPair
  func refresh(refreshToken: String) async throws -> TokenPair
  func logout(accessToken: String) async throws
  func account(accessToken: String) async throws -> Account
  func deleteAccount(accessToken: String) async throws
}

public struct AuthClient: AuthProviding {
  private struct StatusBody: Codable { let accountExists: Bool }
  private struct SetupBody: Encodable { let email, username, password: String }
  private struct LoginBody: Encodable { let identifier, password: String }
  private struct RefreshBody: Encodable { let refreshToken: String }
  private struct Problem: Decodable { let code: String?; let detail: String? }

  private let baseURL: URL
  private let session: URLSession

  public init(baseURL: URL = AppConfig.apiBaseURL, session: URLSession = .shared) {
    self.baseURL = baseURL
    self.session = session
  }

  public func status() async throws -> Bool {
    let (data, _) = try await send(path: "v1/auth/status", method: "GET")
    do {
      return try JSONDecoder().decode(StatusBody.self, from: data).accountExists
    } catch {
      throw AuthError.server
    }
  }

  public func setup(email: String, username: String, password: String) async throws -> TokenPair {
    let body = try JSONEncoder().encode(SetupBody(email: email, username: username, password: password))
    let (data, _) = try await send(path: "v1/auth/setup", method: "POST", body: body)
    return try decodeTokens(data)
  }

  public func login(identifier: String, password: String) async throws -> TokenPair {
    let body = try JSONEncoder().encode(LoginBody(identifier: identifier, password: password))
    let (data, _) = try await send(path: "v1/auth/login", method: "POST", body: body)
    return try decodeTokens(data)
  }

  public func refresh(refreshToken: String) async throws -> TokenPair {
    let body = try JSONEncoder().encode(RefreshBody(refreshToken: refreshToken))
    let (data, _) = try await send(path: "v1/auth/refresh", method: "POST", body: body)
    return try decodeTokens(data)
  }

  public func logout(accessToken: String) async throws {
    _ = try await send(path: "v1/auth/logout", method: "POST", accessToken: accessToken)
  }

  public func account(accessToken: String) async throws -> Account {
    let (data, _) = try await send(path: "v1/account", method: "GET", accessToken: accessToken)
    do {
      return try JSONDecoder().decode(Account.self, from: data)
    } catch {
      throw AuthError.server
    }
  }

  public func deleteAccount(accessToken: String) async throws {
    _ = try await send(path: "v1/account", method: "DELETE", accessToken: accessToken)
  }

  private func decodeTokens(_ data: Data) throws -> TokenPair {
    do {
      return try JSONDecoder().decode(TokenPair.self, from: data)
    } catch {
      throw AuthError.server
    }
  }

  private func send(
    path: String,
    method: String,
    body: Data? = nil,
    accessToken: String? = nil
  ) async throws -> (Data, HTTPURLResponse) {
    var request = URLRequest(url: baseURL.appending(path: path))
    request.httpMethod = method
    request.timeoutInterval = 5
    request.cachePolicy = .reloadIgnoringLocalCacheData
    if let body {
      request.httpBody = body
      request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    }
    if let accessToken {
      request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
    }

    let data: Data
    let response: URLResponse
    do {
      (data, response) = try await session.data(for: request)
    } catch {
      throw AuthError.unreachable
    }
    guard let http = response as? HTTPURLResponse else {
      throw AuthError.unreachable
    }
    guard (200..<300).contains(http.statusCode) else {
      throw mapError(status: http.statusCode, data: data, headers: http)
    }
    return (data, http)
  }

  private func mapError(status: Int, data: Data, headers: HTTPURLResponse) -> AuthError {
    let problem = try? JSONDecoder().decode(Problem.self, from: data)
    switch status {
    case 401:
      switch problem?.code {
      case "INVALID_CREDENTIALS": return .invalidCredentials
      case "INVALID_REFRESH": return .sessionExpired
      default: return .unauthorized
      }
    case 409:
      return problem?.code == "ACCOUNT_EXISTS" ? .accountExists : .server
    case 429:
      let retryAfter = headers.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init)
      return .rateLimited(retryAfter: retryAfter)
    case 400:
      let detail =
        problem?.code == "VALIDATION_FAILED"
        ? (problem?.detail ?? "Girdiler geçersiz.")
        : "Girdiler geçersiz."
      return .validation(detail)
    default:
      return .server
    }
  }
}
