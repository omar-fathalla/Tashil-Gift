import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'rep_access.dart';
import 'rep_entry.dart';

/// TAG-270: the branch this phone signed in with. [signedIn] is false once the
/// phone was signed out; the branch stays, so only the code is typed again.
/// [byRep]: the rep chose it, the super admin did not (TAG-314). [company]: the
/// code's (TAG-317); null when it is not known yet.
typedef RepSignIn = ({
  RepBranch branch,
  bool signedIn,
  bool byRep,
  RepSignInCompany? company,
});

/// TAG-239: the company the rep app opens on, kept on the phone. TAG-270 adds
/// the branch sign-in to the same record.
class RepEntryStore {
  RepEntryStore({Future<SharedPreferences> Function()? prefs})
    : _prefs = prefs ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefs;

  static const String key = 'rep_app_entry_v1';

  Future<Map<String, dynamic>> _read() async {
    try {
      final raw = (await _prefs()).getString(key);
      return raw == null ? {} : jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> _last = Future.value();

  /// One change at a time: each reads what the one before it wrote.
  Future<void> _change(void Function(Map<String, dynamic> map) edit) {
    final change = _last.then((_) async {
      final map = await _read();
      edit(map);
      final prefs = await _prefs();
      await (map.isEmpty
          ? prefs.remove(key)
          : prefs.setString(key, jsonEncode(map)));
    });
    _last = change.catchError((Object _) {});
    return change;
  }

  /// Null when nothing usable is saved.
  Future<RepEntry?> load() async {
    final map = await _read();
    final slug = map['slug'], eventId = map['eventId'];
    final entry = RepEntry(
      slug: slug is String ? slug : '',
      eventId: eventId is String ? eventId : '',
    );
    return entry.isEmpty ? null : entry;
  }

  Future<void> save(RepEntry entry) => _change(
    (map) => map.addAll({'slug': entry.slug, 'eventId': entry.eventId}),
  );

  /// Forgets the company; the branch sign-in stays.
  Future<void> clear() => _change(
    (map) => map
      ..remove('slug')
      ..remove('eventId'),
  );

  Future<RepSignIn?> loadSignIn() async {
    final map = await _read();
    final raw = map['branch'];
    if (raw is! Map) return null;
    final branch = RepBranch.fromJson(raw);
    if (branch.id.isEmpty) return null;
    final company = map['company'];
    return (
      branch: branch,
      signedIn: map['signedIn'] == true,
      byRep: map['signedOutByRep'] == true,
      company: company is Map
          ? (slug: '${company['slug']}', name: '${company['name']}')
          : null,
    );
  }

  /// [campaigns]: the running campaigns of the branch by company (TAG-277);
  /// null keeps the saved ones. A phone that was signed out keeps neither them
  /// nor the [company].
  Future<void> saveSignIn(
    RepBranch branch, {
    required bool signedIn,
    bool byRep = false,
    RepSignInCompany? company,
    Map<String, List<String>>? campaigns,
  }) => _change((map) {
    map.addAll({
      'branch': branch.toJson(),
      'signedIn': signedIn,
      'campaigns': ?campaigns,
      if (company != null)
        'company': {'slug': company.slug, 'name': company.name},
    });
    if (!signedIn) {
      map
        ..remove('campaigns')
        ..remove('company');
    }
    if (byRep) {
      map['signedOutByRep'] = true;
    } else {
      map.remove('signedOutByRep');
    }
  });

  /// TAG-277: so the next open asks for its campaigns before the server has
  /// answered. Empty when they are not known.
  Future<Map<String, List<String>>> loadCampaigns() async {
    final raw = (await _read())['campaigns'];
    return {
      if (raw is Map)
        for (final MapEntry(:key, :value) in raw.entries)
          if (value is List) '$key': [for (final id in value) '$id'],
    };
  }
}
