// TAG-350: the sealed receipts of the iPhone. Run on a Mac (ios-build.yml):
//   swiftc -parse-as-library ../rep_queue_native/Sources/rep_queue_native/RepQueueCipher.swift \
//     cipher_test.swift -o cipher_test && ./cipher_test
import CryptoKit
import Foundation

private final class MemoryStore: RepQueueKeyStore {
  var key: Data?
  var locked = false
  var saves = 0

  func read() throws -> Data? {
    if locked { throw KeychainError(status: -25308) }
    return key
  }

  func save(_ key: Data) throws {
    self.key = key
    saves += 1
  }
}

private func check(_ ok: Bool, _ what: String) {
  guard ok else {
    print("FAILED: \(what)")
    exit(1)
  }
  print("ok: \(what)")
}

private func isLost(_ body: () throws -> Data) -> Bool {
  do { _ = try body() } catch { return error is KeyLostError }
  return false
}

@main
enum CipherTest {
  static func main() throws {
    let store = MemoryStore()
    let cipher = RepQueueCipher(store: store)
    let photo = Data((0..<100_000).map { UInt8(truncatingIfNeeded: $0 &* 31) })

    check(isLost { try cipher.decrypt(Data(count: 40)) } && store.saves == 0, "opening makes no key")

    let sealed = try cipher.encrypt(photo)
    check(sealed.first == 1 && sealed.count == photo.count + 29, "version, IV, bytes, tag")
    check(try cipher.decrypt(sealed) == photo, "opens what it sealed")
    check(try cipher.encrypt(photo) != sealed, "a new IV each time")
    check(try cipher.decrypt(cipher.encrypt(Data())).isEmpty, "an empty photo")
    check(store.saves == 1, "one key")

    let restarted = RepQueueCipher(store: store)
    check(try restarted.decrypt(sealed) == photo, "opens after the app starts again")

    // The Android format, put together by hand: version, IV, ciphertext, tag.
    let box = try AES.GCM.seal(photo, using: SymmetricKey(data: store.key!))
    check(
      try cipher.decrypt(Data([1]) + Data(box.nonce) + box.ciphertext + box.tag) == photo,
      "the format is version, IV, ciphertext, tag")

    var changed = sealed
    changed[changed.count - 1] ^= 1
    check(isLost { try cipher.decrypt(changed) }, "one changed bit is refused")
    var other = sealed
    other[0] = 2
    check(isLost { try cipher.decrypt(other) }, "another version is refused")
    check(isLost { try cipher.decrypt(sealed.prefix(28)) }, "too short is refused")

    store.locked = true
    do {
      _ = try RepQueueCipher(store: store).decrypt(sealed)
      check(false, "a locked Keychain is not a lost key")
    } catch {
      check(error is KeychainError, "a locked Keychain is not a lost key")
    }
    store.locked = false

    check(isLost { try RepQueueCipher(store: MemoryStore()).decrypt(sealed) }, "no key: lost")
    store.key = Data(count: 5)
    let fresh = RepQueueCipher(store: store)
    check(isLost { try fresh.decrypt(sealed) }, "a key of the wrong size is lost")
    check(try fresh.decrypt(fresh.encrypt(photo)) == photo, "and is replaced")
  }
}
