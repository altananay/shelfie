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
  func refreshedAccessTokenReturnsTheRotatedToken() async {
    let client = FakeAuthClient()
    client.refreshResult =
      .success(
        TokenPair(
          accessToken: "refreshed-access",
          refreshToken: "rotated-refresh",
          tokenType: "Bearer",
          expiresIn: 900,
          account: .fixture))
    let viewModel = makeViewModel(client: client)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    let token = await viewModel.refreshedAccessToken()

    #expect(token == "refreshed-access")
    #expect(client.refreshCalls == 1)
    #expect(client.lastRefreshToken == "refresh-token")
  }

  @Test
  func refreshedAccessTokenClearsFaceIDWhenTheRotatedTokenCannotBeSaved() async {
    let client = FakeAuthClient()
    client.refreshResult =
      .success(
        TokenPair(
          accessToken: "refreshed-access",
          refreshToken: "rotated-refresh",
          tokenType: "Bearer",
          expiresIn: 900,
          account: .fixture))
    let store = FailingSaveStore()
    let viewModel = makeViewModel(
      client: client,
      store: store,
      biometrics: FakeBiometrics(available: true)
    )
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")
    await viewModel.enableFaceID()
    store.failSaves = true

    let token = await viewModel.refreshedAccessToken()

    #expect(token == "refreshed-access")
    #expect(viewModel.faceIDEnabled == false)
    #expect(store.token == nil)
  }

  @Test
  func refreshedAccessTokenReturnsNilWhenRefreshFails() async {
    let client = FakeAuthClient()
    client.refreshResult = .failure(.sessionExpired)
    let viewModel = makeViewModel(client: client)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    let token = await viewModel.refreshedAccessToken()

    #expect(token == nil)
    #expect(client.refreshCalls == 1)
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

  @Test
  func bootstrapPreservesAStoredTokenOnATemporaryFailure() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    client.refreshResult = .failure(.unreachable)
    let store = InMemoryRefreshTokenStore(token: "stored")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.bootstrap()

    #expect(viewModel.state == .login)
    #expect(store.box.token == "stored")
    #expect(viewModel.faceIDEnabled)
    #expect(viewModel.error == .unreachable)
  }

  @Test
  func bootstrapClearsAStoredTokenOnUnauthorized() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    client.refreshResult = .failure(.unauthorized)
    let store = InMemoryRefreshTokenStore(token: "stored")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.bootstrap()

    #expect(viewModel.state == .login)
    #expect(store.box.token == nil)
    #expect(viewModel.faceIDEnabled == false)
  }

  @Test
  func setupWithAnExistingAccountSwitchesToLogin() async {
    let client = FakeAuthClient()
    client.setupResult = .failure(.accountExists)
    let viewModel = makeViewModel(client: client)

    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    #expect(viewModel.state == .login)
    #expect(viewModel.error == .accountExists)
  }

  @Test
  func logoutRefreshesAnExpiredAccessTokenBeforeRevoking() async {
    let client = FakeAuthClient()
    client.logoutResults = [.failure(.unauthorized), .success(())]
    client.refreshResult =
      .success(
        TokenPair(
          accessToken: "refreshed-access",
          refreshToken: "rotated-refresh",
          tokenType: "Bearer",
          expiresIn: 900,
          account: .fixture))
    let viewModel = makeViewModel(client: client)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.logout()

    #expect(client.logoutCalls == 2)
    #expect(client.refreshCalls == 1)
    #expect(client.logoutAccessTokens == ["access-token", "refreshed-access"])
    #expect(viewModel.state == .login)
  }

  @Test
  func logoutStopsAfterAFailedRefresh() async {
    let client = FakeAuthClient()
    client.logoutResults = [.failure(.unauthorized), .success(())]
    client.refreshResult = .failure(.sessionExpired)
    let viewModel = makeViewModel(client: client)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.logout()

    #expect(client.logoutCalls == 1)
    #expect(client.refreshCalls == 1)
    #expect(viewModel.state == .login)
  }

  @Test
  func deleteRefreshesAnExpiredAccessToken() async {
    let client = FakeAuthClient()
    client.deleteResults = [.failure(.sessionExpired), .success(())]
    client.refreshResult =
      .success(
        TokenPair(
          accessToken: "refreshed-access",
          refreshToken: "rotated-refresh",
          tokenType: "Bearer",
          expiresIn: 900,
          account: .fixture))
    let viewModel = makeViewModel(client: client)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.deleteAccount()

    #expect(client.deleteCalls == 2)
    #expect(client.refreshCalls == 1)
    #expect(client.deleteAccessTokens == ["access-token", "refreshed-access"])
    #expect(viewModel.state == .setup)
  }

  @Test
  func deleteRefreshFailureKeepsTheSession() async {
    let client = FakeAuthClient()
    client.deleteResults = [.failure(.unauthorized)]
    client.refreshResult = .failure(.server)
    let viewModel = makeViewModel(client: client)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.deleteAccount()

    #expect(client.deleteCalls == 1)
    #expect(client.refreshCalls == 1)
    #expect(viewModel.state == .authenticated(.fixture))
    #expect(viewModel.error == .server)
  }

  @Test
  func deleteFailureKeepsTheSession() async {
    let client = FakeAuthClient()
    client.deleteResults = [.failure(.server)]
    let viewModel = makeViewModel(client: client)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.deleteAccount()

    #expect(viewModel.state == .authenticated(.fixture))
    #expect(viewModel.error == .server)
  }

  @Test
  func cancelledFaceIDEnrollmentKeepsFaceIDOff() async {
    let client = FakeAuthClient()
    let viewModel = makeViewModel(
      client: client,
      biometrics: FakeBiometrics(available: true, error: .cancelled)
    )
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.enableFaceID()

    #expect(viewModel.faceIDEnabled == false)
    #expect(viewModel.error == .biometricsCancelled)
  }

  @Test
  func disablingFaceIDClearsTheStoredToken() async {
    let store = InMemoryRefreshTokenStore()
    let viewModel = makeViewModel(client: FakeAuthClient(), store: store)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")
    await viewModel.enableFaceID()

    viewModel.disableFaceID()

    #expect(viewModel.faceIDEnabled == false)
    #expect(store.box.token == nil)
  }

  @Test
  func faceIDLoginWithoutAStoredTokenReportsUnavailable() async {
    let viewModel = makeViewModel(
      client: FakeAuthClient(), store: InMemoryRefreshTokenStore())

    await viewModel.loginWithFaceID()

    #expect(viewModel.error == .biometricsUnavailable)
    #expect(viewModel.faceIDEnabled == false)
  }

  @Test
  func statusFailureLandsOnLoginWithAnError() async {
    let client = FakeAuthClient()
    client.statusResult = .failure(.unreachable)
    let viewModel = makeViewModel(client: client)

    await viewModel.bootstrap()

    #expect(viewModel.state == .login)
    #expect(viewModel.error == .unreachable)
  }

  @Test
  func bootstrapPreservesTheTokenOnAServerError() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    client.refreshResult = .failure(.server)
    let store = InMemoryRefreshTokenStore(token: "stored")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.bootstrap()

    #expect(viewModel.state == .login)
    #expect(store.box.token == "stored")
    #expect(viewModel.faceIDEnabled)
    #expect(viewModel.error == .server)
  }

  @Test
  func bootstrapPreservesTheTokenWhenRateLimited() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    client.refreshResult = .failure(.rateLimited(retryAfter: 10))
    let store = InMemoryRefreshTokenStore(token: "stored")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.bootstrap()

    #expect(store.box.token == "stored")
    #expect(viewModel.error == .rateLimited(retryAfter: 10))
  }

  @Test
  func faceIDEnrollmentFailureKeepsFaceIDOff() async {
    let viewModel = makeViewModel(
      client: FakeAuthClient(),
      biometrics: FakeBiometrics(available: true, error: .failed))
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.enableFaceID()

    #expect(viewModel.faceIDEnabled == false)
    #expect(viewModel.error == .biometricsUnavailable)
  }

  @Test
  func keychainSaveFailureKeepsFaceIDOff() async {
    let viewModel = makeViewModel(
      client: FakeAuthClient(),
      store: ThrowingTokenStore(error: .failed),
      biometrics: FakeBiometrics(available: true))
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.enableFaceID()

    #expect(viewModel.faceIDEnabled == false)
    #expect(viewModel.error == .biometricsUnavailable)
  }

  @Test
  func faceIDUnlockReportsACancelledKeychainPrompt() async {
    let viewModel = makeViewModel(
      client: FakeAuthClient(),
      store: ThrowingTokenStore(error: .cancelled))

    await viewModel.loginWithFaceID()

    #expect(viewModel.error == .biometricsCancelled)
  }

  @Test
  func bootstrapKeepsTheTokenOnAKeychainReadFailure() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    let store = FailingLoadTokenStore(token: "stored")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.bootstrap()

    #expect(viewModel.state == .login)
    #expect(viewModel.faceIDEnabled)
    #expect(viewModel.error == .biometricsUnavailable)
    #expect(store.box.token == "stored")
  }

  @Test
  func bootstrapPersistsTheRotatedRefreshToken() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    client.refreshResult =
      .success(
        TokenPair(
          accessToken: "refreshed-access",
          refreshToken: "rotated-refresh",
          tokenType: "Bearer",
          expiresIn: 900,
          account: .fixture))
    let store = InMemoryRefreshTokenStore(token: "stored")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.bootstrap()

    #expect(viewModel.state == .authenticated(.fixture))
    #expect(store.box.token == "rotated-refresh")
    #expect(store.box.saved == ["rotated-refresh"])
  }

  @Test
  func secondFaceIDUnlockUsesTheRotatedToken() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    client.refreshResult =
      .success(
        TokenPair(
          accessToken: "refreshed-access",
          refreshToken: "rotated-refresh",
          tokenType: "Bearer",
          expiresIn: 900,
          account: .fixture))
    let store = InMemoryRefreshTokenStore(token: "stored")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.bootstrap()
    await viewModel.loginWithFaceID()

    #expect(client.refreshCalls == 2)
    #expect(client.lastRefreshToken == "rotated-refresh")
    #expect(store.box.token == "rotated-refresh")
  }

  @Test
  func restoreSaveFailureDropsTheRotatedToken() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    client.refreshResult =
      .success(
        TokenPair(
          accessToken: "refreshed-access",
          refreshToken: "rotated-refresh",
          tokenType: "Bearer",
          expiresIn: 900,
          account: .fixture))
    let store = SaveFailingTokenStore(token: "stored")
    let viewModel = makeViewModel(client: client, store: store)

    await viewModel.bootstrap()

    #expect(viewModel.state == .authenticated(.fixture))
    #expect(viewModel.faceIDEnabled == false)
    #expect(store.box.token == nil)
  }

  @Test
  func faceIDUnlockReportsAFailedKeychainPrompt() async {
    let viewModel = makeViewModel(
      client: FakeAuthClient(),
      store: ThrowingTokenStore(error: .failed))

    await viewModel.loginWithFaceID()

    #expect(viewModel.error == .biometricsUnavailable)
  }

  @Test
  func faceIDUnlockReportsAnUnavailableKeychainPrompt() async {
    let viewModel = makeViewModel(
      client: FakeAuthClient(),
      store: ThrowingTokenStore(error: .unavailable))

    await viewModel.loginWithFaceID()

    #expect(viewModel.error == .biometricsUnavailable)
  }

  @Test
  func bootstrapWithACancelledKeychainPromptOffersFaceIDLogin() async {
    let client = FakeAuthClient()
    client.statusResult = .success(true)
    let viewModel = makeViewModel(client: client, store: ThrowingTokenStore(error: .cancelled))

    await viewModel.bootstrap()

    #expect(viewModel.state == .login)
    #expect(viewModel.faceIDEnabled)
    #expect(viewModel.error == .biometricsCancelled)
  }

  @Test
  func logoutStillEndsLocallyWhenTheRetryFails() async {
    let client = FakeAuthClient()
    client.logoutResults = [.failure(.unauthorized), .failure(.unreachable)]
    let viewModel = makeViewModel(client: client)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.logout()

    #expect(client.logoutCalls == 2)
    #expect(client.refreshCalls == 1)
    #expect(viewModel.state == .login)
  }

  @Test
  func successfulLogoutClearsAPreviousError() async {
    let client = FakeAuthClient()
    client.loginResult = .failure(.invalidCredentials)
    let viewModel = makeViewModel(client: client)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")
    await viewModel.login(identifier: "alice", password: "wrong")
    #expect(viewModel.error == .invalidCredentials)

    await viewModel.logout()

    #expect(viewModel.state == .login)
    #expect(viewModel.error == nil)
  }

  @Test
  func disableFaceIDReportsAClearFailureAndKeepsItOn() async {
    let store = ClearFailingTokenStore()
    let viewModel = makeViewModel(client: FakeAuthClient(), store: store)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")
    await viewModel.enableFaceID()
    #expect(viewModel.faceIDEnabled)

    viewModel.disableFaceID()

    #expect(viewModel.faceIDEnabled)
    #expect(viewModel.error == .server)
  }

  @Test
  func successfulDeleteClearsAPreviousError() async {
    let client = FakeAuthClient()
    client.deleteResults = [.failure(.server), .success(())]
    let viewModel = makeViewModel(client: client)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")
    await viewModel.deleteAccount()
    #expect(viewModel.error == .server)

    await viewModel.deleteAccount()

    #expect(viewModel.state == .setup)
    #expect(viewModel.error == nil)
  }

  @Test
  func successfulLogoutSurfacesAClearFailure() async {
    let store = ClearFailingTokenStore()
    let viewModel = makeViewModel(client: FakeAuthClient(), store: store)
    await viewModel.setup(email: "a@b.com", username: "alice", password: "password123")

    await viewModel.logout()

    #expect(viewModel.state == .login)
    #expect(viewModel.error == .server)
  }

  @Test
  func faceIDLoginMarksTheViewBusy() async {
    let client = FakeAuthClient()
    client.refreshDelay = .milliseconds(120)
    let store = InMemoryRefreshTokenStore(token: "stored")
    let viewModel = makeViewModel(client: client, store: store)

    let task = Task { await viewModel.loginWithFaceID() }
    try? await Task.sleep(for: .milliseconds(30))
    #expect(viewModel.isBusy)
    await task.value
    #expect(viewModel.isBusy == false)
  }

  private func makeViewModel(
    client: FakeAuthClient,
    store: any RefreshTokenStore = InMemoryRefreshTokenStore(),
    biometrics: FakeBiometrics = FakeBiometrics(available: true)
  ) -> AuthViewModel {
    AuthViewModel(client: client, tokenStore: store, biometrics: biometrics)
  }
}
