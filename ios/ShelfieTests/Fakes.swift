import Foundation
import ShelfieKit

extension Account {
  static let fixture = Account(email: "alice@example.com", username: "alice")
}

extension TokenPair {
  static let fixture = TokenPair(
    accessToken: "access-token",
    refreshToken: "refresh-token",
    tokenType: "Bearer",
    expiresIn: 900,
    account: .fixture
  )
}

final class TokenBox: @unchecked Sendable {
  var token: String?
  var saved: [String] = []
  var clearCount = 0
}

struct InMemoryRefreshTokenStore: RefreshTokenStore {
  let box: TokenBox

  init(token: String? = nil) {
    box = TokenBox()
    box.token = token
  }

  func save(_ token: String) throws {
    box.token = token
    box.saved.append(token)
  }

  func load() throws -> String? {
    box.token
  }

  func clear() throws {
    box.token = nil
    box.clearCount += 1
  }
}

struct FakeBiometrics: BiometricAuthenticating {
  let available: Bool
  let error: BiometricError?

  init(available: Bool = true, error: BiometricError? = nil) {
    self.available = available
    self.error = error
  }

  func isAvailable() -> Bool {
    available
  }

  func authenticate(reason: String) async throws {
    if let error {
      throw error
    }
  }
}

final class FakeAuthClient: AuthProviding, @unchecked Sendable {
  var statusResult: Result<Bool, AuthError> = .success(true)
  var setupResult: Result<TokenPair, AuthError> = .success(.fixture)
  var loginResult: Result<TokenPair, AuthError> = .success(.fixture)
  var refreshResult: Result<TokenPair, AuthError> = .success(.fixture)
  var refreshDelay: Duration?
  var logoutResults: [Result<Void, AuthError>] = [.success(())]
  var accountResult: Result<Account, AuthError> = .success(.fixture)
  var deleteResults: [Result<Void, AuthError>] = [.success(())]
  private(set) var refreshCalls = 0
  private(set) var logoutAccessTokens: [String] = []
  private(set) var deleteAccessTokens: [String] = []

  private(set) var lastRefreshToken: String?
  private(set) var lastIdentifier: String?
  private(set) var logoutCalls = 0
  private(set) var deleteCalls = 0

  func status() async throws -> Bool {
    try statusResult.get()
  }

  func setup(email: String, username: String, password: String) async throws -> TokenPair {
    try setupResult.get()
  }

  func login(identifier: String, password: String) async throws -> TokenPair {
    lastIdentifier = identifier
    return try loginResult.get()
  }

  func refresh(refreshToken: String) async throws -> TokenPair {
    refreshCalls += 1
    lastRefreshToken = refreshToken
    if let refreshDelay {
      try? await Task.sleep(for: refreshDelay)
    }
    return try refreshResult.get()
  }

  func logout(accessToken: String) async throws {
    logoutCalls += 1
    logoutAccessTokens.append(accessToken)
    let result = logoutResults.isEmpty ? Result<Void, AuthError>.success(()) : logoutResults.removeFirst()
    try result.get()
  }

  func account(accessToken: String) async throws -> Account {
    try accountResult.get()
  }

  func deleteAccount(accessToken: String) async throws {
    deleteCalls += 1
    deleteAccessTokens.append(accessToken)
    let result = deleteResults.isEmpty ? Result<Void, AuthError>.success(()) : deleteResults.removeFirst()
    try result.get()
  }
}

struct ThrowingTokenStore: RefreshTokenStore {
  let error: RefreshTokenStoreError

  func save(_ token: String) throws { throw error }
  func load() throws -> String? { throw error }
  func clear() throws { throw error }
}

struct FailingLoadTokenStore: RefreshTokenStore {
  let box: TokenBox

  init(token: String) {
    box = TokenBox()
    box.token = token
  }

  func save(_ token: String) throws { throw RefreshTokenStoreError.failed }
  func load() throws -> String? { throw RefreshTokenStoreError.failed }
  func clear() throws { box.token = nil }
}

struct SaveFailingTokenStore: RefreshTokenStore {
  let box: TokenBox

  init(token: String) {
    box = TokenBox()
    box.token = token
  }

  func save(_ token: String) throws { throw RefreshTokenStoreError.failed }
  func load() throws -> String? { box.token }
  func clear() throws { box.token = nil }
}

struct ClearFailingTokenStore: RefreshTokenStore {
  let box: TokenBox

  init(token: String? = nil) {
    box = TokenBox()
    box.token = token
  }

  func save(_ token: String) throws { box.token = token }
  func load() throws -> String? { box.token }
  func clear() throws { throw RefreshTokenStoreError.failed }
}
