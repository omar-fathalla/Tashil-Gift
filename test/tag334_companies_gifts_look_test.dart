import 'dart:async';

import 'package:al_mraay/core/services/ai_product_discovery_service.dart';
import 'package:al_mraay/features/admin/presentation/company_catalog_screen.dart';
import 'package:al_mraay/features/admin/presentation/company_gifts_screen.dart';
import 'package:al_mraay/features/admin/presentation/widgets/admin_page_header.dart';
import 'package:al_mraay/features/admin/presentation/widgets/ai_discovered_products_dialog.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/admin_look.dart';

/// TAG-334: companies, products and gifts in the admin look, at phone and
/// desktop widths, with nothing cut.

const _company = 'شركة الشوكولاتة التجريبية للصناعات الغذائية';
const _product = 'شوكولاتة تجريبية بالبندق حجم عائلي 150 جم';
const _gift = 'مج سيراميك تجريبي كبير بغطاء';

Future<FakeFirebaseFirestore> _world() async {
  final db = FakeFirebaseFirestore();
  await db.collection('companies').doc('devco').set({'name': _company, 'slug': 'devco', 'productsCount': 1});
  await db.collection('companies').doc('other').set({'name': 'شركة تانية', 'slug': 'other', 'productsCount': 0});
  await db.collection('company_products').doc('p1').set({
    'companySlug': 'devco',
    'companyName': _company,
    'productName': _product,
    'name': _product,
    'barcode': '6220000000000',
    'brand': 'تجريبي',
    'category': 'حلويات',
    'unitSize': '150 جم',
  });
  await db.collection('discovered_products_inbox').doc('d1').set({
    'companySlug': 'devco',
    'companyName': _company,
    'rawProductName': _product,
    'barcode': '6220000000017',
    'status': 'pending',
  });
  for (final (id, name, type, value) in [('g1', _gift, 'physical', 0), ('g2', 'قسيمة مشتريات 25 ج.م', 'voucher', 25)]) {
    await db.collection('company_gifts').doc(id).set({
      'companySlug': 'devco',
      'companyName': _company,
      'giftName': name,
      'giftType': type,
      'unitValue': value,
      'totalQuantity': 1200,
      'availableQuantity': 900,
    });
  }
  return db;
}

Future<void> _tap(WidgetTester tester, Finder f, String name) async {
  expect(f, findsWidgets, reason: '$name is not on the page');
  await tester.ensureVisible(f.first);
  await settleAdmin(tester);
  expect(f.hitTestable(), findsWidgets, reason: '$name can not be tapped');
  await tester.tap(f.hitTestable().first);
  await settleAdmin(tester);
}

void _isOpen(WidgetTester tester, String name) =>
    expect(find.byType(ModalBarrier).evaluate().length, greaterThan(1), reason: '$name did not open');

void main() {
  setUpAll(loadCairo);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (:width, :dark) in adminLooks) {
    final look = '${width.toInt()} ${dark ? 'dark' : 'light'}';

    testWidgets('companies: $look', (tester) async {
      final db = await _world();
      final problems = await layoutProblems((part) async {
        await pumpAdminPage(tester, const CompanyCatalogScreen(), width: width, dark: dark, db: db);
        expect(find.byType(AdminPageHeader), findsOneWidget);
        expect(find.textContaining(_company), findsWidgets);
        expect(find.text('تسجيل الشركة'), findsWidgets);
        part('directory');
        for (final (name, open) in [
          ('edit company', find.byTooltip('تعديل اسم أو كود ($_company)')),
          ('sign-in details', find.byTooltip('إدارة بيانات دخول البوابات وكارت الواتساب ($_company)')),
          ('more', find.byTooltip('خيارات إضافية لـ ($_company)')),
        ]) {
          await _tap(tester, open, name);
          part(name);
          await closeAdminWindows(tester);
        }
        await _tap(tester, find.text('استيراد Excel / CSV'), 'import');
        expect(find.text('تفريغ الأسطر وإضافتها للمعاينة'), findsOneWidget);
        await tester.enterText(find.byType(TextField).hitTestable().last, '6220000000000,$_product,تجريبي,حلويات,150 جم');
        part('import');
        await _tap(tester, find.text('تفريغ الأسطر وإضافتها للمعاينة'), 'parse');
        part('preview list');
      });
      expect(problems, isEmpty);
    });

    testWidgets('one company: $look', (tester) async {
      final db = await _world();
      final problems = await layoutProblems((part) async {
        await pumpAdminPage(tester, const CompanyCatalogScreen(), width: width, dark: dark, db: db);
        await _tap(tester, find.textContaining('$_company (1)'), 'company');
        expect(find.textContaining(_product), findsWidgets);
        part('products');
        for (final (name, open) in [
          ('edit', find.text('تعديل')),
          ('dedupe', find.text('تدقيق ومنع التكرار')),
          ('delete all', find.text('مسح كل المنتجات')),
        ]) {
          await _tap(tester, open, name);
          _isOpen(tester, name);
          part(name);
          await closeAdminWindows(tester);
        }
      });
      expect(problems, isEmpty);
    });

    testWidgets('found products window: $look', (tester) async {
      final db = await _world();
      final problems = await layoutProblems((part) async {
        await pumpAdminPage(tester, const SizedBox.expand(key: Key('page')), width: width, dark: dark, db: db, height: 800);
        unawaited(AiDiscoveredProductsDialog.show(
          context: tester.element(find.byKey(const Key('page'))),
          companySlug: 'devco',
          companyName: _company,
          discoveredProducts: [
            for (final c in ['high', 'medium', 'suggested'])
              DiscoveredProductItem(
                productName: _product,
                barcode: '6220000000017',
                category: 'حلويات وشوكولاتة',
                unitSize: '150 جم',
                referencePrice: 170,
                invoiceFrequency: 12,
                relevanceReason: 'ظهر في فواتير كتير لنفس الشركة',
                confidence: c,
              ),
          ],
        ));
        await settleAdmin(tester);
        expect(find.text(_product), findsWidgets);
        part('window');
      });
      expect(problems, isEmpty);
    });

    testWidgets('gifts: $look', (tester) async {
      final db = await _world();
      final problems = await layoutProblems((part) async {
        await pumpAdminPage(tester, const CompanyGiftsScreen(), width: width, dark: dark, db: db);
        expect(find.byType(AdminPageHeader), findsOneWidget);
        part('choose company');
        await _tap(tester, find.byType(DropdownButtonFormField<String>), 'company list');
        part('company list');
        await _tap(tester, find.text(_company).last, 'company');
        expect(find.textContaining(_gift), findsWidgets);
        expect(find.textContaining('للكتالوج'), findsWidgets);
        part('catalog');
        await _tap(tester, find.textContaining('كارت مشتريات نقدي'), 'voucher form');
        part('voucher form');
        for (final (name, open) in [
          ('edit gift', find.byTooltip('تعديل بيانات الصنف بالكتالوج')),
          ('delete gift', find.byTooltip('حذف الصنف من الكتالوج')),
        ]) {
          await _tap(tester, open, name);
          _isOpen(tester, name);
          if (name == 'delete gift') {
            // TAG-364: the window says which gift.
            expect(
              find.descendant(of: find.byType(AlertDialog), matching: find.textContaining('«$_gift»')),
              findsOneWidget,
            );
          }
          part(name);
          await closeAdminWindows(tester);
        }
      });
      expect(problems, isEmpty);
    });
  }
}
