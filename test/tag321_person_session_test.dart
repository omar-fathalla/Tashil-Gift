import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:al_mraay/core/services/partner_portal_auth_service.dart';
import 'package:al_mraay/features/auth/presentation/partner_portal_login_screen.dart';

import 'support/fake_portal_server.dart';

/// TAG-321: a person who signs in with a phone. The shared users keep the
/// answers of [FakePortalServer]; the person's own are here.
class _Server {
  final shared = FakePortalServer()..addCompany('acme');
  bool active = true;
  bool offline = false;
  int version = 1;
  String? eventId;
  Map<String, dynamic>? lastLogin;

  Future<Map<String, dynamic>> call(String name, Map<String, dynamic> data) async {
    if (name == 'partnerPortalLogin' && data['username'] == '01012345678') {
      lastLogin = data;
      final link = data['eventId'];
      if (data['personSessions'] != true) return {'ok': false, 'reason': 'invalid_agency'};
      if (!active) return {'ok': false, 'reason': 'person_stopped'};
      if (eventId != null && link != null && link != eventId) return {'ok': false, 'reason': 'person_other_campaign'};
      return {
        'ok': true,
        'customToken': 'person',
        'session': {
          'companySlug': 'acme',
          'role': data['role'],
          'username': 'محمود السيد',
          'credentialVersion': version,
          'isCampaignTier': false,
          'lockedEventId': eventId,
          'personId': 'u1',
        },
      };
    }
    final out = await shared.callable(name, data);
    // Only the person's own question (no campaign in it) fails here, so the
    // page itself still loads.
    if (offline && name == 'partnerPortalInfo') return out;
    if (name == 'partnerPortalInfo') {
      return {...out, 'person': {'active': active, 'credentialVersion': version}};
    }
    return out;
  }
}

void main() {
  late _Server server;
  late PartnerPortalAuthService service;
  const ops = PartnerPortalRole.agencyOps;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PartnerPortalAuthService.clearMemorySessions();
    server = _Server();
    service = PartnerPortalAuthService(callable: server.call);
  });

  Future<PortalAuthResult> login({String? link, PartnerPortalRole role = ops}) => service.authenticate(
        companySlug: 'acme',
        requiredRole: role,
        username: '01012345678',
        password: 'gift2027x',
        rememberMe: true,
        eventId: link,
      );
  // A new page: only what is saved on the device is left.
  Future<PartnerPortalSession?> reload({String? link, PartnerPortalRole role = ops}) {
    PartnerPortalAuthService.clearMemorySessions();
    return service.getValidSession(companySlug: 'acme', requiredRole: role, eventId: link);
  }

  test('the session survives a reload and a new shared password', () async {
    expect((await login()).isSuccess, isTrue);
    expect(server.lastLogin!['personSessions'], isTrue);
    await service.setPortalPassword(target: PortalCredentialTarget.agency, companySlug: 'acme');
    final session = await reload();
    expect(session?.personId, 'u1');
    expect(session?.isCampaignTier, isFalse);
  });

  test('a product company person too', () async {
    await login(role: PartnerPortalRole.brandManager);
    expect((await reload(role: PartnerPortalRole.brandManager))?.personId, 'u1');
    expect(await reload(), isNull, reason: 'not on the agency portal');
  });

  test('stopped, or a new password of their own: out, and forgotten', () async {
    await login();
    server.active = false;
    expect(await reload(), isNull);
    server.active = true;
    expect(await reload(), isNull, reason: 'cleared, not hidden');

    await login();
    server.version = 2;
    expect(await reload(), isNull);
  });

  test('no answer about the person: the session stays', () async {
    await login();
    server
      ..offline = true
      ..active = false;
    expect((await reload())?.personId, 'u1');
  });

  test('one campaign: own link and company link open locked, another is refused', () async {
    server.eventId = 'E1';
    await login(link: 'E1');
    expect((await reload(link: 'E1'))?.shownEventId('E1'), 'E1');
    expect((await reload())?.shownEventId(null), 'E1');
    expect(await reload(link: 'E2'), isNull);
    expect((await reload())?.personId, 'u1', reason: 'the wrong link does not sign them out');

    final other = await login(link: 'E2');
    expect(other.isSuccess, isFalse);
    expect(other.errorMessageEn, contains('not on this campaign'));
  });

  test('all campaigns: a campaign link shows that one only, the company link all', () async {
    await login(link: 'E1');
    final here = await reload(link: 'E1');
    expect(here?.lockedEventId, isNull);
    expect(here?.shownEventId('E1'), 'E1');
    expect((await reload())?.shownEventId(null), isNull);
  });

  test('a campaign with its own user still needs that user', () async {
    await login();
    await service.setPortalPassword(target: PortalCredentialTarget.campaign, companySlug: 'acme', eventId: 'E1');
    expect(await reload(link: 'E1'), isNull);
    expect((await reload())?.personId, 'u1');
  });

  test('a shared user is as before, with nothing about a person', () async {
    final r = await service.authenticate(
      companySlug: 'acme',
      requiredRole: ops,
      username: 'ops_acme',
      password: server.shared.agencyPassword('acme'),
      rememberMe: true,
    );
    expect(r.session!.isPerson, isFalse);
    expect(r.session!.toJson().containsKey('personId'), isFalse);
    expect(r.session!.shownEventId('E1'), isNull);
    expect(await reload(), isNotNull);
    await service.setPortalPassword(target: PortalCredentialTarget.agency, companySlug: 'acme');
    expect(await reload(), isNull);
  });

  testWidgets('the sign-in page takes a mobile number', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [partnerPortalAuthServiceProvider.overrideWithValue(service)],
      child: MaterialApp(
        locale: const Locale('en'),
        home: PartnerPortalLoginScreen(companySlug: 'acme', requiredRole: ops, onAuthenticated: (_) {}),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining(RegExp('Mobile number or username|رقم الموبايل أو اسم المستخدم')), findsOneWidget);
    expect(find.text('نسيت كلمة السر'), findsOneWidget);
    expect(
      portalPasswordPage(Uri.parse('https://x.web.app/ops/acme?a=1')).toString(),
      'https://x.web.app/account/password?to=%2Fops%2Facme',
    );
    expect(find.text('لحسابات رقم الموبايل بس'), findsOneWidget);
    // A link that names the company in its query comes back to it too.
    expect(
      portalPasswordPage(Uri.parse('https://x.web.app/portal?company=512&a=1&event=E1')).queryParameters['to'],
      '/portal?company=512&event=E1',
    );
  });
}
