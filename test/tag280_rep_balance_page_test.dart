// TAG-280: the rep app's «الرصيد»: one short page for the rep's own branch,
// with what is left and what was given; saved numbers are never shown as new.
import 'dart:async';
import 'dart:io';

import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_spend.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_stock.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_store.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_stock_page.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/domain/receipt_gift.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _mini = PortalBranchOption(id: 'b2', name: 'سموحة ميني');

Map<String, dynamic> _row(String branch, String id, String gift, int left) => {
  'giftId': gift,
  'name': gift,
  'allocatedQuantity': 100,
  'remainingQuantity': left,
  'branchName': branch,
  'branchId': id,
  'giftType': 'product',
};

Map<String, dynamic> _campaign({
  String name = 'مهرجان تجريبي',
  List<String> ids = const ['b1', 'b2'],
  List<String> names = const ['سموحة', 'سموحة ميني'],
  List<Map<String, dynamic>>? rows,
}) => {
  'eventName': name,
  'targetCompany': 'acme',
  'companySlug': 'acme',
  'isActive': true,
  'isPromoterActive': true,
  'gameType': 'wheel',
  'branchIds': ids,
  'branchNames': names,
  'allocatedPrizes': rows ??
      [_row('سموحة', 'b1', 'مج', 7), _row('سموحة ميني', 'b2', 'مج', 20), _row('سموحة ميني', 'b2', 'كاب', 0)],
};

EventModel _event(Map<String, dynamic> m, [String id = 'Ev1']) => EventModel.fromFirestoreMap(id, m);

BranchSpend _spend(Map<String, int> gifts) => BranchSpend(
  invoices: 1,
  gifts: [for (final g in gifts.entries) ReceiptGift(id: g.key, name: g.key, quantity: g.value)],
);

late FakeFirebaseFirestore _fs;
late List<BranchSpendQuery> _asked;
late Future<BranchSpend> Function(BranchSpendQuery q) _answer;

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(
  WidgetTester t, {
  Size size = const Size(412, 860),
  String lang = 'ar',
  double text = 1,
  bool app = true,
  PortalBranchOption? branch = _mini,
  Map<String, Map<String, dynamic>>? campaigns,
  Widget? home,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  _fs = FakeFirebaseFirestore();
  final data = campaigns ?? {'Ev1': _campaign()};
  for (final e in data.entries) {
    await _fs.collection('events').doc(e.key).set(e.value);
  }
  if (branch != null) await RepBranchStore().remember(branch);
  final container = ProviderContainer(
    overrides: [
      firestoreProvider.overrideWithValue(_fs),
      firebaseAuthProvider.overrideWithValue(
        MockFirebaseAuth(signedIn: true, mockUser: MockUser(isAnonymous: true, uid: 'rep')),
      ),
      branchSpendLoaderProvider.overrideWithValue((q) {
        _asked.add(q);
        return _answer(q);
      }),
    ],
  );
  addTearDown(container.dispose);
  container.read(localeProvider.notifier).state = Locale(lang);
  final screen = home ??
      ClientReceiptUploadScreen(
        companySlug: 'acme',
        appHost: app ? RepAppHost(onLoadState: (_) {}, onChangeCompany: () {}) : null,
      );
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: app ? RepApp(home: screen) : MaterialApp(home: screen),
    ),
  );
  await _settle(t);
}

Future<void> _balance(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey(E2eIds.repMenu)));
  await _settle(t);
  await t.tap(find.byKey(const ValueKey(E2eIds.promoterGiftBalance)));
  await _settle(t);
}

Future<void> _tap(WidgetTester t, String text) async {
  await t.tap(find.text(text).last);
  await _settle(t);
}

Widget _page(ValueNotifier<RepStockNow> stock) => RepStockPage(
  stock: stock,
  branch: _mini,
  index: PortalBranchIndex.build(stock.value.events),
);

void main() {
  setUpAll(() async {
    final loader = FontLoader('Cairo');
    for (final f in Directory('assets/fonts/cairo_static').listSync().whereType<File>()) {
      if (f.path.endsWith('.ttf')) loader.addFont(f.readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await loader.load();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _asked = [];
    _answer = (_) async => _spend({'مج': 3});
  });

  testWidgets('own branch: only its gifts, no branch or campaign name', (t) async {
    await _open(t);
    await _balance(t);
    expect(find.byType(RepStockPage), findsOneWidget);
    final page = find.byType(RepStockPage);
    expect(find.descendant(of: page, matching: find.text('سموحة ميني')), findsNothing);
    expect(find.descendant(of: page, matching: find.text('مهرجان تجريبي')), findsNothing);
    expect(find.text('20 هدية'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('7'), findsNothing);
  });

  testWidgets('no branch yet: the picker first; closing it opens nothing', (t) async {
    await _open(t, branch: null);
    await _balance(t);
    expect(find.byKey(const ValueKey('rep_branch_search')), findsOneWidget);
    await t.tapAt(const Offset(20, 20));
    await _settle(t);
    expect(find.byType(RepStockPage), findsNothing);
    expect(find.byType(CampaignGiftBalanceDialog), findsNothing);

    await _balance(t);
    await _tap(t, 'سموحة ميني');
    await t.tap(find.byWidgetPredicate((w) => w.runtimeType.toString().contains('FilledButton')).last);
    await _settle(t);
    expect(find.byType(RepStockPage), findsOneWidget);
    expect(find.text('20 هدية'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the web link keeps its window', (t) async {
    await _open(t, app: false);
    await t.tap(find.text('الرصيد').first);
    await _settle(t);
    expect(find.byType(RepStockPage), findsNothing);
    expect(find.byType(CampaignGiftBalanceDialog), findsOneWidget);
    expect(find.textContaining('أرقام محفوظة'), findsNothing);
  });

  testWidgets('all campaigns: one without this branch is left out, never «finished»', (t) async {
    await _open(t, campaigns: {
      'Ev1': _campaign(name: 'حملة الفرع'),
      'Ev2': _campaign(
        name: 'حملة تانية',
        ids: ['b1'],
        names: ['سموحة'],
        rows: [_row('سموحة', 'b1', 'قلم', 9)],
      ),
    });
    await _balance(t);
    final page = find.byType(RepStockPage);
    expect(page, findsOneWidget);
    expect(find.text('20 هدية'), findsOneWidget);
    // One campaign is left, so its name says nothing.
    expect(find.descendant(of: page, matching: find.text('حملة الفرع')), findsNothing);
    expect(find.descendant(of: page, matching: find.text('حملة تانية')), findsNothing);
    expect(find.text('قلم'), findsNothing);
    await _tap(t, 'المنصرف');
    expect(_asked.map((q) => q.campaignId).toSet(), {'Ev1'});
  });

  testWidgets('saved numbers say so; the same numbers confirmed take it away', (t) async {
    final stock = ValueNotifier<RepStockNow>((events: [_event(_campaign())], confirmed: false));
    await _open(t, home: _page(stock));
    expect(find.textContaining('أرقام محفوظة'), findsOneWidget);
    expect(find.textContaining('آخر تحديث'), findsNothing);
    stock.value = (events: stock.value.events, confirmed: true);
    await _settle(t);
    expect(find.textContaining('أرقام محفوظة'), findsNothing);
    expect(find.textContaining('آخر تحديث'), findsOneWidget);
  });

  testWidgets('given: today is the call already made early, then the other days', (t) async {
    await _open(t);
    expect(_asked, hasLength(1), reason: 'asked early for today (TAG-257)');
    final held = Completer<BranchSpend>();
    await _balance(t);
    expect(_asked, hasLength(1), reason: 'the stock tab asks for nothing');
    _answer = (_) => held.future;
    await _tap(t, 'المنصرف');
    expect(_asked.toSet(), hasLength(1), reason: 'the same question');
    expect(find.text('3 هدايا'), findsOneWidget);
    expect(find.text('كاب'), findsNothing, reason: 'not given');
    held.complete(_spend({'مج': 3}));
    await _settle(t);

    _answer = (_) async => _spend({});
    await _tap(t, 'امبارح');
    final now = DateTime.now();
    expect(_asked.last.day, DateTime(now.year, now.month, now.day - 1));
    expect(find.text('مفيش هدايا اتصرفت'), findsOneWidget);

    _answer = (_) async => _spend({'مج': 11, 'لعبة قديمة': 2});
    await _tap(t, 'الكل');
    expect(_asked.last.day, isNull);
    expect(find.text('13 هدية'), findsOneWidget);
    expect(find.text('لعبة قديمة'), findsOneWidget, reason: 'the lines add up to the total');
  });

  testWidgets('given: a failure is never a zero and can be tried again', (t) async {
    _answer = (_) async => throw StateError('no net');
    final stock = ValueNotifier<RepStockNow>((events: [_event(_campaign())], confirmed: true));
    await _open(t, home: _page(stock));
    await _tap(t, 'المنصرف');
    expect(find.text('مش قادرين نجيب سجل الصرف دلوقتي'), findsOneWidget);
    expect(find.text('مفيش هدايا اتصرفت'), findsNothing);
    _answer = (_) async => _spend({'مج': 4});
    await _tap(t, 'حاول تاني');
    expect(find.text('4 هدايا'), findsOneWidget);
  });

  testWidgets('TAG-390: given: a failure is asked again when the net is back', (t) async {
    _answer = (_) async => throw StateError('no net');
    final event = _event(_campaign());
    final stock = ValueNotifier<RepStockNow>((events: [event], confirmed: false));
    await _open(t, home: _page(stock));
    await _tap(t, 'المنصرف');
    expect(find.text('مش قادرين نجيب سجل الصرف دلوقتي'), findsOneWidget);
    _answer = (_) async => _spend({'مج': 4});
    final before = _asked.length;
    stock.value = (events: [event], confirmed: true);
    await _settle(t);
    await t.pump(const Duration(seconds: 2));
    await _settle(t);
    expect(find.text('4 هدايا'), findsOneWidget);
    // Told twice that the server is there: one question.
    stock.value = (events: [event], confirmed: true);
    await _settle(t);
    await t.pump(const Duration(seconds: 2));
    expect(_asked.length, before + 1);
  });

  testWidgets('given: a gift handed out while the page is open updates it', (t) async {
    final stock = ValueNotifier<RepStockNow>((events: [_event(_campaign())], confirmed: true));
    await _open(t, home: _page(stock));
    await _tap(t, 'المنصرف');
    expect(find.text('3 هدايا'), findsOneWidget);
    _answer = (_) async => _spend({'مج': 4});
    stock.value = (events: [_event(_campaign(rows: [_row('سموحة ميني', 'b2', 'مج', 19)]))], confirmed: true);
    await _settle(t);
    await t.pump(const Duration(seconds: 1));
    await _settle(t);
    expect(find.text('4 هدايا'), findsOneWidget);
  });

  for (final (id, saved) in [('Ev1', false), ('', true)]) {
    testWidgets('the old window in the app, ${saved ? 'nothing' : 'numbers'} from the server', (t) async {
      final e = _event(_campaign(ids: [], names: [], rows: [_row('', '', 'مج', 50)]), id);
      await _open(t, home: CampaignGiftBalanceDialog(event: e));
      expect(find.textContaining('أرقام محفوظة'), saved ? findsOneWidget : findsNothing);
    });
  }

  for (final lang in ['ar', 'en', 'hi']) {
    for (final size in const [Size(360, 640), Size(780, 360)]) {
      testWidgets('fits at $size in $lang with large text', (t) async {
        final stock = ValueNotifier<RepStockNow>((
          events: [_event(_campaign(name: 'مهرجان طويل الاسم جدا جدا')), _event(_campaign(), 'Ev2')],
          confirmed: false,
        ));
        await _open(t, size: size, lang: lang, text: 1.3, home: _page(stock));
        expect(t.takeException(), isNull);
        await _tap(t, switch (lang) { 'ar' => 'المنصرف', 'hi' => 'दिए गए', _ => 'Given' });
        expect(t.takeException(), isNull);
        for (final r in t.renderObjectList<RenderParagraph>(find.byType(RichText))) {
          expect(r.didExceedMaxLines, isFalse, reason: r.text.toPlainText());
        }
      });
    }
  }
}
