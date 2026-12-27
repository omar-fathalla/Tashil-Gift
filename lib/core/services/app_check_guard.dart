/// TAG-231: asks for the device-check token (App Check) before a scan, so a
/// phone without one is told to reload the page instead of being refused by
/// the server again and again.
///
/// Firebase's web SDK never fails a callable for a missing token: it sends
/// the request without it and the server answers `unauthenticated`. After a
/// 403 (or 404) from the token exchange it also stops asking for a day, but
/// only in this page's memory, so a page reload clears it.
library;

import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

import '../update/page_reload.dart';
import '../utils/page_session_storage.dart';
import 'app_check_bootstrap.dart';

/// Why the page has no device-check token. Never holds a token.
@immutable
class AppCheckProblem {
  /// The SDK code without its prefix: `throttled`, `initial-throttle`,
  /// `recaptcha-error`, `fetch-network-error`, `timeout`, ...
  final String code;

  /// The exchange's HTTP status, when the SDK reported one.
  final int? httpStatus;

  const AppCheckProblem(this.code, {this.httpStatus});

  bool get isThrottle => code == 'throttled' || code == 'initial-throttle';

  /// The SDK asks for no token for a day: only a page reload helps.
  bool get blockedUntilReload =>
      isThrottle && (httpStatus == 403 || httpStatus == 404);

  /// Short code for the log and the dialog, e.g. `appcheck:throttled:403`.
  String get logCode =>
      'appcheck:$code${httpStatus == null ? '' : ':$httpStatus'}';

  static const _knownCodes = [
    'initial-throttle',
    'throttled',
    'recaptcha-error',
    'fetch-network-error',
    'fetch-parse-error',
    'fetch-status-error',
    'storage-open',
    'storage-get',
    'storage-set',
    'use-before-activation',
  ];

  static AppCheckProblem of(Object error) {
    if (error is TimeoutException) return const AppCheckProblem('timeout');
    final text = error.toString().toLowerCase();
    for (final code in _knownCodes) {
      if (!text.contains(code)) continue;
      // SDK texts: "403 error. Attempts allowed..." (initial-throttle),
      // "due to previous 403 error" (throttled), "HTTP status: 403".
      final status = RegExp(
        r'\b([45]\d\d) error|http status: ([45]\d\d)',
      ).firstMatch(text);
      return AppCheckProblem(
        code,
        httpStatus: status == null
            ? null
            : int.parse(status.group(1) ?? status.group(2)!),
      );
    }
    return const AppCheckProblem('unknown');
  }
}

class AppCheckGuard {
  final Future<String?> Function(bool forceRefresh) _getToken;
  final Future<void> Function(Duration) _wait;
  final Duration limit;

  AppCheckGuard({
    required Future<String?> Function(bool forceRefresh) getToken,
    Future<void> Function(Duration)? wait,
    this.limit = const Duration(seconds: 5),
  }) : _getToken = getToken,
       _wait = wait ?? Future<void>.delayed;

  /// The page's own guard, or null where no token is expected (not the web,
  /// or a build without a site key).
  static AppCheckGuard? forPage() => kIsWeb && kAppCheckRecaptchaSiteKey.isNotEmpty
      ? AppCheckGuard(getToken: FirebaseAppCheck.instance.getToken)
      : null;

  /// Null when a token is ready (a stored one answers at once). Otherwise one
  /// more try, except where it cannot help: the SDK is blocked until a reload,
  /// or the first request is still running after [limit].
  Future<AppCheckProblem?> ensureToken({bool forceRefresh = false}) async {
    final first = await _tryOnce(forceRefresh);
    if (first == null || first.blockedUntilReload || first.code == 'timeout') {
      return first;
    }
    // Any other HTTP error makes the SDK refuse for about a second.
    if (first.isThrottle) await _wait(const Duration(seconds: 2));
    return _tryOnce(true);
  }

  Future<AppCheckProblem?> _tryOnce(bool forceRefresh) async {
    try {
      final token = await _getToken(forceRefresh).timeout(limit);
      return (token ?? '').isEmpty ? const AppCheckProblem('empty-token') : null;
    } catch (e) {
      return AppCheckProblem.of(e);
    }
  }
}

/// Reloads made for the device check, remembered for this tab only.
class DeviceCheckReload {
  static const Duration window = Duration(minutes: 10);
  static const String storageKey = 'tashil_device_check_reload_at';

  final PageSessionStorage _storage;
  final DateTime Function() _now;
  final void Function() _reload;

  DeviceCheckReload({
    PageSessionStorage? storage,
    DateTime Function()? now,
    void Function()? reload,
  }) : _storage = storage ?? PageSessionStorage.browser,
       _now = now ?? DateTime.now,
       _reload = reload ?? softReloadPage;

  /// The page was already reloaded for this in the last [window].
  bool get reloadedRecently {
    final at = int.tryParse(_storage.read(storageKey) ?? '');
    if (at == null) return false;
    final age = _now().millisecondsSinceEpoch - at;
    return age >= 0 && age < window.inMilliseconds;
  }

  /// The button: always reloads.
  void reload() {
    _remember();
    _reload();
  }

  /// At most once per [window]. Never when the tab cannot remember it, which
  /// would let the page reload in a loop.
  bool reloadAutomatically() {
    if (reloadedRecently || !_remember()) return false;
    _reload();
    return true;
  }

  bool _remember() {
    final at = '${_now().millisecondsSinceEpoch}';
    _storage.write(storageKey, at);
    return _storage.read(storageKey) == at;
  }
}
