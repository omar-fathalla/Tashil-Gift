/// TAG-118: keeps a rep's phone screen on while a receipt scan runs, and
/// tracks whether the page was hidden (screen locked, tab switched) so a scan
/// cut off by that can be picked up again. On the web through the Screen Wake
/// Lock API; in the phone app through MainActivity and the app's life cycle
/// (TAG-243). Unsupported: no-ops.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'screen_wake_lock_stub.dart'
    if (dart.library.js_interop) 'screen_wake_lock_web.dart' as platform;

/// What [ScreenWakeLock] needs from the browser (swappable in tests).
abstract class WakeLockBackend {
  bool get supported;
  bool isVisible();
  Stream<bool> visibilityChanges();
  Future<Object?> request();
  Future<void> release(Object handle);
}

class _PlatformWakeLockBackend implements WakeLockBackend {
  const _PlatformWakeLockBackend();
  @override
  bool get supported => platform.screenWakeLockSupported();
  @override
  bool isVisible() => platform.isPageVisible();
  @override
  Stream<bool> visibilityChanges() => platform.pageVisibilityChanges();
  @override
  Future<Object?> request() => platform.requestScreenWakeLock();
  @override
  Future<void> release(Object handle) => platform.releaseScreenWakeLock(handle);
}

class ScreenWakeLock {
  ScreenWakeLock._();

  static const WakeLockBackend platformBackend = _PlatformWakeLockBackend();

  /// Runs [body] with the screen kept on. The lock is requested in the
  /// background (the scan never waits for it), taken again when the page
  /// comes back visible, and always released when [body] ends - success,
  /// failure or cancel. Unsupported or refused: [body] just runs.
  static Future<T> hold<T>(
    Future<T> Function() body, {
    WakeLockBackend backend = platformBackend,
  }) async {
    bool supported;
    try {
      supported = backend.supported;
    } catch (_) {
      supported = false;
    }
    if (!supported) return body();

    var active = true;
    Object? sentinel;
    StreamSubscription<bool>? sub;

    Future<void> acquire() async {
      try {
        if (!backend.isVisible()) return; // browsers refuse while hidden
        final s = await backend.request();
        if (s == null) return;
        if (!active) {
          // The scan ended while the request was in flight.
          unawaited(_safeRelease(backend, s));
          return;
        }
        final old = sentinel;
        sentinel = s;
        if (old != null && !identical(old, s)) unawaited(_safeRelease(backend, old));
      } catch (e) {
        debugPrint('ScreenWakeLock: request failed: $e');
      }
    }

    try {
      sub = backend.visibilityChanges().listen((visible) {
        if (visible && active) unawaited(acquire());
      });
    } catch (_) {}
    unawaited(acquire());

    try {
      return await body();
    } finally {
      active = false;
      unawaited(sub?.cancel());
      final s = sentinel;
      sentinel = null;
      if (s != null) unawaited(_safeRelease(backend, s));
    }
  }

  static Future<void> _safeRelease(WakeLockBackend backend, Object s) async {
    try {
      await backend.release(s);
    } catch (_) {}
  }
}

/// TAG-118: counts how many times the page went hidden, so a failed scan call
/// can tell whether the screen lock (or a tab switch) cut it off.
class PageVisibility {
  PageVisibility._();

  static WakeLockBackend _backend = ScreenWakeLock.platformBackend;
  static StreamSubscription<bool>? _sub;
  static int _hiddenCount = 0;
  static Duration _hiddenClosed = Duration.zero;
  static DateTime? _hiddenSince;

  @visibleForTesting
  static void useBackendForTest(WakeLockBackend backend) {
    _sub?.cancel();
    _sub = null;
    _hiddenCount = 0;
    _hiddenClosed = Duration.zero;
    _hiddenSince = null;
    _backend = backend;
  }

  /// Starts counting (idempotent). Call before the work you want to watch.
  static void ensureListening() {
    if (_sub != null) return;
    try {
      _sub = _backend.visibilityChanges().listen((visible) {
        if (!visible) {
          _hiddenCount += 1;
          _hiddenSince ??= DateTime.now();
        } else {
          final since = _hiddenSince;
          if (since != null) {
            _hiddenClosed += DateTime.now().difference(since);
            _hiddenSince = null;
          }
        }
      });
    } catch (_) {}
  }

  static int get hiddenCount => _hiddenCount;

  /// Total time the page has spent hidden since listening started. A hidden
  /// spell still open (or whose "visible" event is not delivered yet after a
  /// frozen page resumes) counts up to now.
  static Duration get hiddenTotal {
    final since = _hiddenSince;
    return since == null
        ? _hiddenClosed
        : _hiddenClosed + DateTime.now().difference(since);
  }

  /// TAG-118: like [Future.timeout], but only time while the page is visible
  /// counts. A phone whose screen locked mid-scan does not "time out" the
  /// moment the rep unlocks it; the limit keeps running from where it paused.
  /// When the page never goes hidden this behaves exactly like `timeout`.
  static Future<T> visibleTimeout<T>(
    Future<T> future,
    Duration limit, {
    FutureOr<T> Function()? onTimeout,
  }) {
    ensureListening();
    final done = Completer<T>();
    final start = DateTime.now();
    final hiddenAtStart = hiddenTotal;
    Timer? timer;

    void check() {
      if (done.isCompleted) return;
      if (!isVisible) {
        untilVisible().then((_) => check());
        return;
      }
      final visibleElapsed =
          DateTime.now().difference(start) - (hiddenTotal - hiddenAtStart);
      final remaining = limit - visibleElapsed;
      if (remaining > Duration.zero) {
        timer = Timer(remaining, check);
        return;
      }
      if (onTimeout == null) {
        done.completeError(TimeoutException('Future not completed', limit));
        return;
      }
      try {
        done.complete(onTimeout());
      } catch (e, st) {
        done.completeError(e, st);
      }
    }

    timer = Timer(limit, check);
    future.then(
      (v) {
        if (done.isCompleted) return;
        timer?.cancel();
        done.complete(v);
      },
      onError: (Object e, StackTrace st) {
        if (done.isCompleted) return;
        timer?.cancel();
        done.completeError(e, st);
      },
    );
    return done.future;
  }

  static bool get isVisible {
    try {
      return _backend.isVisible();
    } catch (_) {
      return true;
    }
  }

  /// Completes when the page is visible (or after [timeout]).
  static Future<void> untilVisible({Duration timeout = const Duration(minutes: 2)}) async {
    if (isVisible) return;
    try {
      await _backend.visibilityChanges().firstWhere((v) => v).timeout(timeout);
    } catch (_) {}
  }
}
