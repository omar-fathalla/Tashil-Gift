// TAG-109: the gift stock dialog rebuilt with the M3 kit. These tests pin
// what the delegate journeys (Maestro, Patrol) read and that the numbers did
// not change with the new layout.
import 'package:al_mraay/core/design/m3_scope.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _branch = 'فرع سموحة';

EventModel _event() => EventModel(
      id: 'ev_tag109',
      eventName: 'حملة الشتاء',
      targetCompany: 'يونيليفر',
      companySlug: 'unilever',
      minimumSpend: 100,
      branchIds: const ['b1'],
      branchNames: const [_branch],
      allocatedPrizes: [
        AllocatedPrize(
          giftId: 'v150',
          name: 'قسيمة شراء 150 جنيه',
          allocatedQuantity: 5,
          remainingQuantity: 5,
          branchId: 'b1',
          branchName: _branch,
          unitValue: 150,
          giftType: 'voucher',
        ),
        AllocatedPrize(
          giftId: 'clear90',
          name: 'كلير 90 مل',
          allocatedQuantity: 4,
          remainingQuantity: 1,
          branchId: 'b1',
          branchName: _branch,
          unitValue: 0,
          giftType: 'product',
        ),
      ],
    );

Future<FakeFirebaseFirestore> _db({bool withReceipts = true}) async {
  final db = FakeFirebaseFirestore();
  if (!withReceipts) return db;
  final now = Timestamp.fromDate(DateTime.now());
  // New path: claimed_gifts with quantities and voucher values.
  await db.collection('receipts_transactions').doc('r1').set({
    'companySlug': 'unilever',
    'event_id': 'ev_tag109',
    'is_valid': true,
    'created_at': now,
    'branch_detected': _branch,
    'claimed_gifts': [
      {'giftId': 'v150', 'giftName': 'قسيمة شراء 150 جنيه', 'quantity': 2, 'unitValue': 150, 'isVoucher': true},
    ],
  });
  // Old path: no claimed_gifts, only prizes_won.
  await db.collection('receipts_transactions').doc('r2').set({
    'companySlug': 'unilever',
    'event_id': 'ev_tag109',
    'is_valid': true,
    'created_at': now,
    'branch_detected': _branch,
    'prizes_won': ['كلير 90 مل'],
  });
  // Rejected: never counted.
  await db.collection('receipts_transactions').doc('r3').set({
    'companySlug': 'unilever',
    'event_id': 'ev_tag109',
    'is_valid': false,
    'created_at': now,
    'branch_detected': _branch,
    'prizes_won': ['كلير 90 مل'],
  });
  return db;
}

Widget _host(Widget child, FakeFirebaseFirestore db, {bool dark = false, String lang = 'ar'}) =>
    ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        localeProvider.overrideWith((ref) => Locale(lang)),
      ],
      child: legacy.MaterialApp(
        theme: legacy.ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        home: legacy.Scaffold(body: child),
      ),
    );

Future<void> _size(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// The ListTile that holds [text], so a test can check that two texts share
/// one row (Maestro matches «name.*X من إجمالي Y.*» on one element).
Finder _tileOf(String text) => find.ancestor(of: find.text(text), matching: find.byType(ListTile));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final dark in [false, true]) {
    testWidgets('360dp ${dark ? 'dark' : 'light'}: daily view keeps the journey texts and numbers',
        (tester) async {
      await _size(tester, const Size(360, 780));
      final db = await _db();
      await tester.pumpWidget(_host(CampaignGiftBalanceDialog(event: _event()), db, dark: dark));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('رصيد ومخزون الهدايا'), findsOneWidget);
      expect(find.text('إغلاق نافذة الرصيد'), findsOneWidget);

      // Name and «… 5 من إجمالي 5» in the same row.
      final row = _tileOf('قسيمة شراء 150 جنيه');
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.textContaining(RegExp('5 من إجمالي 5'))),
        findsOneWidget,
      );

      // Same numbers as before: 2 vouchers (claimed_gifts) + 1 product
      // (prizes_won) on 2 accepted receipts; the rejected one is skipped.
      expect(find.text('3 قطعة'), findsOneWidget);
      expect(find.text('2 فاتورة'), findsOneWidget);
      expect(find.text('300 ج.م'), findsOneWidget);
      expect(
        find.descendant(of: _tileOf('قسيمة شراء 150 جنيه'), matching: find.text('2 قطعة')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _tileOf('كلير 90 مل'), matching: find.text('1 قطعة')),
        findsOneWidget,
      );
    });
  }

  testWidgets('no receipts: «0 فاتورة» is one text', (tester) async {
    await _size(tester, const Size(360, 780));
    final db = await _db(withReceipts: false);
    await tester.pumpWidget(_host(CampaignGiftBalanceDialog(event: _event()), db));
    await tester.pumpAndSettle();
    expect(find.text('0 فاتورة'), findsOneWidget);
    expect(find.text('0 قطعة'), findsNWidgets(3)); // total + each gift
  });

  testWidgets('Maestro texts as semantics: «0 فاتورة» alone, gift name with its remaining',
      (tester) async {
    final handle = tester.ensureSemantics();
    await _size(tester, const Size(360, 780));
    final db = await _db(withReceipts: false);
    await tester.pumpWidget(_host(CampaignGiftBalanceDialog(event: _event()), db));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('0 فاتورة'), findsOneWidget);
    expect(find.bySemanticsLabel('رصيد ومخزون الهدايا'), findsOneWidget);
    expect(find.bySemanticsLabel('إغلاق نافذة الرصيد'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'قسيمة شراء 150 جنيه[\s\S]*5 من إجمالي 5')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('stock view: remaining in the gift row, status label, kit theme', (tester) async {
    await _size(tester, const Size(360, 780));
    final db = await _db();
    await tester.pumpWidget(_host(CampaignGiftBalanceDialog(event: _event()), db));
    await tester.pumpAndSettle();

    await tester.tap(find.text('رصيد ومخزون الهدايا'));
    await tester.pumpAndSettle();

    expect(find.text('رصيد ومخزون الهدايا المتبقي'), findsOneWidget);
    expect(
      find.descendant(of: _tileOf('كلير 90 مل'), matching: find.text('متبقي 1 من إجمالي 4')),
      findsOneWidget,
    );
    expect(find.descendant(of: _tileOf('كلير 90 مل'), matching: find.text('متبقي قليل')), findsOneWidget);
    expect(find.descendant(of: _tileOf('قسيمة شراء 150 جنيه'), matching: find.text('متوفر')), findsOneWidget);
    expect(find.text('6 / 9'), findsOneWidget);

    final ctx = tester.element(find.text('كلير 90 مل'));
    expect(
      Theme.of(ctx).textTheme.titleMedium?.fontFamily,
      M3Scope.themeFor(legacy.ThemeData()).textTheme.titleMedium?.fontFamily,
    );
  });

  testWidgets('date navigation: previous day has nothing, all time counts again', (tester) async {
    await _size(tester, const Size(360, 780));
    final db = await _db();
    await tester.pumpWidget(_host(CampaignGiftBalanceDialog(event: _event()), db));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('اليوم السابق'));
    await tester.pumpAndSettle();
    expect(find.text('0 فاتورة'), findsOneWidget);

    await tester.tap(find.text('إجمالي الحملة'));
    await tester.pumpAndSettle();
    expect(find.text('2 فاتورة'), findsOneWidget);

    await tester.tap(find.text('الرجوع لليوم الحالي'));
    await tester.pumpAndSettle();
    expect(find.text('2 فاتورة'), findsOneWidget);
  });

  testWidgets('wide (>= 600dp): a basic dialog, not full screen', (tester) async {
    await _size(tester, const Size(1000, 900));
    final db = await _db();
    await tester.pumpWidget(_host(CampaignGiftBalanceDialog(event: _event()), db));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('إغلاق نافذة الرصيد'), findsOneWidget);
  });

  testWidgets('English is left to right', (tester) async {
    await _size(tester, const Size(360, 780));
    final db = await _db();
    await tester.pumpWidget(_host(CampaignGiftBalanceDialog(event: _event()), db, lang: 'en'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final ctx = tester.element(find.text('قسيمة شراء 150 جنيه'));
    expect(Directionality.of(ctx), TextDirection.ltr);
  });

  testWidgets('a pinned branch from SharedPreferences is selected', (tester) async {
    SharedPreferences.setMockInitialValues({'pinned_branch_global': _branch});
    await _size(tester, const Size(360, 780));
    final db = await _db();
    await tester.pumpWidget(_host(CampaignGiftBalanceDialog(event: _event()), db));
    await tester.pumpAndSettle();
    expect(find.text('إلغاء التثبيت'), findsOneWidget);
  });

  testWidgets('show() opens it and «إغلاق نافذة الرصيد» closes it', (tester) async {
    await _size(tester, const Size(360, 780));
    final db = await _db();
    await tester.pumpWidget(_host(
      Builder(
        builder: (context) => Center(
          child: legacy.TextButton(
            onPressed: () => CampaignGiftBalanceDialog.show(context, _event()),
            child: const Text('open'),
          ),
        ),
      ),
      db,
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('رصيد ومخزون الهدايا'), findsOneWidget);

    await tester.tap(find.text('إغلاق نافذة الرصيد'));
    await tester.pumpAndSettle();
    expect(find.text('رصيد ومخزون الهدايا'), findsNothing);
  });

  // TAG-113: English and Hindi show no fixed Arabic text, and the numbers are
  // the same in every language. Arabic left on screen is the campaign's data
  // (branch and gift names) only.
  for (final lang in ['en', 'hi']) {
    testWidgets('$lang: same numbers, no fixed Arabic text', (tester) async {
      await _size(tester, const Size(360, 1200));
      final db = await _db();
      await tester.pumpWidget(_host(CampaignGiftBalanceDialog(event: _event()), db, lang: lang));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final s = AppStrings.fromLocale(lang);
      expect(find.text(s.repBalancePieces(3)), findsOneWidget);
      expect(find.text(s.repBalanceInvoices(2)), findsOneWidget);
      // TAG-134: the currency follows the language (EGP in en/hi).
      expect(find.text('300 EGP'), findsOneWidget);
      expect(find.text(s.repBalanceDisbursedToday), findsNWidgets(2));

      const data = ['قسيمة شراء 150 جنيه', 'كلير 90 مل', _branch, 'حملة الشتاء', 'يونيليفر', 'ج.م'];
      final arabic = RegExp(r'[؀-ۿ]');
      final leftovers = <String>[];
      for (final w in tester.widgetList<Text>(find.byType(Text))) {
        var t = w.data ?? w.textSpan?.toPlainText() ?? '';
        for (final d in data) {
          t = t.replaceAll(d, '');
        }
        if (arabic.hasMatch(t)) leftovers.add(w.data ?? w.textSpan!.toPlainText());
      }
      expect(leftovers, isEmpty);

      // The date line and the «back to today» chip on another day.
      await tester.tap(find.byTooltip(s.previousDayTooltip));
      await tester.pumpAndSettle();
      expect(find.text(s.repBalanceBackToToday), findsOneWidget);
      expect(find.text(s.repBalanceInvoices(0)), findsOneWidget);
    });
  }
}
