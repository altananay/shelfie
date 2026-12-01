import ShelfieKit
import Testing

@testable import Shelfie

@MainActor
struct HealthViewModelTests {

  @Test
  func startsInLoadingState() {
    let viewModel = HealthViewModel(provider: StubProvider(result: .success(.up)))
    #expect(viewModel.state == .loading)
  }

  @Test
  func connectsWhenHealthIsUp() async {
    let viewModel = HealthViewModel(provider: StubProvider(result: .success(.up)))

    await viewModel.check()

    #expect(viewModel.state == .connected(.up))
  }

  @Test
  func reportsUnreachableApi() async {
    let viewModel = HealthViewModel(provider: StubProvider(result: .failure(.unreachable)))

    await viewModel.check()

    #expect(viewModel.state == .failed(.unreachable))
  }

  @Test
  func reportsDatabaseDown() async {
    let health = HealthResponse(status: "DOWN", components: .init(app: "UP", db: "DOWN"))
    let viewModel = HealthViewModel(provider: StubProvider(result: .failure(.unhealthy(health))))

    await viewModel.check()

    #expect(viewModel.state == .failed(.unhealthy(health)))
  }

  @Test
  func retryAsksTheProviderAgain() async {
    let provider = CountingProvider(result: .success(.up))
    let viewModel = HealthViewModel(provider: provider)

    await viewModel.check()
    await viewModel.check()

    let calls = await provider.calls
    #expect(calls == 2)
  }
}

private struct StubProvider: HealthProviding {
  let result: Result<HealthResponse, HealthError>

  func check() async throws -> HealthResponse {
    try result.get()
  }
}

private actor CountingProvider: HealthProviding {
  let result: Result<HealthResponse, HealthError>
  private(set) var calls = 0

  init(result: Result<HealthResponse, HealthError>) {
    self.result = result
  }

  func check() async throws -> HealthResponse {
    calls += 1
    return try result.get()
  }
}

extension HealthResponse {
  fileprivate static let up = HealthResponse(
    status: "UP", components: Components(app: "UP", db: "UP"))
}
