// TAG-395: «حسابي» of branch marketing: their own number, email and password.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:al_mraay/core/design/tokens.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart' show themeModeProvider;
import 'package:al_mraay/features/app_account/domain/account_backend.dart';
import 'package:al_mraay/features/app_account/domain/account_controller.dart';
import 'package:al_mraay/features/app_account/domain/account_models.dart';
import 'package:al_mraay/features/app_account/domain/marketing_account.dart';
import 'package:al_mraay/features/app_account/domain/marketing_join.dart';
import 'package:al_mraay/features/app_account/domain/marketing_store.dart';
import 'package:al_mraay/features/app_account/presentation/app_root.dart';
import 'package:al_mraay/features/app_account/presentation/marketing_account_page.dart';
import 'package:al_mraay/features/app_account/presentation/marketing_account_sheets.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart' as legacy show ThemeMode;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoFirestore extends Fake implements FirebaseFirestore {}

class _NoStorage extends Fake implements FirebaseStorage {}

class _NoFunctions extends Fake implements FirebaseFunctions {}

const _phone = '+201000000000';
const _fresh = '+201155555555';
const _password = 'sirr-kbeer-9';

/// Answers as functions/portal_session.js and functions/portal_self.js do.
class _Backend implements AccountBackend {
  final asked = <Map<String, Object?>>[];

  /// By action: an answer to give in place of the right one, or an error.
  final answers = <String, Object>{};
  Completer<void>? hold;
  bool signInFails = false;
  bool manager = true;
  String email = '';
  String phone = _phone;
  String? session;
  _Codes codes = _Codes();

  List<Object?> get actions => [for (final a in asked) a['action']];

  Map<String, Object?> get _profile => {
    'ok': true,
    'personId': 'person-1',
    'name': 'أحمد محمود',
    'kind': 'marketing',
    'companies': const <Object>[],
  };

  @override
  Future<void> start() async {}
  @override
  Future<String?> uid() async => session == null ? null : 'person-1';
  @override
  Future<String?> sessionCompany() async => null;

  @override
  Future<Map<dynamic, dynamic>> call(
    Map<String, Object?> data, {
    String to = 'portalSession',
  }) async {
    final action = data['action']! as String;
    if (to == 'portalJoin') asked.add(data);
    if (to == 'portalJoin' && action != 'me') await hold?.future;
    final set = answers[action];
    if (set is String) throw AccountException.reason(set);
    if (set != null) throw AccountException.from(set);
    switch (action) {
      case 'login':
        return {..._profile, 'customToken': 'person'};
      case 'companies':
        return _profile;
      case 'open':
        return {'ok': true, 'customToken': 'marketing'};
      case 'me':
        return {
          'ok': true,
          'name': 'أحمد محمود',
          'phone': phone,
          'email': email,
          'manager': manager,
        };
      case 'changeEmail':
        return {'ok': true, 'email': email = data['email']! as String};
      case 'changePassword':
        return {'ok': true, 'customToken': 'after-password'};
      case 'changePhoneCheck':
        return {'ok': true};
      case 'changePhone':
        return {
          'ok': true,
          'phone': phone = _fresh,
          'customToken': 'after-phone',
        };
    }
    throw StateError(action);
  }

  @override
  Future<void> signIn(String customToken) async {
    if (signInFails) throw const AccountException(AccountProblem.offline);
    session = customToken;
  }

  @override
  Future<void> signOut() async => session = null;
  @override
  Future<void> wipe() async {}

  @override
  List<Override> get overrides => [
    firebaseAuthProvider.overrideWithValue(
      MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'person-1')),
    ),
    firestoreProvider.overrideWithValue(_NoFirestore()),
    firebaseStorageProvider.overrideWithValue(_NoStorage()),
    firebaseFunctionsProvider.overrideWithValue(_NoFunctions()),
    newPhoneBackendProvider.overrideWithValue(codes),
    marketingCallProvider.overrideWithValue(
      (_) async => {
        'branches': [
          {
            'id': 'b1',
            'name': 'فرع سموحة',
            'chainId': 'c1',
            'chainName': 'Fathalla',
          },
        ],
        'campaigns': const <Object>[],
      },
    ),
  ];
}

class _Codes implements NewPhoneBackend {
  final log = <String>[];
  Object? codeError, confirmError;
  bool bySelf = false;
  VoidCallback? late;

  @override
  Future<bool> sendCode(
    String phone, {
    required VoidCallback onConfirmed,
  }) async {
    log.add('code $phone');
    late = onConfirmed;
    if (codeError != null) throw codeError!;
    return bySelf;
  }

  @override
  Future<void> confirm(String code) async {
    log.add('confirm $code');
    if (confirmError != null) throw confirmError!;
  }

  @override
  Future<String> idToken() async => 'proof';
  @override
  Future<void> signOut() async => log.add('signOut');
}

final _repAuth = MockFirebaseAuth(
  signedIn: true,
  mockUser: MockUser(isAnonymous: true, uid: 'rep-1'),
);

Finder _key(String id) => find.byKey(ValueKey(id));
Finder _field(String name) => find.descendant(
  of: _key(E2eIds.accountField(name)),
  matching: find.byType(TextField),
);
Finder _row(String name) => _key(E2eIds.accountRow(name));
Finder _inRow(String name, String text) =>
    find.descendant(of: _row(name), matching: find.textContaining(text));

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await _settle(t);
}

Future<void> _save(WidgetTester t) => _tap(t, _key(E2eIds.accountSave));

/// Signs in and opens «حسابي» from the menu.
Future<AccountController> _open(
  WidgetTester t,
  _Backend backend, {
  _Codes? codes,
  String locale = 'ar',
  Size size = const Size(400, 900),
  double textScale = 1,
  bool dark = false,
  bool page = true,
}) async {
  // Nothing kept from an account opened before in the same test.
  SharedPreferences.setMockInitialValues({});
  if (codes != null) backend.codes = codes;
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final account = AccountController(backend: backend);
  await account.load();
  account.choose(AccountChoice.marketing);
  await account.signIn(_phone, _password);
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        firebaseAuthProvider.overrideWithValue(_repAuth),
        localeProvider.overrideWith((ref) => Locale(locale)),
        themeModeProvider.overrideWith(
          (ref) => dark ? legacy.ThemeMode.dark : legacy.ThemeMode.light,
        ),
        accountControllerProvider.overrideWithValue(account),
      ],
      child: AppRoot(
        rep: (_) => const RepApp(home: Scaffold(body: Text('the rep app'))),
        account: (home) => RepApp(home: home),
      ),
    ),
  );
  await _settle(t);
  await _tap(t, _key(E2eIds.repMenu));
  if (page) await _tap(t, _key(E2eIds.accountMine));
  return account;
}

Future<void> _password2(WidgetTester t, String now, String next) async {
  await t.enterText(_field('password'), now);
  await t.enterText(_field('new-password'), next);
  await _save(t);
}

Future<void> _toCode(WidgetTester t, {String phone = '٠١١٥٥٥٥٥٥٥٥'}) async {
  if (find.byType(ChangePhoneSheet).evaluate().isEmpty) {
    await _tap(t, _row('phone'));
  }
  await t.enterText(_field('phone'), phone);
  await t.enterText(_field('password'), _password);
  await _save(t);
}

Future<void> _code(WidgetTester t, [String code = '123456']) async {
  await t.enterText(_field('code'), code);
  await _save(t);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('«حسابي» is the first line of the menu', (t) async {
    await _open(t, _Backend(), page: false);
    final mine = t.getTopLeft(_key(E2eIds.accountMine)).dy;
    for (final id in [E2eIds.repSignOut, E2eIds.accountDelete]) {
      expect(mine, lessThan(t.getTopLeft(_key(id)).dy));
    }
  });

  testWidgets('shows who the person is; name, kind and branch have no edit', (
    t,
  ) async {
    final backend = _Backend()..email = 'a@b.co';
    await _open(t, backend);
    expect(find.text('أحمد محمود'), findsOneWidget);
    expect(find.text('مدير تسويق الفرع'), findsOneWidget);
    expect(_inRow('phone', '010 0000 0000'), findsOneWidget);
    expect(_inRow('email', 'a@b.co'), findsOneWidget);
    expect(_inRow('branch', 'فرع سموحة'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNWidgets(3));
    expect(backend.actions, ['me']);

    await _open(t, _Backend()..manager = false);
    expect(find.text('موظف تسويق الفرع'), findsOneWidget);
    expect(_inRow('email', 'مش مكتوب'), findsOneWidget);
  });

  testWidgets('no answer: says so, and asks again', (t) async {
    final backend = _Backend()
      ..answers['me'] = const AccountException(AccountProblem.offline);
    await _open(t, backend);
    expect(find.text('لا يوجد اتصال'), findsOneWidget);
    backend.answers.clear();
    await _tap(t, find.text('حاول تاني'));
    expect(_row('phone'), findsOneWidget);
  });

  group('password', () {
    testWidgets('changed: this session goes on, the rep stays', (t) async {
      final backend = _Backend();
      final account = await _open(t, backend);
      await _tap(t, _row('password'));
      await _password2(t, _password, 'gdeeda-tamam-1');
      expect(backend.asked.last, {
        'action': 'changePassword',
        'password': _password,
        'newPassword': 'gdeeda-tamam-1',
      });
      expect(backend.session, 'after-password');
      expect(account.stage, AccountStage.open);
      expect(find.byType(ChangePasswordSheet), findsNothing);
      expect(find.text('كلمة السر اتغيرت'), findsOneWidget);
      expect(_repAuth.currentUser?.uid, 'rep-1');
    });

    testWidgets('what is wrong is said under its field', (t) async {
      final backend = _Backend();
      await _open(t, backend);
      await _tap(t, _row('password'));
      for (final (now, next, said) in [
        ('', 'gdeeda-tamam-1', 'كلمة السر غلط'),
        (_password, '123', '8 حروف على الأقل.'),
        (_password, '1234567890', 'لازم يكون فيها حروف'),
        (_password, 'x01000000000', 'ما تكتبش رقم موبايلك'),
      ]) {
        await _password2(t, now, next);
        expect(find.textContaining(said), findsOneWidget, reason: said);
      }
      expect(backend.actions, ['me'], reason: 'nothing was asked');
      for (final (answer, said) in [
        ('bad_login', 'كلمة السر غلط'),
        ('weak_password', 'اختار كلمة سر أقوى.'),
      ]) {
        backend.answers['changePassword'] = answer;
        await _password2(t, _password, 'gdeeda-tamam-1');
        expect(find.text(said), findsOneWidget);
      }
      expect(backend.session, 'marketing');
    });

    testWidgets('the session was over: back to the sign-in', (t) async {
      final backend = _Backend();
      final account = await _open(t, backend);
      await _tap(t, _row('password'));
      backend.answers['changePassword'] = 'session_ended';
      await _password2(t, _password, 'gdeeda-tamam-1');
      expect(account.stage, AccountStage.none);
      expect(account.error?.problem, AccountProblem.ended);
      expect(find.text('the rep app'), findsOneWidget);
    });

    testWidgets('changed, but the new session did not open: sign in again', (
      t,
    ) async {
      final backend = _Backend();
      final account = await _open(t, backend);
      await _tap(t, _row('password'));
      backend.signInFails = true;
      await _password2(t, _password, 'gdeeda-tamam-1');
      expect(account.stage, AccountStage.none);
      expect(account.busy, isFalse);
    });

    testWidgets('pulled down before the answer: the page still says it', (
      t,
    ) async {
      final backend = _Backend()..hold = Completer();
      await _open(t, backend);
      await _tap(t, _row('password'));
      await t.enterText(_field('password'), _password);
      await t.enterText(_field('new-password'), 'gdeeda-tamam-1');
      await t.tap(_key(E2eIds.accountSave));
      await t.pump();
      Navigator.of(t.element(find.byType(ChangePasswordSheet))).pop();
      await _settle(t);
      expect(find.byType(ChangePasswordSheet), findsNothing);
      backend.hold!.complete();
      await _settle(t);
      expect(find.byType(MarketingAccountPage), findsOneWidget);
      expect(find.text('كلمة السر اتغيرت'), findsOneWidget);
      expect(backend.session, 'after-password');
    });
  });

  test(
    'an old answer about the session before the change closes nothing',
    () async {
      final backend = _Late();
      final account = AccountController(backend: backend);
      await account.load();
      account.choose(AccountChoice.marketing);
      await account.signIn(_phone, _password);
      final check = account.check(force: true);
      await account.changePassword(_password, 'gdeeda-tamam-1');
      backend.companies.completeError(
        const AccountException(AccountProblem.ended),
      );
      await check;
      expect(account.stage, AccountStage.open);
      expect(backend.session, 'after-password');
    },
  );

  testWidgets('email: added, changed, refused and taken off', (t) async {
    final backend = _Backend();
    await _open(t, backend);
    await _tap(t, _row('email'));
    await t.enterText(_field('email'), ' a@b.co ');
    await _save(t);
    expect(backend.asked.last, {'action': 'changeEmail', 'email': 'a@b.co'});
    expect(_inRow('email', 'a@b.co'), findsOneWidget);
    expect(backend.session, 'marketing', reason: 'the same session');

    await _tap(t, _row('email'));
    final before = backend.asked.length;
    await _save(t);
    expect(backend.asked.length, before, reason: 'nothing changed');

    await _tap(t, _row('email'));
    backend.answers['changeEmail'] = 'bad_email';
    await t.enterText(_field('email'), 'x');
    await _save(t);
    expect(find.textContaining('اكتب إيميل صح'), findsOneWidget);
    backend.answers.clear();
    await t.enterText(_field('email'), '');
    await _save(t);
    expect(_inRow('email', 'مش مكتوب'), findsOneWidget);
  });

  group('number', () {
    testWidgets('checked, a code, then changed; the code is signed out', (
      t,
    ) async {
      final backend = _Backend();
      final codes = _Codes();
      final account = await _open(t, backend, codes: codes);
      await _toCode(t);
      expect(backend.asked.last, {
        'action': 'changePhoneCheck',
        'password': _password,
        'phone': _fresh,
      });
      expect(codes.log, ['signOut', 'code $_fresh']);
      expect(backend.phone, _phone, reason: 'not before the code');
      await _code(t);
      expect(backend.asked.last, {
        'action': 'changePhone',
        'password': _password,
        'phoneToken': 'proof',
      });
      expect(codes.log.sublist(2, 4), ['confirm 123456', 'signOut']);
      expect(backend.session, 'after-phone');
      expect(account.stage, AccountStage.open);
      expect(_inRow('phone', '011 5555 5555'), findsOneWidget);
      expect(find.textContaining('الرقم اتغير'), findsOneWidget);
      expect(_repAuth.currentUser?.uid, 'rep-1');
    });

    testWidgets('no code goes out before the number and password are right', (
      t,
    ) async {
      final backend = _Backend();
      final codes = _Codes();
      await _open(t, backend, codes: codes);
      await _toCode(t, phone: '123');
      expect(find.textContaining('اكتب رقم موبايل مصري'), findsOneWidget);
      await _toCode(t, phone: '01000000000');
      expect(find.textContaining('ده رقمك دلوقتي'), findsOneWidget);
      expect(backend.actions, ['me']);
      for (final (answer, said) in [
        ('phone_in_use', 'الرقم ده متسجل قبل كده'),
        ('bad_login', 'كلمة السر غلط'),
      ]) {
        backend.answers['changePhoneCheck'] = answer;
        await _toCode(t);
        expect(find.textContaining(said), findsOneWidget);
      }
      expect(codes.log.where((l) => l.startsWith('code')), isEmpty);
    });

    testWidgets('a wrong code, a short one, and a new one after 45 seconds', (
      t,
    ) async {
      final backend = _Backend();
      final codes = _Codes();
      await _open(t, backend, codes: codes);
      await _toCode(t);
      await _code(t, '12');
      expect(find.text('اكتب الـ 6 أرقام.'), findsOneWidget);
      codes.confirmError = JoinException.from(
        FirebaseAuthException(code: 'invalid-verification-code'),
      );
      await _code(t);
      expect(find.text('الكود غلط.'), findsOneWidget);
      expect(backend.phone, _phone);
      expect(_key(E2eIds.joinResend), findsNothing, reason: 'too early');
      await _tap(t, _key(E2eIds.joinChangePhone));
      expect(_field('phone'), findsOneWidget);
      expect(codes.log.last, 'signOut');
    });

    testWidgets('no code could be sent: the reason, on the form', (t) async {
      final codes = _Codes()
        ..codeError = const JoinException(JoinProblem.noSms);
      await _open(t, _Backend(), codes: codes);
      await _toCode(t);
      expect(find.textContaining('مش قادرين نبعت كود'), findsOneWidget);
      expect(_field('phone'), findsOneWidget);
    });

    testWidgets('Android read the code itself, at once or later', (t) async {
      final backend = _Backend();
      await _open(t, backend, codes: _Codes()..bySelf = true);
      await _toCode(t);
      expect(backend.phone, _fresh);

      final second = _Backend();
      final codes = _Codes();
      await _open(t, second, codes: codes);
      await _toCode(t);
      codes.late!();
      await _settle(t);
      expect(second.phone, _fresh);
    });

    testWidgets('refused at the end: signed out, back to the number', (
      t,
    ) async {
      final backend = _Backend();
      final codes = _Codes();
      await _open(t, backend, codes: codes);
      for (final (answer, said) in [
        ('phone_in_use', 'الرقم ده متسجل قبل كده'),
        ('phone_required', 'وقت التأكيد انتهى'),
      ]) {
        await _toCode(t);
        backend.answers['changePhone'] = answer;
        await _code(t);
        expect(find.textContaining(said), findsOneWidget);
        expect(_field('phone'), findsOneWidget);
        expect(codes.log.last, 'signOut');
      }
    });

    testWidgets('closed at the code: a late confirmation changes nothing', (
      t,
    ) async {
      final backend = _Backend();
      final codes = _Codes();
      await _open(t, backend, codes: codes);
      await _toCode(t);
      Navigator.of(t.element(find.byType(ChangePhoneSheet))).pop();
      await _settle(t);
      codes.late!();
      await _settle(t);
      expect(backend.phone, _phone);
      expect(codes.log.last, 'signOut');
    });
  });

  for (final locale in ['ar', 'en', 'hi']) {
    for (final dark in [false, true]) {
      testWidgets('fits a 320 phone, $locale${dark ? ', dark' : ''}', (
        t,
      ) async {
        void check() {
          expect(t.takeException(), isNull);
          if (locale == 'ar') return;
          for (final text in t.widgetList<Text>(
            find.descendant(
              of: find.byWidgetPredicate(
                (w) =>
                    w is ChangePhoneSheet ||
                    w is ChangeEmailSheet ||
                    w is ChangePasswordSheet,
              ),
              matching: find.byType(Text),
            ),
          )) {
            expect(text.data ?? '', isNot(contains(RegExp('[\u0600-\u06ff]'))));
          }
        }

        final backend = _Backend()
          ..email = 'a.very.long.address.of.someone@example-company.com';
        await _open(
          t,
          backend,
          locale: locale,
          size: const Size(320, 640),
          textScale: 1.3,
          dark: dark,
        );
        check();
        for (final row in ['email', 'password']) {
          await _tap(t, _row(row));
          check();
          // With the keyboard up the button can still be reached.
          t.view.viewInsets = const FakeViewPadding(bottom: 300);
          await _settle(t);
          await t.ensureVisible(_key(E2eIds.accountSave));
          await _settle(t);
          expect(
            t.getBottomLeft(_key(E2eIds.accountSave)).dy,
            lessThanOrEqualTo(340),
          );
          check();
          t.view.resetViewInsets();
          await t.binding.handlePopRoute();
          await _settle(t);
        }
        await _toCode(t);
        check();
      });
    }
  }

  testWidgets('a screen reader hears the value and what a tap does', (t) async {
    final handle = t.ensureSemantics();
    await _open(t, _Backend());
    final row = t
        .getSemantics(find.bySemanticsLabel(RegExp('010 0000 0000')))
        .getSemanticsData();
    expect(row.label, contains('رقم الموبايل'));
    expect(row.hint, 'تغيير رقم الموبايل');
    expect(t.getSize(_row('phone')).height, greaterThan(TashilSizes.minTouch));
    handle.dispose();
  });

  // TAG395_SHOTS=<folder> flutter test ... --name pictures
  final shots = Platform.environment['TAG395_SHOTS'];
  testWidgets('pictures', skip: shots == null, (t) async {
    WidgetsApp.debugAllowBannerOverride = false;
    addTearDown(() => WidgetsApp.debugAllowBannerOverride = true);
    await t.runAsync(_loadFonts);
    Future<void> shot(String name) async {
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

    for (final (locale, size, scale, dark) in [
      ('ar', const Size(360, 780), 1.0, false),
      ('ar', const Size(360, 780), 1.0, true),
      ('en', const Size(320, 780), 1.3, false),
      ('hi', const Size(320, 780), 1.3, false),
    ]) {
      final name = '$locale${dark ? '-dark' : ''}';
      SharedPreferences.setMockInitialValues({});
      await _open(
        t,
        _Backend(),
        locale: locale,
        size: size,
        textScale: scale,
        dark: dark,
        page: false,
      );
      await shot('$name-1-menu');
      await _tap(t, _key(E2eIds.accountMine));
      await shot('$name-2-page');
      for (final row in ['email', 'password', 'phone']) {
        await _tap(t, _row(row));
        await shot('$name-3-$row');
        if (row == 'phone') break;
        await t.binding.handlePopRoute();
        await _settle(t);
      }
      await _toCode(t);
      await shot('$name-4-code');
    }
  });
}

/// `companies` waits for the test.
class _Late extends _Backend {
  final companies = Completer<Map<dynamic, dynamic>>();

  @override
  Future<Map<dynamic, dynamic>> call(
    Map<String, Object?> data, {
    String to = 'portalSession',
  }) => data['action'] == 'companies'
      ? companies.future
      : super.call(data, to: to);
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
