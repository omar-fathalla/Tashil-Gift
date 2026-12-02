import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// TAG-120: the customer name and phone the rep typed, kept on the phone so a
/// page reload (the browser can kill the tab while the camera app is open on
/// low-memory phones) does not wipe them.
///
/// Stored with [SharedPreferences] (localStorage on the web) so it also
/// survives a tab the browser closed and the rep reopened from the link. Each
/// draft carries `savedAt`; anything older than [maxAge] is ignored and
/// removed, so one customer's details never show up for the next customer or
/// for another rep on the same phone later.
class RepCustomerDraft {
  final String name;
  final String phone;
  const RepCustomerDraft({required this.name, required this.phone});
}

class RepCustomerDraftStore {
  static const Duration maxAge = Duration(minutes: 15);
  static const String _prefix = 'rep_customer_draft_v1:';

  final Future<SharedPreferences> Function() _prefs;
  final DateTime Function() _now;

  RepCustomerDraftStore({
    Future<SharedPreferences> Function()? prefs,
    DateTime Function()? now,
  })  : _prefs = prefs ?? SharedPreferences.getInstance,
        _now = now ?? DateTime.now;

  /// Slug when the page came from `/c/<slug>`, else the event id of
  /// `/e/<eventId>`. Null when neither is known (nothing is stored).
  static String? keyFor({String? companySlug, String? eventId}) {
    final slug = (companySlug ?? '').trim().toLowerCase();
    if (slug.isNotEmpty) return '${_prefix}slug:$slug';
    final id = (eventId ?? '').trim();
    if (id.isNotEmpty) return '${_prefix}event:$id';
    return null;
  }

  Future<RepCustomerDraft?> load(String key) async {
    try {
      final prefs = await _prefs();
      final raw = prefs.getString(key);
      if (raw == null) return null;
      final data = jsonDecode(raw);
      if (data is! Map) {
        await prefs.remove(key);
        return null;
      }
      final savedAt = DateTime.tryParse('${data['savedAt'] ?? ''}');
      final age = savedAt == null ? null : _now().difference(savedAt);
      if (age == null || age.isNegative || age > maxAge) {
        await prefs.remove(key);
        return null;
      }
      final name = '${data['name'] ?? ''}';
      final phone = '${data['phone'] ?? ''}';
      if (name.trim().isEmpty && phone.trim().isEmpty) return null;
      return RepCustomerDraft(name: name, phone: phone);
    } catch (e) {
      debugPrint('[RepCustomerDraft] load failed: $e');
      return null;
    }
  }

  /// Empty name and phone removes the draft.
  Future<void> save(String key, {required String name, required String phone}) async {
    try {
      final prefs = await _prefs();
      if (name.trim().isEmpty && phone.trim().isEmpty) {
        await prefs.remove(key);
        return;
      }
      await prefs.setString(
        key,
        jsonEncode({
          'name': name,
          'phone': phone,
          'savedAt': _now().toUtc().toIso8601String(),
        }),
      );
    } catch (e) {
      debugPrint('[RepCustomerDraft] save failed: $e');
    }
  }

  Future<void> clear(String key) async {
    try {
      final prefs = await _prefs();
      await prefs.remove(key);
    } catch (e) {
      debugPrint('[RepCustomerDraft] clear failed: $e');
    }
  }
}
