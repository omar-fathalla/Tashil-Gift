import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_env.dart';
import '../../../core/services/rep_session_guard.dart'
    show signInAnonymouslyOnce;
import '../../../core/update/app_update_checker.dart' show BuildId;

/// TAG-245: which versions of the phone app may still be used. The admin keeps
/// `minVersion` and `latestVersion` ("2.0.260+320") in [repAppConfigPath], apart
/// from the web's version.json. No answer never stops a rep, but a
/// minimum that was read once is kept, so closing the network does not pass it.
class RepAppUpdate {
  RepAppUpdate({
    required this.read,
    this.running = BuildId.current,
    Future<SharedPreferences> Function()? prefs,
    DateTime Function()? now,
  }) : _prefs = prefs ?? SharedPreferences.getInstance,
       _now = now ?? DateTime.now;

  /// The settings document from the server; null when there is none.
  final Future<Map<String, dynamic>?> Function() read;
  final BuildId running;
  final Future<SharedPreferences> Function() _prefs;
  final DateTime Function() _now;

  static const String minKey = 'rep_app_min_version_v1';
  static const String offeredKey = 'rep_app_offered_version_v1';

  /// Coming back to the app asks again at most this often.
  static const Duration every = Duration(minutes: 10);

  bool _required = false;
  BuildId? _offer;
  DateTime? _askedAt;

  /// This version may not be used any more.
  bool get required => _required;

  /// A newer version the rep has not been told about; null when there is none.
  BuildId? get offer => _required ? null : _offer;

  /// What the last answer said, before the server is asked again.
  Future<void> load() async {
    try {
      final min = BuildId.tryParse((await _prefs()).getString(minKey));
      _required = min != null && min > running;
    } catch (_) {}
  }

  Future<void> check() async {
    final askedAt = _askedAt;
    // An old version asks each time: the admin may have lowered the minimum.
    if (!_required && askedAt != null && _now().difference(askedAt) < every) {
      return;
    }
    _askedAt = _now();
    try {
      final data = await read();
      final latest = BuildId.tryParse(data?['latestVersion']?.toString());
      var min = BuildId.tryParse(data?['minVersion']?.toString());
      // A minimum above the newest version is a typing mistake: no rep could
      // ever pass it.
      if (min != null && latest != null && min > latest) min = null;
      _required = min != null && min > running;
      _offer = latest != null && latest > running ? latest : null;
      final prefs = await _prefs();
      await (_required
          ? prefs.setString(minKey, '$min')
          : prefs.remove(minKey));
      final offered = BuildId.tryParse(prefs.getString(offeredKey));
      if (offered != null && _offer != null && !(_offer! > offered)) {
        _offer = null;
      }
    } catch (e) {
      debugPrint('[RepApp] version check failed: ${e.runtimeType}');
    }
  }

  /// The rep saw the [offer]: never the same one again.
  Future<void> offered() async {
    final offer = _offer;
    _offer = null;
    if (offer == null) return;
    try {
      await (await _prefs()).setString(offeredKey, '$offer');
    } catch (_) {}
  }
}

Future<Map<String, dynamic>?> readRepAppConfig(
  FirebaseAuth auth,
  FirebaseFirestore firestore,
) async {
  if (auth.currentUser == null) await signInAnonymouslyOnce(auth);
  final snap = await firestore
      .doc(repAppConfigPath)
      .get(const GetOptions(source: Source.server))
      .timeout(const Duration(seconds: 15));
  return snap.data();
}

bool get _onIphone => defaultTargetPlatform == TargetPlatform.iOS;

/// The settings document of this phone's app. The two stores release at
/// different times (TAG-350).
String get repAppConfigPath =>
    _onIphone ? 'rep_app_config/ios' : 'rep_app_config/android';

/// This app's number in App Store Connect; it is not known before the entry
/// is read there, and then the update page says to open the store by hand.
const String kAppleAppId = String.fromEnvironment('APPLE_APP_ID');

/// The store's page of this app: the phone opens it in the store itself.
Uri? get repAppStoreUrl => _onIphone
    ? (kAppleAppId.isEmpty
          ? null
          : Uri.https('apps.apple.com', '/app/id$kAppleAppId'))
    : Uri.https('play.google.com', '/store/apps/details', {
        'id': kIsDevEnv ? 'com.tashil.gift.dev' : 'com.tashil.gift',
      });

/// Null everywhere but in the rep app (lib/main_rep.dart).
final repAppUpdateProvider = Provider<RepAppUpdate?>((_) => null);
