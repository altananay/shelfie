import Foundation
import Observation
import ShelfieKit

@MainActor
@Observable
final class AuthViewModel {
  enum State: Equatable {
    case loading
    case setup
    case login
    case authenticated(Account)
  }

  private(set) var state: State = .loading
  private(set) var error: AuthError?
  private(set) var faceIDEnabled = false
  private(set) var isBusy = false
  private(set) var account: Account?

  private var accessToken: String?
  private var refreshToken: String?

  private let client: any AuthProviding
  private let tokenStore: any RefreshTokenStore
  private let biometrics: any BiometricAuthenticating

  init(
    client: any AuthProviding = AuthClient(),
    tokenStore: any RefreshTokenStore = KeychainRefreshTokenStore(),
    biometrics: any BiometricAuthenticating = LocalBiometricAuthenticator()
  ) {
    self.client = client
    self.tokenStore = tokenStore
    self.biometrics = biometrics
  }

  func bootstrap() async {
    state = .loading
    error = nil

    do {
      guard try await client.status() else {
        state = .setup
        return
      }
    } catch {
      self.error = error as? AuthError ?? .unreachable
      state = .login
      return
    }

    do {
      if let stored = try tokenStore.load() {
        faceIDEnabled = true
        try await restore(with: stored)
        return
      }
    } catch let storeError as RefreshTokenStoreError {
      if storeError == .cancelled {
        faceIDEnabled = true
        self.error = .biometricsCancelled
      } else {
        try? tokenStore.clear()
      }
      state = .login
      return
    } catch let authError as AuthError {
      try? tokenStore.clear()
      faceIDEnabled = false
      error = authError
      state = .login
      return
    } catch {
      state = .login
      return
    }

    state = .login
  }

  func setup(email: String, username: String, password: String) async {
    await perform {
      let tokens = try await self.client.setup(
        email: email, username: username, password: password)
      self.apply(tokens)
      self.state = .authenticated(tokens.account)
      if self.faceIDEnabled {
        try? self.tokenStore.save(tokens.refreshToken)
      }
    }
  }

  func login(identifier: String, password: String) async {
    await perform {
      let tokens = try await self.client.login(identifier: identifier, password: password)
      self.apply(tokens)
      self.state = .authenticated(tokens.account)
      if self.faceIDEnabled {
        try? self.tokenStore.save(tokens.refreshToken)
      }
    }
  }

  func loginWithFaceID() async {
    error = nil
    do {
      guard let stored = try tokenStore.load() else {
        error = .biometricsUnavailable
        return
      }
      try await restore(with: stored)
    } catch let storeError as RefreshTokenStoreError {
      error = storeError == .cancelled ? .biometricsCancelled : .biometricsUnavailable
    } catch {
      let authError = error as? AuthError ?? .server
      self.error = authError
      if authError == .sessionExpired {
        try? tokenStore.clear()
        faceIDEnabled = false
      }
    }
  }

  func enableFaceID() async {
    error = nil
    guard let refreshToken else {
      error = .biometricsUnavailable
      return
    }
    guard biometrics.isAvailable() else {
      error = .biometricsUnavailable
      return
    }
    do {
      try await biometrics.authenticate(reason: "Shelfie'ye giriş için Face ID kullanın.")
      try tokenStore.save(refreshToken)
      faceIDEnabled = true
    } catch let biometricError as BiometricError {
      error = biometricError == .cancelled ? .biometricsCancelled : .biometricsUnavailable
    } catch {
      self.error = .server
    }
  }

  func disableFaceID() {
    try? tokenStore.clear()
    faceIDEnabled = false
  }

  func logout() async {
    if let accessToken {
      try? await client.logout(accessToken: accessToken)
    }
    clearSession()
    state = .login
  }

  func deleteAccount() async {
    guard let accessToken else { return }
    do {
      try await client.deleteAccount(accessToken: accessToken)
      clearSession()
      state = .setup
    } catch {
      self.error = error as? AuthError ?? .server
    }
  }

  private func restore(with stored: String) async throws {
    let tokens = try await client.refresh(refreshToken: stored)
    apply(tokens)
    faceIDEnabled = true
    state = .authenticated(tokens.account)
  }

  private func apply(_ tokens: TokenPair) {
    accessToken = tokens.accessToken
    refreshToken = tokens.refreshToken
    account = tokens.account
  }

  private func clearSession() {
    accessToken = nil
    refreshToken = nil
    account = nil
    try? tokenStore.clear()
    faceIDEnabled = false
    error = nil
  }

  private func perform(_ operation: @escaping @MainActor () async throws -> Void) async {
    isBusy = true
    error = nil
    defer { isBusy = false }
    do {
      try await operation()
    } catch {
      self.error = error as? AuthError ?? .server
    }
  }
}
