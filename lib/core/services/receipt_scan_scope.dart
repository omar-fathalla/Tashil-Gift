import 'dart:async';
import 'dart:math';

/// TAG-118: one rep receipt scan run (one call of the upload screen's
/// `_submitAndValidateReceiptImpl`). Carries a random [scanId] that the
/// server uses to keep the finished answer for a short time, so a scan cut
/// off by a locked phone screen can be picked up again instead of rescanned.
///
/// Every run gets a NEW id: a new upload, a retake (2.0.171 near miss) or the
/// silent session retry never reuses an earlier answer.
class ReceiptScanScope {
  ReceiptScanScope._(this.scanId);

  final String scanId;

  static final Object _zoneKey = Object();

  /// The scan of the current zone, or null outside a rep scan.
  static ReceiptScanScope? get current {
    final s = Zone.current[_zoneKey];
    return s is ReceiptScanScope ? s : null;
  }

  /// Runs [body] as one scan with a fresh [scanId].
  static Future<T> run<T>(Future<T> Function() body) {
    final scope = ReceiptScanScope._(newScanId());
    return runZoned(body, zoneValues: {_zoneKey: scope});
  }

  static final Random _random = Random.secure();

  /// Random uuid v4 (lower case, 36 chars), the format the server accepts.
  static String newScanId() {
    final b = List<int>.generate(16, (_) => _random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-${h.substring(20)}';
  }
}

/// TAG-118: callable error codes that mean "the answer never reached us"
/// (dropped connection or the app's own timeout), not "the server refused".
const Set<String> kScanResumableErrorCodes = {
  'unavailable',
  'deadline-exceeded',
  'cancelled',
  'internal',
  'unknown',
  'aborted',
};

/// TAG-118: resume (re-send with the same scanId) only when the call carried
/// a scanId, failed with a connection-type error, the page went hidden while
/// it ran, and this is the first resume. Otherwise behaviour is unchanged.
bool shouldResumeScan({
  required String? scanId,
  required String errorCode,
  required bool pageWasHidden,
  required bool alreadyResumed,
}) {
  if (scanId == null || scanId.isEmpty) return false;
  if (alreadyResumed || !pageWasHidden) return false;
  return kScanResumableErrorCodes.contains(errorCode);
}
