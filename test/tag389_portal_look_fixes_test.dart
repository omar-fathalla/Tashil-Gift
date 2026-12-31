import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/domain/gift_stock_report.dart';
import 'package:al_mraay/features/company_portal/presentation/campaigns_comparison_analytics_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/daily_branch_sales_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/admin_look.dart';

/// TAG-389: small look fixes in the company portals.

var _runs = 0;

EventModel _event(String id, Map<String, String> branches) => EventModel(
  id: id,
  eventName: id,
  targetCompany: 'co',
  companySlug: 'co',
  minimumSpend: 0,
  isAllBranches: false,
  branchIds: branches.keys.toList(),
  branchNames: branches.values.toList(),
);

int _covered(List<EventModel> events, {String? eventId, String? branch}) => GiftStockReport.compute(
  companyEvents: events,
  masterGifts: const [],
  transactionDocs: const <Map<String, dynamic>>[],
  dataOf: (d) => d,
  eventId: eventId,
  portalBranch: null,
  sharedIndex: null,
  isAr: true,
  selectedBranch: branch,
).coveredBranches;

Future<void> _open(
  WidgetTester tester,
  Widget Function(String slug, String id) screen, {
  required double width,
  int gifts = 12,
  String locale = 'ar',
}) async {
  tester.view.physicalSize = Size(width, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final slug = 'tag389-${++_runs}', id = '$slug-c';
  final db = FakeFirebaseFirestore();
  for (final e in [id, '$slug-d']) {
    await db.collection('events').doc(e).set({
      'eventName': 'مهرجان',
      'targetCompany': slug,
      'companySlug': slug,
      'isActive': true,
      'isAllBranches': false,
      'branchIds': ['f_1'],
      'branchNames': ['فرع سموحة'],
    });
  }
  // Enough gift columns that the sales table can't stretch.
  for (var i = 0; i < gifts; i++) {
    await db.collection('company_gifts').doc('$slug-g$i').set({
      'companySlug': slug,
      'giftName': 'هدية $i',
      'giftType': 'product',
    });
  }
  final now = DateTime.now();
  await db.collection('receipts_transactions').doc('$slug-r').set({
    'campaignId': id,
    'companySlug': slug,
    'targetCompany': slug,
    'status': 'accepted',
    'is_valid': true,
    'receipt_number': 'n1',
    'timestamp': Timestamp.fromDate(DateTime.utc(now.year, now.month, now.day, 10)),
    'target_company_total': 500,
    'branch_detected': 'فرع سموحة',
    'branch_id': 'f_1',
  });
  final rtl = locale == 'ar';
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        liveQuerySourceProvider.overrideWithValue(LiveQuerySource()),
        localeProvider.overrideWith((ref) => Locale(locale)),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(body: screen(slug, id)),
        ),
      ),
    ),
  );
  await settleAdmin(tester);
}

void _expectWhole(WidgetTester tester, String text) {
  expect(find.text(text), findsWidgets, reason: text);
  for (final e in find.text(text).evaluate()) {
    final p = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.byWidget(e.widget), matching: find.byType(RichText)).first,
    );
    expect(p.getMaxIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.5), reason: 'cut: $text');
  }
}

void main() {
  setUpAll(loadCairo);

  test('the branches card counts the campaign and the branch on the page', () {
    final events = [
      _event('a', {'f_1': 'سموحة', 'f_2': 'المعمورة'}),
      _event('b', {'f_3': 'العصافرة', 'f_4': 'ميامي', 'f_5': 'الدخيلة'}),
    ];
    expect(_covered(events), 5);
    expect(_covered(events, eventId: 'a'), 2);
    expect(_covered(events, eventId: 'a', branch: 'سموحة'), 1);
    expect(_covered(events, eventId: 'a', branch: 'ميامي'), 0);
  });

  for (final locale in ['ar', 'en']) {
    final s = AppStrings(locale);
    for (final width in [360.0, 390.0]) {
      testWidgets('gift stock tabs are whole at $width ($locale)', (tester) async {
        await _open(
          tester,
          width: width,
          locale: locale,
          (slug, id) =>
              CompanyPrizesStockReportScreen(lockedCompanySlug: slug, lockedCompanyName: 'co', isEmbedded: true),
        );
        for (final t in [
          s.giftStockItemsShortTab,
          s.giftStockBranchesShortTab,
          s.giftStockCampaignsShortTab,
          s.giftStockMovementsShortTab,
        ]) {
          _expectWhole(tester, t);
        }
      });

      testWidgets('comparison tabs are whole at $width ($locale)', (tester) async {
        await _open(
          tester,
          width: width,
          locale: locale,
          (slug, id) =>
              CampaignsComparisonAnalyticsScreen(lockedCompanySlug: slug, lockedCompanyName: 'co', isEmbedded: true),
        );
        for (final t in [s.allCampaignsPortfolioTab, s.headToHeadShortTab, s.weekendShortTab]) {
          _expectWhole(tester, t);
        }
      });
    }

    testWidgets('daily sales headers are whole on a wide screen ($locale)', (tester) async {
      await _open(
        tester,
        width: 1280,
        locale: locale,
        (slug, id) => DailyBranchSalesScreen(lockedCompanySlug: slug, initialEventId: id),
      );
      for (final t in locale == 'ar' ? ['قيمة الفاتشر', 'حصة المبيعات'] : ['Voucher Value', 'Sales Share']) {
        _expectWhole(tester, t);
      }
    });
  }

  // 3 gifts is the usual campaign; inside the portal a 1440 screen leaves the
  // table about 975, which is 1361 here.
  for (final width in [1345.0, 1361.0, 1440.0]) {
    testWidgets('daily sales table with 3 gifts fits its card at $width', (tester) async {
      await _open(
        tester,
        width: width,
        gifts: 3,
        (slug, id) => DailyBranchSalesScreen(lockedCompanySlug: slug, initialEventId: id),
      );
      final scroll = find.ancestor(of: find.byType(Table), matching: find.byType(Scrollable)).first;
      final position = tester.state<ScrollableState>(scroll).position;
      expect(position.axis, Axis.horizontal);
      expect(position.maxScrollExtent, 0);
      _expectWhole(tester, 'حصة المبيعات');
      _expectWhole(tester, 'قيمة الفاتشر');
    });
  }

  testWidgets('the CSV icon has the colour of the text on its button', (tester) async {
    await _open(
      tester,
      width: 1280,
      (slug, id) =>
          CampaignsComparisonAnalyticsScreen(lockedCompanySlug: slug, lockedCompanyName: 'co', isEmbedded: true),
    );
    final icon = find.descendant(of: find.byType(ElevatedButton), matching: find.byIcon(Icons.file_download_rounded));
    final color = tester.widget<Icon>(icon).color ?? IconTheme.of(tester.element(icon)).color;
    final button = tester.widget<ElevatedButton>(
      find.ancestor(of: icon, matching: find.byWidgetPredicate((w) => w is ElevatedButton)).first,
    );
    expect(button.onPressed, isNotNull);
    expect(color, AppTheme.lightTheme.colorScheme.onPrimary);
  });
}
