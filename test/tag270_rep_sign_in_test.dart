// TAG-270: the rep app's sign-in: chain, branch, branch code.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:al_mraay/core/config/app_env.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/client_portal/domain/branch_logs.dart';
import 'package:al_mraay/features/client_portal/domain/campaign_load_state.dart';
import 'package:al_mraay/features/client_portal/domain/rep_access.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_links.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry_store.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_companies_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_home_page.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_sign_in_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_branch_field.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_start_screen.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart' as legacy show ThemeMode;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

FirebaseFunctionsException _refused(String code, [Object? details]) =>
    FirebaseFunctionsException(message: '', code: code, details: details);

Map<String, Object?> _company(String slug) => {
  'slug': slug,
  'name': 'شركة $slug',
  'campaignIds': ['ev-$slug'],
};

/// The three callables, as functions/rep_access.js answers them.
class _Server {
  final calls = <(String, Map<String, Object?>)>[];
  Object? directoryError;
  List<Map<String, Object?>> companies = [_company('acme')];

  /// The code's company (TAG-317); null like a server of before it.
  Map<String, Object?>? company = {'slug': 'acme', 'name': 'شركة acme'};

  /// The state `status` gives, or an error it throws.
  Object status = 'active';
  Object? activateError;
  Completer<void>? hold;
  Map<String, Object?> branch = const {
    'id': 'fathalla_211',
    'name': 'سموحة',
    'chainId': 'fathalla',
    'chainName': 'Fathalla Market',
  };

  int count(String action) =>
      calls.where((c) => c.$2['action'] == action).length;

  Future<Object?> call(String name, Map<String, Object?> data) async {
    calls.add((name, data));
    if (name == 'repSignInDirectory') {
      if (directoryError != null) throw directoryError!;
      return {
        'defaultChainId': 'fathalla',
        'chains': [
          {
            'chainId': 'carrefour',
            'nameEn': 'Carrefour',
            'branches': [
              {'id': 'carrefour_1', 'name': 'سيتي سنتر'},
            ],
          },
          {
            'chainId': 'fathalla',
            'nameEn': 'Fathalla Market',
            'branches': [
              {'id': 'fathalla_211', 'name': 'سموحة'},
              {'id': 'fathalla_212', 'name': 'سموحة الميني'},
              {'id': 'fathalla_224', 'name': 'أبو قير'},
            ],
          },
        ],
      };
    }
    if (data['action'] == 'activate') {
      await hold?.future;
      if (activateError != null) throw activateError!;
      if (data['code'] != '48217350') {
        throw _refused('permission-denied', {'reason': 'wrong_code'});
      }
    } else if (status is! String) {
      throw status;
    } else if (status != 'active') {
      return {'state': status};
    }
    return {'state': 'active', 'branch': branch, 'company': company, 'companies': companies};
  }
}

/// Stands in for the rep screen.
class _Rep extends StatelessWidget {
  const _Rep(this.entry, this.host);
  final RepEntry entry;
  final RepAppHost host;

  @override
  Widget build(BuildContext context) => Scaffold(body: Text('rep ${entry.slug}'));
}

final _code = find.descendant(
  of: find.byKey(const ValueKey(E2eIds.repSignInCode)),
  matching: find.byType(TextField),
);
final _submit = find.byKey(const ValueKey(E2eIds.repSignInSubmit));
final _chainMenu = find.byKey(const ValueKey(E2eIds.repSignInChain));
final _branchField = find.byKey(const ValueKey(E2eIds.repSignInBranch));
final _branchSearch = find.byKey(
  ValueKey(RepBranchField.searchId(E2eIds.repSignInBranch)),
);
Finder _textOf(Finder menu) =>
    find.descendant(of: menu, matching: find.byType(TextField));
String _shown(WidgetTester t, Finder menu) =>
    t.widget<TextField>(_textOf(menu)).controller!.text;
bool _canSubmit(WidgetTester t) =>
    t.widget<FilledButton>(_submit).onPressed != null;
_Rep _rep(WidgetTester t) => t.widget<_Rep>(find.byType(_Rep));

/// Counts how often the kept receipts lists are wiped (TAG-383).
class _Logs extends BranchLogs {
  int wiped = 0;
  @override
  Future<void> clear() async => wiped++;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(
  WidgetTester t,
  _Server server, {
  bool allowLink = false,
  bool dark = false,
  RepAppLinks? links,
  BranchLogs? logs,
}) async {
  t.view.physicalSize = const Size(360, 780);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final auth = MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(isAnonymous: true, uid: 'rep-anon'),
  );
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        if (logs != null) branchLogsProvider.overrideWithValue(logs),
        if (links != null) repAppLinksProvider.overrideWithValue(links),
        firebaseAuthProvider.overrideWithValue(auth),
        if (dark) themeModeProvider.overrideWith((ref) => legacy.ThemeMode.dark),
        repAccessServiceProvider.overrideWithValue(
          RepAccessService(auth, call: server.call),
        ),
      ],
      child: RepApp(
        home: RepHomePage(
          allowLink: allowLink,
          repScreen: (entry, host) => _Rep(entry, host),
        ),
      ),
    ),
  );
  await _settle(t);
}

Future<void> _pick(WidgetTester t, Finder menu, String option) async {
  await t.tap(_textOf(menu));
  await _settle(t);
  await t.tap(
    menu == _branchField
        ? find.widgetWithText(ListTile, option)
        : find.widgetWithText(MenuItemButton, option).last,
  );
  await _settle(t);
}

Future<void> _enter(WidgetTester t, String code) async {
  await t.enterText(_code, code);
  await t.pump();
  await t.ensureVisible(_submit);
  await t.tap(_submit);
  await _settle(t);
}

Future<void> _signIn(WidgetTester t) async {
  await _pick(t, _branchField, 'سموحة');
  await _enter(t, '48217350');
}

const _smouha = RepBranch(
  id: 'fathalla_211',
  name: 'سموحة',
  chainId: 'fathalla',
  chainName: 'Fathalla Market',
);

Future<void> _savedSignIn({bool company = true}) async {
  await RepEntryStore().saveSignIn(_smouha, signedIn: true);
  if (company) await RepEntryStore().save(const RepEntry(slug: 'acme'));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a code in any digits, with spaces or dashes', () {
    for (final typed in ['48217350', '4821 7350', ' 4821-7350 ', '٤٨٢١ ٧٣٥٠']) {
      expect(cleanRepCode(typed), '48217350', reason: typed);
    }
    for (final typed in ['', '4821735', '482173501', '4821735a']) {
      expect(cleanRepCode(typed), isNull, reason: typed);
    }
  });

  test('server refusals', () {
    RepAccessException of(Object e) => RepAccessException.from(e);
    expect(
      of(_refused('permission-denied', {'reason': 'wrong_code'})).problem,
      RepAccessProblem.wrongCode,
    );
    final throttled = of(
      _refused('resource-exhausted', {
        'reason': 'throttled',
        'retryAfterSec': 600,
      }),
    );
    expect(throttled.problem, RepAccessProblem.tooManyTries);
    expect(throttled.retryAfter, const Duration(minutes: 10));
    expect(of(_refused('unauthenticated')).problem, RepAccessProblem.device);
    expect(of(_refused('unavailable')).problem, RepAccessProblem.noAnswer);
    expect(of(_refused('not-found')).problem, RepAccessProblem.noAnswer);
    expect(of(TimeoutException('')).problem, RepAccessProblem.noAnswer);
  });

  test('the store keeps the company and the sign-in apart', () async {
    final store = RepEntryStore();
    // Not awaited one by one: no change may lose another.
    await Future.wait([
      store.save(const RepEntry(slug: 'acme')),
      store.saveSignIn(_smouha, signedIn: true),
      store.clear(),
      store.saveSignIn(_smouha, signedIn: false),
    ]);
    expect(await store.load(), isNull);
    final signIn = await store.loadSignIn();
    expect(signIn!.signedIn, isFalse);
    expect(signIn.branch.toJson(), _smouha.toJson());
  });

  testWidgets('a link opened before the sign-in waits for it (TAG-244)', (
    t,
  ) async {
    final links = RepAppLinks(env: AppEnvironment.dev)
      ..waiting.value = const RepEntry(slug: 'other');
    await _open(t, _Server(), links: links);
    expect(find.byType(RepSignInScreen), findsOneWidget);
    expect(links.waiting.value, isNotNull);
    await _signIn(t);
    expect(_rep(t).entry.slug, 'other');
    expect(links.waiting.value, isNull);
  });

  testWidgets('first open: default chain, branch, code, then the company', (
    t,
  ) async {
    final server = _Server();
    await _open(t, server);
    expect(find.text('اختار فرعك واكتب الكود. مرة واحدة بس.'), findsOneWidget);
    expect(_shown(t, _chainMenu), 'Fathalla Market');
    expect(_canSubmit(t), isFalse);
    expect(find.text('دخول بلينك'), findsNothing);
    await _pick(t, _branchField, 'سموحة');
    expect(_canSubmit(t), isFalse);
    await _enter(t, '٤٨٢١ ٧٣٥٠');
    expect(server.calls.last.$2, {
      'action': 'activate',
      'branchId': 'fathalla_211',
      'code': '48217350',
    });
    expect(_rep(t).entry, const RepEntry(slug: 'acme'));

    // Saved only once the campaign has opened.
    expect(await RepEntryStore().load(), isNull);
    _rep(t).host.onLoadState(CampaignLoadState.ok);
    await _settle(t);
    expect(await RepEntryStore().load(), const RepEntry(slug: 'acme'));
    expect((await RepEntryStore().loadSignIn())!.signedIn, isTrue);
    // «فرعك» on the rep screen is filled from the sign-in.
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString('rep_branch_v1:last'),
      allOf(contains('fathalla_211'), contains('سموحة')),
    );

    // The next open goes straight in.
    await _open(t, server);
    expect(find.byType(_Rep), findsOneWidget);
    expect(server.count('activate'), 1);
    expect(server.count('status'), 1);
  });

  testWidgets('another chain clears the branch and the code', (t) async {
    final server = _Server();
    await _open(t, server);
    await _pick(t, _branchField, 'سموحة');
    await t.enterText(_code, '48217350');
    await t.pump();
    expect(_canSubmit(t), isTrue);
    await _pick(t, _chainMenu, 'Carrefour');
    expect(_shown(t, _chainMenu), 'Carrefour');
    expect(_shown(t, _branchField), '');
    expect(t.widget<TextField>(_code).controller!.text, '');
    expect(_canSubmit(t), isFalse);
  });

  testWidgets('the branch is found by typing, without its exact letters', (
    t,
  ) async {
    await _open(t, _Server());
    await t.enterText(_code, '48217350');
    await t.tap(_textOf(_branchField));
    await _settle(t);
    await t.enterText(_branchSearch, 'ابو');
    await _settle(t);
    expect(find.widgetWithText(ListTile, 'سموحة'), findsNothing);
    await t.enterText(_branchSearch, 'مش موجود');
    await _settle(t);
    expect(find.text('مفيش فرع بالاسم ده'), findsOneWidget);
    await t.enterText(_branchSearch, 'ابو');
    await _settle(t);
    // Closing without a tap on a branch chooses nothing.
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(find.byType(RepSignInScreen), findsOneWidget);
    expect(_canSubmit(t), isFalse);
    await _pick(t, _branchField, 'أبو قير');
    expect(_shown(t, _branchField), 'أبو قير');
    expect(_canSubmit(t), isTrue);
  });

  // TAG-372: on an iPhone 15 Pro the keyboard covered the whole list.
  testWidgets('the branches stay above the keyboard', (t) async {
    await _open(t, _Server());
    t.view.physicalSize = const Size(393, 852);
    await _settle(t);
    // From the code field, with its keyboard open.
    await t.showKeyboard(_code);
    t.view.viewInsets = const FakeViewPadding(bottom: 336);
    await _settle(t);
    await t.tap(_textOf(_branchField));
    t.view.viewInsets = FakeViewPadding.zero;
    await _settle(t);
    expect(t.testTextInput.isVisible, isFalse, reason: 'the list comes first');
    for (final name in ['سموحة', 'أبو قير']) {
      expect(find.widgetWithText(ListTile, name).hitTestable(), findsOneWidget);
    }

    await t.tap(_branchSearch);
    t.view.viewInsets = const FakeViewPadding(bottom: 336);
    await _settle(t);
    expect(t.testTextInput.isVisible, isTrue);
    for (final name in ['سموحة', 'أبو قير']) {
      expect(
        t.getRect(find.widgetWithText(ListTile, name)).bottom,
        lessThanOrEqualTo(852 - 336),
      );
    }
    expect(t.takeException(), isNull);
    await t.tap(find.widgetWithText(ListTile, 'سموحة'));
    t.view.viewInsets = FakeViewPadding.zero;
    await _settle(t);
    expect(_shown(t, _branchField), 'سموحة');
    expect(t.testTextInput.isVisible, isFalse);
  });

  testWidgets('a whole code closes the number pad, which has no «done» key', (
    t,
  ) async {
    await _open(t, _Server());
    await t.showKeyboard(_code);
    await t.enterText(_code, '4821735');
    await _settle(t);
    expect(t.testTextInput.isVisible, isTrue);
    await t.enterText(_code, '48217350');
    await _settle(t);
    expect(t.testTextInput.isVisible, isFalse);
    // A drag closes it too.
    await t.showKeyboard(_code);
    t.view.viewInsets = const FakeViewPadding(bottom: 336);
    await _settle(t);
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -60));
    await _settle(t);
    expect(t.testTextInput.isVisible, isFalse);
  });

  testWidgets('a wrong code, a short code and too many tries', (t) async {
    final server = _Server();
    await _open(t, server);
    await _pick(t, _branchField, 'سموحة');
    await _enter(t, '1234');
    expect(find.text('الكود 8 أرقام'), findsOneWidget);
    expect(server.count('activate'), 0);
    await _enter(t, '11111111');
    expect(find.text('الكود مش مظبوط للفرع ده'), findsOneWidget);
    await t.enterText(_code, '1111111');
    await _settle(t);
    expect(find.text('الكود مش مظبوط للفرع ده'), findsNothing);
    server.activateError = _refused('resource-exhausted', {
      'reason': 'throttled',
      'retryAfterSec': 870,
    });
    await _enter(t, '11111112');
    expect(
      find.text('محاولات كتير. جرّب تاني بعد 15 دقيقة'),
      findsOneWidget,
    );
    server.activateError = _refused('unavailable');
    await _enter(t, '48217350');
    expect(find.textContaining('مفيش رد من السيرفر'), findsOneWidget);
    expect(_shown(t, _branchField), 'سموحة');
    server.activateError = null;
    await _enter(t, '48217350');
    expect(find.byType(_Rep), findsOneWidget);
  });

  testWidgets('one request at a time', (t) async {
    final server = _Server()..hold = Completer();
    await _open(t, server);
    await _signIn(t);
    expect(_canSubmit(t), isFalse);
    await t.tap(_submit, warnIfMissed: false);
    await t.pump();
    server.hold!.complete();
    await _settle(t);
    expect(server.count('activate'), 1);
    expect(find.byType(_Rep), findsOneWidget);
  });

  testWidgets('no network on the first open: a message and a retry', (t) async {
    final server = _Server()..directoryError = _refused('unavailable');
    await _open(t, server);
    expect(find.textContaining('مفيش رد من السيرفر'), findsOneWidget);
    server.directoryError = null;
    await t.tap(find.text('حاول تاني'));
    await _settle(t);
    expect(_shown(t, _chainMenu), 'Fathalla Market');
  });

  testWidgets('several companies: a short choice', (t) async {
    final server = _Server()..companies = [_company('acme'), _company('beta')];
    await _open(t, server);
    await _signIn(t);
    expect(find.byType(RepCompaniesScreen), findsOneWidget);
    await t.tap(find.text('شركة beta'));
    await _settle(t);
    expect(_rep(t).entry.slug, 'beta');

    // «تغيير الشركة» goes back to the list, still signed in.
    _rep(t).host.onChangeCompany();
    await _settle(t);
    expect(find.text('شركة acme'), findsOneWidget);
    expect((await RepEntryStore().loadSignIn())!.signedIn, isTrue);
  });

  testWidgets('the phone\'s back returns to what was open until a new choice', (
    t,
  ) async {
    await _savedSignIn();
    final server = _Server()..companies = [_company('acme'), _company('beta')];
    await _open(t, server);
    Future<void> back() async {
      expect(await t.binding.handlePopRoute(), isTrue, reason: 'app stays');
      await _settle(t);
    }

    // From the companies, and from the sign-in opened above them.
    _rep(t).host.onChangeCompany();
    await _settle(t);
    expect((await RepEntryStore().load())!.slug, 'acme');
    await t.tap(find.byKey(const ValueKey(E2eIds.repChangeBranch)));
    await _settle(t);
    await back();
    expect(find.byType(RepCompaniesScreen), findsOneWidget);
    await back();
    expect(_rep(t).entry.slug, 'acme');

    // A company that has nothing to open does not lose the old one.
    _rep(t).host.onChangeCompany();
    await _settle(t);
    await t.tap(find.text('شركة beta'));
    await _settle(t);
    _rep(t).host.onLoadState(CampaignLoadState.noCampaign);
    await _settle(t);
    await back();
    expect(_rep(t).entry.slug, 'acme');

    // One company: straight to the sign-in, and back the same way.
    server.companies = [_company('acme')];
    await _open(t, server);
    _rep(t).host.onChangeCompany();
    await _settle(t);
    expect(find.byType(RepSignInScreen), findsOneWidget);
    await back();
    expect(_rep(t).entry.slug, 'acme');
  });

  testWidgets('change company when this one has stopped: the list', (t) async {
    await _savedSignIn();
    final server = _Server()..companies = [_company('beta')];
    await _open(t, server);
    // The open company is not closed under the rep.
    expect(_rep(t).entry.slug, 'acme');
    _rep(t).host.onChangeCompany();
    await _settle(t);
    // One company, but the rep asked for the list: not opened by itself.
    expect(find.byType(RepCompaniesScreen), findsOneWidget);
    await t.tap(find.text('شركة beta'));
    await _settle(t);
    expect(_rep(t).entry.slug, 'beta');
  });

  testWidgets('no campaign in the branch: still signed in, and refresh opens', (
    t,
  ) async {
    final server = _Server()..companies = [];
    await _open(t, server);
    await _signIn(t);
    expect(
      find.text('مفيش حملة شغالة في فرعك دلوقتي (شركة acme)'),
      findsOneWidget,
    );
    expect((await RepEntryStore().loadSignIn())!.company!.slug, 'acme');
    server.companies = [_company('acme')];
    await t.tap(find.text('تحديث'));
    await _settle(t);
    expect(_rep(t).entry.slug, 'acme');
    expect(server.count('activate'), 1);
  });

  testWidgets('a company with nothing to open goes back to the list', (t) async {
    await _open(t, _Server());
    await _signIn(t);
    _rep(t).host.onLoadState(CampaignLoadState.noCampaign);
    await _settle(t);
    expect(find.byType(RepCompaniesScreen), findsOneWidget);
    expect(await RepEntryStore().load(), isNull);
  });

  testWidgets('TAG-314: the rep signs out: no stop message, also next time', (t) async {
    await _savedSignIn();
    final server = _Server();
    await _open(t, server);
    final host = _rep(t).host;
    expect(host.byCompany, isFalse);

    // Without internet the rep stays inside, and so does a refused leave.
    server.status = _refused('unavailable');
    expect(await host.onSignOut!(() => true), RepSignOutResult.offline);
    server.status = 'active';
    expect(await host.onSignOut!(() => false), RepSignOutResult.busy);
    await _settle(t);
    expect(find.byType(_Rep), findsOneWidget);
    expect((await RepEntryStore().loadSignIn())!.signedIn, isTrue);

    expect(await host.onSignOut!(() => true), RepSignOutResult.done);
    await _settle(t);
    for (var i = 0; i < 2; i++) {
      if (i == 1) await _open(t, server); // A restart.
      expect(find.byType(RepSignInScreen), findsOneWidget);
      expect(find.text('اختار فرعك واكتب الكود. مرة واحدة بس.'), findsOneWidget);
      expect(_shown(t, _branchField), 'سموحة');
    }
    expect(await RepEntryStore().load(), isNull);
    await _enter(t, '48217350');
    expect(_rep(t).entry.slug, 'acme');
    expect((await RepEntryStore().loadSignIn())!.byRep, isFalse);
  });

  testWidgets('TAG-314: opened by a company link, there is nothing to sign out of', (t) async {
    await RepEntryStore().save(const RepEntry(slug: 'acme'));
    await _open(t, _Server(), allowLink: true);
    expect(_rep(t).host.onSignOut, isNull);
  });

  for (final state in ['revoked', 'none']) {
    testWidgets('signed out by the admin ($state): only the code is typed', (
      t,
    ) async {
      await _savedSignIn();
      final server = _Server()..status = state;
      await _open(t, server);
      expect(find.byType(_Rep), findsNothing);
      expect(
        find.text('الدخول وقف على الموبايل ده. اكتب كود الفرع الجديد.'),
        findsOneWidget,
      );
      expect(_shown(t, _chainMenu), 'Fathalla Market');
      expect(_shown(t, _branchField), 'سموحة');
      expect(await RepEntryStore().load(), isNull);

      // Closed and opened again: the same page.
      await _open(t, server);
      expect(_shown(t, _branchField), 'سموحة');
      await _enter(t, '48217350');
      expect(find.byType(_Rep), findsOneWidget);
    });
  }

  testWidgets('TAG-383: the kept receipts lists go with the sign-in, the branch and the company', (t) async {
    await _savedSignIn();
    final server = _Server();
    var logs = _Logs();
    await _open(t, server, logs: logs);
    expect(logs.wiped, 0, reason: 'opened again, still signed in');
    await _rep(t).host.onSignOut!(() => true);
    await _settle(t);
    expect(logs.wiped, 1);
    await _enter(t, '48217350');
    expect(find.byType(_Rep), findsOneWidget);
    expect(logs.wiped, greaterThan(1), reason: 'a new code');

    logs = _Logs();
    await _open(t, server, logs: logs);
    expect(logs.wiped, 0);

    // Moved by the server to another company, or another branch.
    server
      ..company = {'slug': 'beta', 'name': 'شركة beta'}
      ..companies = [_company('beta')];
    await _open(t, server, logs: logs = _Logs());
    expect(logs.wiped, 1);
    server.branch = {..._smouha.toJson(), 'id': 'fathalla_224', 'name': 'أبو قير'};
    await _open(t, server, logs: logs = _Logs());
    expect(logs.wiped, 1);

    // Stopped by the admin, and a start with nobody signed in.
    server.status = 'revoked';
    await _open(t, server, logs: logs = _Logs());
    expect(logs.wiped, 1);
    await _open(t, server, logs: logs = _Logs());
    expect(logs.wiped, 1);
  });

  testWidgets('a scan or a typed customer is never cut off', (t) async {
    await _savedSignIn();
    final server = _Server();
    await _open(t, server);
    var idle = false;
    _rep(t).host.page!.attach(t, () => idle);
    server.status = 'revoked';
    Future<void> comeBack() async {
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
      await _settle(t);
    }

    // Busy, or just asked: the server is not asked.
    await comeBack();
    expect(server.count('status'), 1);
    expect(find.byType(_Rep), findsOneWidget);
    idle = true;
    await comeBack();
    expect(server.count('status'), 1);
  });

  testWidgets('a stop that arrives in the middle waits for the end', (t) async {
    await _savedSignIn();
    var idle = false;
    final server = _Server()..status = 'revoked';
    // The answer arrives after the rep has begun.
    await _open(t, _Slow(server, () => _rep(t).host.page!.attach(t, () => idle)));
    expect(find.byType(_Rep), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    expect(find.byType(_Rep), findsOneWidget);
    idle = true;
    await t.pump(const Duration(seconds: 6));
    await _settle(t);
    expect(find.byType(RepSignInScreen), findsOneWidget);
  });

  testWidgets('no answer from the server keeps the rep working', (t) async {
    await _savedSignIn();
    await _open(t, _Server()..status = _refused('unavailable'));
    expect(find.byType(_Rep), findsOneWidget);
    // Without a saved company there is nothing to open: message and retry.
    await RepEntryStore().clear();
    final server = _Server()..status = _refused('unavailable');
    await _open(t, server);
    expect(find.textContaining('مفيش رد من السيرفر'), findsOneWidget);
    server.status = 'active';
    await t.tap(find.text('حاول تاني'));
    await _settle(t);
    expect(find.byType(_Rep), findsOneWidget);
  });

  testWidgets('change branch: chain and branch chosen, back keeps the sign-in', (
    t,
  ) async {
    await _savedSignIn();
    final server = _Server();
    await _open(t, server);
    _rep(t).host.onChangeCompany();
    await _settle(t);
    expect(_shown(t, _chainMenu), 'Fathalla Market');
    expect(_shown(t, _branchField), 'سموحة');
    await t.tap(find.byType(BackButton));
    await _settle(t);
    expect(_rep(t).entry.slug, 'acme');
    expect((await RepEntryStore().loadSignIn())!.signedIn, isTrue);

    _rep(t).host.onChangeCompany();
    await _settle(t);
    server
      ..branch = {..._smouha.toJson(), 'id': 'fathalla_224', 'name': 'أبو قير'}
      ..companies = [_company('beta')];
    await t.tap(_textOf(_branchField));
    await _settle(t);
    await t.enterText(_branchSearch, 'قير');
    await _settle(t);
    await t.tap(find.widgetWithText(ListTile, 'أبو قير'));
    await _settle(t);
    await _enter(t, '48217350');
    expect(server.calls.last.$2['branchId'], 'fathalla_224');
    expect(_rep(t).entry.slug, 'beta');
    expect((await RepEntryStore().loadSignIn())!.branch.id, 'fathalla_224');
  });

  testWidgets('the link page is in dev builds only', (t) async {
    await _open(t, _Server(), allowLink: true);
    await t.tap(find.text('دخول بلينك'));
    await _settle(t);
    expect(find.byType(RepStartScreen), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await _settle(t);
    expect(find.byType(RepSignInScreen), findsOneWidget);

    // A company saved by the link page alone is not a sign-in.
    await RepEntryStore().save(const RepEntry(slug: 'acme'));
    await _open(t, _Server());
    expect(find.byType(_Rep), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('fits 360dp, ${dark ? 'dark' : 'light'}', (t) async {
      final shots = Platform.environment['TAG270_SHOTS'];
      if (shots != null) await t.runAsync(_loadFonts);
      Future<void> shot(String name) async {
        expect(t.takeException(), isNull);
        if (shots == null) return;
        await t.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            await precacheImage((e.widget as Image).image, e);
          }
        });
        await _settle(t);
        await t.runAsync(() async {
          final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
          final image = await layer.toImage(
            const Rect.fromLTWH(0, 0, 360, 780),
            pixelRatio: 2,
          );
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$shots/$name${dark ? '-dark' : ''}.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      final server = _Server()..companies = [_company('acme'), _company('beta')];
      await _open(t, server, dark: dark);
      await shot('app-1-open');
      await t.tap(_textOf(_branchField));
      await _settle(t);
      await shot('app-2-branches');
      await t.tap(find.widgetWithText(ListTile, 'سموحة'));
      await _settle(t);
      await _enter(t, '1111 1111');
      await shot('app-3-wrong');
      await _enter(t, '4821 7350');
      await shot('app-4-companies');
    });
  }
}

/// Runs [before] between the question and the answer of `status`.
class _Slow extends _Server {
  _Slow(this.inner, this.before);
  final _Server inner;
  final void Function() before;

  @override
  Future<Object?> call(String name, Map<String, Object?> data) async {
    if (data['action'] == 'status') {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      before();
    }
    return inner.call(name, data);
  }
}

Future<void> _loadFonts() async {
  Future<void> load(String name, String path) =>
      (FontLoader(name)..addFont(
            File(path).readAsBytes().then(ByteData.sublistView),
          ))
          .load();
  for (final f in ['Cairo', 'Cairo_regular', 'Cairo_500', 'Cairo_600', 'Cairo_700']) {
    await load(f, 'assets/fonts/cairo/Cairo-Variable.ttf');
  }
  await load(
    'MaterialIcons',
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
}
