import Foundation
import LocalAuthentication

public enum BiometricError: Error, Sendable, Equatable {
  case unavailable
  case cancelled
  case failed
}

public protocol BiometricAuthenticating: Sendable {
  func isAvailable() -> Bool
  func authenticate(reason: String) async throws
}

public struct LocalBiometricAuthenticator: BiometricAuthenticating {
  public init() {}

  public func isAvailable() -> Bool {
    let context = LAContext()
    var error: NSError?
    return context.canEvaluatePolicy(
      .deviceOwnerAuthenticationWithBiometrics, error: &error)
  }

  public func authenticate(reason: String) async throws {
    let context = LAContext()
    var error: NSError?
    guard
      context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    else {
      throw BiometricError.unavailable
    }
    do {
      let success = try await context.evaluatePolicy(
        .deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)
      if !success {
        throw BiometricError.failed
      }
    } catch let error as LAError {
      switch error.code {
      case .userCancel, .appCancel, .systemCancel:
        throw BiometricError.cancelled
      case .biometryNotAvailable, .biometryNotEnrolled, .biometryLockout:
        throw BiometricError.unavailable
      default:
        throw BiometricError.failed
      }
    }
  }
}
