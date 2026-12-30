import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_version_config.dart';
import '../utils/browser_online.dart';
import 'page_reload.dart';

/// 2.0.150+211: rep pages (/c, /submit, /client, /promoter) now get the banner
/// too. Routes listed here never show it (none for now). Work in progress is
/// protected by [UpdatePromptGuard] instead.
const Set<String> kUpdatePromptExcludedPaths = {};

/// 2.0.150+211: marks a scan/save in progress. While busy the update banner is
/// not shown, and tapping 'تحديث' on an already-visible banner does not reload.
class UpdatePromptGuard {
  UpdatePromptGuard._();
  static int _active = 0;
  static bool get isBusy => _active > 0;
  static void begin() => _active++;
  static void end() {
    if (_active > 0) _active--;
  }

  @visibleForTesting
  static void resetForTest() => _active = 0;
}

/// A release identity: semantic version + build number, compared numerically.
@immutable
class BuildId implements Comparable<BuildId> {
  const BuildId(this.major, this.minor, this.patch, this.build);
  final int major, minor, patch, build;

  static const BuildId current = BuildId(AppVersionConfig.major,
      AppVersionConfig.minor, AppVersionConfig.patch, AppVersionConfig.buildNumber);

  /// Parses "2.0.136+191" (as stored for dismissals).
  static BuildId? tryParse(String? s) {
    final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)\+(\d+)$').firstMatch((s ?? '').trim());
    if (m == null) return null;
    return BuildId(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), int.parse(m[4]!));
  }

  /// Parses `/version.json` ({"version":"2.0.136","build_number":"191"}).
  static BuildId? fromVersionJson(String body) {
    try {
      final data = jsonDecode(body);
      if (data is! Map) return null;
      final v = RegExp(r'^(\d+)\.(\d+)\.(\d+)').firstMatch('${data['version'] ?? ''}'.trim());
      final raw = data['build_number'];
      final b = raw is int ? raw : int.tryParse('${raw ?? ''}'.trim());
      if (v == null || b == null) return null;
      return BuildId(int.parse(v[1]!), int.parse(v[2]!), int.parse(v[3]!), b);
    } catch (_) {
      return null;
    }
  }

  @override
  int compareTo(BuildId other) {
    final o = other;
    for (final d in [major - o.major, minor - o.minor, patch - o.patch, build - o.build]) {
      if (d != 0) return d.sign;
    }
    return 0;
  }

  bool operator >(BuildId o) => compareTo(o) > 0;

  @override
  bool operator ==(Object other) => other is BuildId && compareTo(other) == 0;
  @override
  int get hashCode => Object.hash(major, minor, patch, build);
  @override
  String toString() => '$major.$minor.$patch+$build';
}

/// Decides whether to show the "new version" banner.
/// Shows only when [remote] is genuinely newer than [running] AND newer than
/// the last version the user already dismissed / tried to update to.
@visibleForTesting
bool shouldPromptForUpdate({
  required BuildId? remote,
  required BuildId running,
  BuildId? lastHandled,
}) {
  if (remote == null || !(remote > running)) return false;
  if (lastHandled != null && !(remote > lastHandled)) return false;
  return true;
}

/// Back-compat helper: true when [remoteJson] is newer than the running build.
@visibleForTesting
bool isNewerBuild(String remoteJson, int currentBuild) {
  final r = BuildId.fromVersionJson(remoteJson);
  if (r != null) {
    return shouldPromptForUpdate(
        remote: r,
        running: BuildId(AppVersionConfig.major, AppVersionConfig.minor,
            AppVersionConfig.patch, currentBuild));
  }
  try {
    final data = jsonDecode(remoteJson);
    if (data is! Map) return false;
    final raw = data['build_number'];
    final b = raw is int ? raw : int.tryParse('${raw ?? ''}'.trim());
    return b != null && b > currentBuild;
  } catch (_) {
    return false;
  }
}

/// 2.0.164: key holding `version|epochMs` of the last forced reload.
const String kForcedReloadKey = 'update_forced_reload_attempt';

/// Forced reloads for the same remote version are not repeated within this
/// window, so a CDN still serving the old bundle can never cause a loop.
const Duration kForcedReloadCooldown = Duration(minutes: 30);

/// 2.0.164: true when a newer build is live and we have not already forced a
/// reload to that same version recently. Never true when nothing is newer.
@visibleForTesting
bool shouldForceReload({
  required BuildId? remote,
  required BuildId running,
  String? lastAttempt,
  required DateTime now,
}) {
  if (remote == null || !(remote > running)) return false;
  final parts = (lastAttempt ?? '').split('|');
  if (parts.length == 2) {
    final v = BuildId.tryParse(parts[0]);
    final at = int.tryParse(parts[1]);
    if (v != null && at != null && !(remote > v)) {
      final age = now.difference(DateTime.fromMillisecondsSinceEpoch(at));
      if (age >= Duration.zero && age < kForcedReloadCooldown) return false;
    }
  }
  return true;
}

/// localStorage key (via shared_preferences on web) for the last version the
/// user dismissed or pressed "تحديث" for.
const String kUpdateHandledVersionKey = 'update_prompt_handled_version';

@visibleForTesting
bool isUpdatePromptAllowedForPath(String path) {
  var p = path.trim();
  if (p.length > 1 && p.endsWith('/')) p = p.substring(0, p.length - 1);
  return !kUpdatePromptExcludedPaths.contains(p.toLowerCase());
}

/// A page's say in whether it may be reloaded now (TAG-300).
class _IdleCheck {
  _IdleCheck(this.isIdle, this.beforeReload);
  final bool Function() isIdle;
  final Future<bool> Function()? beforeReload;
}

/// Web-only: polls `/version.json` (served no-cache). 2.0.164: when a newer
/// build is live it reloads automatically (never during a scan/save, and at
/// most once per version per [kForcedReloadCooldown]); otherwise it falls back
/// to the non-blocking banner.
///
/// TAG-300: a page can also ask for a check ([checkNow]) and register when a
/// reload would lose its work ([registerIdleCheck]). A newer version found
/// while the page is busy is remembered, and the reload happens once it is idle.
class AppUpdateChecker {
  AppUpdateChecker({
    required this.messengerKey,
    this.interval = const Duration(minutes: 10),
    http.Client? client,
    void Function()? reload,
    DateTime Function()? now,
  }) : _client = client ?? http.Client(),
       _reload = reload ?? reloadPage,
       _now = now ?? DateTime.now;

  /// The running web checker. Null in the phone app, which has no page to
  /// reload.
  static AppUpdateChecker? current;

  /// [checkNow] asks the server at most this often.
  static const Duration checkNowGap = Duration(seconds: 60);

  /// How often a busy page is asked again (no network).
  static const Duration idleRetry = Duration(seconds: 5);

  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Duration interval;
  final http.Client _client;
  final void Function() _reload;
  final DateTime Function() _now;
  final List<_IdleCheck> _idleChecks = [];
  Timer? _timer;
  Timer? _idleTimer;
  bool _prompted = false;
  bool _requesting = false;
  bool _reloading = false;
  DateTime? _lastRequestAt;

  /// A newer version seen on the server, not loaded yet.
  BuildId? _known;
  String? _lastAttempt;

  void start() {
    if (!kIsWeb || _timer != null) return;
    current = this;
    Future<void>.delayed(const Duration(seconds: 5), check);
    _timer = Timer.periodic(interval, (_) => check());
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _idleTimer?.cancel();
    _idleTimer = null;
    if (identical(current, this)) current = null;
  }

  /// No reload while [isIdle] is false. [beforeReload] saves what the page
  /// holds; false means it could not, so no reload. The result unregisters.
  void Function() registerIdleCheck(
    bool Function() isIdle, {
    Future<bool> Function()? beforeReload,
  }) {
    final check = _IdleCheck(isIdle, beforeReload);
    _idleChecks.add(check);
    return () => _idleChecks.remove(check);
  }

  bool get _isIdle =>
      !UpdatePromptGuard.isBusy && _idleChecks.every((c) => c.isIdle());

  /// A newer version is known and may be loaded now: not tried in the last
  /// [kForcedReloadCooldown], and the browser is not offline (a reload then
  /// would lose the page). Uses no network.
  bool get reloadReady =>
      !_prompted &&
      browserOnline.value &&
      shouldForceReload(
        remote: _known,
        running: BuildId.current,
        lastAttempt: _lastAttempt,
        now: _now(),
      );

  /// The page came back, or a new customer is being typed.
  Future<void> checkNow() async {
    if (reloadReady) return _reloadWhenIdle();
    final last = _lastRequestAt;
    if (last != null && _now().difference(last) < checkNowGap) return;
    await check();
  }

  Future<void> check() async {
    if (_prompted || _requesting) return;
    if (!isUpdatePromptAllowedForPath(Uri.base.path)) return;
    // Scan/save in progress: try again on the next tick.
    if (UpdatePromptGuard.isBusy) return;
    _requesting = true;
    _lastRequestAt = _now();
    try {
      final uri = Uri.base.replace(
        path: '/version.json',
        queryParameters: {'t': '${DateTime.now().millisecondsSinceEpoch}'},
        fragment: '',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return;
      final remote = BuildId.fromVersionJson(res.body);
      final prefs = await SharedPreferences.getInstance();
      _known = remote != null && remote > BuildId.current ? remote : null;
      _lastAttempt = prefs.getString(kForcedReloadKey);
      if (reloadReady) {
        await _reloadWhenIdle();
        return;
      }
      final handled = BuildId.tryParse(prefs.getString(kUpdateHandledVersionKey));
      if (!shouldPromptForUpdate(
          remote: remote, running: BuildId.current, lastHandled: handled)) {
        return;
      }
      _showPrompt(remote!, prefs);
    } catch (_) {
      // Network hiccups are ignored; we try again on the next tick.
    } finally {
      _requesting = false;
    }
  }

  Future<void> _reloadWhenIdle() async {
    if (await reloadToKnown() || (!reloadReady && browserOnline.value)) {
      _idleTimer?.cancel();
      _idleTimer = null;
      return;
    }
    _idleTimer ??= Timer.periodic(idleRetry, (_) => _reloadWhenIdle());
  }

  /// Reloads to the known newer version. False, with nothing written, when the
  /// page is busy or could not save its work, or the version was already tried.
  /// [isIdle] and [beforeReload] replace the registered ones.
  Future<bool> reloadToKnown({
    bool Function()? isIdle,
    Future<bool> Function()? beforeReload,
  }) async {
    bool idle() =>
        isIdle == null ? _isIdle : !UpdatePromptGuard.isBusy && isIdle();
    if (_reloading || !reloadReady || !idle()) return false;
    _reloading = true;
    try {
      if (!await _saveWork(beforeReload)) return false;
      final prefs = await SharedPreferences.getInstance();
      // The work above took time: ask again before writing anything.
      if (!reloadReady || !idle()) return false;
      _prompted = true;
      await prefs.setString(
          kForcedReloadKey, '$_known|${_now().millisecondsSinceEpoch}');
      _reload();
      return true;
    } catch (_) {
      return false;
    } finally {
      _reloading = false;
    }
  }

  /// Saves with [only], or with every registered page. False: do not reload.
  Future<bool> _saveWork([Future<bool> Function()? only]) async {
    final saves = only != null
        ? [only]
        : [for (final c in _idleChecks) ?c.beforeReload];
    for (final save in saves) {
      if (!await save()) return false;
    }
    return true;
  }

  void _showPrompt(BuildId remote, SharedPreferences prefs) {
    final messenger = messengerKey.currentState;
    if (messenger == null) return;
    _prompted = true;
    // Remember this version as handled whether the user updates or closes the
    // banner, so it is never shown again for the same (or an older) version.
    Future<bool> markHandled() =>
        prefs.setString(kUpdateHandledVersionKey, remote.toString());
    messenger.showSnackBar(
      SnackBar(
        content: const Text('يوجد إصدار جديد'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(days: 1),
        showCloseIcon: true,
        action: SnackBarAction(
          label: 'تحديث',
          onPressed: () async {
            // The same questions as the automatic reload, asked again after
            // the save, which takes time.
            if (!_isIdle || !await _saveWork() || !_isIdle) {
              // Never lose a scan, a photo or a customer: keep the banner for the next tick.
              _prompted = false;
              messenger.showSnackBar(const SnackBar(
                content: Text('استنى لحد ما الفاتورة تتحفظ، وبعدين حدّث'),
              ));
              return;
            }
            await markHandled();
            _reload();
          },
        ),
      ),
    ).closed.then((reason) {
      if (reason == SnackBarClosedReason.dismiss ||
          reason == SnackBarClosedReason.swipe) {
        markHandled();
      }
    });
  }
}
