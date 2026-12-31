import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart' show themeModeProvider;

/// TAG-363: the dark mode the rep picked, kept on the phone. The rep app only:
/// the web link and the portals still open light.
class RepAppThemeMode {
  const RepAppThemeMode._();

  static const prefsKey = 'rep_app_theme_v1';

  /// The saved mode. Light when nothing valid is saved, or when the phone does
  /// not answer within [limit]: the app never waits longer to open.
  static Future<ThemeMode> load({
    Duration limit = const Duration(seconds: 1),
    Future<SharedPreferences> Function() prefs = SharedPreferences.getInstance,
  }) async {
    try {
      final name = await _read(prefs).timeout(limit);
      return name == ThemeMode.dark.name ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      return ThemeMode.light;
    }
  }

  static Future<String?> _read(
    Future<SharedPreferences> Function() prefs,
  ) async => (await prefs()).getString(prefsKey);

  /// Saves every later change, whichever screen made it. Call from a build.
  static void keep(WidgetRef ref) {
    ref.listen(themeModeProvider, (previous, next) {
      if (previous != next) unawaited(_save(next));
    });
  }

  static Future<void> _save(ThemeMode mode) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        prefsKey,
        mode.name,
      );
    } catch (e) {
      debugPrint('[RepApp] theme not saved: ${e.runtimeType}');
    }
  }
}
