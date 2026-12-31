import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firebase_scope.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/partner_portal_auth_service.dart';

/// TAG-321: the users page (super admin only). Everything about a person goes
/// through `portalApprovals` and `portalInvite`; no client can read or write
/// those collections. Company and campaign names come from what an admin reads.
typedef NamedId = ({String id, String name});

/// What a person may do in one company. [eventId] = that campaign only.
@immutable
class PortalGrant {
  const PortalGrant({required this.role, required this.canEdit, this.eventId});

  factory PortalGrant.fromJson(Map<dynamic, dynamic> json) => PortalGrant(
    role: PartnerPortalRole.fromString(json['role'] as String?),
    canEdit: json['access'] == 'ops',
    eventId: json['eventId'] as String?,
  );

  final PartnerPortalRole role;
  final bool canEdit;
  final String? eventId;

  Map<String, Object?> toJson() => {
    'role': role.value,
    'access': canEdit ? 'ops' : 'read',
    'eventId': ?eventId,
  };

  @override
  bool operator ==(Object other) =>
      other is PortalGrant && other.role == role && other.canEdit == canEdit && other.eventId == eventId;

  @override
  int get hashCode => Object.hash(role, canEdit, eventId);
}

/// A branch as the server names it; one that is gone shows its id.
typedef PortalBranch = ({String id, String name, String chain});

/// The branch of one marketing person, and which of the two kinds they are.
typedef MarketingPlace = ({PortalBranch branch, bool manager});

/// A chain and its branches, to pick from.
typedef PortalChain = ({String id, String name, List<PortalBranch> branches});

PortalBranch _branch(Map<dynamic, dynamic> json, [String? chain]) {
  final id = json['id'] as String, name = json['name'] as String? ?? '';
  return (id: id, name: name.isEmpty ? id : name, chain: chain ?? json['chainName'] as String? ?? '');
}

/// A branch name repeats across chains, so the chain goes with it.
String branchTitle(PortalBranch b) => b.chain.isEmpty ? b.name : '${b.name} · ${b.chain}';

List<PortalBranch> _branches(Object? json) => [
  for (final b in ((json as List?) ?? const []).cast<Map<dynamic, dynamic>>()) _branch(b),
];

Map<String, PortalGrant> _grants(Object? json) => {
  for (final e in ((json as Map?) ?? const {}).entries)
    e.key as String: PortalGrant.fromJson(e.value as Map),
};

DateTime? _time(Object? ms) =>
    ms is num && ms > 0 ? DateTime.fromMillisecondsSinceEpoch(ms.toInt()) : null;

/// 010… as people write it, from the stored +2010….
String localPhone(String e164) => e164.startsWith('+20') ? '0${e164.substring(3)}' : e164;

@immutable
class PortalPerson {
  PortalPerson.fromJson(Map<dynamic, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      phone = localPhone(json['phone'] as String),
      active = json['status'] == 'approved',
      companies = _grants(json['companies']),
      branches = _branches(json['branches']),
      manager = json['manager'] == true,
      lastLoginAt = _time(json['lastLoginAt']);

  final String id;
  final String name;

  /// Empty when a removal stopped halfway: only removing again is possible.
  final String phone;
  final bool active;
  final Map<String, PortalGrant> companies;

  /// Of branch marketing, who has no company. A [manager]'s home branch: they
  /// see its whole chain (TAG-367).
  final List<PortalBranch> branches;
  final bool manager;
  final DateTime? lastLoginAt;

  bool get canEdit => companies.values.any((g) => g.canEdit);
}

@immutable
class JoinRequest {
  JoinRequest.fromJson(Map<dynamic, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      phone = localPhone(json['phone'] as String),
      marketing = json['role'] == 'marketing',
      branch = json['branch'] == null ? null : _branch(json['branch'] as Map),
      companySlug = json['companySlug'] as String? ?? '',
      role = PartnerPortalRole.fromString(json['role'] as String?),
      createdAt = _time(json['createdAt']);

  final String id;
  final String name;
  final String phone;

  /// Branch marketing (TAG-323): asks for a [branch], not for a company.
  final bool marketing;
  final PortalBranch? branch;
  final String companySlug;
  final PartnerPortalRole role;
  final DateTime? createdAt;
}

enum InviteState { active, expired, full, stopped }

typedef InviteUser = ({String name, String status});

@immutable
class PortalInvite {
  PortalInvite.fromJson(Map<dynamic, dynamic> json)
    : id = json['id'] as String,
      companySlug = json['companySlug'] as String,
      role = PartnerPortalRole.fromString(json['role'] as String?),
      state = InviteState.values.byName(json['state'] as String),
      requests = (json['requests'] as num).toInt(),
      expiresAt = _time(json['expiresAt']),
      people = [
        for (final p in ((json['people'] as List?) ?? const []).cast<Map<dynamic, dynamic>>())
          (name: p['name'] as String, status: p['status'] as String),
      ];

  final String id;
  final String companySlug;
  final PartnerPortalRole role;
  final InviteState state;
  final int requests;
  final DateTime? expiresAt;
  final List<InviteUser> people;
}

/// The link is returned once, when it is made.
typedef NewInvite = ({String id, String url, DateTime? expiresAt});

@immutable
class PeopleLogLine {
  PeopleLogLine.fromJson(Map<dynamic, dynamic> json)
    : id = json['id'] as String,
      action = json['action'] as String,
      personId = json['personId'] as String,
      name = json['name'] as String,
      byName = json['byName'] as String,
      before = _grants((json['before'] as Map?)?['companies']),
      after = _grants((json['after'] as Map?)?['companies']),
      branchesBefore = _branches((json['before'] as Map?)?['branches']),
      branchesAfter = _branches((json['after'] as Map?)?['branches']),
      managerBefore = (json['before'] as Map?)?['manager'] as bool?,
      managerAfter = (json['after'] as Map?)?['manager'] as bool?,
      companySlug = (json['after'] as Map?)?['companySlug'] as String?,
      at = _time(json['at']);

  final String id;
  final String action;
  final String personId;
  final String name;
  final String byName;
  final Map<String, PortalGrant> before;
  final Map<String, PortalGrant> after;
  final List<PortalBranch> branchesBefore;
  final List<PortalBranch> branchesAfter;

  /// Null on the lines of before TAG-367.
  final bool? managerBefore;
  final bool? managerAfter;

  /// Of an invitation or a refused request.
  final String? companySlug;
  final DateTime? at;
}

typedef PeopleLogPage = ({List<PeopleLogLine> lines, String? next});

class PortalPeopleService {
  PortalPeopleService({
    Future<Object?> Function(String name, Map<String, Object?> data)? call,
    required this.companies,
    required this.campaigns,
  }) : _call = call ?? _callable;

  final Future<Object?> Function(String name, Map<String, Object?> data) _call;
  final Future<List<NamedId>> Function() companies;
  final Future<List<NamedId>> Function(String companySlug) campaigns;

  static Future<Object?> _callable(String name, Map<String, Object?> data) async =>
      (await scopedFunctions()
              .httpsCallable(name, options: HttpsCallableOptions(timeout: const Duration(seconds: 60)))
              .call<dynamic>(data))
          .data;

  Future<Map<dynamic, dynamic>> _people(String action, [Map<String, Object?> data = const {}]) async =>
      await _call('portalApprovals', {'action': action, ...data}) as Map;

  Future<Map<dynamic, dynamic>> _invite(String action, [Map<String, Object?> data = const {}]) async =>
      await _call('portalInvite', {'action': action, ...data}) as Map;

  /// Everyone with [role] somewhere, newest first: the search covers them all.
  Future<List<PortalPerson>> people(PartnerPortalRole role) => _everyone(role.value);
  Future<List<PortalPerson>> marketing() => _everyone('marketing');

  Future<List<PortalPerson>> _everyone(String role) async {
    final out = <PortalPerson>[];
    String? cursor;
    do {
      final json = await _people('people', {'role': role, 'cursor': ?cursor});
      out.addAll((json['people'] as List).cast<Map<dynamic, dynamic>>().map(PortalPerson.fromJson));
      cursor = json['next'] as String?;
    } while (cursor != null);
    return out;
  }

  Future<List<JoinRequest>> requests() async => [
    for (final r in ((await _people('list'))['requests'] as List).cast<Map<dynamic, dynamic>>())
      JoinRequest.fromJson(r),
  ];

  // Each change answers whether the sign-in account followed it; when it did
  // not, the same call again finishes it and changes nothing else.
  Future<bool> _change(String action, Map<String, Object?> data) async =>
      (await _people(action, data))['accountUpdated'] == true;

  Future<bool> approve(String requestId, String companySlug) =>
      _change('approve', {'requestId': requestId, 'companySlugs': [companySlug]});
  /// The server refuses when the request no longer asks for the branch on the page.
  Future<bool> approveMarketing(JoinRequest request, MarketingPlace place) => _change('approve', {
    'requestId': request.id,
    'branchIds': [place.branch.id],
    'manager': place.manager,
    'seenBranchId': ?request.branch?.id,
  });
  Future<bool> reject(String requestId) => _change('reject', {'requestId': requestId});

  // An edit carries what the page showed: the server refuses it when someone
  // else changed the person since.
  Future<bool> update(PortalPerson person, Map<String, PortalGrant> companies) {
    Map<String, Object?> json(Map<String, PortalGrant> all) => {for (final e in all.entries) e.key: e.value.toJson()};
    return _change('update', {
      'personId': person.id,
      'companies': json(companies),
      'seen': json(person.companies),
    });
  }

  Future<bool> updateMarketing(PortalPerson person, MarketingPlace place) => _change('updateBranches', {
    'personId': person.id,
    'branchIds': [place.branch.id],
    'manager': place.manager,
    'seen': {
      'branchIds': [for (final b in person.branches) b.id],
      'manager': person.manager,
    },
  });

  Future<bool> disable(String personId) => _change('disable', {'personId': personId});
  Future<bool> enable(String personId) => _change('enable', {'personId': personId});
  Future<bool> remove(String personId) => _change('remove', {'personId': personId});

  /// Shown once; nothing can read it again.
  Future<String> resetPassword(String personId) async =>
      (await _people('resetPassword', {'personId': personId}))['password'] as String;

  Future<PeopleLogPage> log({String? personId, String? cursor}) async {
    final json = await _people('log', {'personId': ?personId, 'cursor': ?cursor});
    return (
      lines: [for (final l in (json['log'] as List).cast<Map<dynamic, dynamic>>()) PeopleLogLine.fromJson(l)],
      next: json['next'] as String?,
    );
  }

  /// The same list the sign-up page picks from.
  Future<List<PortalChain>> chains() async => [
    for (final c in ((await _call('portalJoin', {'action': 'branches'}) as Map)['chains'] as List)
        .cast<Map<dynamic, dynamic>>())
      (
        id: c['id'] as String,
        name: c['nameEn'] as String,
        branches: [
          for (final b in (c['branches'] as List).cast<Map<dynamic, dynamic>>()) _branch(b, c['nameEn'] as String),
        ],
      ),
  ];

  Future<List<PortalInvite>> invites({String? companySlug}) async => [
    for (final i in ((await _invite('list', {'companySlug': ?companySlug}))['invites'] as List)
        .cast<Map<dynamic, dynamic>>())
      PortalInvite.fromJson(i),
  ];

  /// [replaceId] is stopped in the same step.
  Future<NewInvite> createInvite(String companySlug, PartnerPortalRole role, {String? replaceId}) async {
    final json = await _invite('create', {
      'companySlug': companySlug,
      'role': role.value,
      'replaceId': ?replaceId,
    });
    return (id: json['id'] as String, url: json['url'] as String, expiresAt: _time(json['expiresAt']));
  }

  Future<void> stopInvite(String id) => _invite('stop', {'id': id});
}

List<NamedId> _named(QuerySnapshot<Map<String, dynamic>> q, String field) {
  final out = <NamedId>[
    for (final d in q.docs)
      (id: d.id, name: ('${d.data()[field] ?? ''}').trim().isEmpty ? d.id : '${d.data()[field]}'.trim()),
  ];
  return out..sort((a, b) => a.name.compareTo(b.name));
}

final portalPeopleServiceProvider = Provider<PortalPeopleService>((ref) {
  final db = ref.watch(firestoreProvider);
  return PortalPeopleService(
    companies: () async => _named(await db.collection('companies').get(), 'name'),
    campaigns: (slug) async =>
        _named(await db.collection('events').where('companySlug', isEqualTo: slug).get(), 'eventName'),
  );
});
