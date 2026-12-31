// TAG-324: one sign-in screen for the rep, companies and marketing, and the
// company switch. The rep's own session must stay as it was.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart' show themeModeProvider;
import 'package:al_mraay/features/app_account/domain/account_backend.dart';
import 'package:al_mraay/features/app_account/domain/account_controller.dart';
import 'package:al_mraay/features/app_account/domain/account_models.dart';
import 'package:al_mraay/features/app_account/domain/account_store.dart';
import 'package:al_mraay/features/app_account/presentation/app_root.dart';
import 'package:al_mraay/features/client_portal/domain/rep_access.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_home_page.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_sign_in_screen.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:al_mraay/features/app_account/presentation/account_frame.dart';
import 'package:al_mraay/features/app_account/presentation/marketing_frame.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart' as legacy show ThemeMode;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object?> _company(
  String slug, {
  String role = 'agency_ops',
  String access = 'ops',
}) => {
  'slug': slug,
  'name': 'شركة $slug',
  'logoUrl': '',
  'role': role,
  'access': access,
};

class _Storage extends Fake implements FirebaseStorage {}

class _Functions extends Fake implements FirebaseFunctions {}

/// Answers as functions/portal_session.js does, and writes down what happens
/// in which order.
class _Backend implements AccountBackend {
  final log = <String>[];
  List<Map<String, Object?>> companies = [_company('noor')];
  bool marketing = false;
  Object? startError;
  Object? callError;
  Object? uidError;
  bool wipeFails = false;
  Object? deleteError;
  bool deleteFinishes = true;
  String? _uid;
  String? token;
  final auth = MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(
      uid: 'person-1',
      customClaim: {'role': 'partner', 'companySlug': 'noor'},
    ),
  );
  final firestore = FakeFirebaseFirestore();

  int count(String what) => log.where((l) => l == what).length;

  Map<String, Object?> get _profile => {
    'ok': true,
    'personId': 'person-1',
    'name': 'سارة محمود',
    'kind': marketing ? 'marketing' : 'company',
    'companies': marketing ? const [] : companies,
  };

  @override
  Future<void> start() async {
    log.add('start');
    if (startError != null) throw AccountException.from(startError!);
  }

  @override
  Future<String?> uid() async => uidError == null ? _uid : throw uidError!;

  @override
  Future<String?> sessionCompany() async =>
      token?.startsWith('open:') ?? false ? token!.substring(5) : null;

  @override
  Future<Map<dynamic, dynamic>> call(
    Map<String, Object?> data, {
    String to = 'portalSession',
  }) async {
    final action = data['action'];
    if (action == 'deleteSelf') {
      log.add('$to deleteSelf');
      if (deleteError != null) throw AccountException.from(deleteError!);
      if (data['password'] != 'pass-word') {
        throw AccountException.reason('bad_login');
      }
      return {'ok': true, 'finished': deleteFinishes};
    }
    log.add(action == 'open' ? 'open ${data['companySlug']}' : '$action');
    if (callError != null) throw AccountException.from(callError!);
    if (action == 'login') {
      if (data['phone'] != '01000000002' || data['password'] != 'pass-word') {
        throw AccountException.reason('bad_login');
      }
      return {..._profile, 'customToken': 'person'};
    }
    if (action == 'companies') return _profile;
    if (marketing) return {'ok': true, 'customToken': 'open:'};
    final c = companies.where((c) => c['slug'] == data['companySlug']);
    if (c.isEmpty) throw AccountException.reason('company_not_allowed');
    return {
      'ok': true,
      'role': c.single['role'],
      'access': c.single['access'],
      'eventId': ?c.single['eventId'],
      'customToken': 'open:${data['companySlug']}',
    };
  }

  @override
  Future<void> signIn(String customToken) async {
    log.add('signIn $customToken');
    token = customToken;
    _uid = 'person-1';
  }

  @override
  Future<void> signOut() async {
    log.add('signOut');
    _uid = token = null;
  }

  @override
  Future<void> wipe() async {
    log.add('wipe');
    if (wipeFails) throw StateError('still in use');
  }

  @override
  List<Override> get overrides => [
    firebaseAuthProvider.overrideWithValue(auth),
    firestoreProvider.overrideWithValue(firestore),
    firebaseFunctionsProvider.overrideWithValue(_Functions()),
    firebaseStorageProvider.overrideWithValue(_Storage()),
    // Tells when the providers of a company are gone.
    _alive.overrideWith((ref) {
      log.add('screens on');
      ref.onDispose(() => log.add('screens off'));
      return 0;
    }),
  ];
}

final _alive = Provider<int>((_) => 0);

final _repAuth = MockFirebaseAuth(
  signedIn: true,
  mockUser: MockUser(isAnonymous: true, uid: 'rep-1'),
);

Finder _key(String id) => find.byKey(ValueKey(id));
Finder _field(String id) =>
    find.descendant(of: _key(id), matching: find.byType(TextField));
Finder _choice(AccountChoice c) => _key(E2eIds.accountChoice(c.name));

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _loadFonts() async {
  Future<void> load(String name, String path) => (FontLoader(
    name,
  )..addFont(File(path).readAsBytes().then(ByteData.sublistView))).load();
  for (final f in [
    'Cairo',
    'Cairo_regular',
    'Cairo_500',
    'Cairo_600',
    'Cairo_700',
  ]) {
    await load(f, 'assets/fonts/cairo/Cairo-Variable.ttf');
  }
  await load(
    'MaterialIcons',
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
}

Future<Object?> _repServer(String name, Map<String, Object?> data) async {
  const branch = {
    'id': 'b1',
    'name': 'سموحة',
    'chainId': 'c1',
    'chainName': 'Fathalla Market',
  };
  if (name == 'repSignInDirectory') {
    return {
      'defaultChainId': 'c1',
      'chains': [
        {
          'chainId': 'c1',
          'nameEn': 'Fathalla Market',
          'branches': [
            {'id': 'b1', 'name': 'سموحة'},
          ],
        },
      ],
    };
  }
  return {
    'state': 'active',
    'branch': branch,
    'company': {'slug': 'acme', 'name': 'acme'},
    'companies': [
      {
        'slug': 'acme',
        'name': 'acme',
        'campaignIds': ['e1'],
      },
    ],
  };
}

/// Opens the whole app the way main_rep.dart does.
Future<AccountController> _open(
  WidgetTester t,
  _Backend backend, {
  String locale = 'ar',
  Size size = const Size(400, 900),
  double textScale = 1,
  Future<void>? phoneReads,
  bool agency = true,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final account = AccountController(
    agencyEnabled: agency,
    backend: backend,
    store: AccountStore(
      prefs: () async {
        await phoneReads;
        return SharedPreferences.getInstance();
      },
    ),
  );
  // A slow phone: main_rep.dart opens the app without waiting for it.
  phoneReads == null ? await account.load() : unawaited(account.load());
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        firebaseAuthProvider.overrideWithValue(_repAuth),
        localeProvider.overrideWith((ref) => Locale(locale)),
        accountControllerProvider.overrideWithValue(account),
        repAccessServiceProvider.overrideWithValue(
          RepAccessService(_repAuth, call: _repServer),
        ),
      ],
      child: AppRoot(
        rep: (_) => RepApp(
          home: RepHomePage(
            allowLink: false,
            repScreen: (entry, _) => Scaffold(body: Text('rep ${entry.slug}')),
          ),
        ),
        account: (home) => RepApp(
          home: Consumer(
            builder: (context, ref, _) {
              ref.watch(_alive);
              return home;
            },
          ),
        ),
      ),
    ),
  );
  await _settle(t);
  return account;
}

Future<void> _signIn(
  WidgetTester t, {
  AccountChoice choice = AccountChoice.agency,
  String password = 'pass-word',
}) async {
  await t.tap(_choice(choice));
  await _settle(t);
  await t.enterText(_field(E2eIds.accountPhone), '٠١٠٠٠٠٠٠٠٠٢');
  // English digits on the screen, whatever the keyboard.
  expect(find.text('01000000002'), findsOneWidget);
  await t.enterText(_field(E2eIds.accountPassword), password);
  await t.pump();
  await t.ensureVisible(_key(E2eIds.accountSubmit));
  await t.tap(_key(E2eIds.accountSubmit));
  await _settle(t);
}

Future<void> _menuSignOut(WidgetTester t) async {
  // The list of companies has its own small menu.
  final list = find.byIcon(Icons.person_outlined);
  await t.tap(list.evaluate().isEmpty ? _key(E2eIds.repMenu) : list);
  await _settle(t);
  await t.tap(find.text('تسجيل خروج'));
  await _settle(t);
}

/// The open company in the header. Its numbers can be changed, and it says so.
final _noor = find.text('شركة noor · تعديل');

/// «تبديل» in the menu of the open company.
Future<void> _switch(WidgetTester t) async {
  await t.tap(_key(E2eIds.repMenu));
  await _settle(t);
  // On a short phone the menu scrolls: the company's own lines come first.
  await t.ensureVisible(_key(E2eIds.repChangeCompany));
  await t.pump();
  await t.tap(_key(E2eIds.repChangeCompany));
  await _settle(t);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // TAG-353: flutter test runs without APP_ENV, exactly like the prod build.
  group('the production app has the rep sign-in alone', () {
    test('no account controller in production, one in dev', () {
      expect(repAppAccount(), isNull);
      expect(repAppAccount(enabled: true), isNotNull);
    });

    testWidgets('chain, branch and code only, and the code signs in', (
      t,
    ) async {
      final calls = <String>[];
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(400, 900);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthProvider.overrideWithValue(_repAuth),
            accountControllerProvider.overrideWithValue(repAppAccount()),
            repAccessServiceProvider.overrideWithValue(
              RepAccessService(
                _repAuth,
                call: (name, data) {
                  calls.add(name);
                  return _repServer(name, data);
                },
              ),
            ),
          ],
          child: AppRoot(
            rep: (_) => RepApp(
              home: RepHomePage(
                repScreen: (entry, _) =>
                    Scaffold(body: Text('rep ${entry.slug}')),
              ),
            ),
            account: (_) => throw StateError('no account pages here'),
          ),
        ),
      );
      await _settle(t);
      expect(find.byType(RepSignInScreen), findsOneWidget);
      expect(_key(E2eIds.repSignInCode), findsOneWidget);
      for (final c in AccountChoice.values) {
        expect(_choice(c), findsNothing);
      }
      await t.ensureVisible(_key(E2eIds.repSignInBranch));
      await t.tap(_key(E2eIds.repSignInBranch));
      await _settle(t);
      await t.tap(find.widgetWithText(ListTile, 'سموحة'));
      await _settle(t);
      await t.enterText(_field(E2eIds.repSignInCode), '48217350');
      await t.pump();
      await t.ensureVisible(_key(E2eIds.repSignInSubmit));
      await t.tap(_key(E2eIds.repSignInSubmit));
      await _settle(t);
      expect(find.text('rep acme'), findsOneWidget);
      expect(calls.toSet(), {'repSignInDirectory', 'repAccess'});
    });
  });

  group('the choices', () {
    testWidgets('the rep is the default, with the same fields', (t) async {
      final backend = _Backend();
      await _open(t, backend);
      expect(find.byType(RepSignInScreen), findsOneWidget);
      for (final c in AccountChoice.values) {
        expect(_choice(c), findsOneWidget);
      }
      expect(_key(E2eIds.repSignInCode), findsOneWidget);
      expect(_key(E2eIds.accountPhone), findsNothing);
      expect(backend.log, isEmpty, reason: 'nothing of accounts has started');
    });

    testWidgets('the rep still signs in from here', (t) async {
      final backend = _Backend();
      await _open(t, backend);
      await t.ensureVisible(_key(E2eIds.repSignInBranch));
      await t.tap(_key(E2eIds.repSignInBranch));
      await _settle(t);
      await t.tap(find.widgetWithText(ListTile, 'سموحة'));
      await _settle(t);
      await t.enterText(_field(E2eIds.repSignInCode), '48217350');
      await t.pump();
      await t.ensureVisible(_key(E2eIds.repSignInSubmit));
      await t.tap(_key(E2eIds.repSignInSubmit));
      await _settle(t);
      expect(find.text('rep acme'), findsOneWidget);
      expect(backend.log, isEmpty);
    });

    testWidgets('the choice is kept on the phone', (t) async {
      await _open(t, _Backend());
      await t.tap(_choice(AccountChoice.product));
      await _settle(t);
      expect(_key(E2eIds.accountPhone), findsOneWidget);
      await _open(t, _Backend());
      expect(_key(E2eIds.accountPhone), findsOneWidget);
      expect(find.byType(RepSignInScreen), findsNothing);
    });

    testWidgets('new account: a company is sent to its invitation', (t) async {
      await _open(t, _Backend());
      await t.tap(_choice(AccountChoice.agency));
      await _settle(t);
      await t.ensureVisible(_key(E2eIds.accountNew));
      await t.tap(_key(E2eIds.accountNew));
      await _settle(t);
      expect(find.textContaining('لينك الدعوة'), findsOneWidget);
    });
  });

  group('TAG-370: production, with no agency pages yet', () {
    test('people accounts on leaves the agency off', () {
      expect(repAppAccount(enabled: true)!.agencyEnabled, isFalse);
      expect(
        repAppAccount(enabled: true, agencyEnabled: true)!.agencyEnabled,
        isTrue,
      );
    });

    testWidgets('an agency account is sent to the web, and nothing opens', (
      t,
    ) async {
      final backend = _Backend();
      final account = await _open(t, backend, agency: false);
      await _signIn(t, choice: AccountChoice.product);
      expect(find.textContaining('ادخل من لينك الشركة'), findsOneWidget);
      expect(_key(E2eIds.accountOtherType), findsNothing);
      expect(account.stage, AccountStage.none);
      expect(backend.log, isNot(contains(startsWith('signIn'))));
      expect((await AccountStore().load()).profile, isNull);
    });

    testWidgets('both kinds: the product companies only, every time', (
      t,
    ) async {
      final backend = _Backend()
        ..companies = [
          _company('noor'),
          _company('p1', role: 'brand_manager', access: 'read'),
          _company('p2', role: 'brand_manager', access: 'read'),
        ];
      final account = await _open(t, backend, agency: false);
      await _signIn(t, choice: AccountChoice.product);
      List<String> slugs() => [
        for (final c in account.profile!.companies) c.slug,
      ];
      expect(slugs(), ['p1', 'p2']);
      expect(find.text('شركة p1'), findsOneWidget);
      expect(find.text('شركة noor'), findsNothing);
      await account.check(force: true);
      expect(slugs(), ['p1', 'p2']);
      final kept = (await AccountStore().load()).profile!;
      expect([for (final c in kept.companies) c.slug], ['p1', 'p2']);
    });

    testWidgets('left with agency companies only: out, with the reason', (
      t,
    ) async {
      final backend = _Backend()
        ..companies = [
          _company('p1', role: 'brand_manager', access: 'read'),
          _company('p2', role: 'brand_manager', access: 'read'),
        ];
      final account = await _open(t, backend, agency: false);
      await _signIn(t, choice: AccountChoice.product);
      backend.companies = [_company('p1')];
      // The list on the screen is older than the change.
      await account.openCompany(account.profile!.companies.first);
      await _settle(t);
      expect(backend.log, isNot(contains('signIn open:p1')));
      expect(account.stage, AccountStage.none);
      expect(account.profile, isNull);
      expect(find.textContaining('ادخل من لينك الشركة'), findsOneWidget);
    });

    testWidgets('an agency choice kept by an older build is the rep', (
      t,
    ) async {
      await AccountStore().save((
        choice: AccountChoice.agency,
        profile: null,
        openSlug: null,
        toWipe: null,
      ));
      final account = await _open(t, _Backend(), agency: false);
      expect(account.choice, AccountChoice.rep);
      expect(_key(E2eIds.accountPhone), findsNothing);
    });

    testWidgets('an agency account kept by an older build closes', (t) async {
      final backend = _Backend();
      await _open(t, backend);
      await _signIn(t);
      expect(_noor, findsOneWidget);
      final account = await _open(t, backend, agency: false);
      expect(_noor, findsNothing);
      expect(account.stage, AccountStage.none);
      expect(account.profile, isNull);
      expect(backend.log, containsAllInOrder(['wipe', 'signOut']));
    });
  });

  group('signing in', () {
    testWidgets('one company opens by itself, then opens again', (t) async {
      final backend = _Backend();
      await _open(t, backend);
      await _signIn(t);
      expect(_noor, findsOneWidget);
      // One company: nothing to change to, in the header or the menu.
      await t.tap(_key(E2eIds.repMenu));
      await _settle(t);
      expect(find.textContaining('سارة'), findsOneWidget);
      expect(_key(E2eIds.repSignOut), findsOneWidget);
      expect(_key(E2eIds.repChangeCompany), findsNothing);
      await t.binding.handlePopRoute();
      await _settle(t);
      expect(backend.log.take(5), [
        'start',
        'login',
        'signIn person',
        'open noor',
        'signIn open:noor',
      ]);
      // A new start shows the company without the sign-in screen.
      backend.log.clear();
      await _open(t, backend);
      expect(_noor, findsOneWidget);
      expect(backend.log, containsAllInOrder(['start', 'companies']));
      expect(backend.log, isNot(contains('wipe')));
    });

    testWidgets('a phone slow to read still opens the kept account', (t) async {
      final backend = _Backend();
      await _open(t, backend);
      await _signIn(t);
      final reads = Completer<void>();
      await _open(t, backend, phoneReads: reads.future);
      await t.pump(const Duration(seconds: 3));
      expect(find.byType(RepSignInScreen), findsOneWidget);
      // A tap meanwhile does not write over the kept account.
      await t.tap(_choice(AccountChoice.marketing));
      await _settle(t);
      reads.complete();
      await _settle(t);
      expect(_noor, findsOneWidget);
      expect((await AccountStore().load()).profile?.personId, 'person-1');
    });

    testWidgets('a phone slow to read leaves the rep alone', (t) async {
      final reads = Completer<void>();
      final backend = _Backend();
      await _open(t, backend, phoneReads: reads.future);
      await t.tap(_choice(AccountChoice.agency));
      await _settle(t);
      reads.complete();
      await _settle(t);
      expect(_field(E2eIds.accountPhone), findsOneWidget);
      expect((await AccountStore().load()).choice, AccountChoice.agency);
      expect(backend.log, isEmpty);
    });

    testWidgets('a start that breaks offers another try', (t) async {
      final backend = _Backend();
      await _open(t, backend);
      await _signIn(t);
      backend.uidError = StateError('plugin');
      await _open(t, backend);
      expect(_noor, findsNothing);
      backend.uidError = null;
      await t.tap(find.byType(FilledButton));
      await _settle(t);
      expect(_noor, findsOneWidget);
    });

    testWidgets('a wrong password tells nothing about the type', (t) async {
      await _open(t, _Backend());
      await _signIn(t, choice: AccountChoice.product, password: 'wrong-one');
      expect(find.text('الرقم أو كلمة السر غلط'), findsOneWidget);
      expect(_key(E2eIds.accountOtherType), findsNothing);
    });

    testWidgets('another type: named, then opened with no password', (t) async {
      final backend = _Backend();
      final account = await _open(t, backend);
      await _signIn(t, choice: AccountChoice.product);
      expect(find.text('الحساب ده تبع شركة الدعاية'), findsOneWidget);
      expect(backend.token, isNull, reason: 'not signed in yet');
      await t.ensureVisible(_key(E2eIds.accountOtherType));
      await t.tap(_key(E2eIds.accountOtherType));
      await _settle(t);
      expect(_noor, findsOneWidget);
      expect(account.choice, AccountChoice.agency);
      expect(backend.count('login'), 1);
    });

    testWidgets('changing the choice by hand forgets the answer', (t) async {
      final backend = _Backend();
      await _open(t, backend);
      await _signIn(t, choice: AccountChoice.product);
      await t.tap(_choice(AccountChoice.marketing));
      await _settle(t);
      expect(_key(E2eIds.accountOtherType), findsNothing);
      expect(backend.token, isNull);
    });

    testWidgets('marketing opens with no company', (t) async {
      final backend = _Backend()..marketing = true;
      final account = await _open(t, backend);
      await _signIn(t, choice: AccountChoice.marketing);
      expect(account.open!.choice, AccountChoice.marketing);
      expect(find.byType(MarketingFrame), findsOneWidget);
    });

    testWidgets('no network says so', (t) async {
      final backend = _Backend()
        ..callError = FirebaseFunctionsException(
          message: 'UNAVAILABLE',
          code: 'unavailable',
        );
      await _open(t, backend);
      await _signIn(t);
      expect(find.text('لا يوجد اتصال'), findsOneWidget);
    });

    test('what the server says becomes one problem', () {
      AccountProblem of(String code, [Object? details]) =>
          AccountException.from(
            FirebaseFunctionsException(
              message: '',
              code: code,
              details: details,
            ),
          ).problem;
      expect(of('unavailable', {'reason': 'busy', 'retryAfterSec': 5}), AccountProblem.noAnswer);
      expect(
        of('resource-exhausted', {'retryAfterSec': 90}),
        AccountProblem.tooManyTries,
      );
      expect(of('unauthenticated'), AccountProblem.device);
      expect(
        of('permission-denied', {'reason': 'account_not_allowed'}),
        AccountProblem.ended,
      );
      expect(of('internal'), AccountProblem.noAnswer);
      expect(
        AccountException.reason('person_pending').problem,
        AccountProblem.pending,
      );
    });
  });

  group('two companies', () {
    late _Backend backend;
    setUp(
      () =>
          backend = _Backend()
            ..companies = [_company('noor'), _company('wadi', access: 'read')],
    );

    Future<AccountController> opened(WidgetTester t) async {
      final account = await _open(t, backend);
      await _signIn(t);
      expect(find.text('أهلاً سارة'), findsOneWidget);
      await t.tap(_key(E2eIds.accountCompany('noor')));
      await _settle(t);
      expect(account.open!.company!.slug, 'noor');
      backend.log.clear();
      return account;
    }

    testWidgets('screens close, then the wipe, then the new sign-in', (
      t,
    ) async {
      final account = await opened(t);
      SharedPreferences.setMockInitialValues({
        ...{
          for (final k in (await SharedPreferences.getInstance()).getKeys())
            k: (await SharedPreferences.getInstance()).get(k)!,
        },
        PortalBranchFilterStore.keyFor('noor'): '{}',
        PortalBranchFilterStore.keyFor('wadi'): '{}',
      });
      await _switch(t);
      await t.tap(_key(E2eIds.accountCompany('wadi')));
      await _settle(t);
      expect(account.open!.company!.slug, 'wadi');
      final order = [
        for (final l in backend.log)
          if (l != 'screens on') l,
      ];
      // The first "off" is of the open company, the second of the list.
      expect(order, [
        'screens off',
        'open wadi',
        'wipe',
        'signIn open:wadi',
        'screens off',
      ]);
      expect(find.text('شركة wadi'), findsOneWidget);
      final kept = (await SharedPreferences.getInstance()).getKeys();
      expect(kept, isNot(contains(PortalBranchFilterStore.keyFor('noor'))));
      expect(kept, contains(PortalBranchFilterStore.keyFor('wadi')));
    });

    testWidgets('a wipe that fails lets no company in', (t) async {
      final account = await opened(t);
      backend.wipeFails = true;
      await _switch(t);
      await t.tap(_key(E2eIds.accountCompany('wadi')));
      await _settle(t);
      expect(account.open, isNull);
      expect(account.error!.problem, AccountProblem.notWiped);
      expect(backend.log, isNot(contains('signIn open:wadi')));
      expect(find.textContaining('لسه على الموبايل'), findsOneWidget);
      // Not after a new start either.
      backend.log.clear();
      final again = await _open(t, backend);
      unawaited(again.openCompany(again.profile!.company('wadi')!));
      await _settle(t);
      expect(again.open, isNull);
      expect(backend.log, isNot(contains('signIn open:wadi')));
      backend.wipeFails = false;
      unawaited(again.openCompany(again.profile!.company('wadi')!));
      await _settle(t);
      expect(again.open!.company!.slug, 'wadi');
    });

    testWidgets('a wipe that fails also blocks the next person', (t) async {
      final account = await opened(t);
      backend.wipeFails = true;
      await _menuSignOut(t);
      expect(account.stage, AccountStage.none);
      backend.companies = [_company('hilal')];
      await _signIn(t);
      expect(account.open, isNull);
      expect(backend.log, isNot(contains('signIn open:hilal')));
    });

    testWidgets('back from the list asks the server nothing', (t) async {
      final account = await opened(t);
      await _switch(t);
      backend.callError = StateError('no network');
      await t.tap(find.byType(BackButton));
      await _settle(t);
      expect(account.open!.company!.slug, 'noor');
      expect(backend.log, isNot(contains('wipe')));
    });

    testWidgets('changes that were not saved are asked about', (t) async {
      final account = await opened(t);
      account.unsaved.value = true;
      await _switch(t);
      await t.tap(find.text('كمّل تعديل'));
      await _settle(t);
      expect(account.open, isNotNull);
      await _switch(t);
      await t.tap(find.text('تجاهل'));
      await _settle(t);
      expect(account.stage, AccountStage.choosing);
    });
  });

  group('the session', () {
    testWidgets('a stopped account goes out with a message', (t) async {
      final backend = _Backend();
      final account = await _open(t, backend);
      await _signIn(t);
      backend.callError = AccountException.reason('person_stopped');
      unawaited(account.check(force: true));
      await _settle(t);
      expect(find.text('الحساب ده موقوف. كلّم تسهيل'), findsOneWidget);
      expect(backend.log, containsAllInOrder(['wipe', 'signOut']));
    });

    testWidgets('no answer keeps it open and says "no connection"', (t) async {
      final backend = _Backend();
      final account = await _open(t, backend);
      await _signIn(t);
      backend.callError = FirebaseFunctionsException(
        message: 'UNAVAILABLE',
        code: 'unavailable',
      );
      unawaited(account.check(force: true));
      await _settle(t);
      expect(_noor, findsOneWidget);
      expect(find.text('لا يوجد اتصال'), findsOneWidget);
      backend.callError = null;
      await t.tap(find.text('حاول تاني'));
      await _settle(t);
      expect(find.text('لا يوجد اتصال'), findsNothing);
    });

    testWidgets('a company taken away closes', (t) async {
      final backend = _Backend();
      final account = await _open(t, backend);
      await _signIn(t);
      backend.companies = [_company('wadi'), _company('hilal')];
      unawaited(account.check(force: true));
      await _settle(t);
      expect(account.open, isNull);
      expect(find.text('الشركة دي مابقتش على حسابك'), findsOneWidget);
      expect(_key(E2eIds.accountCompany('noor')), findsNothing);
    });

    testWidgets('a changed access gets a new token', (t) async {
      final backend = _Backend();
      final account = await _open(t, backend);
      await _signIn(t);
      backend
        ..log.clear()
        ..companies = [_company('noor', access: 'read')];
      unawaited(account.check(force: true));
      await _settle(t);
      expect(account.open!.company!.canEdit, isFalse);
      expect(backend.log, contains('signIn open:noor'));
    });

    testWidgets('a person moved to one campaign gets a new token', (t) async {
      final backend = _Backend();
      final account = await _open(t, backend);
      await _signIn(t);
      backend
        ..log.clear()
        ..companies = [
          {..._company('noor'), 'eventId': 'e9'},
        ];
      unawaited(account.check(force: true));
      await _settle(t);
      expect(account.open!.company!.eventId, 'e9');
      expect(backend.log, containsAllInOrder(['wipe', 'signIn open:noor']));
    });

    testWidgets('a session the phone lost goes to the sign-in', (t) async {
      final backend = _Backend();
      await _open(t, backend);
      await _signIn(t);
      backend._uid = null;
      await _open(t, backend);
      expect(find.textContaining('الدخول انتهى'), findsOneWidget);
    });
  });

  group('two sessions side by side', () {
    testWidgets('the account runs on its own Firebase, the rep on theirs', (
      t,
    ) async {
      final backend = _Backend();
      await _open(t, backend);
      ProviderContainer container(Type of) =>
          ProviderScope.containerOf(t.element(find.byType(of)));
      expect(
        container(RepSignInScreen).read(firebaseAuthProvider),
        same(_repAuth),
      );
      await _signIn(t);
      final inside = ProviderScope.containerOf(t.element(_noor));
      expect(inside.read(firebaseAuthProvider), same(backend.auth));
      expect(inside.read(firestoreProvider), same(backend.firestore));
      // A provider that only watches an overridden one follows it too.
      inside.listen(authClaimsProvider, (_, _) {});
      await _settle(t);
      expect(inside.read(authClaimsProvider).value!.role, 'partner');
      expect(inside.read(isAdminProvider), isFalse);
      // A window opens above the page, still on the account's Firebase.
      final page = t.element(_noor);
      unawaited(
        showDialog<void>(
          context: page,
          builder: (_) => const Dialog(child: Text('window')),
        ),
      );
      await _settle(t);
      expect(
        ProviderScope.containerOf(
          t.element(find.text('window')),
        ).read(firebaseAuthProvider),
        same(backend.auth),
      );
      Navigator.of(t.element(find.text('window'))).pop();
      await _settle(t);

      await _menuSignOut(t);
      expect(_repAuth.currentUser!.uid, 'rep-1');
      await t.tap(_choice(AccountChoice.rep));
      await _settle(t);
      expect(
        container(RepSignInScreen).read(firebaseAuthProvider),
        same(_repAuth),
      );
    });

    testWidgets('the language picked inside stays after the sign-out', (
      t,
    ) async {
      await _open(t, _Backend());
      await _signIn(t);
      ProviderScope.containerOf(
        t.element(_noor),
      ).read(localeProvider.notifier).state = const Locale(
        'en',
      );
      await _settle(t);
      await t.tap(_key(E2eIds.repMenu));
      await _settle(t);
      await t.tap(find.text('Sign out'));
      await _settle(t);
      expect(find.text('Ad agency'), findsOneWidget);
    });

    test('nothing the account screens reach takes the rep\'s Firebase', () {
      final directive = RegExp(
        r'''^(?:import|export|part)\s+['"]([^'"]+)['"]''',
        multiLine: true,
      );
      final direct = RegExp(
        r'\bscoped(Auth|AppCheck|Firestore|Storage|Functions)\(|'
        r'\bFirebaseScope\.|'
        r'\bFirebase(Auth|Firestore|Storage|Functions|AppCheck)\.instance\b',
      );
      const own = 'lib/features/app_account';
      final files = {
        '$own/presentation/account_screens.dart',
        '$own/presentation/account_home_page.dart',
        '$own/domain/account_backend.dart',
      };
      // Where the calls are defined, with the providers the account overrides.
      const defined = {
        'lib/core/services/firebase_scope.dart',
        'lib/core/services/firebase_service.dart',
        // Starts App Check for the app it is given.
        'lib/core/services/app_check_bootstrap.dart',
      };
      // Texts only, but its imports for two enums lead to half of the rep app.
      const texts = 'lib/core/localization/app_strings.dart';
      final queue = [...files];
      while (queue.isNotEmpty) {
        final file = queue.removeLast();
        if (defined.contains(file) || file == texts) continue;
        for (final m in directive.allMatches(File(file).readAsStringSync())) {
          final uri = m[1]!;
          if (!uri.startsWith('package:al_mraay/') && uri.contains(':')) {
            continue;
          }
          final path = uri.startsWith('package:al_mraay/')
              ? 'lib/${uri.substring('package:al_mraay/'.length)}'
              : 'lib${Uri.parse(file.substring(3)).resolve(uri).path}';
          if (files.add(path)) queue.add(path);
        }
      }
      expect([
        for (final f in files.difference(defined))
          if (direct.hasMatch(
            File(f).readAsStringSync().replaceAll(
              RegExp(r'^\s*//.*$', multiLine: true),
              '',
            ),
          ))
            f,
      ], isEmpty);
    });
  });

  group('TAG-328: the own account', () {
    Future<void> openDelete(WidgetTester t) async {
      await t.tap(_key(E2eIds.repMenu));
      await _settle(t);
      await t.tap(find.text('حذف الحساب'));
      await _settle(t);
    }

    Future<void> confirm(WidgetTester t, String password) async {
      await t.enterText(_field(E2eIds.accountDeletePassword), password);
      await t.pump();
      await t.tap(_key(E2eIds.accountDeleteConfirm));
      await _settle(t);
    }

    testWidgets('deleted with the password, and only this account closes', (
      t,
    ) async {
      SharedPreferences.setMockInitialValues({'rep_kept': 'as it was'});
      final prefs = await SharedPreferences.getInstance();
      final backend = _Backend();
      final account = await _open(t, backend);
      await _signIn(t);
      await openDelete(t);
      final yes = find.descendant(
        of: _key(E2eIds.accountDeleteConfirm),
        matching: find.byType(Text),
      );
      expect(yes, findsOneWidget);
      expect(
        t.widget<TextButton>(_key(E2eIds.accountDeleteConfirm)).onPressed,
        isNull,
      );
      await t.tap(find.text('إلغاء'));
      await _settle(t);
      expect(account.stage, AccountStage.open);
      expect(backend.count('portalJoin deleteSelf'), 0);

      await openDelete(t);
      await confirm(t, 'wrong');
      expect(find.text('كلمة السر غلط'), findsOneWidget);
      expect(account.stage, AccountStage.open);
      await confirm(t, 'pass-word');
      expect(account.stage, AccountStage.none);
      expect(find.text('الحساب اتمسح'), findsOneWidget);
      expect(
        backend.log,
        containsAllInOrder(['portalJoin deleteSelf', 'wipe', 'signOut']),
      );
      expect(_repAuth.currentUser!.uid, 'rep-1');
      // Nothing opens again, and the message goes with the next step.
      await t.tap(_choice(AccountChoice.product));
      await _settle(t);
      expect(find.text('الحساب اتمسح'), findsNothing);
      final again = await _open(t, _Backend());
      expect(again.stage, AccountStage.none);
      // What the rep keeps on this phone, waiting receipts included.
      expect(prefs.getString('rep_kept'), 'as it was');
    });

    testWidgets('no network keeps the account; half a deletion closes it', (
      t,
    ) async {
      final backend = _Backend()
        ..deleteError = FirebaseFunctionsException(
          code: 'unavailable',
          message: 'UNAVAILABLE',
        );
      final account = await _open(t, backend);
      await _signIn(t);
      await openDelete(t);
      await confirm(t, 'pass-word');
      expect(account.stage, AccountStage.open);
      expect(_key(E2eIds.accountDeleteConfirm), findsOneWidget);
      backend
        ..deleteError = null
        ..deleteFinishes = false;
      await confirm(t, 'pass-word');
      expect(account.stage, AccountStage.none);
      expect(find.textContaining('الحساب اتقفل'), findsOneWidget);
    });

    testWidgets('an account stopped meanwhile goes out with its reason', (
      t,
    ) async {
      final backend = _Backend()
        ..deleteError = AccountException.reason('account_stopped');
      final account = await _open(t, backend);
      await _signIn(t);
      await openDelete(t);
      await confirm(t, 'pass-word');
      expect(account.stage, AccountStage.none);
      expect(find.text('الحساب ده موقوف. كلّم تسهيل'), findsOneWidget);
      expect(find.text('الحساب اتمسح'), findsNothing);
    });

    testWidgets('a forgotten password opens the web page', (t) async {
      final links = <Object?>[];
      var opens = true;
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        links.add((call.arguments as Map)['url']);
        return opens;
      });
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final backend = _Backend();
      await _open(t, backend);
      await t.tap(_choice(AccountChoice.agency));
      await _settle(t);
      await t.tap(_key(E2eIds.accountForgot));
      await _settle(t);
      expect(links.single, endsWith('.web.app/account/password'));
      expect(find.textContaining('في المتصفح'), findsNothing);
      opens = false;
      await t.tap(_key(E2eIds.accountForgot));
      await _settle(t);
      expect(find.textContaining('/account/password في المتصفح'), findsOne);
      expect(backend.log, isEmpty, reason: 'no sign-in in the app');
    });
  });

  for (final locale in ['ar', 'en', 'hi']) {
    testWidgets('fits a 320 phone with large text ($locale)', (t) async {
      final backend = _Backend()
        ..companies = [
          _company('noor'),
          {
            ..._company('wadi', access: 'read'),
            'name': 'شركة الوادي للصناعات الغذائية والتوزيع',
          },
        ];
      await _open(
        t,
        backend,
        locale: locale,
        size: const Size(320, 640),
        textScale: 1.3,
      );
      expect(t.takeException(), isNull);
      for (final b in t.widgetList<Text>(
        find.descendant(
          of: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          matching: find.byType(Text),
        ),
      )) {
        expect(b.data!.split(' ').length, lessThanOrEqualTo(2), reason: b.data);
      }
      await _signIn(t);
      expect(t.takeException(), isNull);
      for (final slug in ['wadi', 'noor']) {
        await t.ensureVisible(_key(E2eIds.accountCompany(slug)));
        await t.pump();
        await t.tap(_key(E2eIds.accountCompany(slug)));
        await _settle(t);
        expect(t.takeException(), isNull);
        await _switch(t);
      }
    });
  }

  // Last: the real font stays loaded for every test after it.
  for (final locale in ['ar', 'en', 'hi']) {
    testWidgets('TAG-370: three choices that fit a 320 phone ($locale)', (
      t,
    ) async {
      await t.runAsync(_loadFonts);
      await _open(
        t,
        _Backend(),
        agency: false,
        locale: locale,
        size: const Size(320, 640),
        textScale: 1.3,
      );
      expect(_choice(AccountChoice.agency), findsNothing);
      final rep = t.getRect(_choice(AccountChoice.rep));
      final product = t.getRect(_choice(AccountChoice.product));
      final marketing = t.getRect(_choice(AccountChoice.marketing));
      expect(product.top, marketing.top);
      expect(product.top, greaterThan(rep.bottom));
      expect(rep.width, greaterThan(product.width * 2));
      expect(t.takeException(), isNull);
    });
  }

  // Pictures of the pages: TAG324_SHOTS=<folder> flutter test ... --name pictures
  final shots = Platform.environment['TAG324_SHOTS'];
  testWidgets('pictures', skip: shots == null, (t) async {
    await t.runAsync(_loadFonts);
    Future<void> shot(String name) async {
      await t.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e);
        }
      });
      await _settle(t);
      await t.runAsync(() async {
        final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image = await layer.toImage(
          Offset.zero & t.view.physicalSize,
          pixelRatio: 2,
        );
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    for (final (locale, size, scale) in [
      ('ar', const Size(360, 780), 1.0),
      ('en', const Size(320, 780), 1.3),
      ('hi', const Size(320, 780), 1.3),
    ]) {
      SharedPreferences.setMockInitialValues({});
      final backend = _Backend()
        ..companies = [
          {..._company('noor'), 'name': 'شركة النور'},
          {..._company('wadi', access: 'read'), 'name': 'شركة الوادي'},
        ];
      final account = await _open(
        t,
        backend,
        locale: locale,
        size: size,
        textScale: scale,
      );
      await shot('$locale-1-rep');
      await _signIn(t, choice: AccountChoice.product);
      await shot('$locale-2-other-type');
      await _signIn(t);
      await shot('$locale-3-companies');
      await t.tap(_key(E2eIds.accountCompany('noor')));
      await _settle(t);
      await shot('$locale-4-open');
      await t.tap(_key(E2eIds.repMenu));
      await _settle(t);
      await shot('$locale-4-menu');
      await t.tap(find.byIcon(Icons.delete_outlined));
      await _settle(t);
      await shot('$locale-4-delete');
      await t.tap(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextButton),
            )
            .first,
      );
      await _settle(t);
      if (locale == 'ar') {
        ProviderScope.containerOf(
          t.element(find.byType(AccountFrame)),
        ).read(themeModeProvider.notifier).state = legacy.ThemeMode.dark;
        await _settle(t);
        await shot('ar-5-open-dark');
        unawaited(account.signOut());
        await _settle(t);
        await shot('ar-6-form-dark');
      }
    }
  });

  test('a kept account that cannot be read opens nothing old', () async {
    SharedPreferences.setMockInitialValues({AccountStore.key: '{oops'});
    final saved = await AccountStore().load();
    expect(saved.profile, isNull);
    expect(saved.toWipe, '');
  });
}
