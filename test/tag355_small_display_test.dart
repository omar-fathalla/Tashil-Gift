import 'dart:io';

import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/partner_portal_auth_service.dart';
import 'package:al_mraay/core/theme/admin_theme.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/admin/presentation/admin_dashboard_screen.dart';
import 'package:al_mraay/features/auth/presentation/partner_portal_login_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// TAG-355: small display faults found on dev at phone widths.

/// The real Cairo, so a cut here is one a person would see.
Future<void> _loadCairo() async {
  const weights = {'Regular': 'regular', 'Medium': '500', 'SemiBold': '600', 'Bold': '700', 'ExtraBold': '800'};
  for (final MapEntry(key: file, value: name) in weights.entries) {
    final bytes = File('assets/fonts/cairo_static/Cairo-$file.ttf').readAsBytesSync();
    for (final family in ['Cairo_$name', if (file == 'Regular') ...['Cairo', 'Roboto']]) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  }
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 80));
  }
}

void _size(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

final _superAdmin = StateProvider<bool>((ref) => false);

const _reference = 'PO-2026-12-30-DELIVERY-NOTE-0000123456789';

Future<void> _stock(WidgetTester t, String slug, String language) async {
  _size(t, const Size(320, 4000));
  final db = FakeFirebaseFirestore();
  await db.collection('events').doc('$slug-a').set({
    'eventName': 'حملة',
    'companySlug': slug,
    'targetCompany': slug,
    'branchNames': ['سموحة'],
    'branchIds': ['b1'],
    'isActive': true,
    'allocatedPrizes': [
      {'giftId': 'g1', 'giftName': 'مج', 'branchId': 'b1', 'branchName': 'سموحة', 'allocatedQuantity': 4, 'remainingQuantity': 4},
    ],
  });
  final day = Timestamp.fromDate(DateTime(2026, 12, 30, 12));
  await db.collection('company_gifts').doc('g1').set({
    'companySlug': slug,
    'giftName': 'مج',
    'totalQuantity': 12000,
    'availableQuantity': 12000,
    'batches': [
      {'id': 'x1', 'batchNumber': 1, 'quantity': 12000, 'supplyDate': day, 'referenceNumber': _reference},
      {'id': 'x2', 'batchNumber': 2, 'quantity': 12000, 'supplyDate': day, 'referenceNumber': _reference},
    ],
  });
  await db.collection('gift_stock_movements').doc('m1').set({
    'companySlug': slug,
    'giftId': 'g1',
    'giftName': 'مج',
    'movementType': 'supply_batch',
    'quantityChange': 12000,
    'newTotal': 12000,
    'newAvailable': 12000,
    'reference': _reference,
    'timestamp': day,
  });
  await t.pumpWidget(ProviderScope(
    overrides: [
      firestoreProvider.overrideWithValue(db),
      localeProvider.overrideWith((ref) => Locale(language)),
    ],
    child: MaterialApp(
      home: Directionality(
        textDirection: language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          body: CompanyPrizesStockReportScreen(
              lockedCompanySlug: slug, lockedCompanyName: slug, isEmbedded: true, isReadOnly: true),
        ),
      ),
    ),
  ));
  await _settle(t);
}

/// Every row that holds [text] fits inside its parent.
void _fits(WidgetTester t, Finder text) {
  expect(text, findsWidgets);
  for (var i = 0; i < text.evaluate().length; i++) {
    final row = find.ancestor(of: text.at(i), matching: find.byType(Row)).first;
    final flex = t.renderObject<RenderFlex>(row);
    final box = t.getRect(row);
    expect(flex.size.width, lessThanOrEqualTo(320));
    flex.visitChildren((child) {
      final c = child as RenderBox;
      final left = c.localToGlobal(Offset.zero).dx;
      expect(left, greaterThanOrEqualTo(box.left - 0.5));
      expect(left + c.size.width, lessThanOrEqualTo(box.right + 0.5));
    });
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await _loadCairo();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('«المستخدمين» shows in the open «المزيد» as soon as the role arrives', (t) async {
    _size(t, const Size(390, 3200));
    await t.pumpWidget(ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
        firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'admin1'))),
        isAdminProvider.overrideWithValue(true),
        isSuperAdminProvider.overrideWith((ref) => ref.watch(_superAdmin)),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: AdminTheme(child: AdminDashboardScreen()),
        ),
      ),
    ));
    await _settle(t);
    await t.tap(find.byIcon(Icons.more_horiz_rounded).last);
    await _settle(t);
    final users = find.descendant(of: find.byType(BottomSheet), matching: find.text('المستخدمين'));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(users, findsNothing); // a normal admin never sees it
    ProviderScope.containerOf(t.element(find.byType(AdminDashboardScreen))).read(_superAdmin.notifier).state = true;
    await _settle(t);
    expect(users, findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  for (final code in ['ar', 'en']) {
    testWidgets('320 wide: the long reference and the batch date stay in their cards ($code)', (t) async {
      await _stock(t, 'tag355$code', code);
      // The gift's own window: its batches, then its movements.
      final button = find.widgetWithIcon(FilledButton, Icons.history_edu_rounded).first;
      await t.ensureVisible(button);
      await t.tap(button);
      await _settle(t);
      _fits(t, find.textContaining(code == 'ar' ? 'دفعة توريد +' : 'Supply Batch +'));
      await t.tap(find.descendant(of: find.byType(TabBar), matching: find.byType(Tab)).last);
      await _settle(t);
      expect(find.textContaining(_reference), findsWidgets);
      expect(t.takeException(), isNull);
      Navigator.of(t.element(find.byType(TabBar))).pop();
      await _settle(t);

      final tab = find.textContaining(code == 'ar' ? 'حركات' : 'Movements').first;
      await t.ensureVisible(tab);
      await t.tap(tab);
      await _settle(t);
      _fits(t, find.textContaining(_reference));
      _fits(t, find.textContaining(code == 'ar' ? 'الرصيد بعد الحركة' : 'Stock After'));
      await t.pumpWidget(const SizedBox());
    });
  }

  for (final (width, code, action, label) in [
    (320.0, 'ar', 'تسجيل الدخول', 'الموبايل أو اسم المستخدم'),
    (390.0, 'ar', 'تسجيل الدخول', 'الموبايل أو اسم المستخدم'),
    (320.0, 'en', 'Sign In to Portal', 'Mobile or username'),
    (390.0, 'en', 'Sign In to Portal', 'Mobile or username'),
  ]) {
    testWidgets('portal sign-in at $width ($code): no text is cut', (t) async {
      _size(t, Size(width, 1400));
      await t.pumpWidget(ProviderScope(
        overrides: [localeProvider.overrideWith((ref) => Locale(code))],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Directionality(
            textDirection: code == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: PartnerPortalLoginScreen(
                companySlug: 'acme', requiredRole: PartnerPortalRole.agencyOps, onAuthenticated: (_) {}),
          ),
        ),
      ));
      await _settle(t);
      final button = find.descendant(
          of: find.byWidgetPredicate((w) => w is FilledButton), matching: find.text(action));
      expect(button, findsOneWidget);
      expect(find.text(action), findsOneWidget); // the test flows tap it by its text
      for (final f in [button, find.text(label)]) {
        final p = t.renderObject<RenderParagraph>(find.descendant(of: f, matching: find.byType(RichText)));
        expect(p.didExceedMaxLines, isFalse);
        expect(p.size.width + 0.5, greaterThanOrEqualTo(p.getMaxIntrinsicWidth(double.infinity)));
      }
      final box = t.getRect(find.ancestor(of: button, matching: find.byWidgetPredicate((w) => w is FilledButton)));
      expect(box.height, greaterThanOrEqualTo(50));
      expect(t.getRect(button).bottom, lessThanOrEqualTo(box.bottom));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
