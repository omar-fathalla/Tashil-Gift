// Partner portal helpers for the Patrol web tests (TAG-91): seeding a company
// with fixed portal accounts, and signing in through the portal login screen.
//
// Local Firebase emulators only (project demo-tashil-branch on 127.0.0.1).
// The usernames and passwords below are fixtures that exist only inside the
// emulator; they are not secrets and never touch tashil-gift or
// tashil-gift-dev.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:patrol/patrol.dart';

import 'emulator.dart';
import 'flows.dart';

/// Portal accounts of one fixture company.
class PortalCompany {
  const PortalCompany({
    required this.slug,
    required this.name,
    required this.agencyUser,
    required this.agencyPass,
    required this.brandUser,
    required this.brandPass,
  });

  final String slug;
  final String name;
  final String agencyUser;
  final String agencyPass;
  final String brandUser;
  final String brandPass;
}

/// Login screen texts (lib/features/auth/presentation/partner_portal_login_screen.dart).
const portalSignInButton = 'تسجيل الدخول للبوابة';
const agencyPortalTitle = 'بوابة شركة الدعاية والعمليات الميدانية';
const brandPortalTitle = 'البوابة التنفيذية للشركة والـ ROI';
const portalSignOutButton = 'تسجيل الخروج من البوابة';

Uri _u(int port, String path) => Uri.parse('http://$host:$port$path');

Map<String, Object?> fs(Object? v) {
  if (v == null) return {'nullValue': null};
  if (v is bool) return {'booleanValue': v};
  if (v is int) return {'integerValue': '$v'};
  if (v is num) return {'doubleValue': v};
  if (v is String) return {'stringValue': v};
  if (v is DateTime) return {'timestampValue': v.toUtc().toIso8601String()};
  if (v is List) {
    return {
      'arrayValue': {
        'values': [for (final e in v) fs(e)],
      },
    };
  }
  if (v is Map) {
    return {
      'mapValue': {
        'fields': {for (final e in v.entries) e.key as String: fs(e.value)},
      },
    };
  }
  throw ArgumentError('Unsupported Firestore value: $v');
}

Object? _unfs(Map<String, dynamic> v) {
  if (v.containsKey('stringValue')) return v['stringValue'];
  if (v.containsKey('integerValue')) return int.parse(v['integerValue'] as String);
  if (v.containsKey('doubleValue')) return (v['doubleValue'] as num).toDouble();
  if (v.containsKey('booleanValue')) return v['booleanValue'];
  if (v.containsKey('timestampValue')) return DateTime.parse(v['timestampValue'] as String);
  if (v.containsKey('arrayValue')) {
    final values = (v['arrayValue'] as Map<String, dynamic>)['values'] as List? ?? const [];
    return [for (final e in values) _unfs(e as Map<String, dynamic>)];
  }
  if (v.containsKey('mapValue')) {
    final fields = (v['mapValue'] as Map<String, dynamic>)['fields'] as Map<String, dynamic>? ?? const {};
    return {for (final e in fields.entries) e.key: _unfs(e.value as Map<String, dynamic>)};
  }
  return null;
}

String _docUrl(String path) => '/v1/projects/$projectId/databases/(default)/documents/$path';
const _owner = {'content-type': 'application/json', 'authorization': 'Bearer owner'};

/// Writes a whole document (plain Dart values) as the emulator owner.
Future<void> putDoc(String path, Map<String, Object?> data) async {
  final res = await http.patch(
    _u(8080, _docUrl(path)),
    headers: _owner,
    body: jsonEncode({
      'fields': {for (final e in data.entries) e.key: fs(e.value)},
    }),
  );
  if (res.statusCode >= 300) throw StateError('${res.statusCode} $path\n${res.body}');
}

/// Reads a document as plain Dart values, or null when it does not exist.
Future<Map<String, Object?>?> getDoc(String path) async {
  final res = await http.get(_u(8080, _docUrl(path)), headers: _owner);
  if (res.statusCode == 404) return null;
  if (res.statusCode >= 300) throw StateError('${res.statusCode} $path\n${res.body}');
  final fields = (jsonDecode(res.body) as Map<String, dynamic>)['fields'] as Map<String, dynamic>? ?? const {};
  return {for (final e in fields.entries) e.key: _unfs(e.value as Map<String, dynamic>)};
}

/// Clears the login throttle so repeated wrong-password steps (and reruns)
/// never lock the fixture accounts.
Future<void> clearLoginThrottle() async {
  for (final c in ['loginThrottle', 'rateLimits']) {
    final res = await http.get(_u(8080, '${_docUrl(c)}?pageSize=300'), headers: _owner);
    if (res.statusCode >= 300) continue;
    final docs = (jsonDecode(res.body) as Map<String, dynamic>)['documents'] as List? ?? const [];
    for (final d in docs) {
      final name = (d as Map<String, dynamic>)['name'] as String; // projects/.../documents/<c>/<id>
      await http.delete(_u(8080, '/v1/$name'), headers: _owner);
    }
  }
}

/// Writes companies/{slug} with explicit agency and brand portal accounts.
Future<void> seedPortalCompany(PortalCompany c) async {
  await clearLoginThrottle();
  await putDoc('companies/${c.slug}', {
    'name': c.name,
    'slug': c.slug,
    'agencyOpsUsername': c.agencyUser,
    'agencyOpsPassword': c.agencyPass,
    'agencyCredentialVersion': 1,
    'brandManagerUsername': c.brandUser,
    'brandManagerPassword': c.brandPass,
    'brandCredentialVersion': 1,
  });
}

/// Starts the app on a portal link ([path], e.g. `/ops/<slug>`) and waits for
/// the portal login form.
Future<void> openPortal(PatrolIntegrationTester $, String path) async {
  await startAppAt($, path);
  await waitOrDump($, $(portalSignInButton));
}

/// Fills the portal login form and presses sign in. Does not wait for the
/// result: the caller waits for the portal or for the error text.
Future<void> submitPortalLogin(PatrolIntegrationTester $, String username, String password) async {
  await $(TextFormField).first.waitUntilVisible();
  // Saved credentials ("remember me") are restored right after the form
  // shows; let that land first so it does not overwrite what we type.
  await $.pump(const Duration(seconds: 1));
  await typeInto($, $(TextFormField).at(0), username);
  await typeInto($, $(TextFormField).at(1), password);
  await $(portalSignInButton).scrollTo().tap();
}

/// Signs in and waits for [landmark], a text that only the portal shows.
Future<void> signInToPortal(
  PatrolIntegrationTester $,
  String username,
  String password, {
  required Pattern landmark,
}) async {
  await submitPortalLogin($, username, password);
  await waitOrDump($, $(landmark), timeout: const Duration(seconds: 45));
}

/// Opens the portal settings dialog and signs out; waits for the login form.
Future<void> signOutOfPortal(PatrolIntegrationTester $) async {
  await $(Icons.tune_rounded).first.tap();
  await waitOrDump($, $(portalSignOutButton));
  await $(portalSignOutButton).scrollTo().tap();
  await waitOrDump($, $(portalSignInButton));
}
