import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/widgets/portal_screen_header_card.dart';
import 'package:al_mraay/features/admin/domain/chain_product_model.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/presentation/company_catalog_screen.dart';
import 'package:al_mraay/features/admin/presentation/create_event_screen.dart';
import 'package:al_mraay/features/admin/presentation/widgets/chain_products_matrix_table.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/admin_look.dart';

const _company = 'شركة الشوكولاتة التجريبية للصناعات الغذائية';
const _campaign = 'مهرجان الشتاء';
const _longSlug = 'dev-chocolate-foods-company';

Future<EventModel> _event(FakeFirebaseFirestore db, String id, {required bool active}) async {
  await db.collection('events').doc(id).set({
    'eventName': '$_campaign $id',
    'companySlug': 'devco',
    'targetCompany': _company,
    'isActive': active,
  });
  return EventModel.fromFirestore(await db.collection('events').doc(id).get());
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.first);
  await settleAdmin(tester);
  await tester.tap(f.hitTestable().first);
  await settleAdmin(tester);
}

/// Whether [text] was cut with «…» or by its line limit.
bool _isCut(WidgetTester tester, Finder text) => tester
    .renderObject<RenderParagraph>(find.descendant(of: text, matching: find.byType(RichText)).first)
    .didExceedMaxLines;

void main() {
  setUpAll(loadCairo);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('TAG-359: product prices survive a window that crosses the phone width', (tester) async {
    final product = ChainProductItem.fromJson({
      'id': '6220000000000',
      'name': 'شوكولاتة تجريبية',
      'barcode': '6220000000000',
      'latestPricesByChain': {'أسواق فتح الله': 170.0, 'جملة ماركت': 140.0},
    });
    Future<void> width(double w) async {
      tester.view.physicalSize = Size(w, 1200);
      // Frame by frame: the fault showed in the one frame both layouts met.
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull, reason: 'width $w, frame $i');
      }
    }

    double offset() => tester
        .state<ScrollableState>(find.byWidgetPredicate((w) =>
            w is Scrollable && w.axisDirection != AxisDirection.down && w.controller != null && w.physics is ClampingScrollPhysics))
        .position
        .pixels;

    await pumpAdminPage(
      tester,
      SingleChildScrollView(
        child: ChainProductsMatrixTable(products: [product], distinctChains: const ['أسواق فتح الله', 'جملة ماركت']),
      ),
      width: 1100,
      dark: false,
      db: FakeFirebaseFirestore(),
      height: 1200,
    );
    for (final w in [1100.0, 390.0, 1100.0, 390.0]) {
      await width(w);
      expect(offset(), 0, reason: 'width $w');
      await tester.tap(find.byTooltip('تمرير السلاسل التالية'));
      await settleAdmin(tester);
      expect(offset(), greaterThan(0), reason: 'next at width $w');
      await tester.tap(find.byTooltip('تمرير السلاسل السابقة'));
      await settleAdmin(tester);
      expect(offset(), 0, reason: 'previous at width $w');
    }
  });

  for (final slug in [null, 'devco']) {
    for (final lang in ['ar', 'en']) {
      testWidgets('TAG-358: "all" never says active only, ${slug == null ? 'admin' : 'portal'} $lang', (tester) async {
        final db = FakeFirebaseFirestore();
        final events = [await _event(db, 'a', active: true), await _event(db, 'b', active: false)];
        await pumpAdminPage(
          tester,
          PortalScreenHeaderCard(
            icon: Icons.bar_chart_rounded,
            title: 'التقارير',
            subtitle: '',
            events: events,
            lockedCompanySlug: slug,
            onEventChanged: (_) {},
          ),
          width: 1440,
          dark: false,
          db: db,
          overrides: [localeProvider.overrideWith((ref) => Locale(lang))],
        );
        final all = slug == null
            ? (lang == 'ar' ? 'كافة الحملات والفعاليات (2)' : 'All Campaigns & Events (2)')
            : (lang == 'ar' ? 'جميع حملات وفعاليات الشركة' : 'All Company Campaigns & Events');
        Future<void> check() async {
          expect(find.text(all), findsWidgets);
          await tester.tap(find.byType(DropdownButton<String>));
          await settleAdmin(tester);
          expect(find.text(lang == 'ar' ? 'عرض شامل لكافة الفواتير والفعاليات المسجلة' : 'Comprehensive view across all events'),
              findsWidgets);
          expect(find.textContaining('جميع الفعاليات النشطة'), findsNothing);
          expect(find.textContaining('all active events'), findsNothing);
          await closeAdminWindows(tester);
        }

        // The button still filters the campaigns in the list.
        await check();
        await tester.tap(find.text(lang == 'ar' ? 'النشطة فقط' : 'Active Only'));
        await settleAdmin(tester);
        await check();
      });
    }
  }

  for (final width in [360.0, 390.0, 1440.0]) {
    testWidgets('TAG-360: the picked campaign keeps its name beside a long company, ${width.toInt()}', (tester) async {
      final db = FakeFirebaseFirestore();
      final events = [await _event(db, 'a', active: true), await _event(db, 'b', active: false)];
      final problems = await layoutProblems((part) async {
        await pumpAdminPage(
          tester,
          PortalScreenHeaderCard(
            icon: Icons.bar_chart_rounded,
            title: 'التقارير',
            subtitle: '',
            events: events,
            selectedEventId: 'a',
            isMobile: width < 700,
            onEventChanged: (_) {},
          ),
          width: width,
          dark: false,
          db: db,
        );
        final name = tester.getSize(find.text('$_campaign a').first).width;
        final company = tester.getSize(find.text(_company).first).width;
        expect(name, greaterThan(company));
        expect(name, greaterThan(50));
        part('closed');
        await tester.tap(find.byType(DropdownButton<String>));
        await settleAdmin(tester);
        part('open');
      });
      expect(problems, isEmpty);
    });
  }

  testWidgets('TAG-360: the whole editor title shows on a phone', (tester) async {
    final db = FakeFirebaseFirestore();
    final event = await _event(db, 'a', active: true);
    final problems = await layoutProblems((part) async {
      await pumpAdminPage(tester, CreateEventScreen(eventToEdit: event), width: 360, dark: false, db: db, height: 1200);
      final title = find.descendant(of: find.byType(AppBar), matching: find.byType(Text)).first;
      expect(_isCut(tester, title), isFalse);
      final bar = tester.getRect(find.byType(AppBar).first), text = tester.getRect(title);
      expect(text.top, greaterThanOrEqualTo(bar.top));
      expect(text.bottom, lessThanOrEqualTo(bar.bottom));
      part('editor');
    });
    expect(problems, isEmpty);
  });

  Future<FakeFirebaseFirestore> catalog() async {
    final db = FakeFirebaseFirestore();
    await db.collection('companies').doc(_longSlug).set({'name': _company, 'slug': _longSlug, 'productsCount': 2});
    for (final (id, name) in [('p1', 'شوكولاتة سادة'), ('p2', 'بسكويت سادة')]) {
      await db.collection('company_products').doc(id).set({
        'companySlug': _longSlug,
        'companyName': _company,
        'productName': name,
        'name': name,
        'barcode': id == 'p1' ? '6220000000000' : '6220000000017',
      });
    }
    return db;
  }

  testWidgets('TAG-360: a long company code stays in its column', (tester) async {
    final db = await catalog();
    final problems = await layoutProblems((part) async {
      await pumpAdminPage(tester, const CompanyCatalogScreen(), width: 1440, dark: false, db: db);
      expect(find.byTooltip(_longSlug), findsOneWidget);
      part('directory');
    });
    expect(problems, isEmpty);
  });

  testWidgets('TAG-362: a product is deleted only after a yes', (tester) async {
    final db = await catalog();
    Future<List<String>> left() async =>
        [for (final d in (await db.collection('company_products').get()).docs) d.id]..sort();
    await pumpAdminPage(tester, const CompanyCatalogScreen(), width: 1440, dark: false, db: db);
    await _tap(tester, find.textContaining('$_company (2)'));
    final bin = find.descendant(
      of: find.ancestor(of: find.text('شوكولاتة سادة'), matching: find.byType(ListTile)),
      matching: find.byTooltip('حذف هذا الصنف وباركوده من النظام نهائياً'),
    );

    await _tap(tester, bin);
    expect(find.text('مسح "شوكولاتة سادة"؟'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AlertDialog), matching: find.textContaining('الباركود: 6220000000000')),
      findsOneWidget,
    );
    expect(await left(), ['p1', 'p2']);
    await _tap(tester, find.text('إلغاء'));
    expect(await left(), ['p1', 'p2']);

    await _tap(tester, bin);
    await _tap(tester, find.text('امسح المنتج'));
    expect(await left(), ['p2']);
    expect((await db.collection('companies').doc(_longSlug).get()).data()!['productsCount'], 1);
  });
}
