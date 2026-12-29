import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'rep_entry.dart';

/// TAG-239: the company the rep app opens on, kept on the phone.
class RepEntryStore {
  RepEntryStore({Future<SharedPreferences> Function()? prefs})
    : _prefs = prefs ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefs;

  static const String key = 'rep_app_entry_v1';

  /// Null when nothing usable is saved.
  Future<RepEntry?> load() async {
    try {
      final raw = (await _prefs()).getString(key);
      if (raw == null) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final entry = RepEntry(
        slug: map['slug'] as String? ?? '',
        eventId: map['eventId'] as String? ?? '',
      );
      return entry.isEmpty ? null : entry;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(RepEntry entry) async {
    await (await _prefs()).setString(
      key,
      jsonEncode({'slug': entry.slug, 'eventId': entry.eventId}),
    );
  }

  Future<void> clear() async => (await _prefs()).remove(key);
}
