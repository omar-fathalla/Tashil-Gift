// TAG-189: Excel export downloaded two files, because excel.save() downloads
// one by itself on the web. The balances file also had an empty first sheet.
import 'dart:io';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/utils/excel_sheet_name.dart';
import 'package:al_mraay/core/utils/file_download_stub.dart';
import 'package:al_mraay/features/admin/domain/chain_product_model.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/presentation/chain_products_intelligence_screen.dart';
import 'package:al_mraay/core/services/chain_products_intelligence_service.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_vouchers_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/daily_branch_sales_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart' as xl;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const branch = 'فرع سموحة';

  Future<FakeFirebaseFirestore> seed(String slug) async {
    final db = FakeFirebaseFirestore();
    await db.collection('company_gifts').doc('g1').set({
      'giftName': 'كوب',
      'companySlug': slug,
      'targetCompany': 'شركة',
      'giftType': 'product',
    });
    await db.collection('events').doc('a').set({
      ...EventModel(
        id: 'a',
        eventName: 'حملة a',
        targetCompany: 'شركة',
        companySlug: slug,
        minimumSpend: 0,
        requiredProducts: const [],
        branchIds: const ['b1'],
        branchNames: const [branch],
      ).toFirestore(),
      'allocatedPrizes': [
        AllocatedPrize(
          giftId: 'g1',
          name: 'كوب',
          allocatedQuantity: 10,
          remainingQuantity: 10,
          branchId: 'b1',
          branchName: branch,
        ).toMap(),
      ],
    });
    await db.collection('campaign_stock_settlements').doc('s').set({
      'campaignId': 'a',
      'companySlug': slug,
      'cycleTitle': 'نهاية الأسبوع 12/20 [الموجة الأولى]',
      'settledAt': Timestamp.fromDate(DateTime(2026, 12, 20)),
    });
    return db;
  }

  Future<void> open(WidgetTester tester, Widget screen, FakeFirebaseFirestore db, {List<Override> more = const []}) async {
    tester.view.physicalSize = const Size(1400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    debugLastDownloadBytes = null;
    await tester.pumpWidget(ProviderScope(
      overrides: [firestoreProvider.overrideWithValue(db), ...more],
      child: MaterialApp(home: Scaffold(body: screen)),
    ));
    await tester.pumpAndSettle();
  }

  Future<xl.Excel> tapExcel(WidgetTester tester, Finder button) async {
    await tester.tap(button);
    await tester.pumpAndSettle();
    return xl.Excel.decodeBytes(debugLastDownloadBytes!);
  }

  testWidgets('balances: one sheet, for the balances and for a settlement', (tester) async {
    await open(tester, const BranchStockBalancesScreen(lockedCompanySlug: 'tag189-bal', initialEventId: 'a'),
        await seed('tag189-bal'));
    expect(find.byIcon(Icons.save_rounded), findsWidgets);
    final file = await tapExcel(tester, find.byIcon(Icons.table_chart_rounded).first);
    expect(file.tables, hasLength(1));
    final rows = file.tables.values.single.rows;
    expect(rows.last.map((c) => '${c?.value}').take(4), [branch, '10', '0', '10']);

    tester
        .widgetList<DropdownButton<String?>>(find.byType(DropdownButton<String?>))
        .firstWhere((d) => d.items!.any((i) => i.value == 's'))
        .onChanged!('s');
    await tester.pumpAndSettle();
    // An archived settlement can't be saved over.
    expect(find.byIcon(Icons.save_rounded), findsNothing);
    final settled = await tapExcel(tester, find.byIcon(Icons.table_chart_rounded).first);
    expect(settled.tables, hasLength(1));
    expect(settled.tables.keys.single, isNot(matches(r'[\[\]:*?/\\]')));
    expect(settled.tables.keys.single.length, lessThanOrEqualTo(31));
    expect(settled.tables.values.single.rows, isNotEmpty);
  });

  testWidgets('daily sales: one sheet', (tester) async {
    await open(tester, const DailyBranchSalesScreen(lockedCompanySlug: 'tag189-daily'), await seed('tag189-daily'));
    final file = await tapExcel(tester, find.byIcon(Icons.table_chart_rounded).first);
    expect(file.tables, hasLength(1));
    expect(file.tables.values.single.rows, isNotEmpty);
  });

  testWidgets('vouchers: the two report sheets only', (tester) async {
    await open(tester, const CompanyVouchersReportScreen(lockedCompanySlug: 'tag189-v', isEmbedded: true),
        await seed('tag189-v'));
    final file = await tapExcel(tester, find.text('إكسل').first);
    expect(file.tables.keys, unorderedEquals(['ملخص فئات القسائم', 'كشف توزيع الفروع']));
  });

  testWidgets('price intelligence: one sheet', (tester) async {
    const item = ChainProductItem(
      id: '1',
      barcode: '6221155611529',
      name: 'منتج',
      brand: 'براند',
      category: 'صنف',
      latestPricesByChain: {'أسواق فتح الله': 69.0, 'جملة ماركت': 70.0},
      latestRegularPricesByChain: {},
      latestDatesByChain: {},
      chainSummaries: {},
      priceHistory: [],
      totalQuantitySold: 3,
      totalScansCount: 2,
      companySlug: 'c',
    );
    await open(tester, const ChainProductsIntelligenceScreen(), await seed('tag189-p'),
        more: [chainProductsStreamProvider.overrideWith((ref) => Stream.value([item]))]);
    await tester.tap(find.text('تصدير').first);
    await tester.pumpAndSettle();
    final file = await tapExcel(tester, find.text('تصدير إكسيل (.xlsx)'));
    expect(file.tables, hasLength(1));
    expect(file.tables.values.single.rows, isNotEmpty);
  });

  test('sheet names fit what Excel accepts', () {
    expect(excelSheetName('مصفوفة أرصدة الفروع'), 'مصفوفة أرصدة الفروع');
    expect(excelSheetName("'a/b:c?[d]*\\'"), 'a-b-c--d---');
    expect(excelSheetName('أ' * 40), hasLength(31));
    expect(excelSheetName('  '), 'Report');
  });

  test('nothing in lib calls excel.save()', () {
    final bad = [
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>())
        if (f.path.endsWith('.dart') && f.readAsStringSync().contains(RegExp(r'\bexcel\s*\.save\('))) f.path,
    ];
    expect(bad, isEmpty);
  });
}
