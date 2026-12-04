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

  var currentAccessToken: String? { accessToken }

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
      // Keep the Keychain item for a retry; only the server may invalidate it.
      faceIDEnabled = true
      self.error =
        storeError == .cancelled ? .biometricsCancelled : .biometricsUnavailable
      state = .login
      return
    } catch let authError as AuthError {
      if authError == .sessionExpired || authError == .unauthorized {
        try? tokenStore.clear()
        faceIDEnabled = false
      }
      self.error = authError
      state = .login
      return
    } catch {
      state = .login
      return
    }

    state = .login
  }

  func setup(email: String, username: String, password: String) async {
    isBusy = true
    error = nil
    defer { isBusy = false }
    do {
      let tokens = try await client.setup(
        email: email, username: username, password: password)
      apply(tokens)
      state = .authenticated(tokens.account)
      persistIfFaceIDEnabled(tokens.refreshToken)
    } catch let authError as AuthError {
      self.error = authError
      if authError == .accountExists {
        state = .login
      }
    } catch {
      self.error = .server
    }
  }

  func login(identifier: String, password: String) async {
    await perform {
      let tokens = try await self.client.login(identifier: identifier, password: password)
      self.apply(tokens)
      self.state = .authenticated(tokens.account)
      self.persistIfFaceIDEnabled(tokens.refreshToken)
    }
  }

  func loginWithFaceID() async {
    isBusy = true
    defer { isBusy = false }
    error = nil
    do {
      guard let stored = try tokenStore.load() else {
        error = .biometricsUnavailable
        faceIDEnabled = false
        return
      }
      try await restore(with: stored)
    } catch let storeError as RefreshTokenStoreError {
      error = storeError == .cancelled ? .biometricsCancelled : .biometricsUnavailable
      if storeError != .cancelled {
        faceIDEnabled = false
      }
    } catch {
      let authError = error as? AuthError ?? .server
      self.error = authError
      if authError == .sessionExpired || authError == .unauthorized {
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
      faceIDEnabled = false
    } catch let storeError as RefreshTokenStoreError {
      error = storeError == .cancelled ? .biometricsCancelled : .biometricsUnavailable
      faceIDEnabled = false
    } catch {
      self.error = .server
      faceIDEnabled = false
    }
  }

  func disableFaceID() {
    do {
      try tokenStore.clear()
      faceIDEnabled = false
    } catch {
      self.error = .server
      faceIDEnabled = true
    }
  }

  func refreshedAccessToken() async -> String? {
    guard let refreshToken else { return nil }
    do {
      let tokens = try await client.refresh(refreshToken: refreshToken)
      apply(tokens)
      if faceIDEnabled {
        do {
          try tokenStore.save(tokens.refreshToken)
        } catch {
          faceIDEnabled = false
          try? tokenStore.clear()
        }
      }
      return tokens.accessToken
    } catch {
      return nil
    }
  }

  func logout() async {
    isBusy = true
    defer { isBusy = false }
    if let accessToken {
      do {
        try await client.logout(accessToken: accessToken)
      } catch let authError as AuthError
        where authError == .unauthorized || authError == .sessionExpired
      {
        if let refreshToken, let tokens = try? await client.refresh(refreshToken: refreshToken) {
          apply(tokens)
          try? await client.logout(accessToken: tokens.accessToken)
        }
      } catch {
        // The local session still ends; a server revocation needs connectivity.
      }
    } else if let refreshToken, let tokens = try? await client.refresh(refreshToken: refreshToken) {
      apply(tokens)
      try? await client.logout(accessToken: tokens.accessToken)
    }
    clearSession()
    state = .login
  }

  func deleteAccount() async {
    isBusy = true
    defer { isBusy = false }
    guard let refreshToken else {
      clearSession()
      state = .login
      error = .unauthorized
      return
    }
    do {
      if let accessToken {
        do {
          try await client.deleteAccount(accessToken: accessToken)
        } catch let authError as AuthError
          where authError == .unauthorized || authError == .sessionExpired
        {
          let tokens = try await client.refresh(refreshToken: refreshToken)
          apply(tokens)
          try await client.deleteAccount(accessToken: tokens.accessToken)
        }
      } else {
        let tokens = try await client.refresh(refreshToken: refreshToken)
        apply(tokens)
        try await client.deleteAccount(accessToken: tokens.accessToken)
      }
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
    do {
      try tokenStore.save(tokens.refreshToken)
    } catch {
      // The old Keychain item is now rotated and unusable; drop it rather than leave a
      // token that would trip reuse detection on the next launch.
      faceIDEnabled = false
      try? tokenStore.clear()
    }
    state = .authenticated(tokens.account)
  }

  private func persistIfFaceIDEnabled(_ refresh: String) {
    guard faceIDEnabled else { return }
    do {
      try tokenStore.save(refresh)
    } catch {
      faceIDEnabled = false
      try? tokenStore.clear()
    }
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
    do {
      try tokenStore.clear()
      error = nil
    } catch {
      self.error = .server
    }
    faceIDEnabled = false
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
