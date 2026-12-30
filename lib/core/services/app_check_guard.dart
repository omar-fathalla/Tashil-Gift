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

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../update/page_reload.dart';
import '../utils/page_session_storage.dart';
import 'app_check_bootstrap.dart';
import 'firebase_emulator_config.dart';
import 'firebase_scope.dart';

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

  /// TAG-240: the Android SDK has other texts, and no page to reload, so none
  /// of these is ever [blockedUntilReload].
  static AppCheckProblem ofAndroid(Object error) {
    if (error is TimeoutException) return const AppCheckProblem('timeout');
    final text = error.toString().toLowerCase();
    bool has(List<String> parts) => parts.any(text.contains);
    if (has(['too many attempts'])) {
      return const AppCheckProblem('too-many-attempts');
    }
    final status = RegExp(r'code: (\d{3})').firstMatch(text)?.group(1);
    if (status != null) {
      final http = int.parse(status);
      return AppCheckProblem(
        http == 403 || http == 404 ? 'not-registered' : 'server',
        httpStatus: http,
      );
    }
    if (has([
      'unable to resolve host',
      'failed to connect',
      'network error',
      'timed out',
      'connection reset',
      'connection abort',
    ])) {
      return const AppCheckProblem('offline');
    }
    if (has(['no appcheckprovider installed'])) {
      return const AppCheckProblem('no-provider');
    }
    return const AppCheckProblem('unknown');
  }

  /// TAG-350: the iPhone SDK. Only the English part of its text is used: the
  /// rest follows the phone's language, and the plugin's own codes are one step
  /// off the SDK's.
  static AppCheckProblem ofApple(Object error) {
    if (error is TimeoutException) return const AppCheckProblem('timeout');
    final text = error.toString().toLowerCase();
    if (text.contains('too many attempts')) {
      return const AppCheckProblem('too-many-attempts');
    }
    final status = RegExp(r'http status code: (\d{3})').firstMatch(text)?.group(1);
    if (status != null) {
      final http = int.parse(status);
      return AppCheckProblem(
        http == 403 || http == 404 ? 'not-registered' : 'server',
        httpStatus: http,
      );
    }
    if (text.contains('api request error') ||
        text.contains('dcerrorserverunavailable')) {
      return const AppCheckProblem('offline');
    }
    if (text.contains('is not supported on current platform') ||
        text.contains('dcerrorfeatureunsupported')) {
      return const AppCheckProblem('unsupported');
    }
    if (text.contains('app attest service')) {
      return const AppCheckProblem('attest');
    }
    return const AppCheckProblem('unknown');
  }

  bool get isOffline => code == 'offline';

  /// The SDK had not answered yet. Its token may have come since, so the next
  /// try must take that one: a forced one starts the same slow request again.
  bool get isUnanswered => code == 'timeout';
}

class AppCheckGuard {
  final Future<String?> Function(bool forceRefresh) _getToken;
  final Future<void> Function(Duration) _wait;
  final Duration limit;

  /// TAG-240: the phone app. There is no page to reload: a scan without a
  /// token stops with a retry instead of going on to be refused.
  final bool isApp;

  AppCheckGuard({
    required Future<String?> Function(bool forceRefresh) getToken,
    Future<void> Function(Duration)? wait,
    this.limit = const Duration(seconds: 5),
    this.isApp = false,
  }) : _getToken = getToken,
       _wait = wait ?? Future<void>.delayed;

  /// The page's own guard, or null where no token is expected (a web build
  /// without a site key, the emulators, or a platform with no app).
  static AppCheckGuard? forPage() {
    if (kIsWeb) {
      return kAppCheckRecaptchaSiteKey.isNotEmpty
          ? AppCheckGuard(getToken: scopedAppCheck().getToken)
          : null;
    }
    final phone =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    // Firebase.apps is empty in widget tests, which report Android too.
    if (kFirebaseEmulator ||
        !phone ||
        Firebase.apps.isEmpty) {
      return null;
    }
    return AppCheckGuard(getToken: scopedAppCheck().getToken, isApp: true);
  }

  /// True when a scan must not start: the server would refuse every step.
  bool stopsScan(AppCheckProblem? problem) =>
      problem != null && (isApp || problem.blockedUntilReload);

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
    final second = await _tryOnce(true);
    // The phone SDK's own pause after a refusal says nothing about its cause.
    return second?.code == 'too-many-attempts' ? first : second;
  }

  Future<AppCheckProblem?> _tryOnce(bool forceRefresh) async {
    try {
      final token = await _getToken(forceRefresh).timeout(limit);
      return (token ?? '').isEmpty ? const AppCheckProblem('empty-token') : null;
    } catch (e) {
      if (!isApp) return AppCheckProblem.of(e);
      return defaultTargetPlatform == TargetPlatform.iOS
          ? AppCheckProblem.ofApple(e)
          : AppCheckProblem.ofAndroid(e);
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
