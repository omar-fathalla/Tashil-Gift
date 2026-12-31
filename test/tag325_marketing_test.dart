// TAG-325: the branch marketing screens and their sign-up. View only, the
// person's own branches only, and nothing read from Firestore.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/utils/cairo_day.dart';
import 'package:al_mraay/features/app_account/domain/account_backend.dart';
import 'package:al_mraay/features/app_account/domain/account_controller.dart';
import 'package:al_mraay/features/app_account/domain/account_models.dart';
import 'package:al_mraay/features/app_account/domain/marketing_join.dart';
import 'package:al_mraay/features/app_account/domain/marketing_join_store.dart';
import 'package:al_mraay/features/app_account/domain/marketing_models.dart';
import 'package:al_mraay/features/app_account/domain/marketing_store.dart';
import 'package:al_mraay/features/app_account/presentation/app_root.dart';
import 'package:al_mraay/features/app_account/presentation/marketing_join_page.dart';
import 'package:al_mraay/features/client_portal/domain/rep_access.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_home_page.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_branch_field.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:al_mraay/features/app_account/presentation/account_delete_dialog.dart';
import 'package:al_mraay/features/app_account/presentation/marketing_campaign_page.dart';
import 'package:al_mraay/features/app_account/presentation/marketing_cards.dart';
import 'package:al_mraay/core/widgets/switch_point_branding.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Any use of it throws: these screens may not touch Firestore or Storage.
class _NoFirestore extends Fake implements FirebaseFirestore {}

class _NoStorage extends Fake implements FirebaseStorage {}

class _NoFunctions extends Fake implements FirebaseFunctions {}

FirebaseFunctionsException _refused(String code, [String? reason]) =>
    FirebaseFunctionsException(
      message: code,
      code: code,
      details: reason == null ? null : {'reason': reason},
    );

/// Answers as functions/portal_session.js and functions/marketing_view.js do.
class _Backend implements AccountBackend {
  final asked = <Map<String, Object?>>[];
  Object? sessionError;
  Object? viewError;

  /// Of one action only.
  final actionErrors = <String, Object>{};
  Completer<void>? hold;
  String? _uid;

  List<Map<String, Object?>> branches = [
    {'id': 'b1', 'name': 'سموحة', 'chainId': 'c1', 'chainName': 'Fathalla'},
  ];
  final receipts = <String, List<Map<String, Object?>>>{
    'b1': [
      _receipt('r1', '214/3/211', 'noor', prize: 'فاوتشر 50', total: 640),
      _receipt('r2', '215/3/211', 'wadi', prize: 'مج هدية', total: 410),
      _receipt('r3', '87/5/211', 'noor', status: 'rejected', total: 180),
    ],
    'b2': [_receipt('r9', '9/1/300', 'noor', total: 99)],
  };
  int pageSize = 50;

  /// A server from before TAG-394.
  bool ignoresSince = false;

  /// Campaigns that left the branch.
  final gone = <String>{};

  int count(String action) => asked.where((a) => a['action'] == action).length;

  Map<String, Object?> get _profile => {
    'ok': true,
    'personId': 'person-1',
    'name': 'هاني عادل',
    'kind': 'marketing',
    'companies': const <Object>[],
  };

  @override
  Future<void> start() async {}
  @override
  Future<String?> uid() async => _uid;
  @override
  Future<String?> sessionCompany() async => null;

  @override
  Future<Map<dynamic, dynamic>> call(
    Map<String, Object?> data, {
    String to = '',
  }) async {
    if (sessionError != null) throw AccountException.from(sessionError!);
    return switch (data['action']) {
      'login' => {..._profile, 'customToken': 'person'},
      'companies' => _profile,
      _ => {'ok': true, 'customToken': 'marketing'},
    };
  }

  @override
  Future<void> signIn(String customToken) async => _uid = 'person-1';
  @override
  Future<void> signOut() async => _uid = null;
  @override
  Future<void> wipe() async {}

  Future<Map<dynamic, dynamic>> view(Map<String, Object?> data) async {
    asked.add(data);
    await hold?.future;
    final action = data['action'] as String;
    final error = viewError ?? actionErrors[action];
    if (error != null) throw error;
    final branchId = data['branchId'] as String?;
    if (action != 'campaigns' && branchId == null ||
        branchId != null && !branches.any((b) => b['id'] == branchId)) {
      throw _refused('permission-denied', 'not_your_branch');
    }
    final branch = branchId ?? branches.firstOrNull?['id'] as String? ?? 'none';
    switch (action) {
      case 'campaigns':
        return {
          'branches': branches,
          'campaigns': branch == 'b2'
              ? [_campaign('noor', 'حملة رمضان', 'شركة النور', left: 5)]
              : [
                  _campaign('noor', 'حملة رمضان', 'شركة النور', left: 37),
                  _campaign('wadi', 'عرض الصيف', 'شركة الوادي', left: 15),
                  {
                    ..._campaign('free', 'اكسب معانا', 'شركة الهلال'),
                    'agencyName': '',
                    'balance': null,
                  },
                  _campaign('old', 'عرض الشتا', 'شركة النور', state: 'ended'),
                  _campaign('off', 'عرض واقف', 'شركة النور', state: 'stopped'),
                ].where((c) => !gone.contains(c['id'])).toList(),
        };
      case 'spend':
        return {
          'invoices': data['campaignId'] == 'noor' ? 64 : 22,
          'gifts': [
            {'giftId': 'g1', 'name': 'فاوتشر 50', 'quantity': 12},
            {'giftId': 'gone', 'name': 'شنطة قديمة', 'quantity': 3},
          ],
        };
      case 'receipt':
        final r = receipts[branch]!.firstWhere(
          (r) => r['id'] == data['receiptId'],
        );
        final refused = r['status'] == 'rejected';
        return {
          'receipt': {
            ...r,
            'receipt_time': '13:05',
            'items': [
              {
                'name': 'شوكولاتة كبيرة',
                'quantity': 2,
                'price': 120.5,
                'isTargetCompany': true,
              },
              {'name': 'مياه', 'quantity': 1, 'price': 8},
            ],
            'gifts': refused
                ? const <Object>[]
                : [
                    {'name': 'فاوتشر 50', 'quantity': 1, 'isVoucher': true},
                  ],
          },
        };
      default:
        final before = data['before'] == null
            ? null
            : DateTime.parse(data['before']! as String);
        final since = data['since'] == null || ignoresSince
            ? null
            : DateTime.parse(data['since']! as String);
        final all = [
          for (final r in receipts[branch]!)
            if (data['campaignId'] == null ||
                r['campaignId'] == data['campaignId'])
              if (before == null ||
                  !DateTime.parse(r['timestamp']! as String).isAfter(before))
                if (since == null ||
                    !DateTime.parse(r['timestamp']! as String).isBefore(since))
                  r,
        ];
        final page = all.take(pageSize).toList();
        final more = all.length > page.length;
        return {
          'receipts': page,
          'hasMore': more,
          if (more) 'nextBefore': page.last['timestamp'],
        };
    }
  }

  @override
  List<Override> get overrides => [
    firebaseAuthProvider.overrideWithValue(
      MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'person-1')),
    ),
    firestoreProvider.overrideWithValue(_NoFirestore()),
    firebaseStorageProvider.overrideWithValue(_NoStorage()),
    firebaseFunctionsProvider.overrideWithValue(_NoFunctions()),
    marketingCallProvider.overrideWithValue(view),
  ];
}

Map<String, Object?> _campaign(
  String id,
  String name,
  String company, {
  String state = 'running',
  int left = 0,
}) => {
  'id': id,
  'name': name,
  'companyName': company,
  'agencyName': 'وكالة المدار',
  'state': state,
  'balance': {
    'shared': false,
    'gifts': [
      {'giftId': 'g1', 'name': 'فاوتشر 50', 'isVoucher': true, 'left': left},
      {'giftId': 'g2', 'name': 'مج هدية', 'isVoucher': false, 'left': 0},
    ],
  },
};

Map<String, Object?> _receipt(
  String id,
  String number,
  String campaign, {
  String status = 'accepted',
  String prize = '',
  num total = 100,
  DateTime? at,
}) => {
  'id': id,
  'receipt_number': number,
  'campaignId': campaign,
  'receipt_date': '2026-12-30',
  'timestamp': (at ?? DateTime.now()).toUtc().toIso8601String(),
  'status': status,
  'is_valid': status == 'accepted',
  'target_company_total': total,
  'total_value': total + 60,
  'prize_won': prize,
  'rejection_reason': status == 'rejected' ? 'أقل من الحد الأدنى' : '',
  'customer_phone_masked': '010****678',
};

const _password = 'sirr-kbeer-9';
const _track = 'track-secret-123';

/// The phone sign-up, as functions/portal_join.js answers.
class _Join implements JoinBackend {
  final log = <String>[];
  Object? loadError, codeError, confirmError, submitError, statusError;
  JoinStatus answer = JoinStatus.pending;
  Map<String, String>? sent;
  bool signedIn = false;

  @override
  Future<List<JoinChain>> branches() async {
    log.add('branches');
    if (loadError != null) throw loadError!;
    return const [
      JoinChain(
        id: 'c2',
        name: 'سبينس',
        nameEn: 'Spinneys',
        branches: [(id: 's1', name: 'زايد')],
      ),
      JoinChain(
        id: 'c1',
        name: 'فتح الله',
        nameEn: 'Fathalla Market',
        // «العجمي» has no active code for reps.
        branches: [(id: 'b1', name: 'سموحة'), (id: 'b7', name: 'العجمي')],
      ),
    ];
  }

  @override
  Future<bool> sendCode(
    String phone, {
    required VoidCallback onConfirmed,
  }) async {
    log.add('code');
    if (codeError != null) throw codeError!;
    return false;
  }

  @override
  Future<void> confirm(String code) async {
    log.add('confirm');
    if (confirmError != null) throw confirmError!;
    signedIn = true;
  }

  @override
  Future<JoinTicket> submit({
    required String name,
    required String password,
    required String branchId,
  }) async {
    log.add('submit');
    if (submitError != null) throw submitError!;
    sent = {'name': name, 'password': password, 'branchId': branchId};
    return const JoinTicket(requestId: 'req-1', track: _track);
  }

  @override
  Future<JoinStatus> status(JoinTicket ticket) async {
    log.add('status');
    expect(ticket.track, _track);
    if (statusError != null) throw statusError!;
    return answer;
  }

  @override
  Future<void> signOut() async {
    log.add('signOut');
    signedIn = false;
  }
}

/// Not the bytes themselves, so a plain secret in the preferences is found.
Future<Uint8List> _flip(Uint8List bytes) async =>
    Uint8List.fromList([for (final b in bytes) b ^ 0x5a]);

JoinStore _joinStore() => JoinStore(seal: _flip, open: _flip);

final _repAuth = MockFirebaseAuth(
  signedIn: true,
  mockUser: MockUser(isAnonymous: true, uid: 'rep-1'),
);

Finder _key(String id) => find.byKey(ValueKey(id));
Finder _field(String id) =>
    find.descendant(of: _key(id), matching: find.byType(TextField));

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester t, Finder f) async {
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      f,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await _settle(t);
}

Future<AccountController> _open(
  WidgetTester t,
  _Backend backend, {
  _Join? join,
  String locale = 'ar',
  Size size = const Size(400, 900),
  double textScale = 1,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final account = AccountController(backend: backend);
  await account.load();
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        firebaseAuthProvider.overrideWithValue(_repAuth),
        localeProvider.overrideWith((ref) => Locale(locale)),
        accountControllerProvider.overrideWithValue(account),
        repAccessServiceProvider.overrideWithValue(
          RepAccessService(
            _repAuth,
            call: (_, _) async => {'chains': const <Object>[]},
          ),
        ),
        joinBackendProvider.overrideWithValue(join ?? _Join()),
        // A new one each time: only what the phone kept is there.
        joinStoreProvider.overrideWithValue(_joinStore()),
      ],
      child: AppRoot(
        rep: (_) => RepApp(
          home: RepHomePage(
            allowLink: false,
            repScreen: (entry, _) => Scaffold(body: Text('rep ${entry.slug}')),
          ),
        ),
        account: (home) => RepApp(home: home),
      ),
    ),
  );
  await _settle(t);
  return account;
}

/// Signs in and shows the first tab.
Future<AccountController> _enter(
  WidgetTester t,
  _Backend backend, {
  String locale = 'ar',
  Size size = const Size(400, 900),
  double textScale = 1,
}) async {
  final account = await _open(
    t,
    backend,
    locale: locale,
    size: size,
    textScale: textScale,
  );
  await _tap(t, _key(E2eIds.accountChoice(AccountChoice.marketing.name)));
  await t.enterText(_field(E2eIds.accountPhone), '01000000002');
  await t.enterText(_field(E2eIds.accountPassword), 'pass-word');
  await t.pump();
  await _tap(t, _key(E2eIds.accountSubmit));
  expect(account.open?.choice, AccountChoice.marketing);
  return account;
}

Finder _tab(String name) => _key(E2eIds.marketingTab(name));
Finder _campaignCard(String id) => _key(E2eIds.marketingCampaign(id));
Finder _in(Finder card, String text) =>
    find.descendant(of: card, matching: find.text(text));
Finder _receiptCard(String id) => find.byKey(ValueKey(id));

/// Opens the sign-up and fills it. [branch] null: none is picked.
Future<void> _fill(
  WidgetTester t, {
  String name = 'هاني عادل',
  String phone = '٠١٠١٢٣٤٥٦٧٨',
  String password = _password,
  String? branch = 'العجمي',
}) async {
  if (find.byType(MarketingJoinPage).evaluate().isEmpty) {
    await _tap(t, _key(E2eIds.accountChoice(AccountChoice.marketing.name)));
    await _tap(t, _key(E2eIds.accountNew));
  }
  await t.enterText(_field(E2eIds.joinName), name);
  await t.enterText(_field(E2eIds.joinPhone), phone);
  await t.enterText(_field(E2eIds.joinPassword), password);
  // Coming back to the details, the branch is still there.
  if (branch != null && find.text(branch).evaluate().isEmpty) {
    await t.ensureVisible(_key(E2eIds.joinBranch));
    await t.tap(_key(E2eIds.joinBranch));
    await _settle(t);
    await t.tap(find.widgetWithText(ListTile, branch));
    await _settle(t);
  }
  await _tap(t, _key(E2eIds.joinNext));
}

Future<void> _code(WidgetTester t, [String code = '123456']) async {
  await t.enterText(_field(E2eIds.joinCode), code);
  await _tap(t, _key(E2eIds.joinConfirm));
}

/// Everything the phone keeps, to compare before and after.
Future<Map<String, Object?>> _prefs() async {
  final p = await SharedPreferences.getInstance();
  return {for (final k in p.getKeys()) k: p.get(k)};
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('campaigns', () {
    testWidgets('of the branch, with their numbers', (t) async {
      final backend = _Backend();
      await _enter(t, backend);
      expect(find.text('سموحة'), findsOneWidget, reason: 'the title');
      expect(find.text('3 حملات شغالة'), findsOneWidget);
      final noor = _campaignCard('noor');
      expect(_in(noor, 'شركة النور'), findsOneWidget);
      expect(
        find.descendant(
          of: noor,
          matching: find.textContaining('وكالة المدار'),
        ),
        findsOneWidget,
      );
      expect(_in(noor, '64'), findsOneWidget);
      expect(_in(noor, '37'), findsOneWidget);
      // No agency, no stock: neither is made up.
      final free = _campaignCard('free');
      await t.ensureVisible(free);
      expect(
        find.descendant(of: free, matching: find.textContaining('الدعاية')),
        findsNothing,
      );
      expect(_in(free, 'الحملة دي مالهاش أرقام رصيد'), findsOneWidget);
      expect(_in(free, 'هدايا باقية'), findsNothing);
      // The first question names no branch, the others do.
      expect(backend.asked.first, {'action': 'campaigns'});
      expect(backend.asked.skip(1).every((a) => a['branchId'] == 'b1'), isTrue);
    });

    testWidgets('«المنتهية» shows the ended and the stopped ones', (t) async {
      await _enter(t, _Backend());
      await _tap(t, _key(E2eIds.marketingEnded));
      expect(_campaignCard('noor'), findsNothing);
      expect(_in(_campaignCard('old'), 'خلصت'), findsOneWidget);
      expect(_in(_campaignCard('off'), 'واقفة'), findsOneWidget);
    });

    testWidgets('a tap opens its balance and its receipts of today', (t) async {
      final backend = _Backend();
      await _enter(t, backend);
      await _tap(t, _campaignCard('noor'));
      expect(_receiptCard('r1'), findsOneWidget);
      expect(_receiptCard('r2'), findsNothing);
      expect(backend.asked.last['campaignId'], 'noor');
      expect(backend.asked.last, contains('since'));
      // The gifts of this campaign only, above its receipts.
      expect(find.byType(MarketingCampaignPage), findsOneWidget);
      expect(find.byType(MarketingStockCard), findsOneWidget);
      expect(find.text('مج هدية'), findsOneWidget);
      expect(_key(E2eIds.marketingPickCampaign), findsNothing);
      expect(
        t.getTopLeft(find.byType(MarketingStockCard)).dy,
        lessThan(t.getTopLeft(_receiptCard('r1')).dy),
      );
      // Its own words take the page's theme, not the error style above it.
      expect(
        t.widget<Text>(find.text('فاتورتين')).style!.fontFamily,
        startsWith('Cairo'),
      );
      // The list behind it keeps its own day.
      await t.tap(find.byType(BackButton));
      await _settle(t);
      await _tap(t, _tab('receipts'));
      expect(find.text('النهارده'), findsOneWidget);
    });

    testWidgets('its page: the filters, and the way to a receipt', (t) async {
      await _enter(t, _Backend());
      await _tap(t, _campaignCard('noor'));
      await _tap(t, find.widgetWithText(FilterChip, 'مرفوضة'));
      expect(_receiptCard('r1'), findsNothing);
      await _tap(t, _receiptCard('r3'));
      expect(find.text('سبب الرفض'), findsOneWidget);
    });

    testWidgets('gone from the branch while its page is open', (t) async {
      final backend = _Backend();
      await _enter(t, backend);
      await _tap(t, _campaignCard('noor'));
      final store = ProviderScope.containerOf(
        t.element(find.byType(MarketingCampaignPage)),
      ).read(marketingStoreProvider);
      backend.gone.add('noor');
      await store.loadCampaigns();
      await _settle(t);
      expect(find.byType(MarketingStockCard), findsNothing);
      expect(_receiptCard('r1'), findsNothing);
      expect(find.text('الحملة دي مابقتش في فرعك'), findsOneWidget);
    });
  });

  group('receipts', () {
    testWidgets('today first; the status is a filter', (t) async {
      final backend = _Backend();
      backend.receipts['b1']!.add(
        _receipt(
          'early',
          '1/1/211',
          'noor',
          at: DateTime.now().subtract(const Duration(days: 2)),
        ),
      );
      await _enter(t, backend);
      await _tap(t, _tab('receipts'));
      expect(find.text('3 فواتير'), findsOneWidget);
      expect(_receiptCard('early'), findsNothing);
      expect(
        find.descendant(
          of: _receiptCard('r1'),
          matching: find.textContaining('640'),
        ),
        findsOneWidget,
        reason: 'the total of the company, not of the paper',
      );
      expect(
        find.text('الفواتير اللي فرعها مش معروف ما بتظهرش هنا'),
        findsOneWidget,
      );
      await _tap(t, find.widgetWithText(FilterChip, 'مرفوضة'));
      expect(_receiptCard('r3'), findsOneWidget);
      expect(_receiptCard('r1'), findsNothing);
      await _tap(t, find.widgetWithText(FilterChip, 'مرفوضة'));
      await _tap(t, _key(E2eIds.marketingPickDay));
      await _tap(t, find.text('الكل').last);
      expect(_receiptCard('early'), findsOneWidget);
      await _tap(t, _key(E2eIds.marketingPickCampaign));
      await _tap(t, find.text('عرض الصيف').last);
      expect(_receiptCard('r2'), findsOneWidget);
      expect(_receiptCard('r1'), findsNothing);
    });

    for (final oldServer in [false, true]) {
      testWidgets('TAG-394: a running campaign opens on today'
          '${oldServer ? ' (older server)' : ''}', (t) async {
        final now = DateTime.now();
        final backend = _Backend()..ignoresSince = oldServer;
        backend.receipts['b1'] = [
          _receipt('now', '1/1/211', 'noor', at: now),
          for (var i = 2; i < 12; i++)
            _receipt(
              'd$i',
              '$i/1/211',
              'noor',
              at: now.subtract(Duration(days: i)),
            ),
        ];
        await _enter(t, backend);
        await _tap(t, _campaignCard('noor'));
        expect(_receiptCard('now'), findsOneWidget);
        expect(_receiptCard('d2'), findsNothing);
        expect(_key(E2eIds.marketingOlder), findsNothing);
        final store = ProviderScope.containerOf(
          t.element(find.byType(MarketingCampaignPage)),
        ).read(marketingStoreProvider);
        final day = store.today;
        final ask = backend.asked.lastWhere((a) => a['action'] == 'receipts');
        expect(
          DateTime.parse(ask['since']! as String),
          cairoStartOfDay(day.year, day.month, day.day),
        );
        expect(
          DateTime.parse(ask['before']! as String),
          cairoStartOfDay(
            day.year,
            day.month,
            day.day + 1,
          ).subtract(const Duration(milliseconds: 1)),
        );
        await _tap(t, _key(E2eIds.marketingPickDay));
        await _tap(t, find.text('الكل').last);
        expect(find.text('11 فاتورة'), findsOneWidget);
        expect(
          backend.asked.lastWhere((a) => a['action'] == 'receipts'),
          isNot(anyOf(contains('since'), contains('before'))),
        );
      });
    }

    for (final id in ['old', 'off']) {
      testWidgets('TAG-394: «$id» is over: opens on every day', (t) async {
        final backend = _Backend();
        backend.receipts['b1'] = [
          _receipt(
            'past',
            '1/1/211',
            id,
            at: DateTime.now().subtract(const Duration(days: 20)),
          ),
        ];
        await _enter(t, backend);
        await _tap(t, find.text('المنتهية'));
        await _tap(t, _campaignCard(id));
        expect(_receiptCard('past'), findsOneWidget);
        expect(
          backend.asked.lastWhere((a) => a['action'] == 'receipts'),
          isNot(contains('since')),
        );
      });
    }

    testWidgets('back closes an open choice, not the app', (t) async {
      await _enter(t, _Backend());
      await _tap(t, _tab('receipts'));
      await _tap(t, _key(E2eIds.marketingPickDay));
      expect(find.text('امبارح'), findsOneWidget);
      expect(await t.binding.handlePopRoute(), isTrue);
      await _settle(t);
      expect(find.text('امبارح'), findsNothing);
      expect(_key(E2eIds.marketingPickDay), findsOneWidget);
    });

    testWidgets('«الأقدم» adds the next page, each receipt once', (t) async {
      final now = DateTime.now();
      final backend = _Backend()..pageSize = 12;
      backend.receipts['b1'] = [
        for (var i = 0; i < 20; i++)
          _receipt(
            'p$i',
            '$i/1/211',
            'noor',
            at: now.subtract(Duration(days: i)),
          ),
      ];
      await _enter(t, backend);
      await _tap(t, _campaignCard('noor'));
      await _tap(t, _key(E2eIds.marketingPickDay));
      await _tap(t, find.text('الكل').last);
      expect(find.text('+12 فاتورة'), findsOneWidget);
      await t.scrollUntilVisible(
        _key(E2eIds.marketingOlder),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(t, _key(E2eIds.marketingOlder));
      expect(_key(E2eIds.marketingOlder), findsNothing);
      await t.scrollUntilVisible(
        find.text('20 فاتورة'),
        -400,
        scrollable: find.byType(Scrollable).first,
      );
    });

    testWidgets('details: items, gift, masked number, no picture', (t) async {
      await _enter(t, _Backend());
      await _tap(t, _campaignCard('noor'));
      await _tap(t, _receiptCard('r1'));
      expect(find.text('شوكولاتة كبيرة'), findsOneWidget);
      expect(find.text('من أصناف الشركة'), findsOneWidget);
      expect(find.text('فاوتشر 50'), findsOneWidget);
      expect(find.textContaining('010****678'), findsOneWidget);
      expect(find.text('سبب الرفض'), findsNothing);
      expect(find.byType(Image), findsNothing);
      await t.tap(find.byType(BackButton));
      await _settle(t);
      await _tap(t, _receiptCard('r3'));
      expect(find.text('سبب الرفض'), findsOneWidget);
      expect(find.text('أقل من الحد الأدنى'), findsOneWidget);
      expect(find.text('الهدايا'), findsNothing);
    });

    testWidgets('the time stays beside its day, on one line', (t) async {
      await t.runAsync(_loadFonts);
      await _enter(t, _Backend(), locale: 'en');
      await _tap(t, _campaignCard('noor'));
      await _tap(t, _receiptCard('r1'));
      final time = find.textContaining(RegExp(r'· .*\u00A0[AP]M'));
      expect(
        t.getSize(time).height,
        t.getSize(find.textContaining('010****678')).height,
      );
    });

    testWidgets('a saved Arabic reason is not shown in English', (t) async {
      await _enter(t, _Backend(), locale: 'en');
      await _tap(t, _campaignCard('noor'));
      await _tap(t, _receiptCard('r3'));
      expect(find.text('أقل من الحد الأدنى'), findsNothing);
      expect(find.text('Reason refused'), findsNothing);
      expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
    });
  });

  testWidgets('balances: left and given, each gift once', (t) async {
    await _enter(t, _Backend());
    await _tap(t, _tab('stock'));
    Finder row(String gift, String number) => find.descendant(
      of: find.ancestor(
        of: find.text(gift),
        matching: find.byType(OverflowBar),
      ),
      matching: find.text(number),
    );
    expect(row('فاوتشر 50', '37'), findsOneWidget);
    expect(row('فاوتشر 50', '12'), findsWidgets);
    expect(row('مج هدية', '0'), findsWidgets);
    // Given before its stock row was taken away: shown, with nothing left.
    expect(row('شنطة قديمة', '3'), findsWidgets);
  });

  test('a gift given by name joins its row, never twice', () {
    final lines = marketingGiftLines(
      const MarketingBalance(
        shared: false,
        rows: [
          MarketingStockRow(
            giftId: 'a',
            name: 'كوباية',
            isVoucher: false,
            left: 2,
          ),
          MarketingStockRow(
            giftId: 'a',
            name: 'كوباية',
            isVoucher: false,
            left: 3,
          ),
        ],
      ),
      MarketingSpend.fromJson(const {
        'invoices': 4,
        'gifts': [
          {'giftId': 'a', 'name': 'كوباية', 'quantity': 1},
          {'giftId': '', 'name': 'كوباية', 'quantity': 2},
        ],
      }),
    );
    expect(lines.single.left, 5);
    expect(lines.single.given, 3);
    expect(marketingGiftLines(null, null), isEmpty);
  });

  group('more than one branch', () {
    testWidgets('the header offers only the account\'s branches', (t) async {
      final backend = _Backend();
      backend.branches.add({
        'id': 'b2',
        'name': 'المنتزه',
        'chainId': 'c1',
        'chainName': 'Fathalla',
      });
      await _enter(t, backend);
      await _tap(t, _key(E2eIds.accountPlace));
      expect(find.byType(ListTile), findsNWidgets(2));
      await _tap(t, find.text('المنتزه'));
      expect(find.text('حملة واحدة شغالة'), findsOneWidget);
      expect(_in(_campaignCard('noor'), '5'), findsOneWidget);
      expect(_in(_campaignCard('noor'), '37'), findsNothing);
      await _tap(t, _tab('receipts'));
      expect(_receiptCard('r9'), findsOneWidget);
      expect(_receiptCard('r1'), findsNothing);
      final after = backend.asked.skipWhile((a) => a['branchId'] != 'b2');
      expect(after.every((a) => a['branchId'] == 'b2'), isTrue);
    });

    testWidgets('one branch: its name, and nothing to pick', (t) async {
      await _enter(t, _Backend());
      expect(_in(find.byType(SwitchPointHeader), 'سموحة'), findsOneWidget);
      expect(_key(E2eIds.accountPlace), findsNothing);
      await _tap(t, _key(E2eIds.repMenu));
      expect(_key(E2eIds.repChangeCompany), findsNothing);
    });

    testWidgets('from the menu, by a part of the name or the code', (t) async {
      final backend = _Backend();
      for (final (id, name) in [
        ('b2', 'المنتزه'),
        ('c1-211', 'ميامي'),
        ('c1-305', 'ميامي'),
      ]) {
        backend.branches.add({
          'id': id,
          'name': name,
          'chainId': 'c1',
          'chainName': 'Fathalla',
        });
      }
      await _enter(t, backend);
      final asked = backend.asked.length;
      await _tap(t, _key(E2eIds.repMenu));
      await _tap(t, _key(E2eIds.repChangeCompany));
      final search = _key(E2eIds.marketingBranchSearch);
      // Two branches of one name: the store code tells them apart.
      expect(find.text('كود 211'), findsOneWidget);
      expect(find.text('كود 305'), findsOneWidget);
      await t.enterText(search, '305');
      await _settle(t);
      expect(find.byType(ListTile), findsOneWidget);
      await t.enterText(search, 'xyz');
      await _settle(t);
      expect(find.byType(ListTile), findsNothing);
      expect(find.text('مفيش فرع بالاسم ده'), findsOneWidget);
      await t.enterText(search, 'منتزة');
      await _settle(t);
      expect(backend.asked.length, asked);
      await t.tap(find.widgetWithText(ListTile, 'المنتزه'));
      await _settle(t);
      expect(_in(find.byType(SwitchPointHeader), 'المنتزه'), findsOneWidget);
      expect(backend.asked.last['branchId'], 'b2');
    });

    testWidgets('a branch taken away while open moves to what is left', (
      t,
    ) async {
      final backend = _Backend();
      await _enter(t, backend);
      backend.branches = [
        {'id': 'b2', 'name': 'المنتزه', 'chainId': 'c1', 'chainName': ''},
      ];
      await _tap(t, _tab('receipts'));
      expect(find.text('المنتزه'), findsOneWidget);
      expect(_receiptCard('r1'), findsNothing);
    });
  });

  group('no answer is never a zero', () {
    testWidgets('from the start: a message and «حاول تاني»', (t) async {
      final backend = _Backend()..viewError = _refused('unavailable');
      await _enter(t, backend);
      expect(find.text('0'), findsNothing);
      expect(find.textContaining('حملات شغالة'), findsNothing);
      backend.viewError = null;
      await _tap(t, find.text('حاول تاني'));
      expect(_in(_campaignCard('noor'), '64'), findsOneWidget);
    });

    testWidgets('no branch in the answer: the message says so', (t) async {
      await _enter(t, _Backend()..branches = []);
      expect(
        find.text('مفيش فرع على حسابك دلوقتي. كلّم تسهيل'),
        findsOneWidget,
      );
      expect(find.text('0'), findsNothing);
    });

    testWidgets('one number: a dash in its place', (t) async {
      final backend = _Backend()..actionErrors['spend'] = _refused('internal');
      await _enter(t, backend);
      expect(_in(_campaignCard('noor'), '—'), findsOneWidget);
      expect(_in(_campaignCard('noor'), '37'), findsOneWidget);
      await _tap(t, _tab('stock'));
      expect(find.text('مش قادرين نجيب سجل الصرف دلوقتي'), findsWidgets);
      expect(find.text('—'), findsWidgets);
    });

    testWidgets('while it loads: not a zero either', (t) async {
      final backend = _Backend()..actionErrors['spend'] = 'x';
      await _enter(t, backend);
      backend
        ..actionErrors.clear()
        ..hold = Completer();
      await _tap(t, _tab('stock'));
      expect(find.text('…'), findsWidgets);
      backend.hold!.complete();
      backend.hold = null;
      await _settle(t);
      expect(find.text('…'), findsNothing);
    });

    testWidgets('later: the last numbers with their time', (t) async {
      final backend = _Backend();
      await _enter(t, backend);
      backend.viewError = _refused('unavailable');
      await t.fling(find.byType(ListView), const Offset(0, 400), 1200);
      await _settle(t);
      await t.pump(const Duration(seconds: 1));
      await t.scrollUntilVisible(
        find.textContaining('ما اتحدّثتش'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(_campaignCard('free'), findsOneWidget);
    });

    testWidgets('an empty list says it is empty', (t) async {
      final backend = _Backend()..receipts['b1'] = [];
      await _enter(t, backend);
      await _tap(t, _tab('receipts'));
      expect(find.text('مفيش فواتير هنا'), findsOneWidget);
      expect(find.text('حاول تاني'), findsNothing);
      backend.actionErrors['receipts'] = _refused('unavailable');
      await _tap(t, _key(E2eIds.marketingPickDay));
      await _tap(t, find.text('امبارح').last);
      expect(find.text('مفيش فواتير هنا'), findsNothing);
      expect(find.text('حاول تاني'), findsOneWidget);
    });
  });

  testWidgets('an account stopped while open goes out with a message', (
    t,
  ) async {
    final backend = _Backend();
    final account = await _enter(t, backend);
    backend
      ..viewError = _refused('permission-denied', 'session_ended')
      ..sessionError = AccountException.reason('person_stopped');
    await _tap(t, _tab('receipts'));
    expect(account.stage, AccountStage.none);
    expect(find.text('الحساب ده موقوف. كلّم تسهيل'), findsOneWidget);
  });

  testWidgets('the menu: name, language, dark mode and sign-out', (t) async {
    final account = await _enter(t, _Backend());
    expect(find.byType(NavigationDestination), findsNWidgets(3));
    await _tap(t, _key(E2eIds.repMenu));
    expect(find.text('هاني عادل\nسموحة'), findsOneWidget);
    expect(_key(E2eIds.accountDelete), findsOneWidget);
    await _tap(t, _key(E2eIds.repDarkMode));
    expect(
      Theme.of(t.element(_key(E2eIds.repDarkMode))).brightness,
      Brightness.dark,
    );
    await _tap(t, find.text('الإعدادات'));
    await _tap(t, _key(E2eIds.repLanguage));
    await _tap(t, find.text('English'));
    expect(find.text('Sign out'), findsOneWidget);
    await _tap(t, _key(E2eIds.repSignOut));
    expect(account.stage, AccountStage.none);
  });

  testWidgets('the menu: the account can be deleted', (t) async {
    await _enter(t, _Backend());
    await _tap(t, _key(E2eIds.repMenu));
    await _tap(t, _key(E2eIds.accountDelete));
    expect(find.byType(AccountDeleteDialog), findsOneWidget);
  });

  testWidgets('the menu: back closes it, not the app', (t) async {
    await _enter(t, _Backend());
    await _tap(t, _key(E2eIds.repMenu));
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(_key(E2eIds.repSignOut), findsNothing);
    expect(_campaignCard('noor'), findsOneWidget);
  });

  group('sign-up', () {
    testWidgets('details, code, then «طلبك وصل»; the rep stays as it was', (
      t,
    ) async {
      SharedPreferences.setMockInitialValues({'rep_queue': 'waiting receipts'});
      final join = _Join();
      await _open(t, _Backend(), join: join);
      final before = await _prefs();
      await _fill(t);
      expect(find.textContaining('01012345678'), findsOneWidget);
      expect(join.log, isNot(contains('submit')));
      await _code(t);
      expect(join.sent, {
        'name': 'هاني عادل',
        'password': _password,
        // A branch that no rep has a code for.
        'branchId': 'b7',
      });
      expect(join.signedIn, isFalse);
      expect(join.log, contains('status'));
      expect(find.text('طلبك وصل'), findsOneWidget);
      expect(_key(E2eIds.joinRefresh), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MarketingJoinWaiting),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
        findsOneWidget,
        reason: 'only «تحديث»',
      );
      // The rep's session and what waits on the phone.
      expect(_repAuth.currentUser!.uid, 'rep-1');
      expect(_repAuth.currentUser!.isAnonymous, isTrue);
      final after = await _prefs();
      for (final MapEntry(:key, :value) in before.entries) {
        expect(after[key], value, reason: key);
      }
      // Sealed: the follow-up code is not readable on the phone.
      expect('$after', isNot(contains(_track)));
      expect('$after', isNot(contains(_password)));
    });

    testWidgets('«Fathalla Market» first, every branch in it', (t) async {
      await _open(t, _Backend(), join: _Join());
      await _tap(t, _key(E2eIds.accountChoice(AccountChoice.marketing.name)));
      await _tap(t, _key(E2eIds.accountNew));
      final branches = t.widget<RepBranchField>(_key(E2eIds.joinBranch));
      expect(
        [for (final (_, name) in branches.options) name],
        ['سموحة', 'العجمي'],
      );
    });

    testWidgets('mistakes show under their fields and nothing is sent', (
      t,
    ) async {
      final join = _Join();
      await _open(t, _Backend(), join: join);
      await _fill(
        t,
        name: 'هاني',
        phone: '0123',
        password: '1234567890',
        branch: null,
      );
      expect(find.text('اكتب الاسم الثنائي، بالحروف بس.'), findsOneWidget);
      expect(
        find.text('كلمة السر لازم يكون فيها حروف، مش أرقام بس.'),
        findsOneWidget,
      );
      expect(find.text('اختار الفرع من القايمة.'), findsOneWidget);
      expect(join.log, isNot(contains('code')));
      await _fill(t, password: 'x1012345678');
      expect(find.text('ما تكتبش رقم موبايلك في كلمة السر.'), findsOneWidget);
      expect(join.log, isNot(contains('code')));
      await _fill(t);
      expect(_key(E2eIds.joinCode), findsOneWidget);
    });

    testWidgets('a wrong code, then the right one', (t) async {
      final join = _Join()
        ..confirmError = const JoinException(JoinProblem.codeWrong);
      await _open(t, _Backend(), join: join);
      await _fill(t);
      await _code(t);
      expect(find.text('الكود غلط.'), findsOneWidget);
      expect(join.log, isNot(contains('submit')));
      join.confirmError = null;
      await _code(t, '654321');
      expect(find.text('طلبك وصل'), findsOneWidget);
    });

    testWidgets('«إعادة الإرسال» waits its time', (t) async {
      final join = _Join();
      await _open(t, _Backend(), join: join);
      await _fill(t);
      expect(_key(E2eIds.joinResend), findsNothing);
      expect(find.textContaining('إعادة الإرسال بعد'), findsOneWidget);
    });

    for (final (reason, text) in [
      ('phone_in_use', 'الرقم ده متسجل قبل كده. كلّم تسهيل.'),
      ('already_member', 'عندك حساب شغال. ادخل برقم موبايلك وكلمة السر.'),
    ]) {
      testWidgets('refused by the server: $reason', (t) async {
        final join = _Join()..submitError = JoinException.reason(reason);
        await _open(t, _Backend(), join: join);
        await _fill(t);
        await _code(t);
        expect(find.text(text), findsOneWidget);
        expect(join.log.last, 'signOut');
        expect(join.signedIn, isFalse);
        expect(_repAuth.currentUser!.uid, 'rep-1');
        expect((await _prefs()).keys, isNot(contains('marketing_join_v1')));
      });
    }

    testWidgets('left at the code: signed out, nothing kept', (t) async {
      final join = _Join();
      await _open(t, _Backend(), join: join);
      await _fill(t);
      expect(await t.binding.handlePopRoute(), isTrue);
      await _settle(t);
      // Back to the details, then out.
      expect(_key(E2eIds.joinNext), findsOneWidget);
      await t.binding.handlePopRoute();
      await _settle(t);
      expect(find.byType(MarketingJoinPage), findsNothing);
      expect(join.log.last, 'signOut');
      expect(join.log, isNot(contains('submit')));
      expect(_repAuth.currentUser!.uid, 'rep-1');
      expect((await _prefs()).keys, isNot(contains('marketing_join_v1')));
    });

    testWidgets('no list of branches: said, and asked again', (t) async {
      final join = _Join()
        ..loadError = const JoinException(JoinProblem.offline);
      await _open(t, _Backend(), join: join);
      await _tap(t, _key(E2eIds.accountChoice(AccountChoice.marketing.name)));
      await _tap(t, _key(E2eIds.accountNew));
      expect(find.text('لا يوجد اتصال'), findsOneWidget);
      join.loadError = null;
      await _tap(t, find.text('حاول تاني'));
      expect(_key(E2eIds.joinName), findsOneWidget);
    });

    testWidgets('no secret in what the app writes down', (t) async {
      final lines = <String>[];
      final print = debugPrint;
      debugPrint = (message, {wrapWidth}) => lines.add('$message');
      addTearDown(() => debugPrint = print);
      final join = _Join()..submitError = StateError('no answer');
      await _open(t, _Backend(), join: join);
      await _fill(t);
      await _code(t);
      join.submitError = null;
      await _fill(t);
      join.statusError = StateError('no answer');
      await _code(t);
      debugPrint = print;
      expect(find.text('ما قدرناش نحدّث. جرّب تاني.'), findsOneWidget);
      final all = [
        ...lines,
        '${const JoinTicket(requestId: 'req-1', track: _track)}',
        '${JoinException.from(StateError('$_password $_track'))}',
      ].join('\n');
      for (final secret in [_password, _track, '1012345678', '٠١٠١٢٣٤٥٦٧٨']) {
        expect(all, isNot(contains(secret)));
      }
      expect(join.signedIn, isFalse);
    });
  });

  group('the sent request, after the app was closed', () {
    Future<_Join> waiting(WidgetTester t, JoinStatus answer) async {
      await _joinStore().save(
        const JoinTicket(requestId: 'req-1', track: _track),
      );
      final join = _Join()..answer = answer;
      await _open(t, _Backend(), join: join);
      await _tap(t, _key(E2eIds.accountChoice(AccountChoice.marketing.name)));
      return join;
    }

    testWidgets('still waiting, then approved by «تحديث»', (t) async {
      final join = await waiting(t, JoinStatus.pending);
      expect(find.textContaining('لسه مستني الموافقة'), findsOneWidget);
      expect(_key(E2eIds.accountPhone), findsNothing);
      join.answer = JoinStatus.approved;
      await _tap(t, _key(E2eIds.joinRefresh));
      expect(find.text('تمت الموافقة'), findsOneWidget);
      await _tap(t, _key(E2eIds.joinEnter));
      expect(_key(E2eIds.accountPhone), findsOneWidget);
      expect((await _prefs()).keys, isNot(contains('marketing_join_v1')));
    });

    testWidgets('refused: said clearly, a new account can start', (t) async {
      await waiting(t, JoinStatus.rejected);
      expect(find.text('الطلب اترفض'), findsOneWidget);
      await _tap(t, _key(E2eIds.accountNew));
      expect(find.byType(MarketingJoinPage), findsOneWidget);
      expect((await _prefs()).keys, isNot(contains('marketing_join_v1')));
    });

    testWidgets('the server does not know it: the sign-in fields', (t) async {
      await waiting(t, JoinStatus.unknown);
      expect(_key(E2eIds.accountPhone), findsOneWidget);
    });

    testWidgets('the other choices do not see it', (t) async {
      await waiting(t, JoinStatus.pending);
      await _tap(t, _key(E2eIds.accountChoice(AccountChoice.product.name)));
      expect(_key(E2eIds.accountPhone), findsOneWidget);
    });

    testWidgets('lost: the sign-in says it is waiting', (t) async {
      final backend = _Backend()
        ..sessionError = AccountException.reason('person_pending');
      await _open(t, backend);
      await _tap(t, _key(E2eIds.accountChoice(AccountChoice.marketing.name)));
      await t.enterText(_field(E2eIds.accountPhone), '01000000002');
      await t.enterText(_field(E2eIds.accountPassword), 'pass-word');
      await t.pump();
      await _tap(t, _key(E2eIds.accountSubmit));
      expect(find.text('حسابك لسه مستني الموافقة'), findsOneWidget);
    });
  });

  test('phone numbers, names and passwords', () {
    expect(egyptMobile('٠١٠١٢٣٤٥٦٧٨'), '+201012345678');
    expect(egyptMobile('+20 101 234 5678'), '+201012345678');
    expect(egyptMobile('01312345678'), isNull);
    expect(personName('  هاني   عادل '), 'هاني عادل');
    expect(personName('هاني'), isNull);
    expect(personName('هاني 123'), isNull);
    expect(passwordProblem('short1', null), JoinProblem.passShort);
    expect(passwordProblem(' leading9', null), JoinProblem.passSpace);
    expect(passwordProblem(_password, '+201012345678'), isNull);
  });

  test('the sources: nothing read, nothing written, one Firebase app', () {
    final files = [
      for (final f in Directory(
        'lib/features/app_account',
      ).listSync(recursive: true))
        if (f is File && f.path.contains('marketing_')) f,
    ];
    expect(files.length, greaterThanOrEqualTo(7));
    for (final f in files) {
      final code = f.readAsStringSync().replaceAll(
        RegExp(r'^\s*//.*$', multiLine: true),
        '',
      );
      expect(
        code,
        isNot(
          contains(
            RegExp('cloud_firestore|firestoreProvider|firebase_storage'),
          ),
        ),
        reason: f.path,
      );
      expect(code, isNot(contains(RegExp(r'\bFirebase\w*\.instance\b'))));
      for (final m in RegExp(r'instanceFor\(\s*([^,)]*)').allMatches(code)) {
        expect(m[1], 'app: _app', reason: f.path);
      }
    }
  });

  for (final locale in ['ar', 'en', 'hi']) {
    testWidgets('fits a 320 phone with large text ($locale)', (t) async {
      void check() {
        expect(t.takeException(), isNull);
        for (final b in t.widgetList<Text>(
          find.descendant(
            of: find.byWidgetPredicate((w) => w is ButtonStyleButton),
            matching: find.byType(Text),
          ),
        )) {
          expect(
            b.data!.split(' ').length,
            lessThanOrEqualTo(2),
            reason: b.data,
          );
        }
        if (locale == 'ar') return;
        // Names come from the server in Arabic; the app's own words do not.
        final own = {
          for (final b in t.widgetList<NavigationDestination>(
            find.byType(NavigationDestination),
          ))
            b.label,
        };
        expect(own.join(), isNot(contains(RegExp('[\u0600-\u06ff]'))));
      }

      const size = Size(320, 640);
      final backend = _Backend();
      backend.branches.add({
        'id': 'b2',
        'name': 'المنتزه الجديدة أمام المحطة',
        'chainId': 'c1',
        'chainName': 'Fathalla',
      });
      await _enter(t, backend, locale: locale, size: size, textScale: 1.3);
      check();
      for (final tab in ['receipts', 'stock', 'campaigns']) {
        await _tap(t, _tab(tab));
        check();
      }
      await _tap(t, _key(E2eIds.repMenu));
      check();
      await _tap(t, _key(E2eIds.repChangeCompany));
      check();
      await t.binding.handlePopRoute();
      await _settle(t);
      await _tap(t, _campaignCard('noor'));
      check();
      await _tap(t, _receiptCard('r3'));
      check();

      SharedPreferences.setMockInitialValues({});
      await _open(
        t,
        _Backend(),
        join: _Join(),
        locale: locale,
        size: size,
        textScale: 1.3,
      );
      await _fill(t, name: 'x', phone: '1', password: '1', branch: null);
      check();
      await _fill(t);
      check();
      await _code(t);
      check();
    });
  }

  testWidgets('a screen reader gets each number with its label', (t) async {
    final handle = t.ensureSemantics();
    await _enter(t, _Backend());
    expect(
      find.bySemanticsLabel(RegExp('64\\s*فواتير مقبولة')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('37\\s*هدايا باقية')), findsOneWidget);
    handle.dispose();
  });

  // TAG325_SHOTS=<folder> flutter test ... --name pictures
  final shots = Platform.environment['TAG325_SHOTS'];
  testWidgets('pictures', skip: shots == null, (t) async {
    WidgetsApp.debugAllowBannerOverride = false;
    addTearDown(() => WidgetsApp.debugAllowBannerOverride = true);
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
      final join = _Join();
      await _open(
        t,
        _Backend(),
        join: join,
        locale: locale,
        size: size,
        textScale: scale,
      );
      await _tap(t, _key(E2eIds.accountChoice(AccountChoice.marketing.name)));
      await _tap(t, _key(E2eIds.accountNew));
      await shot('$locale-1-join');
      await _fill(t);
      await shot('$locale-2-code');
      await _code(t);
      await shot('$locale-3-waiting');

      SharedPreferences.setMockInitialValues({});
      final backend = _Backend();
      backend.branches.add({
        'id': 'b2',
        'name': 'المنتزه',
        'chainId': 'c1',
        'chainName': 'Fathalla',
      });
      await _enter(t, backend, locale: locale, size: size, textScale: scale);
      await shot('$locale-4-campaigns');
      await _tap(t, _campaignCard('noor'));
      await shot('$locale-5-campaign');
      await t.tap(find.byType(BackButton));
      await _settle(t);
      await _tap(t, _tab('receipts'));
      await shot('$locale-6-receipts');
      await _tap(t, _receiptCard('r3'));
      await shot('$locale-7-receipt');
      await t.tap(find.byType(BackButton));
      await _settle(t);
      await _tap(t, _tab('stock'));
      await shot('$locale-8-stock');
      await _tap(t, _key(E2eIds.accountPlace));
      await shot('$locale-9-branches');
      await t.binding.handlePopRoute();
      await _settle(t);
      await _tap(t, _key(E2eIds.repMenu));
      if (locale == 'ar') await _tap(t, _key(E2eIds.repDarkMode));
      await shot('$locale-10-menu');
      if (locale == 'ar') {
        await t.binding.handlePopRoute();
        await _settle(t);
        await _tap(t, _tab('campaigns'));
        await _tap(t, _campaignCard('noor'));
        await shot('ar-11-campaign-dark');
      }
    }
  });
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
