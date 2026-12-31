import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firebase_scope.dart';

/// TAG-308: another way the reading writes an item's name.
@immutable
class CompanySpelling {
  const CompanySpelling({required this.spelling, required this.active});

  final String spelling;
  final bool active;
}

/// The callable `companySpellings`, the only writer of the list
/// (functions/company_spellings_admin.js).
class CompanySpellingsService {
  CompanySpellingsService({Future<Object?> Function(Map<String, Object?>)? call}) : _call = call ?? _callable;

  final Future<Object?> Function(Map<String, Object?> data) _call;

  static Future<Object?> _callable(Map<String, Object?> data) async => (await scopedFunctions()
          .httpsCallable(
            'companySpellings',
            options: HttpsCallableOptions(timeout: const Duration(seconds: 60)),
          )
          .call<dynamic>(data))
      .data;

  Future<List<CompanySpelling>> list({required String companySlug, required String barcode}) async {
    final json = await _call({'action': 'list', 'companySlug': companySlug, 'barcode': barcode}) as Map;
    return [
      for (final s in (json['spellings'] as List).cast<Map<dynamic, dynamic>>())
        CompanySpelling(spelling: s['spelling'] as String, active: s['active'] == true),
    ];
  }

  /// Null once written. Without [confirm] nothing is written: the answer is the
  /// names of the running campaigns that would count the spelling at once.
  Future<List<String>?> add({
    required String companySlug,
    required String barcode,
    required String spelling,
    bool confirm = false,
  }) async => _campaigns(
    await _call({
      'action': 'add',
      'companySlug': companySlug,
      'barcode': barcode,
      'spelling': spelling,
      if (confirm) 'confirm': true,
    }),
  );

  /// Like [add] when [active]; stopping a spelling asks nothing.
  Future<List<String>?> setActive({
    required String companySlug,
    required String barcode,
    required String spelling,
    required bool active,
    bool confirm = false,
  }) async => _campaigns(
    await _call({
      'action': 'setActive',
      'companySlug': companySlug,
      'barcode': barcode,
      'spelling': spelling,
      'active': active,
      if (confirm) 'confirm': true,
    }),
  );

  static List<String>? _campaigns(Object? answer) {
    final json = answer as Map;
    return json['needsConfirm'] == true ? (json['campaigns'] as List).cast<String>() : null;
  }
}

final companySpellingsServiceProvider = Provider<CompanySpellingsService>((ref) => CompanySpellingsService());
