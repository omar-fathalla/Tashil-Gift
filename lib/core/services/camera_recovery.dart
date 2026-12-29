import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/rep_customer_draft.dart';

/// TAG-242: what came back after Android closed the app behind the camera.
enum RecoveredShotKind {
  /// [RecoveredShot.file] is the first photo of the receipt.
  photo,

  /// It was an extra part: the parts before it were only in memory, so the
  /// receipt has to be photographed again from the start.
  partOnly,

  /// The camera or the gallery reported an error.
  failed,
}

class RecoveredShot {
  const RecoveredShot(this.kind, [this.file]);

  final RecoveredShotKind kind;
  final XFile? file;
}

/// TAG-242: Android may close the app while the camera is open. Before the
/// camera opens, the page that asked is written on the phone; the next start
/// reads the lost photo once and gives it back to that same page only.
class CameraRecovery {
  CameraRecovery({
    Future<LostDataResponse> Function()? retrieve,
    Future<SharedPreferences> Function()? prefs,
    DateTime Function()? now,
  }) : _retrieve = retrieve ?? ImagePicker().retrieveLostData,
       _prefs = prefs ?? SharedPreferences.getInstance,
       _now = now ?? DateTime.now;

  final Future<LostDataResponse> Function() _retrieve;
  final Future<SharedPreferences> Function() _prefs;
  final DateTime Function() _now;

  static const String key = 'rep_camera_open_v1';

  /// Same life as the customer's name and phone.
  static const Duration maxAge = RepCustomerDraftStore.maxAge;

  Future<({String page, RecoveredShot shot})?>? _lost;

  static String _page(String? slug, String? eventId) =>
      '${(slug ?? '').trim().toLowerCase()}|${(eventId ?? '').trim()}';

  /// Before the camera or the gallery opens.
  Future<void> opening({
    String? slug,
    String? eventId,
    required bool append,
  }) async {
    try {
      await (await _prefs()).setString(
        key,
        jsonEncode({
          'page': _page(slug, eventId),
          'append': append,
          'at': _now().toUtc().toIso8601String(),
        }),
      );
    } catch (e) {
      debugPrint('[CameraRecovery] save failed: $e');
    }
  }

  /// It came back in this same run: a photo, a cancel or an error.
  Future<void> closed() async {
    try {
      await (await _prefs()).remove(key);
    } catch (e) {
      debugPrint('[CameraRecovery] clear failed: $e');
    }
  }

  /// Once per start, before any page opens the camera. The picker is always
  /// asked, so an old photo never waits for a later customer.
  void start() => _lost ??= _load();

  Future<({String page, RecoveredShot shot})?> _load() async {
    try {
      final prefs = await _prefs();
      final raw = prefs.getString(key);
      await prefs.remove(key);
      final lost = await _retrieve();
      if (raw == null || lost.isEmpty) return null;
      final asked = jsonDecode(raw) as Map<String, dynamic>;
      final age = _now().difference(DateTime.parse(asked['at'] as String));
      if (age.isNegative || age > maxAge) return null;
      final file = lost.file ?? lost.files?.firstOrNull;
      final RecoveredShot shot;
      if (lost.exception != null || file == null) {
        debugPrint('[CameraRecovery] picker error: ${lost.exception?.code}');
        shot = const RecoveredShot(RecoveredShotKind.failed);
      } else if (asked['append'] == true) {
        shot = const RecoveredShot(RecoveredShotKind.partOnly);
      } else {
        shot = RecoveredShot(RecoveredShotKind.photo, file);
      }
      return (page: asked['page'] as String, shot: shot);
    } catch (e) {
      debugPrint('[CameraRecovery] load failed: $e');
      return null;
    }
  }

  /// The lost shot, if this is the page that asked for it. Given once.
  Future<RecoveredShot?> take({String? slug, String? eventId}) async {
    final lost = await _lost;
    if (lost == null || lost.page != _page(slug, eventId)) return null;
    _lost = Future.value(null);
    return lost.shot;
  }
}

/// Null everywhere but in the rep app on Android (lib/main_rep.dart).
final cameraRecoveryProvider = Provider<CameraRecovery?>((_) => null);
