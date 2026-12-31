import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firebase_scope.dart';

/// TAG-270: the codes of the rep app (`setRepBranchCode`, super admin only).
/// TAG-317: each company has its own in every branch.
/// The working code can be shown again (TAG-379).
enum BranchCodeState { active, disabled, none }

@immutable
class CodesChain {
  const CodesChain({
    required this.id,
    required this.name,
    required this.nameEn,
    required this.branches,
  });

  final String id;
  final String name;
  final String nameEn;
  final int branches;

  String get title => nameEn.isEmpty ? name : nameEn;
}

@immutable
class CodesCompany {
  const CodesCompany({
    required this.slug,
    required this.name,
    required this.running,
  });

  final String slug;
  final String name;

  /// It has a running campaign, in any branch.
  final bool running;
}

/// The codes of one company in one branch.
@immutable
class CodesBranch {
  const CodesBranch({
    required this.id,
    required this.name,
    required this.state,
    required this.running,
    required this.phones,
    required this.activeCodes,
    required this.canShow,
  });

  final String id;
  final String name;
  final BranchCodeState state;

  /// The company has a campaign running in this branch.
  final bool running;

  /// Phones that used the app in the last 30 days.
  final int phones;

  /// More than one: two documents of one branch each kept a working code.
  final int activeCodes;

  /// False for a code made before TAG-379 until a phone signs in with it.
  final bool canShow;
}

@immutable
class BranchCodes {
  const BranchCodes({
    required this.defaultChainId,
    required this.chains,
    required this.chainId,
    required this.companies,
    required this.companySlug,
    required this.campaigns,
    required this.rows,
  });

  factory BranchCodes.fromJson(Map<dynamic, dynamic> json) => BranchCodes(
    defaultChainId: json['defaultChainId'] as String?,
    chainId: '${json['chainId'] ?? ''}',
    companySlug: '${json['companySlug'] ?? ''}',
    campaigns: [...(json['campaigns'] as List? ?? const []).cast<String>()],
    companies: [
      for (final c in (json['companies'] as List).cast<Map<dynamic, dynamic>>())
        CodesCompany(
          slug: c['slug'] as String,
          name: c['name'] as String,
          running: c['running'] == true,
        ),
    ],
    chains: [
      for (final c in (json['chains'] as List).cast<Map<dynamic, dynamic>>())
        CodesChain(
          id: c['id'] as String,
          name: c['name'] as String,
          nameEn: c['nameEn'] as String,
          branches: (c['branches'] as num).toInt(),
        ),
    ],
    rows: [
      for (final r in (json['rows'] as List).cast<Map<dynamic, dynamic>>())
        CodesBranch(
          id: r['id'] as String,
          name: r['name'] as String,
          state: BranchCodeState.values.byName(r['state'] as String),
          running: r['running'] == true,
          phones: (r['phones'] as num).toInt(),
          activeCodes: (r['activeCodes'] as num).toInt(),
          canShow: r['canShow'] == true,
        ),
    ],
  );

  final String? defaultChainId;
  final List<CodesChain> chains;

  /// Those with a running campaign first.
  final List<CodesCompany> companies;

  /// The chain and the company that [rows] belong to.
  final String chainId;
  final String companySlug;

  /// The company's running campaigns in this chain.
  final List<String> campaigns;
  final List<CodesBranch> rows;
}

typedef NewBranchCode = ({String name, String code});

class BranchCodesService {
  BranchCodesService({Future<Object?> Function(Map<String, Object?>)? call})
    : _call = call ?? _callable;

  final Future<Object?> Function(Map<String, Object?> data) _call;

  static Future<Object?> _callable(Map<String, Object?> data) async =>
      (await scopedFunctions()
              .httpsCallable(
                'setRepBranchCode',
                options: HttpsCallableOptions(
                  timeout: const Duration(seconds: 120),
                ),
              )
              .call<dynamic>(data))
          .data;

  Future<Map<dynamic, dynamic>> _ask(Map<String, Object?> data) async =>
      await _call(data) as Map;

  Future<BranchCodes> status({String? chainId, String? companySlug}) async =>
      BranchCodes.fromJson(
        await _ask({
          'action': 'status',
          'chainId': ?chainId,
          'companySlug': ?companySlug,
        }),
      );

  Future<NewBranchCode> create(
    String branchId, {
    required String companySlug,
    required bool signOutAll,
  }) async => _code(
    await _ask({
      'action': 'create',
      'branchId': branchId,
      'companySlug': companySlug,
      'signOutAll': signOutAll,
    }),
  );

  /// The working code again; the server records who asked.
  Future<NewBranchCode> show(
    String branchId, {
    required String companySlug,
  }) async => _code(
    await _ask({
      'action': 'show',
      'branchId': branchId,
      'companySlug': companySlug,
    }),
  );

  Future<({List<NewBranchCode> codes, int failed})> createMissing(
    String chainId, {
    required String companySlug,
  }) async {
    final json = await _ask({
      'action': 'createMissing',
      'chainId': chainId,
      'companySlug': companySlug,
    });
    return (
      codes: [
        for (final c in (json['codes'] as List).cast<Map<dynamic, dynamic>>())
          _code(c),
      ],
      failed: (json['failed'] as num).toInt(),
    );
  }

  Future<void> disable(String branchId, {required String companySlug}) => _ask({
    'action': 'disable',
    'branchId': branchId,
    'companySlug': companySlug,
  });

  /// Every working code of the company in the chain; the phones on them leave.
  Future<({int stopped, int failed})> disableAll(
    String chainId, {
    required String companySlug,
  }) async {
    final json = await _ask({
      'action': 'disableAll',
      'chainId': chainId,
      'companySlug': companySlug,
    });
    return (
      stopped: (json['stopped'] as num).toInt(),
      failed: (json['failed'] as num).toInt(),
    );
  }

  Future<void> setDefaultChain(String chainId) =>
      _ask({'action': 'setDefaultChain', 'chainId': chainId});

  static NewBranchCode _code(Map<dynamic, dynamic> json) =>
      (name: json['name'] as String, code: json['code'] as String);
}

final branchCodesServiceProvider = Provider<BranchCodesService>(
  (ref) => BranchCodesService(),
);
