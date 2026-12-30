import CryptoKit
import Foundation
import Security

/// The bytes can never be read again.
struct KeyLostError: Error {}

/// The Keychain refused for now, for example before the first unlock.
struct KeychainError: Error {
  let status: OSStatus
}

/// Where the 32 byte key is kept. Nil when there is none.
protocol RepQueueKeyStore {
  func read() throws -> Data?
  func save(_ key: Data) throws
}

/// The key stays on this phone: not in a backup and not in iCloud Keychain.
struct KeychainKeyStore: RepQueueKeyStore {
  let service: String

  private var item: [CFString: Any] {
    [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: service,
      kSecAttrAccount: "data_key",
    ]
  }

  func read() throws -> Data? {
    var query = item
    query[kSecReturnData] = true
    var found: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &found)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess, let key = found as? Data else {
      throw KeychainError(status: status)
    }
    return key
  }

  func save(_ key: Data) throws {
    let old = SecItemDelete(item as CFDictionary)
    guard old == errSecSuccess || old == errSecItemNotFound else {
      throw KeychainError(status: old)
    }
    var new = item
    new[kSecValueData] = key
    new[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
    let status = SecItemAdd(new as CFDictionary, nil)
    guard status == errSecSuccess else { throw KeychainError(status: status) }
  }
}

/// AES-256-GCM. Sealed bytes: version (1), IV (12), ciphertext with its tag,
/// the same as on Android.
final class RepQueueCipher {
  private static let version: UInt8 = 1
  private static let ivBytes = 12
  private static let tagBytes = 16
  private static let keyBytes = 32

  private let store: RepQueueKeyStore
  private let lock = NSLock()
  private var saved: SymmetricKey?

  init(store: RepQueueKeyStore) {
    self.store = store
  }

  func encrypt(_ plain: Data) throws -> Data {
    let box = try AES.GCM.seal(plain, using: dataKey(create: true))
    guard let body = box.combined else { throw KeyLostError() }
    return Data([Self.version]) + body
  }

  func decrypt(_ sealed: Data) throws -> Data {
    guard sealed.count >= 1 + Self.ivBytes + Self.tagBytes, sealed.first == Self.version else {
      throw KeyLostError()
    }
    let key = try dataKey(create: false)
    do {
      return try AES.GCM.open(AES.GCM.SealedBox(combined: sealed.dropFirst()), using: key)
    } catch {
      throw KeyLostError()
    }
  }

  /// A key of the wrong size counts as lost: a new receipt gets a new one.
  private func dataKey(create: Bool) throws -> SymmetricKey {
    lock.lock()
    defer { lock.unlock() }
    if let saved { return saved }
    if let data = try store.read(), data.count == Self.keyBytes {
      let key = SymmetricKey(data: data)
      saved = key
      return key
    }
    guard create else { throw KeyLostError() }
    let key = SymmetricKey(size: .bits256)
    try store.save(key.withUnsafeBytes { Data($0) })
    saved = key
    return key
  }
}
