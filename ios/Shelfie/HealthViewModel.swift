import Foundation
import Observation
import ShelfieKit

@MainActor
@Observable
final class HealthViewModel {
  enum State: Equatable {
    case loading
    case connected(HealthResponse)
    case failed(HealthError)
  }

  private(set) var state: State = .loading
  private let provider: any HealthProviding

  init(provider: any HealthProviding) {
    self.provider = provider
  }

  func check() async {
    state = .loading
    do {
      state = .connected(try await provider.check())
    } catch let error as HealthError {
      state = .failed(error)
    } catch {
      state = .failed(.unreachable)
    }
  }
}
