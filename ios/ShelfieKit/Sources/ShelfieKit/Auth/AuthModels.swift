import Foundation

public struct Account: Codable, Sendable, Equatable {
  public let email: String
  public let username: String

  public init(email: String, username: String) {
    self.email = email
    self.username = username
  }
}

public struct TokenPair: Codable, Sendable, Equatable {
  public let accessToken: String
  public let refreshToken: String
  public let tokenType: String
  public let expiresIn: Int
  public let account: Account

  public init(
    accessToken: String,
    refreshToken: String,
    tokenType: String,
    expiresIn: Int,
    account: Account
  ) {
    self.accessToken = accessToken
    self.refreshToken = refreshToken
    self.tokenType = tokenType
    self.expiresIn = expiresIn
    self.account = account
  }
}

public enum AuthError: Error, Sendable, Equatable {
  case invalidCredentials
  case accountExists
  case rateLimited(retryAfter: Int?)
  case unauthorized
  case sessionExpired
  case validation(String)
  case biometricsUnavailable
  case biometricsCancelled
  case unreachable
  case server
}
