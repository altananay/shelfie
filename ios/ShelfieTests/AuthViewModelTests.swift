import ShelfieKit
import Testing

@testable import Shelfie

@MainActor
struct AuthViewModelTests {

  @Test
  func bootstrapShowsSetupWhenNoAccountExists() async {
    let client = FakeAuthClient()
    client.statusResult = .success(false)
    let viewModel = makeViewModel(client: client)

    await viewModel.bootstrap()

    #expect(viewModel.state == .setup)
  }

  @Test
  func bootstrapShowsLoginForAnExistingAccountWithoutAToken() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    let viewModel = makeViewModel(client: client)

    await viewModel.bootstrap()

    #expect(viewModel.state == .login)
  }

  @Test
  func bootstrapRestoresTheSessionWithTheStoredRefreshToken() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    let store = InMemoryRefreshTokenStore(token: "stored-refresh")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.bootstrap()

    #expect(viewModel.state == .authenticated(.fixture))
    #expect(viewModel.faceIDEnabled)
    #expect(client.lastRefreshToken == "stored-refresh")
  }

  @Test
  func bootstrapClearsARejectedStoredToken() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    client.refreshResult = .failure(.sessionExpired)
    let store = InMemoryRefreshTokenStore(token: "stale")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.bootstrap()

    #expect(viewModel.state == .login)
    #expect(viewModel.faceIDEnabled == false)
    #expect(store.box.token == nil)
  }

  @Test
  func setupAuthenticatesTheAccount() async {
    let client = FakeAuthClient()
    let viewModel = makeViewModel(client: client)

    await viewModel.setup(email: "alice@example.com", username: "alice", password: "password123")

    #expect(viewModel.state == .authenticated(.fixture))
    #expect(viewModel.account == .fixture)
  }

  @Test
  func loginReportsInvalidCredentials() async {
    let client = FakeAuthClient()
    client.loginResult = .failure(.invalidCredentials)
    let viewModel = makeViewModel(client: client)
    await viewModel.bootstrap()

    await viewModel.login(identifier: "alice", password: "wrong")

    #expect(viewModel.state == .login)
    #expect(viewModel.error == .invalidCredentials)
  }

  @Test
  func loginCarriesTheRateLimitRetryWindow() async {
    let client = FakeAuthClient()
    client.loginResult = .failure(.rateLimited(retryAfter: 42))
    let viewModel = makeViewModel(client: client)
    await viewModel.bootstrap()

    await viewModel.login(identifier: "alice", password: "wrong")

    #expect(viewModel.error == .rateLimited(retryAfter: 42))
  }

  @Test
  func enablingFaceIDStoresTheRefreshToken() async {
    let store = InMemoryRefreshTokenStore()
    let viewModel = makeViewModel(
      client: FakeAuthClient(),
      store: store,
      biometrics: FakeBiometrics(available: true)
    )
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.enableFaceID()

    #expect(viewModel.faceIDEnabled)
    #expect(store.box.saved == ["refresh-token"])
  }

  @Test
  func enablingFaceIDReportsAnUnavailableBiometry() async {
    let store = InMemoryRefreshTokenStore()
    let viewModel = makeViewModel(
      client: FakeAuthClient(),
      store: store,
      biometrics: FakeBiometrics(available: false)
    )
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.enableFaceID()

    #expect(viewModel.faceIDEnabled == false)
    #expect(viewModel.error == .biometricsUnavailable)
  }

  @Test
  func logoutClearsTheSession() async {
    let client = FakeAuthClient()
    let store = InMemoryRefreshTokenStore()
    let viewModel = makeViewModel(client: client, store: store)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.logout()

    #expect(viewModel.state == .login)
    #expect(store.box.token == nil)
    #expect(client.logoutCalls == 1)
  }

  @Test
  func deletingTheAccountReturnsToSetup() async {
    let client = FakeAuthClient()
    let store = InMemoryRefreshTokenStore()
    let viewModel = makeViewModel(client: client, store: store)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.deleteAccount()

    #expect(viewModel.state == .setup)
    #expect(client.deleteCalls == 1)
    #expect(store.box.token == nil)
  }

  @Test
  func faceIDLoginUsesTheStoredToken() async {
    let client = FakeAuthClient()
    client.refreshResult = .success(.fixture)
    let store = InMemoryRefreshTokenStore(token: "stored")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.loginWithFaceID()

    #expect(viewModel.state == .authenticated(.fixture))
    #expect(client.lastRefreshToken == "stored")
  }

  private func makeViewModel(
    client: FakeAuthClient,
    store: InMemoryRefreshTokenStore = InMemoryRefreshTokenStore(),
    biometrics: FakeBiometrics = FakeBiometrics(available: true)
  ) -> AuthViewModel {
    AuthViewModel(client: client, tokenStore: store, biometrics: biometrics)
  }
}
