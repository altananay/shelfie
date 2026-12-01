import Foundation

public protocol RefreshTokenStore: Sendable {
  func save(_ token: String) throws
  func load() throws -> String?
  func clear() throws
}

public enum RefreshTokenStoreError: Error, Sendable, Equatable {
  case unavailable
  case cancelled
  case failed
}
