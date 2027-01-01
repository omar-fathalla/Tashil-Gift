import 'dart:io';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/theme/admin_look.dart';
import 'package:al_mraay/core/theme/admin_theme.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/core/widgets/admin_stat_card.dart';
import 'package:al_mraay/core/widgets/portal_screen_header_card.dart';
import 'package:al_mraay/features/admin/presentation/campaign_reports_screen.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// TAG-332: the receipts and reports screens are shared. The admin side shows
/// them in the M3 look; the portals keep the look they had.

/// The real Cairo, so an overflow here is one a person would see.
Future<void> _loadCairo() async {
  const weights = {
    'Regular': 'regular',
    'Medium': '500',
    'SemiBold': '600',
    'Bold': '700',
    'ExtraBold': '800',
    'Black': '900',
  };
  for (final MapEntry(key: file, value: name) in weights.entries) {
    final bytes = File('assets/fonts/cairo_static/Cairo-$file.ttf').readAsBytesSync();
    for (final family in ['Cairo_$name', if (file == 'Regular') 'Cairo']) {
      final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  }
}

var _worlds = 0;

Future<(FakeFirebaseFirestore, String)> _world() async {
  final firestore = FakeFirebaseFirestore();
  final slug = 'look${++_worlds}';
  final now = DateTime.now();
  const branches = ['سموحة', 'سيدي بشر', 'المعادي'];
  await firestore.collection('events').doc('$slug-a').set({
    'eventName': 'عرض الصيف الكبير',
    'companySlug': slug,
    'targetCompany': 'شركة تجريبية',
    'branchNames': branches,
    'isActive': true,
  });
  for (var i = 0; i < 12; i++) {
    await firestore.collection('receipts_transactions').doc('r$i').set({
      'campaignId': '$slug-a',
      'companySlug': slug,
      'targetCompany': 'شركة تجريبية',
      'status': 'accepted',
      'is_valid': true,
      'receipt_number': '21$i/3/211/301226',
      'receipt_date': '${now.year}-${now.month}-${now.day}',
      'timestamp': Timestamp.fromDate(now.subtract(Duration(seconds: i))),
      'target_company_total': 1200.5 + i,
      'total_value': 1500.0,
      'customerName': 'عميل تجريبي',
      'customerPhone': '01000000000',
      'branch_detected': branches[i % 3],
      'canonical_branch': branches[i % 3],
      'analysis_duration_ms': 3200,
      'extracted_products': [
        for (final p in ['شوكولاتة تجريبية', 'بسكويت تجريبي'])
          {'name': '$p 40 جم', 'barcode': '6220000000001', 'quantity': 2, 'price': 45.0, 'isTargetCompany': true},
      ],
    });
  }
  return (firestore, slug);
}

Future<void> _open(
  WidgetTester tester,
  Widget Function(String slug) screen, {
  required double width,
  ThemeData? admin,
}) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final (firestore, slug) = await _world();
  final home = Scaffold(body: screen(slug));
  await tester.pumpWidget(ProviderScope(
    key: UniqueKey(),
    overrides: [firestoreProvider.overrideWithValue(firestore)],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: admin?.brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: admin == null ? home : AdminTheme(child: home),
      ),
    ),
  ));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 40));
}

Widget _invoices(String slug) => const InvoicesLogScreen();
Widget _reports(String slug) => CampaignReportsScreen(initialEventId: '$slug-a');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUpAll(_loadCairo);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the admin look fits', () {
    for (final (name, theme) in [('light', AdminTheme.light), ('dark', AdminTheme.dark)]) {
      for (final width in [360.0, 720.0, 1060.0, 1440.0]) {
        testWidgets('invoices $name ${width.toInt()}', (tester) async {
          await _open(tester, _invoices, width: width, admin: theme);
          expect(find.byType(AdminStatCard), findsNWidgets(4));
          await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -700));
          await _settle(tester);
          expect(tester.takeException(), isNull);
          await _close(tester);
        });

        testWidgets('reports $name ${width.toInt()}', (tester) async {
          await _open(tester, _reports, width: width, admin: theme);
          expect(find.byType(AdminStatCard), findsNWidgets(4));
          expect(tester.takeException(), isNull);
          final branches = find.textContaining(width < 600 ? 'الفروع' : 'توزيع الفروع');
          await tester.ensureVisible(branches.first);
          await tester.tap(branches.first);
          await _settle(tester);
          await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -400));
          await _settle(tester);
          expect(tester.takeException(), isNull);
          await _close(tester);
        });
      }
    }
  });

  testWidgets('large text still fits the number cards', (tester) async {
    for (final compact in [true, false]) {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: AdminTheme(
            child: Builder(
              builder: (context) => Center(
                child: SizedBox(
                  width: 170,
                  height: AdminStatCard.heightOf(context, compact: compact),
                  child: AdminStatCard(
                    icon: Icons.receipt,
                    title: 'إجمالي مبيعات منتجات العرض',
                    value: '18494.0 ج.م',
                    badge: 'مصر',
                    subtitle: 'قيمة مشتريات المنتجات المعتمدة',
                    compact: compact,
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
    }
  });

  group('the portals keep their look', () {
    testWidgets('text and colours outside the admin side are the old ones', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(builder: (c) {
          context = c;
          return const SizedBox();
        }),
      ));
      const old = TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold);
      expect(adminStyle(context, old), same(old));
      expect(
        adminText(context, fontSize: 12.5, fontWeight: FontWeight.w900, letterSpacing: -0.3, height: 1.2),
        GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.w900, letterSpacing: -0.3, height: 1.2),
      );
      expect(adminColors(context), same(Theme.of(context).colorScheme));
    });

    testWidgets('no admin card, and the header keeps its box', (tester) async {
      await _open(tester, _invoices, width: 1440);
      expect(find.byType(AdminStatCard), findsNothing);
      final header = tester.widget<Container>(find
          .descendant(of: find.byType(PortalScreenHeaderCard), matching: find.byType(Container))
          .first);
      expect((header.decoration! as BoxDecoration).border, isNotNull);
      tester.takeException();
      await _close(tester);
    });
  });

  testWidgets('on the admin side text takes a role and keeps its colour unset', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      home: AdminTheme(
        child: Builder(builder: (c) {
          context = c;
          return const SizedBox();
        }),
      ),
    ));
    final style = adminText(context, fontSize: 12.5, fontWeight: FontWeight.bold);
    final role = Theme.of(context).textTheme.labelMedium!;
    expect((style.fontSize, style.fontWeight, style.height), (role.fontSize, role.fontWeight, role.height));
    expect(style.color, isNull, reason: 'a label in a button takes the button colour');
    final colors = adminColors(context);
    expect(colors.onTertiaryFixedVariant, Theme.of(context).colorScheme.primary);
    expect(colors.error, Theme.of(context).colorScheme.error);
  });
}
