import Foundation
import Security

public struct KeychainRefreshTokenStore: RefreshTokenStore {
  private let service: String
  private let account: String

  public init(service: String = "com.shelfie.refresh", account: String = "primary") {
    self.service = service
    self.account = account
  }

  public func save(_ token: String) throws {
    try clear()

    var error: Unmanaged<CFError>?
    guard
      let access = SecAccessControlCreateWithFlags(
        nil,
        kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        .biometryCurrentSet,
        &error
      )
    else {
      throw RefreshTokenStoreError.unavailable
    }

    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecValueData as String: Data(token.utf8),
      kSecAttrAccessControl as String: access,
    ]
    let status = SecItemAdd(query as CFDictionary, nil)
    guard status == errSecSuccess else {
      throw map(status)
    }
  }

  public func load() throws -> String? {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecReturnData as String: true,
      kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    if status == errSecItemNotFound {
      return nil
    }
    guard status == errSecSuccess, let data = item as? Data else {
      throw map(status)
    }
    return String(data: data, encoding: .utf8)
  }

  public func clear() throws {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
    ]
    let status = SecItemDelete(query as CFDictionary)
    if status != errSecSuccess && status != errSecItemNotFound {
      throw map(status)
    }
  }

  private func map(_ status: OSStatus) -> RefreshTokenStoreError {
    switch status {
    case errSecUserCanceled, errSecAuthFailed:
      return .cancelled
    case errSecItemNotFound:
      return .unavailable
    default:
      return .failed
    }
  }
}
