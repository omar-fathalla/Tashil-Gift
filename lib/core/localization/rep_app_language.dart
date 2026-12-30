import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'locale_provider.dart';

/// TAG-285: the language the rep picked, kept on the phone. The rep app only:
/// the web link and the portals still open as `localeProvider` says.
class RepAppLanguage {
  const RepAppLanguage._();

  static const prefsKey = 'rep_app_lang_v1';

  /// The saved language. Arabic when nothing valid is saved, or when the phone
  /// does not answer within [limit]: the app never waits longer to open.
  static Future<Locale> load({
    Duration limit = const Duration(seconds: 1),
    Future<SharedPreferences> Function() prefs = SharedPreferences.getInstance,
  }) async {
    try {
      return await _read(prefs).timeout(limit);
    } catch (_) {
      return const Locale('ar', '');
    }
  }

  static Future<Locale> _read(
    Future<SharedPreferences> Function() prefs,
  ) async {
    final code = (await prefs()).getString(prefsKey);
    final known = AppLanguage.values.any((l) => l.code == code);
    return Locale(known ? code! : 'ar', '');
  }

  /// Saves every later change, whichever screen made it. Call from a build.
  static void keep(WidgetRef ref) {
    ref.listen(localeProvider, (previous, next) {
      if (previous?.languageCode == next.languageCode) return;
      unawaited(_save(next.languageCode));
    });
  }

  static Future<void> _save(String code) async {
    try {
      await (await SharedPreferences.getInstance()).setString(prefsKey, code);
    } catch (e) {
      debugPrint('[RepApp] language not saved: ${e.runtimeType}');
    }
  }
}
