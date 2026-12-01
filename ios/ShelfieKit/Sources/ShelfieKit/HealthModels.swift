import Foundation

public struct HealthResponse: Decodable, Sendable, Equatable {
  public struct Components: Decodable, Sendable, Equatable {
    public let app: String
    public let db: String

    public init(app: String, db: String) {
      self.app = app
      self.db = db
    }
  }

  public let status: String
  public let components: Components

  public init(status: String, components: Components) {
    self.status = status
    self.components = components
  }

  public var isUp: Bool { status == "UP" }
}

public enum HealthError: Error, Sendable, Equatable {
  case unreachable
  case unhealthy(HealthResponse?)
}
