import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firebase_scope.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/receipt_save_failure.dart' show receiptErrorCode;
import '../../../core/services/rep_session_guard.dart'
    show signInAnonymouslyOnce;
import '../../../core/utils/arabic_numbers_utils.dart';

/// TAG-270: the rep app's sign-in with a code (functions/rep_access.js). The
/// code is of one company in one branch (TAG-317), and the app shows that
/// company only.
///
/// The code names the phone and lets the super admin switch it off. It never
/// decides a receipt's branch, acceptance, stock or gift, and the phone's
/// anonymous uid never changes: the receipts belong to it.
@immutable
class RepBranch {
  const RepBranch({
    required this.id,
    required this.name,
    this.chainId = '',
    this.chainName = '',
  });

  factory RepBranch.fromJson(Map<dynamic, dynamic> json) => RepBranch(
    id: _text(json['id']),
    name: _text(json['name']),
    chainId: _text(json['chainId']),
    chainName: _text(json['chainName']),
  );

  final String id;
  final String name;
  final String chainId;
  final String chainName;

  Map<String, String> toJson() => {
    'id': id,
    'name': name,
    'chainId': chainId,
    'chainName': chainName,
  };
}

@immutable
class RepChain {
  const RepChain({
    required this.id,
    required this.name,
    required this.branches,
  });

  final String id;
  final String name;
  final List<RepBranch> branches;
}

/// The chains and branches that have a working code.
@immutable
class RepDirectory {
  const RepDirectory({required this.chains, this.defaultChainId});

  factory RepDirectory.fromJson(Map<dynamic, dynamic> json) => RepDirectory(
    defaultChainId: json['defaultChainId'] as String?,
    chains: [
      for (final c in _maps(json['chains']))
        RepChain(
          id: _text(c['chainId']),
          name: _text(c['nameEn']),
          branches: [
            for (final b in _maps(c['branches']))
              RepBranch(
                id: _text(b['id']),
                name: _text(b['name']),
                chainId: _text(c['chainId']),
                chainName: _text(c['nameEn']),
              ),
          ],
        ),
    ],
  );

  final List<RepChain> chains;
  final String? defaultChainId;

  RepChain? chain(String? id) => chains.where((c) => c.id == id).firstOrNull;
}

/// A company with a campaign running in the branch.
@immutable
class RepCompany {
  const RepCompany({
    required this.slug,
    required this.name,
    this.campaignIds = const [],
  });

  final String slug;
  final String name;

  /// Its campaigns running in this branch.
  final List<String> campaignIds;
}

typedef RepSignInCompany = ({String slug, String name});

enum RepAccessState { active, revoked, none }

@immutable
class RepAccess {
  const RepAccess(
    this.state, {
    this.branch,
    this.company,
    this.companies = const [],
  });

  factory RepAccess.fromJson(Map<dynamic, dynamic> json) {
    final state = RepAccessState.values
        .where((s) => s.name == json['state'])
        .firstOrNull;
    final branch = json['branch'];
    if (state == null || (state == RepAccessState.active && branch is! Map)) {
      throw const FormatException('Unknown rep access answer');
    }
    final company = json['company'];
    return RepAccess(
      state,
      company: company is Map
          ? (slug: _text(company['slug']), name: _text(company['name']))
          : null,
      branch: branch is Map ? RepBranch.fromJson(branch) : null,
      companies: [
        for (final c in _maps(json['companies']))
          RepCompany(
            slug: _text(c['slug']),
            name: _text(c['name']),
            campaignIds: [
              for (final id in (c['campaignIds'] as List?) ?? const []) '$id',
            ],
          ),
      ],
    );
  }

  final RepAccessState state;

  /// Set when [state] is active.
  final RepBranch? branch;

  /// The company of the code, also while none of its campaigns runs here.
  final RepSignInCompany? company;

  /// [company] when one of its campaigns runs in the branch, else empty.
  final List<RepCompany> companies;
}

enum RepAccessProblem {
  /// Wrong, old or switched-off code, or the branch is gone: one message.
  wrongCode,
  tooManyTries,

  /// The server refused the device (App Check) or its session.
  device,

  /// No answer: network, timeout, or anything else.
  noAnswer,
}

class RepAccessException implements Exception {
  const RepAccessException(this.problem, {this.retryAfter, this.code = ''});

  factory RepAccessException.from(Object error) {
    final code = receiptErrorCode(error);
    final details = error is FirebaseFunctionsException ? error.details : null;
    final map = details is Map ? details : const {};
    if (map['reason'] == 'wrong_code') {
      return RepAccessException(RepAccessProblem.wrongCode, code: code);
    }
    if (map['reason'] == 'throttled') {
      final seconds = (map['retryAfterSec'] as num?)?.toInt() ?? 60;
      return RepAccessException(
        RepAccessProblem.tooManyTries,
        retryAfter: Duration(seconds: seconds),
        code: code,
      );
    }
    return RepAccessException(switch (code) {
      'unauthenticated' ||
      'failed-precondition' ||
      'permission-denied' => RepAccessProblem.device,
      _ => RepAccessProblem.noAnswer,
    }, code: code);
  }

  final RepAccessProblem problem;
  final Duration? retryAfter;
  final String code;

  @override
  String toString() => 'RepAccessException(${problem.name}, $code)';
}

/// The 8 digits of a typed code, in any digit style, or null.
String? cleanRepCode(String typed) {
  final digits = typed
      .toEnglishDigits(convertDecimal: false)
      .replaceAll(RegExp(r'[\s\-\u200e\u200f\u202a-\u202e\u2066-\u2069]'), '');
  return RegExp(r'^[0-9]{8}$').hasMatch(digits) ? digits : null;
}

typedef RepCallable =
    Future<Object?> Function(String name, Map<String, Object?> data);

/// Every method throws [RepAccessException] only.
class RepAccessService {
  RepAccessService(this._auth, {RepCallable? call}) : _call = call ?? _callable;

  static Future<Object?> _callable(
    String name,
    Map<String, Object?> data,
  ) async => (await scopedFunctions()
          .httpsCallable(
            name,
            options: HttpsCallableOptions(timeout: const Duration(seconds: 20)),
          )
          .call<dynamic>(data))
      .data;

  final FirebaseAuth _auth;
  final RepCallable _call;

  Future<T> _ask<T>(
    String name,
    Map<String, Object?> data,
    T Function(Map<dynamic, dynamic>) read,
  ) async {
    try {
      if (_auth.currentUser == null) await signInAnonymouslyOnce(_auth);
      return read(await _call(name, data) as Map);
    } catch (e) {
      throw RepAccessException.from(e);
    }
  }

  Future<RepDirectory> directory() =>
      _ask('repSignInDirectory', const {}, RepDirectory.fromJson);

  Future<RepAccess> activate(String branchId, String code) => _ask(
    'repAccess',
    {'action': 'activate', 'branchId': branchId, 'code': code},
    (json) {
      final access = RepAccess.fromJson(json);
      if (access.state == RepAccessState.active) return access;
      throw const FormatException('Not signed in');
    },
  );

  Future<RepAccess> status() =>
      _ask('repAccess', const {'action': 'status'}, RepAccess.fromJson);
}

final repAccessServiceProvider = Provider<RepAccessService>(
  (ref) => RepAccessService(ref.watch(firebaseAuthProvider)),
);

String _text(Object? v) => (v ?? '').toString().trim();

Iterable<Map<dynamic, dynamic>> _maps(Object? v) =>
    v is List ? v.whereType<Map<dynamic, dynamic>>() : const [];
