import Foundation
import ShelfieKit

#if DEBUG
  /// Scripted provider used only by the UI test (retry journey); it never touches the network.
  actor ScriptedHealthProvider: HealthProviding {
    private var calls = 0

    func check() async throws -> HealthResponse {
      calls += 1
      if calls == 1 {
        throw HealthError.unreachable
      }
      return HealthResponse(status: "UP", components: .init(app: "UP", db: "UP"))
    }
  }
#endif
