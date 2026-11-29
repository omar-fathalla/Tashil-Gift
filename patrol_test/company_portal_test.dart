// Brand (company) portal journey, TAG-89: login guard, every brand tab,
// read-only stock, sign out. Local emulators only (see support/emulator.dart).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

import 'support/company_portal_seed.dart';
import 'support/emulator.dart';
import 'support/flows.dart';

const _loginTitle = 'البوابة التنفيذية للشركة والـ ROI';
const _signIn = 'تسجيل الدخول للبوابة';
const _brandLabel = 'البوابة التنفيذية للعلامة التجارية';
const _readOnlyBanner = 'وضع الاطلاع والمتابعة التنفيذية (للقراءة فقط)';

/// The brand portal tabs in rail order (CompanyManagerPortalScreen._getNavItems).
const _brandTabs = [
  'المؤشرات والتحاليل',
  'مقارنة التحاليل',
  'الفواتير',
  'المبيعات',
  'الأرصدة',
  'Voucher',
  _promoterTab,
  'مخزون الهدايا',
];

/// Live delegate simulation (TAG-92): a read-only preview that must keep the
/// brand manager's portal session.
const _promoterTab = 'Promoter';
const _previewNotice = 'معاينة فقط';
const _noPermission = 'لا توجد صلاحية لعرض بيانات هذه الشركة';

/// Texts that mean a tab failed to load instead of showing its report.
final _tabErrors = RegExp('حدث خطأ|خطأ أثناء|permission-denied|PERMISSION_DENIED|تعذر تحميل');

Future<void> _login(PatrolIntegrationTester $, String user, String pass) async {
  await waitOrDump($, $(_signIn));
  await $.pump(const Duration(seconds: 1));
  await typeInto($, $(TextFormField).at(0), user);
  await typeInto($, $(TextFormField).at(1), pass);
  await $(_signIn).scrollTo().tap();
}

/// Opens a portal tab from the rail (wide window) or the drawer (narrow).
Future<void> _openTab(PatrolIntegrationTester $, String title) async {
  await _ensurePortalOnTop($);
  if ($(NavigationRail).exists) {
    await $(NavigationRail).$(title).first.tap();
  } else {
    await $(Icons.menu).first.tap();
    await $.pump(const Duration(milliseconds: 600));
    await $(Drawer).$(title).first.scrollTo().tap();
  }
  await $.pump(const Duration(seconds: 2));
}

/// A tab can push its own route (a dialog or page) over the portal, which
/// leaves the rail offstage. Pop routes until the rail (or the compact menu
/// button) is back, and fail with what is on screen if it never returns.
Future<void> _ensurePortalOnTop(PatrolIntegrationTester $) async {
  bool portalVisible() =>
      find.byType(NavigationRail).evaluate().isNotEmpty || find.byIcon(Icons.menu).evaluate().isNotEmpty;
  for (var i = 0; i < 4 && !portalVisible(); i++) {
    final covering = screenTexts();
    final navigators = find.byType(Navigator, skipOffstage: false).evaluate().toList();
    if (navigators.isEmpty) break;
    final root = (navigators.first as StatefulElement).state as NavigatorState;
    if (!root.canPop()) {
      throw StateError('Portal rail is gone and nothing can be popped. On screen: $covering');
    }
    root.pop();
    await $.pump(const Duration(seconds: 1));
  }
  if (!portalVisible()) {
    throw StateError('Portal rail did not come back. On screen: ${screenTexts()}');
  }
}

void _expectNoTabError(String tab) {
  final shown = screenTexts();
  expect(_tabErrors.hasMatch(shown), isFalse, reason: 'tab "$tab" shows an error: $shown');
  expect(find.byType(ErrorWidget), findsNothing, reason: 'tab "$tab" threw while building');
}

void main() {
  patrolTest('brand manager signs in, sees every report tab read-only, and signs out', ($) async {
    assertEmulatorBuild();
    await seedBrandPortal();

    await startAppAt($, '/company/$brandSlug');
    await waitOrDump($, $(_loginTitle));

    // 1. Wrong password: stays on the login screen with the server's reason.
    await _login($, brandUser, 'wrong-password');
    await waitOrDump($, $(RegExp('اسم المستخدم أو كلمة المرور غير صحيحة')));
    expect($(_brandLabel), findsNothing);

    // 2. Agency (ops) credentials are refused on the brand portal.
    await _login($, agencyUser, agencyPass);
    await waitOrDump($, $(RegExp('مخصصة لبوابة شركة الدعاية')));
    expect($(_brandLabel), findsNothing);

    // 3. Brand credentials open the brand portal for this company.
    await _login($, brandUser, brandPass);
    await waitOrDump($, $(RegExp(_brandLabel)), timeout: const Duration(seconds: 60));
    expect($(RegExp(brandCompanyName)), findsWidgets);
    expect($(_signIn), findsNothing);

    // 4. Every brand tab opens without an error.
    for (final tab in _brandTabs) {
      await _openTab($, tab);
      _expectNoTabError(tab);

      if (tab == 'الفواتير') {
        // KPI counts both seeded receipts; the rows sit below the KPI cards,
        // so scroll the invoices view down to each one.
        await waitOrDump($, $('إجمالي الفواتير المقبولة'));
        // Rows stream in after the tab opens and sit in a nested list below
        // the KPI cards. Sweep every vertical Scrollable on screen from the
        // top until the row is built, for up to 30 s. (Patrol's scrollTo
        // needs a hit-testable view, which this page does not keep.)
        for (final number in brandReceipts) {
          final row = find.textContaining(number);
          final deadline = DateTime.now().add(const Duration(seconds: 30));
          while (row.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
            final positions = find
                .byWidgetPredicate((w) => w is Scrollable && axisDirectionToAxis(w.axisDirection) == Axis.vertical)
                .evaluate()
                .map((e) => (e as StatefulElement).state)
                .whereType<ScrollableState>()
                .map((st) => st.position)
                .where((p) => p.hasContentDimensions && p.maxScrollExtent > 0)
                .toList();
            for (final position in positions) {
              position.jumpTo(0);
              await $.pump(const Duration(milliseconds: 300));
              while (row.evaluate().isEmpty && position.pixels < position.maxScrollExtent) {
                position.jumpTo((position.pixels + position.viewportDimension * 0.7).clamp(0, position.maxScrollExtent));
                await $.pump(const Duration(milliseconds: 300));
              }
              if (row.evaluate().isNotEmpty) break;
            }
            if (positions.isEmpty) await $.pump(const Duration(milliseconds: 500));
          }
          await waitOrDump($, $(RegExp(RegExp.escape(number))));
        }
      }
      if (tab == _promoterTab) {
        // TAG-92: preview notice, no scan button, and the portal is still
        // there (the rail did not turn into the "no permission" view).
        await waitOrDump($, $(_previewNotice));
        expect($(RegExp(_noPermission)), findsNothing);
        expect(find.byKey(const ValueKey('receipt-audit-button')), findsNothing);
        await $.pump(const Duration(seconds: 3));
        expect($(RegExp(_noPermission)), findsNothing);

        // Back to the invoices tab: brand data still loads on the brand
        // manager's session.
        await _openTab($, 'الفواتير');
        _expectNoTabError('الفواتير after $_promoterTab');
        await waitOrDump($, $('إجمالي الفواتير المقبولة'));
        expect($(RegExp(_noPermission)), findsNothing);
        expect($(RegExp(_brandLabel)), findsWidgets);
      }
      if (tab == 'الأرصدة') {
        // Brand stock is read-only: banner shown, no bulk edit, save or settle.
        await waitOrDump($, $(RegExp(RegExp.escape(_readOnlyBanner))));
        expect($(RegExp('تسوية وإغلاق دورة الويك إند')), findsNothing);
        expect($(RegExp('^حفظ')), findsNothing);
      }
    }

    // 5. Sign out from the settings dialog: back to the login screen.
    // The settings button sits at the bottom of the rail's scroll view.
    await _ensurePortalOnTop($);
    final settings = find.byTooltip('الإعدادات وتفضيلات النظام');
    if (settings.evaluate().isEmpty) {
      throw StateError('No portal settings button. On screen: ${screenTexts()}');
    }
    await $.tester.ensureVisible(settings.first);
    await $.pump(const Duration(milliseconds: 500));
    await $.tester.tap(settings.first);
    await $.pump(const Duration(seconds: 1));
    await waitOrDump($, $('تسجيل الخروج من البوابة'));
    await $.tester.ensureVisible(find.text('تسجيل الخروج من البوابة').first);
    await $.pump(const Duration(milliseconds: 500));
    await $('تسجيل الخروج من البوابة').tap();
    await waitOrDump($, $(_signIn));
    expect($(RegExp(_brandLabel)), findsNothing);
  });
}
