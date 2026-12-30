import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'account_models.dart';

typedef SavedAccount = ({
  AccountChoice choice,
  AccountProfile? profile,

  /// The company that was open; null on the list of companies.
  String? openSlug,

  /// Whose data may still be on the phone: a company's slug, or empty for
  /// marketing. Null when everything was wiped.
  String? toWipe,
});

/// TAG-324: the choice and the account this phone opens on. No password and no
/// token: Firebase keeps its own session.
class AccountStore {
  AccountStore({Future<SharedPreferences> Function()? prefs})
    : _prefs = prefs ?? SharedPreferences.getInstance;

  static const key = 'app_account_v1';

  final Future<SharedPreferences> Function() _prefs;

  static const SavedAccount empty = (
    choice: AccountChoice.rep,
    profile: null,
    openSlug: null,
    toWipe: null,
  );

  Future<SavedAccount> load() async {
    try {
      final raw = (await _prefs()).getString(key);
      if (raw == null) return empty;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final profile = map['profile'];
      return (
        choice:
            AccountChoice.values
                .where((c) => c.name == map['choice'])
                .firstOrNull ??
            AccountChoice.rep,
        profile: profile is Map ? AccountProfile.fromJson(profile) : null,
        openSlug: map['openSlug'] as String?,
        toWipe: map['toWipe'] as String?,
      );
    } catch (_) {
      // Unreadable: nobody is signed in, and what is on the phone is not ours
      // to trust.
      return (
        choice: AccountChoice.rep,
        profile: null,
        openSlug: null,
        toWipe: '',
      );
    }
  }

  /// Throws when the phone did not keep it.
  Future<void> save(SavedAccount account) async {
    final kept = await (await _prefs()).setString(
      key,
      jsonEncode({
        'choice': account.choice.name,
        if (account.profile != null) 'profile': account.profile!.toJson(),
        if (account.openSlug != null) 'openSlug': account.openSlug,
        if (account.toWipe != null) 'toWipe': account.toWipe,
      }),
    );
    if (!kept) throw StateError('account not kept');
  }

  /// What the company's screens keep on the phone by themselves: every
  /// `portal_*` key with the company's slug in it.
  Future<void> forgetCompany(String slug) async {
    final prefs = await _prefs();
    final part = '_${slug.toLowerCase()}_';
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith('portal_') && '${key}_'.contains(part)) {
        await prefs.remove(key);
      }
    }
  }
}
