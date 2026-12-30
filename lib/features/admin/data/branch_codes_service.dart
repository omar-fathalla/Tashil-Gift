import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firebase_scope.dart';

/// TAG-270: the branch codes of the rep app (`setRepBranchCode`, super admin
/// only). A code is returned once, when it is made; nothing can read it again.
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
class CodesBranch {
  const CodesBranch({
    required this.id,
    required this.name,
    required this.state,
    required this.phones,
    required this.activeCodes,
  });

  final String id;
  final String name;
  final BranchCodeState state;

  /// Phones that used the app in the last 30 days.
  final int phones;

  /// More than one: two documents of one branch each kept a working code.
  final int activeCodes;
}

@immutable
class BranchCodes {
  const BranchCodes({
    required this.defaultChainId,
    required this.chains,
    required this.chainId,
    required this.rows,
  });

  factory BranchCodes.fromJson(Map<dynamic, dynamic> json) => BranchCodes(
    defaultChainId: json['defaultChainId'] as String?,
    chainId: '${json['chainId'] ?? ''}',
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
          phones: (r['phones'] as num).toInt(),
          activeCodes: (r['activeCodes'] as num).toInt(),
        ),
    ],
  );

  final String? defaultChainId;
  final List<CodesChain> chains;

  /// The chain that [rows] belong to.
  final String chainId;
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

  Future<BranchCodes> status({String? chainId}) async => BranchCodes.fromJson(
    await _ask({'action': 'status', 'chainId': ?chainId}),
  );

  Future<NewBranchCode> create(
    String branchId, {
    required bool signOutAll,
  }) async => _code(
    await _ask({
      'action': 'create',
      'branchId': branchId,
      'signOutAll': signOutAll,
    }),
  );

  Future<({List<NewBranchCode> codes, int failed})> createMissing(
    String chainId,
  ) async {
    final json = await _ask({'action': 'createMissing', 'chainId': chainId});
    return (
      codes: [
        for (final c in (json['codes'] as List).cast<Map<dynamic, dynamic>>())
          _code(c),
      ],
      failed: (json['failed'] as num).toInt(),
    );
  }

  Future<void> disable(String branchId) =>
      _ask({'action': 'disable', 'branchId': branchId});

  Future<void> setDefaultChain(String chainId) =>
      _ask({'action': 'setDefaultChain', 'chainId': chainId});

  static NewBranchCode _code(Map<dynamic, dynamic> json) =>
      (name: json['name'] as String, code: json['code'] as String);
}

final branchCodesServiceProvider = Provider<BranchCodesService>(
  (ref) => BranchCodesService(),
);
