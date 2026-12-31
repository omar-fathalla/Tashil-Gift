import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../../../core/services/receipt_save_failure.dart' show receiptErrorCode;

/// TAG-324: who opens the app. The choice on the sign-in screen only changes
/// the fields; the server says what an account really is.
enum AccountChoice { rep, product, agency, marketing }

/// A company of the person, as `portalSession` returns it.
@immutable
class AccountCompany {
  const AccountCompany({
    required this.slug,
    required this.name,
    this.logoUrl = '',
    required this.role,
    required this.access,
    this.eventId = '',
  });

  factory AccountCompany.fromJson(Map<dynamic, dynamic> json) => AccountCompany(
    slug: _text(json['slug']),
    name: _text(json['name']),
    logoUrl: _text(json['logoUrl']),
    role: _text(json['role']),
    access: _text(json['access']),
    eventId: _text(json['eventId']),
  );

  final String slug;
  final String name;
  final String logoUrl;

  /// `brand_manager` or `agency_ops`.
  final String role;

  /// `ops` may change balances; anything else only looks.
  final String access;

  /// The only campaign the person was given; empty for the whole company. The
  /// token is locked on it, so every question to Firestore must name it.
  final String eventId;

  /// The same right: the token the phone holds is still the right one.
  bool sameRight(AccountCompany other) =>
      role == other.role && access == other.access && eventId == other.eventId;

  bool get canEdit => access == 'ops';
  AccountChoice get choice =>
      role == 'agency_ops' ? AccountChoice.agency : AccountChoice.product;

  Map<String, String> toJson() => {
    'slug': slug,
    'name': name,
    'logoUrl': logoUrl,
    'role': role,
    'access': access,
    if (eventId.isNotEmpty) 'eventId': eventId,
  };
}

/// The signed-in person and what they may open.
@immutable
class AccountProfile {
  const AccountProfile({
    required this.personId,
    required this.name,
    required this.isMarketing,
    this.companies = const [],
  });

  factory AccountProfile.fromJson(Map<dynamic, dynamic> json) {
    final personId = _text(json['personId']);
    final kind = json['kind'];
    if (personId.isEmpty || (kind != 'company' && kind != 'marketing')) {
      throw const FormatException('Unknown account answer');
    }
    final companies = json['companies'];
    return AccountProfile(
      personId: personId,
      name: _text(json['name']),
      isMarketing: kind == 'marketing',
      companies: [
        if (companies is List)
          for (final c in companies.whereType<Map<dynamic, dynamic>>())
            AccountCompany.fromJson(c),
      ],
    );
  }

  final String personId;
  final String name;
  final bool isMarketing;
  final List<AccountCompany> companies;

  /// What the person can choose on the sign-in screen. Empty: an approved
  /// person with no company now.
  Set<AccountChoice> get choices => isMarketing
      ? const {AccountChoice.marketing}
      : {for (final c in companies) c.choice};

  /// The same person without the agency companies (TAG-370).
  AccountProfile get withoutAgency => AccountProfile(
    personId: personId,
    name: name,
    isMarketing: isMarketing,
    companies: [
      for (final c in companies)
        if (c.choice != AccountChoice.agency) c,
    ],
  );

  AccountCompany? company(String? slug) =>
      companies.where((c) => c.slug == slug).firstOrNull;

  Map<String, Object?> toJson() => {
    'personId': personId,
    'name': name,
    'kind': isMarketing ? 'marketing' : 'company',
    'companies': [for (final c in companies) c.toJson()],
  };
}

/// What is open now: one company of the person, or the branch marketing.
@immutable
class OpenAccount {
  const OpenAccount({
    required this.personId,
    required this.personName,
    this.company,
  });

  final String personId;
  final String personName;

  /// Null for marketing.
  final AccountCompany? company;

  AccountChoice get choice => company?.choice ?? AccountChoice.marketing;

  /// One set of providers per (type, person, company). The access and the
  /// campaign are in it too: a changed right starts from new screens.
  String get key =>
      '${choice.name}|$personId|${company?.slug ?? ''}|${company?.access ?? ''}'
      '|${company?.eventId ?? ''}';
}

enum AccountProblem {
  badPhone,
  badLogin,
  pending,
  stopped,

  /// The password was changed, or the sign-in is not valid any more.
  ended,
  companyRemoved,

  /// TAG-370: only agency companies, and this build has no pages for them.
  agencyOnWeb,
  tooManyTries,

  /// The server refused the device (App Check).
  device,
  offline,
  noAnswer,

  /// The last company's data is still on the phone: nothing else may open.
  notWiped,

  /// TAG-325: marketing with no branch now, or a campaign that left it.
  noBranch,
  campaignGone,

  /// TAG-395: what the person typed in «حسابي».
  weakPassword,
  samePhone,
  phoneInUse,
  badEmail,

  /// The new number was confirmed too long ago, or not at all.
  phoneNotConfirmed,
}

class AccountException implements Exception {
  const AccountException(this.problem, {this.retryAfter});

  factory AccountException.reason(Object? reason) =>
      AccountException(switch (reason) {
        'bad_phone' => AccountProblem.badPhone,
        'bad_login' => AccountProblem.badLogin,
        'person_pending' => AccountProblem.pending,
        'person_stopped' || 'account_stopped' => AccountProblem.stopped,
        'session_ended' => AccountProblem.ended,
        'company_not_allowed' => AccountProblem.companyRemoved,
        'weak_password' => AccountProblem.weakPassword,
        'same_phone' => AccountProblem.samePhone,
        'phone_in_use' => AccountProblem.phoneInUse,
        'bad_email' => AccountProblem.badEmail,
        'phone_required' => AccountProblem.phoneNotConfirmed,
        _ => AccountProblem.noAnswer,
      });

  factory AccountException.from(Object error) {
    if (error is AccountException) return error;
    final code = receiptErrorCode(error);
    final details = error is FirebaseFunctionsException ? error.details : null;
    final map = details is Map ? details : const {};
    if (code == 'resource-exhausted') {
      final seconds = (map['retryAfterSec'] as num?)?.toInt() ?? 60;
      return AccountException(
        AccountProblem.tooManyTries,
        retryAfter: Duration(seconds: seconds),
      );
    }
    if (const {
      'account_not_allowed',
      'not_marketing',
    }.contains(map['reason'])) {
      return const AccountException(AccountProblem.ended);
    }
    // The server answered, so the internet is fine (TAG-354).
    if (map['reason'] == 'busy') {
      return const AccountException(AccountProblem.noAnswer);
    }
    return AccountException(switch (code) {
      'unauthenticated' ||
      'failed-precondition' ||
      'permission-denied' => AccountProblem.device,
      'unavailable' ||
      'network-request-failed' ||
      'timeout' => AccountProblem.offline,
      _ => AccountProblem.noAnswer,
    });
  }

  final AccountProblem problem;
  final Duration? retryAfter;

  /// The sign-in itself is over, whatever the network does.
  bool get endsSession =>
      problem == AccountProblem.stopped || problem == AccountProblem.ended;

  @override
  String toString() => 'AccountException(${problem.name})';
}

String _text(Object? v) => (v ?? '').toString().trim();
