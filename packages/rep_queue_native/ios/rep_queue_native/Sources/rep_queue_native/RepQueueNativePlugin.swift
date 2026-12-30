import Flutter
import Foundation
import Network

/// TAG-350: the iPhone side of lib/rep_queue_native.dart.
public final class RepQueueNativePlugin: NSObject, FlutterPlugin {
  private let cipher = RepQueueCipher(
    store: KeychainKeyStore(service: "\(Bundle.main.bundleIdentifier ?? "tashil").rep_queue"))
  private let network = NWPathMonitor()
  private let networkQueue = DispatchQueue(label: "tashil.rep_queue.network")
  /// Read and written on networkQueue. True until iOS says something.
  private var online = true

  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger()
    // Not on the main thread: a photo takes some milliseconds.
    let channel = FlutterMethodChannel(
      name: "tashil/rep_queue",
      binaryMessenger: messenger,
      codec: FlutterStandardMethodCodec.sharedInstance(),
      taskQueue: messenger.makeBackgroundTaskQueue?())
    registrar.addMethodCallDelegate(RepQueueNativePlugin(), channel: channel)
  }

  override init() {
    super.init()
    network.pathUpdateHandler = { [weak self] path in
      // Only a network that iOS knows to be missing counts as offline.
      self?.online = path.status != .unsatisfied
    }
    network.start(queue: networkQueue)
  }

  deinit {
    network.cancel()
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    do {
      switch call.method {
      case "encrypt":
        result(FlutterStandardTypedData(bytes: try cipher.encrypt(bytes(of: call))))
      case "decrypt":
        result(FlutterStandardTypedData(bytes: try cipher.decrypt(bytes(of: call))))
      case "isOnline":
        result(networkQueue.sync { online })
      case "freeBytes":
        result(try freeBytes())
      case "keepOutOfBackup":
        try keepOutOfBackup(call.arguments as? String ?? "")
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    } catch is KeyLostError {
      result(FlutterError(code: "key_lost", message: nil, details: nil))
    } catch let error as KeychainError {
      result(FlutterError(code: "failed", message: "keychain \(error.status)", details: nil))
    } catch {
      // The type only: never the bytes.
      result(FlutterError(code: "failed", message: "\(type(of: error))", details: nil))
    }
  }

  private struct NoBytesError: Error {}

  private func bytes(of call: FlutterMethodCall) throws -> Data {
    guard let data = (call.arguments as? FlutterStandardTypedData)?.data else {
      throw NoBytesError()
    }
    return data
  }

  private func freeBytes() throws -> Int64 {
    let home = URL(fileURLWithPath: NSHomeDirectory())
    let values = try home.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
    return values.volumeAvailableCapacityForImportantUsage ?? 0
  }

  private func keepOutOfBackup(_ path: String) throws {
    var folder = URL(fileURLWithPath: path, isDirectory: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try folder.setResourceValues(values)
  }
}
