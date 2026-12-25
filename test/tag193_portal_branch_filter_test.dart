// TAG-193: one saved branch for the whole brand portal. Every section and
// export shows that branch only; a receipt is never guessed into a branch.
import 'dart:convert';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/daily_sales_aggregation_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/utils/file_download_stub.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/presentation/company_manager_portal_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/portal_branch_scope.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/portal_branch_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart' as xl;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _smouha = PortalBranchOption(id: 'b1', name: 'فرع سموحة');
const _mini = PortalBranchOption(id: 'b2', name: 'فرع سموحة ميني');

AllocatedPrize _row(int allocated, int remaining, String id, String name, {bool voucher = false}) => AllocatedPrize(
      giftId: voucher ? 'v50' : 'g1',
      name: voucher ? 'فاوتشر 50 جنيه' : 'كوب',
      giftType: voucher ? 'voucher' : 'product',
      unitValue: voucher ? 50 : 0,
      allocatedQuantity: allocated,
      remainingQuantity: remaining,
      branchId: id,
      branchName: name,
    );

EventModel _event(
  String id, {
  String slug = 'co',
  List<String> ids = const ['b1', 'b2'],
  List<String> names = const ['فرع سموحة', 'فرع سموحة ميني'],
  List<AllocatedPrize> prizes = const [],
  bool all = false,
}) =>
    EventModel(
      id: id,
      eventName: 'حملة $id',
      targetCompany: 'شركة',
      companySlug: slug,
      minimumSpend: 0,
      requiredProducts: const [],
      branchIds: ids,
      branchNames: names,
      isAllBranches: all,
      allocatedPrizes: prizes,
      startDate: DateTime(2026, 12, id == 'a' ? 10 : 1),
      endDate: DateTime(2027, 12, 1),
    );

Map<String, dynamic> _receipt({String campaign = 'a', String? id, String? name, String number = '1'}) => {
      'campaignId': campaign,
      'branch_id': ?id,
      'canonical_branch': ?name,
      'receipt_number': number,
    };

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  tearDown(() {
    debugLastDownloadBytes = null;
    debugLastDownloadFileName = null;
    debugLastDownloadMimeType = null;
  });
  final ar = AppStrings.fromLocale('ar');

  group('which branch a receipt belongs to', () {
    final index = PortalBranchIndex.build([_event('a')]);
    String? branch(Map<String, dynamic> r) => index.branchOf(r)?.id;

    test('the saved id decides, whatever the name says', () {
      expect(branch(_receipt(id: 'b2', name: 'فرع سموحة')), 'b2');
    });

    test('an old receipt with a name only matches the full name, never a part of it', () {
      expect(branch(_receipt(name: 'فرع سموحة')), 'b1');
      expect(branch(_receipt(name: 'سموحة (الإسكندرية)')), 'b1');
      expect(branch(_receipt(name: 'سموحة ميني')), 'b2');
      expect(branch(_receipt(name: 'سموح')), isNull);
    });

    test('no branch, or an id the campaign does not have, is unknown', () {
      expect(branch(_receipt()), isNull);
      expect(branch(_receipt(id: 'zz')), isNull);
    });

    test('two branches with one name are told apart by id; a name alone is unknown', () {
      final twins = PortalBranchIndex.build([
        _event('a', ids: const ['b1', 'b9'], names: const ['فرع سموحة', 'فرع سموحة']),
      ]);
      expect(twins.branches.map((b) => b.id), unorderedEquals(['b1', 'b9']));
      expect(twins.branchOf(_receipt(id: 'b9', name: 'فرع سموحة'))?.id, 'b9');
      expect(twins.branchOf(_receipt(name: 'فرع سموحة')), isNull);
    });
  });

  test('the branches and the unknown receipts add up to every receipt', () {
    final index = PortalBranchIndex.build([_event('a')]);
    final receipts = [
      _receipt(id: 'b1'),
      _receipt(name: 'سموحة'),
      _receipt(id: 'b2'),
      _receipt(name: 'سموحة ميني'),
      _receipt(id: 'b2'),
      _receipt(name: 'فرع تاني خالص'),
    ];
    final one = PortalBranchFilter(index: index, branch: _smouha).splitBy(receipts, (r) => r);
    final two = PortalBranchFilter(index: index, branch: _mini).splitBy(receipts, (r) => r);
    expect((one.mine.length, two.mine.length, one.unknown), (2, 3, 1));
    expect(one.mine.length + two.mine.length + one.unknown, receipts.length);
  });

  test('a campaign is narrowed to the branch rows only', () {
    final event = _event('a', prizes: [_row(10, 8, 'b1', 'فرع سموحة'), _row(30, 5, 'b2', 'فرع سموحة ميني')]);
    final filter = PortalBranchFilter(index: PortalBranchIndex.build([event]), branch: _smouha);
    final narrowed = filter.narrow(event);
    expect(narrowed.branchNames, ['فرع سموحة']);
    expect(narrowed.allocatedPrizes.single.allocatedQuantity, 10);
    expect(event.allocatedPrizes, hasLength(2));
  });

  test('daily sales keep two branches with one name apart, and unknown receipts out of both', () {
    final event = _event('a', ids: const ['b1', 'b9'], names: const ['فرع سموحة', 'فرع سموحة']);
    final index = PortalBranchIndex.build([event]);
    Map<String, dynamic> tx(String? id) => {
          ..._receipt(id: id, name: 'فرع سموحة'),
          'companySlug': 'co',
          'status': 'accepted',
          'is_valid': true,
          'total_value': 100,
          'timestamp': Timestamp.fromDate(DateTime(2026, 12, 20, 12)),
        };
    final rows = DailySalesAggregationService.aggregateTransactionsData(
      rawTransactions: [tx('b1'), tx('b9'), tx('b9'), tx(null)],
      companySlug: 'co',
      companyBranches: const {},
      resolveBranch: (d) {
        final b = index.companyBranchOf(d);
        return b == null ? null : (id: b.id, name: b.name);
      },
    );
    expect({for (final r in rows) r.branchId: r.invoicesCount}, {'b1': 1, 'b9': 2, '': 1});
  });

  test('the choice is kept per company', () async {
    SharedPreferences.setMockInitialValues({});
    await PortalBranchFilterStore.save('one', _smouha);
    await PortalBranchFilterStore.save('two', _mini);
    expect(await PortalBranchFilterStore.load('one'), _smouha);
    await PortalBranchFilterStore.save('one', null);
    expect(await PortalBranchFilterStore.load('one'), isNull);
    expect(await PortalBranchFilterStore.load('two'), _mini);
  });

  test('signing out clears the choice of both slugs of the company, not of another one', () async {
    SharedPreferences.setMockInitialValues({});
    for (final slug in ['link', 'company', 'other']) {
      await PortalBranchFilterStore.save(slug, _smouha);
    }
    await PortalBranchFilterStore.clear(['link', 'company', '']);
    expect(await PortalBranchFilterStore.load('link'), isNull);
    expect(await PortalBranchFilterStore.load('company'), isNull);
    expect(await PortalBranchFilterStore.load('other'), _smouha);
  });

  testWidgets('a second choice while the picker closes does not pop the page under it', (tester) async {
    PortalBranchChoice? got;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => got = await showPortalBranchPicker(
              context,
              strings: ar,
              branches: const [_smouha, _mini],
              selected: null,
            ),
            child: const Text('page'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('page'));
    await tester.pumpAndSettle();
    // What a screen reader calls, with no hit test in between.
    final first = tester.widget<ListTile>(find.widgetWithText(ListTile, _smouha.name)).onTap!;
    final second = tester.widget<ListTile>(find.widgetWithText(ListTile, _mini.name)).onTap!;
    first();
    second();
    await tester.pump(const Duration(milliseconds: 20));
    second();
    await tester.pumpAndSettle();
    expect(got?.branch, _smouha);
    expect(find.text('page'), findsOneWidget);
  });

  group('portal', () {
    late FakeFirebaseFirestore db;

    /// Campaign a (both branches) and campaign b (سموحة ميني only).
    /// سموحة: 2 accepted (100 + 50, one by name only) + 1 rejected.
    /// سموحة ميني: 3 accepted of 1000. No branch: 1 accepted of 7.
    Future<void> seed(String slug, {bool shared = false}) async {
      db = FakeFirebaseFirestore();
      await db.collection('company_gifts').doc('g1').set(
          {'giftName': 'كوب', 'companySlug': slug, 'targetCompany': 'شركة', 'giftType': 'product'});
      await db.collection('company_gifts').doc('v50').set({
        'giftName': 'فاوتشر 50 جنيه',
        'companySlug': slug,
        'targetCompany': 'شركة',
        'giftType': 'voucher',
        'unitValue': 50,
      });
      await db.collection('events').doc('a').set({
        ..._event('a',
            slug: slug,
            prizes: shared
                ? [_row(40, 40, '', '')]
                : [
                    _row(10, 8, 'b1', 'فرع سموحة'),
                    _row(30, 27, 'b2', 'فرع سموحة ميني'),
                    _row(4, 3, 'b1', 'فرع سموحة', voucher: true),
                    _row(9, 9, 'b2', 'فرع سموحة ميني', voucher: true),
                  ]).toFirestore(),
      });
      await db.collection('events').doc('b').set(
          _event('b', slug: slug, ids: const ['b2'], names: const ['فرع سموحة ميني'], prizes: [
            _row(70, 70, 'b2', 'فرع سموحة ميني'),
          ]).toFirestore());
      var n = 0;
      Future<void> add(Map<String, dynamic> f, num total, {bool ok = true, bool voucher = false}) async {
        n++;
        await db.collection('receipts_transactions').doc('r$n').set({
          ...f,
          'receipt_number': 'N$n',
          'companySlug': slug,
          'targetCompany': 'شركة',
          'status': ok ? 'accepted' : 'rejected',
          'is_valid': ok,
          'game_played': ok,
          'total_value': total,
          'target_company_total': total,
          'timestamp': Timestamp.fromDate(DateTime.now().subtract(const Duration(minutes: 5))),
          if (ok)
            'claimed_gifts': [
              {'giftId': 'g1', 'giftName': 'كوب', 'quantity': 1},
              if (voucher)
                {'giftId': 'v50', 'giftName': 'فاوتشر 50 جنيه', 'quantity': 1, 'unitValue': 50, 'isVoucher': true},
            ],
        });
      }

      await add(_receipt(id: 'b1', name: 'فرع سموحة'), 100, voucher: true);
      await add(_receipt(name: 'سموحة'), 50);
      await add(_receipt(id: 'b1', name: 'فرع سموحة'), 20, ok: false);
      for (var i = 0; i < 3; i++) {
        await add(_receipt(id: 'b2', name: 'فرع سموحة ميني'), 1000);
      }
      await add(_receipt(), 7);
    }

    Future<void> open(WidgetTester tester, String slug, {bool ops = false, bool login = false, String campaign = 'a', Size size = const Size(1400, 2600)}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [
          firestoreProvider.overrideWithValue(db),
          if (login) ...[
            isAdminProvider.overrideWithValue(true),
            firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: true)),
          ],
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          home: CompanyManagerPortalScreen(
            companySlug: slug,
            isAgencyOpsMode: ops,
            requirePortalAuth: login,
            initialEventId: campaign,
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    Future<void> tab(WidgetTester tester, int i) async {
      tester.widget<NavigationRail>(find.byType(NavigationRail)).onDestinationSelected!(i);
      await tester.pumpAndSettle();
    }

    /// The test font is wider than Cairo; only the layout noise is dropped.
    void ignoreOverflow() {
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        final text = d.exceptionAsString();
        if (!text.contains('overflowed') && !text.contains('ListTile background color')) old?.call(d);
      };
      addTearDown(() => FlutterError.onError = old);
    }

    Finder line() => find.textContaining('فرع سموحة بس');
    const sections = [0, 2, 3, 4, 5, 7];

    testWidgets('every section shows the picked branch with the same numbers', (tester) async {
      ignoreOverflow();
      SharedPreferences.setMockInitialValues({});
      await PortalBranchFilterStore.save('same', _smouha);
      await seed('same');
      await open(tester, 'same');

      for (final i in [...sections, 1]) {
        await tab(tester, i);
        expect(line(), findsOneWidget, reason: 'tab $i');
        // Daily sales count accepted invoices only, and say so.
        final unknown = i == 3 ? '1 فاتورة مقبولة فرعها مش معروف' : '1 فاتورة فرعها مش معروف';
        expect(find.textContaining(unknown), findsOneWidget, reason: 'tab $i');
        expect(find.textContaining('سموحة ميني'), findsNothing, reason: 'tab $i');
      }
      // Sales of 100 + 50 and 2 accepted invoices, in reports, comparison,
      // invoices and daily sales.
      for (final i in [0, 1, 2, 3]) {
        await tab(tester, i);
        expect(find.textContaining(RegExp(r'\b150(\.0+)? ')), findsWidgets, reason: 'tab $i');
        expect(find.textContaining(RegExp('3,?[01][0-9]{2}')), findsNothing, reason: 'tab $i');
      }
      // 14 allocated, 3 claimed, 11 left, in balances and gift stock.
      for (final i in [4, 7]) {
        await tab(tester, i);
        for (final n in ['14', '3', '11']) {
          expect(find.text(n), findsWidgets, reason: 'tab $i: $n');
        }
      }
      await tab(tester, 5);
      expect(find.textContaining('مخصص: 4 • صرف: 1 • متبقي: 3'), findsOneWidget);
    });

    testWidgets('picking in the header changes the numbers at once; «كل الفروع» brings them back', (tester) async {
      ignoreOverflow();
      SharedPreferences.setMockInitialValues({});
      await seed('pick');
      await open(tester, 'pick');
      await tab(tester, 3);
      expect(find.textContaining('3,157'), findsWidgets);
      expect(line(), findsNothing);

      Future<void> pick(String name) async {
        await tester.tap(find.byKey(const ValueKey('portal_branch_chip')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(name).last);
        await tester.pumpAndSettle();
      }

      await pick('فرع سموحة');
      expect(find.textContaining('150.00'), findsWidgets);
      expect(find.textContaining('3,157'), findsNothing);
      expect((await PortalBranchFilterStore.load('pick'))?.id, 'b1');

      await pick('فرع سموحة ميني');
      expect(find.textContaining('3,000'), findsWidgets);
      expect(find.textContaining('150.00'), findsNothing);

      await tester.tap(find.text(ar.portalBranchShowAll));
      await tester.pumpAndSettle();
      expect(find.textContaining('3,157'), findsWidgets);
      expect(await PortalBranchFilterStore.load('pick'), isNull);
    });

    testWidgets('a branch outside the campaign gets a message, never other numbers', (tester) async {
      ignoreOverflow();
      SharedPreferences.setMockInitialValues({});
      await PortalBranchFilterStore.save('miss', _smouha);
      await seed('miss');
      await open(tester, 'miss', campaign: 'b');
      for (final i in sections) {
        await tab(tester, i);
        expect(find.byType(PortalBranchMissing), findsOneWidget, reason: 'tab $i');
        expect(find.text('70'), findsNothing, reason: 'tab $i');
      }
    });

    testWidgets('stock shared by all branches is said so, not shown as the branch stock', (tester) async {
      ignoreOverflow();
      SharedPreferences.setMockInitialValues({});
      await PortalBranchFilterStore.save('shared', _smouha);
      await seed('shared', shared: true);
      await open(tester, 'shared');
      for (final i in [4, 5, 7]) {
        await tab(tester, i);
        expect(find.textContaining(ar.portalBranchSharedStock), findsOneWidget, reason: 'tab $i');
        expect(find.text('40'), findsNothing, reason: 'tab $i');
      }
    });

    testWidgets('the operations portal ignores it', (tester) async {
      ignoreOverflow();
      SharedPreferences.setMockInitialValues({});
      await PortalBranchFilterStore.save('ops', _smouha);
      await seed('ops');
      await open(tester, 'ops', ops: true);
      expect(find.byKey(const ValueKey('portal_branch_chip')), findsNothing);
      await tab(tester, 1);
      expect(line(), findsNothing);
      expect(find.text('فرع سموحة ميني'), findsWidgets);
    });

    testWidgets('Excel files carry the branch in the first row and the name', (tester) async {
      ignoreOverflow();
      SharedPreferences.setMockInitialValues({});
      await PortalBranchFilterStore.save('xl', _smouha);
      await seed('xl');
      await open(tester, 'xl');
      for (final i in [3, 4, 5, 7]) {
        await tab(tester, i);
        debugLastDownloadBytes = null;
        await tester.tap(find.byIcon(Icons.table_chart_rounded).first);
        await tester.pumpAndSettle(const Duration(seconds: 5));
        final sheets =
            xl.Excel.decodeBytes(debugLastDownloadBytes!).tables.values.where((s) => s.rows.isNotEmpty).toList();
        expect(sheets, isNotEmpty);
        expect(debugLastDownloadFileName, allOf(contains('فرع_سموحة_'), endsWith('.xlsx')), reason: 'tab $i');
        for (final sheet in sheets) {
          final cells = [for (final r in sheet.rows) r.map((c) => c?.value.toString() ?? '').toList()];
          expect(cells.first[1], 'فرع سموحة', reason: 'tab $i');
          expect(cells.length, greaterThan(2), reason: 'tab $i');
          expect(cells.expand((r) => r).where((c) => c.contains('ميني')), isEmpty, reason: 'tab $i');
        }
      }
    });

    testWidgets('CSV files carry the branch in the name and hold its rows only', (tester) async {
      ignoreOverflow();
      SharedPreferences.setMockInitialValues({});
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
      await PortalBranchFilterStore.save('csv', _smouha);
      await seed('csv');
      await open(tester, 'csv');
      List<List<dynamic>> file(String name) {
        final day = DateTime.now().toIso8601String().substring(0, 10);
        expect(debugLastDownloadFileName, '${name}_فرع_سموحة_$day.csv');
        expect(debugLastDownloadMimeType, 'text/csv;charset=utf-8');
        final text = utf8.decode(debugLastDownloadBytes!);
        expect(text, isNot(contains('ميني')));
        return const CsvToListConverter(shouldParseNumbers: false).convert(text.replaceAll('\r\n', '\n'), eol: '\n');
      }

      await tab(tester, 1);
      await tester.tap(find.text(ar.exportComparisonCsv).first);
      await tester.pumpAndSettle();
      final comparison = file('Tashil_Comparison');
      expect(comparison.first.last, 'فرع سموحة');
      expect(comparison.where((r) => r.length > 4 && r[1] == 'حملة a').single[3], '2');

      await tab(tester, 2);
      // The wide test font pushes this button off the screen, so no tap.
      tester
          .widget<ButtonStyleButton>(
              find.ancestor(of: find.text(ar.exportCsvBtn), matching: find.bySubtype<ButtonStyleButton>()).first)
          .onPressed!();
      await tester.pumpAndSettle();
      tester.widget<MenuItemButton>(find.widgetWithText(MenuItemButton, 'تصدير جدول الفواتير (CSV)')).onPressed!();
      await tester.pumpAndSettle();
      final invoices = file('Tashil_Invoices');
      expect({for (final r in invoices) ...r.where((c) => RegExp(r'^N\d+$').hasMatch('$c'))}, {'N1', 'N2', 'N3'});
    });

    testWidgets('signing out forgets the branch of this company only', (tester) async {
      ignoreOverflow();
      SharedPreferences.setMockInitialValues({});
      await PortalBranchFilterStore.save('out', _smouha);
      await PortalBranchFilterStore.save('stay', _mini);
      await seed('out');
      await open(tester, 'out', login: true);
      await tester.tap(find.byIcon(Icons.tune_rounded).first);
      await tester.pumpAndSettle();
      final signOut = find.text('تسجيل الخروج من البوابة');
      await tester.ensureVisible(signOut);
      await tester.tap(signOut);
      await tester.pumpAndSettle();
      expect(await PortalBranchFilterStore.load('out'), isNull);
      expect(await PortalBranchFilterStore.load('stay'), _mini);
    });

    testWidgets('on a phone the branch has its own row and the picker opens', (tester) async {
      ignoreOverflow();
      SharedPreferences.setMockInitialValues({});
      await seed('phone');
      await open(tester, 'phone', size: const Size(360, 780));
      final row = find.byKey(const ValueKey('portal_branch_row'));
      expect(row, findsOneWidget);
      expect(find.byKey(const ValueKey('portal_branch_chip')), findsNothing);
      await tester.tap(row);
      await tester.pumpAndSettle();
      await tester.tap(find.text('فرع سموحة').last);
      await tester.pumpAndSettle();
      expect(line(), findsOneWidget);
    });
  });

  testWidgets('the rep dialogs inside the portal start on its branch and leave the rep pin alone', (tester) async {
    const pins = {'pinned_branch_global': 'فرع سموحة ميني', 'pinned_branch_event_a': 'فرع سموحة ميني'};
    final event = _event('a', prizes: [_row(10, 8, 'b1', 'فرع سموحة'), _row(30, 27, 'b2', 'فرع سموحة ميني')]);
    final db = FakeFirebaseFirestore();
    await db.collection('events').doc('a').set(event.toFirestore());
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final dialog in [
      CampaignGiftBalanceDialog(event: event, isPortalPreview: true, portalBranch: _smouha),
      PromoterInvoicesDialog(event: event, isPortalPreview: true, portalBranch: _smouha),
    ]) {
      SharedPreferences.setMockInitialValues(pins);
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [
          firestoreProvider.overrideWithValue(db),
          firebaseAuthProvider.overrideWithValue(MockFirebaseAuth()),
        ],
        child: MaterialApp(home: Scaffold(body: dialog)),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining(ar.pinBranchAction), findsNothing);
      expect(find.textContaining(ar.pinMyBranchTooltip), findsNothing);
      expect(find.byIcon(Icons.push_pin_rounded), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect({for (final k in prefs.getKeys()) k: prefs.get(k)}, pins);
    }
  });

  testWidgets('the rep dialogs say that the branch is not in the campaign until another is picked', (tester) async {
    const pins = {'pinned_branch_global': 'فرع سموحة ميني'};
    const away = PortalBranchOption(id: 'b7', name: 'فرع المعادي');
    final event = _event('a', prizes: [_row(10, 8, 'b1', 'فرع سموحة'), _row(30, 27, 'b2', 'فرع سموحة ميني')]);
    final db = FakeFirebaseFirestore();
    await db.collection('events').doc('a').set(event.toFirestore());
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final note = find.text(ar.portalBranchNotInCampaign(away.name));
    Future<void> show(Widget dialog) async {
      SharedPreferences.setMockInitialValues(pins);
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [
          firestoreProvider.overrideWithValue(db),
          firebaseAuthProvider.overrideWithValue(MockFirebaseAuth()),
        ],
        child: MaterialApp(home: Scaffold(body: dialog)),
      ));
      await tester.pumpAndSettle();
      expect(note, findsOneWidget);
    }

    Future<void> picked() async {
      await tester.pumpAndSettle();
      expect(note, findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect({for (final k in prefs.getKeys()) k: prefs.get(k)}, pins);
    }

    await show(CampaignGiftBalanceDialog(event: event, isPortalPreview: true, portalBranch: away));
    final menu = find.byWidgetPredicate((w) => '${w.key}'.contains('branch_picker_all'));
    ((tester.widget(menu) as dynamic).onSelected as ValueChanged<String?>)('فرع سموحة');
    await picked();

    await show(PromoterInvoicesDialog(event: event, isPortalPreview: true, portalBranch: away));
    await tester.tap(find.text('فرع سموحة (0)'));
    await picked();
  });
}
