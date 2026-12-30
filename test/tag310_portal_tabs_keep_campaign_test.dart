// TAG-310: the portal's default campaign moves when a campaign is added or
// closed. Every tab stays on the campaign and the filters the user has.
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/widgets/m3_action_menu.dart';
import 'package:al_mraay/core/widgets/portal_screen_header_card.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/presentation/campaign_reports_screen.dart';
import 'package:al_mraay/features/company_portal/domain/campaign_choice.dart';
import 'package:al_mraay/features/company_portal/presentation/company_manager_portal_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_vouchers_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/daily_branch_sales_screen.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tabs = <Type, IconData>{
  InvoicesLogScreen: Icons.receipt_long_outlined,
  DailyBranchSalesScreen: Icons.point_of_sale_outlined,
  CompanyVouchersReportScreen: Icons.confirmation_number_outlined,
  CompanyPrizesStockReportScreen: Icons.inventory_2_outlined,
  CampaignReportsScreen: Icons.analytics_outlined,
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  late FakeFirebaseFirestore db;
  final strings = AppStrings('ar');

  Finder inside(Type screen, bool Function(Widget w) test) =>
      find.descendant(of: find.byType(screen), matching: find.byWidgetPredicate(test));
  Finder list(Type screen) =>
      inside(screen, (w) => w is DropdownButton && w.items!.any((i) => RegExp(r'^e\d$').hasMatch('${i.value}')));
  Finder header(Type screen) => inside(screen, (w) => w is PortalScreenHeaderCard);
  final menu = find.descendant(
    of: find.byWidgetPredicate((w) => w is M3ActionMenu && '${w.tooltip}'.startsWith('تصفية حسب الفعالية')),
    matching: find.byType(Text),
  );
  Finder search(Type screen) => inside(screen, (w) => w is EditableText);

  /// The campaign id on the screen; null = all campaigns.
  String? campaign(WidgetTester tester, Type screen) {
    if (screen == InvoicesLogScreen) {
      return RegExp(r'e\d$').stringMatch(tester.widget<Text>(menu.first).data!);
    }
    return CampaignChoice.id(header(screen).evaluate().isNotEmpty
        ? tester.widget<PortalScreenHeaderCard>(header(screen)).selectedEventId
        : tester.widget<DropdownButton<dynamic>>(list(screen).first).value as String?);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // The open tab collects live changes for 10 seconds (TAG-261).
    await tester.pump(const Duration(seconds: 11));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> choose(WidgetTester tester, Type screen, String? id) async {
    if (screen == InvoicesLogScreen) {
      await tester.tap(menu.first);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.textContaining(id == null ? 'كافة الفعاليات والحملات (' : 'حملة $id').hitTestable().last);
    } else if (header(screen).evaluate().isNotEmpty) {
      tester.widget<PortalScreenHeaderCard>(header(screen)).onEventChanged(id);
    } else {
      final list_ = tester.widget(list(screen).first);
      if (list_ is DropdownButton<String?> && screen == CompanyVouchersReportScreen) {
        list_.onChanged!(id);
      } else {
        (list_ as DropdownButton<String>).onChanged!(id ?? 'all');
      }
    }
    await settle(tester);
  }

  Future<void> addCampaign(String id, String slug, {required int day}) => db.collection('events').doc(id).set({
        ...EventModel(
          id: id,
          eventName: 'حملة $id',
          targetCompany: slug,
          companySlug: slug,
          minimumSpend: 0,
          requiredProducts: const [],
          branchIds: const ['b1'],
          branchNames: const ['فرع سموحة'],
        ).toFirestore(),
        'isActive': true,
        'isManagerActive': true,
        'isAgencyActive': true,
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, day)),
      });

  /// e1 is the default; [slug] differs per test: the screens keep a static
  /// cache per company.
  Future<void> start(WidgetTester tester, String slug) async {
    tester.view.physicalSize = const Size(1500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.exceptionAsString().contains('overflowed')) old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);
    db = FakeFirebaseFirestore();
    await addCampaign('e1', slug, day: 5);
    await addCampaign('e2', slug, day: 1);
  }

  Future<void> show(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        isAdminProvider.overrideWithValue(false),
      ],
      child: MaterialApp(home: Scaffold(body: home)),
    ));
    await settle(tester);
  }

  Future<void> openTab(WidgetTester tester, String slug, Type screen, {required bool ops, String? initial}) async {
    await show(tester, CompanyManagerPortalScreen(companySlug: slug, isAgencyOpsMode: ops, initialEventId: initial));
    final icon = find.byIcon(_tabs[screen]!);
    if (icon.evaluate().isNotEmpty) await tester.tap(icon.first);
    await settle(tester);
  }

  for (final ops in [true, false]) {
    for (final screen in _tabs.keys) {
      if (ops && screen == CampaignReportsScreen) continue;
      final name = '$screen (${ops ? 'ops' : 'brand'})';
      final slug = 'tag310-${screen.toString().toLowerCase()}-${ops ? 'ops' : 'brand'}';

      testWidgets('$name keeps its campaign and filters', (tester) async {
        await start(tester, slug);
        await openTab(tester, slug, screen, ops: ops);
        expect(campaign(tester, screen), 'e1');
        final state = tester.state(find.byType(screen));
        final hasSearch = search(screen).evaluate().isNotEmpty;
        if (hasSearch) {
          await tester.enterText(search(screen).first, 'سمو');
          await settle(tester);
        }
        void unchanged(String? id) {
          expect(campaign(tester, screen), id);
          expect(tester.state(find.byType(screen)), same(state));
          if (hasSearch) {
            expect(tester.widget<EditableText>(search(screen).first).controller.text, 'سمو');
          }
        }

        await addCampaign('e3', slug, day: 9);
        await settle(tester);
        unchanged('e1');

        await db.collection('events').doc('e1').update({'isActive': false});
        await db.collection('events').doc('e3').update({'isActive': false});
        await settle(tester);
        unchanged('e1');

        await choose(tester, screen, 'e2');
        unchanged('e2');
        await addCampaign('e4', slug, day: 10);
        await settle(tester);
        unchanged('e2');
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('$name says that its campaign was deleted', (tester) async {
        await start(tester, '$slug-del');
        await openTab(tester, '$slug-del', screen, ops: ops);
        await db.collection('events').doc('e1').delete();
        await settle(tester);
        final message = find.descendant(
          of: find.byType(screen),
          matching: find.text(strings.balancesCampaignDeleted),
        );
        expect(message, findsOneWidget);
        await tester.tap(find.text(strings.balancesShowOtherCampaigns));
        await settle(tester);
        expect(message, findsNothing);
        expect(campaign(tester, screen), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('another campaign in the link still opens the tab on it', (tester) async {
    await start(tester, 'tag310-link');
    await openTab(tester, 'tag310-link', DailyBranchSalesScreen, ops: true, initial: 'e1');
    expect(campaign(tester, DailyBranchSalesScreen), 'e1');
    await openTab(tester, 'tag310-link', DailyBranchSalesScreen, ops: true, initial: 'e2');
    expect(campaign(tester, DailyBranchSalesScreen), 'e2');
    await tester.pumpWidget(const SizedBox());
  });

  Widget screenWith(Type screen, String slug, {String? initial, String? locked}) => switch (screen) {
        const (InvoicesLogScreen) => InvoicesLogScreen(
            lockedCompanySlug: slug, initialEventId: initial, lockedEventId: locked, isEmbedded: true),
        const (DailyBranchSalesScreen) =>
          DailyBranchSalesScreen(lockedCompanySlug: slug, initialEventId: initial, lockedEventId: locked),
        const (CompanyVouchersReportScreen) => CompanyVouchersReportScreen(
            lockedCompanySlug: slug, initialEventId: initial, lockedEventId: locked, isEmbedded: true),
        const (CompanyPrizesStockReportScreen) => CompanyPrizesStockReportScreen(
            lockedCompanySlug: slug,
            lockedCompanyName: slug,
            initialEventId: initial,
            lockedEventId: locked,
            isEmbedded: true),
        _ => CampaignReportsScreen(lockedCompanySlug: slug, initialEventId: initial, isEmbedded: true),
      };

  for (final screen in _tabs.keys) {
    testWidgets('$screen takes the first default once, and not over «all campaigns»', (tester) async {
      final slug = 'tag310-late-${screen.toString().toLowerCase()}';
      await start(tester, slug);
      await show(tester, screenWith(screen, slug));
      expect(campaign(tester, screen), isNull);
      await show(tester, screenWith(screen, slug, initial: 'e1'));
      expect(campaign(tester, screen), 'e1');
      await show(tester, screenWith(screen, slug, initial: 'e2'));
      expect(campaign(tester, screen), 'e1');

      await tester.pumpWidget(const SizedBox());
      await show(tester, screenWith(screen, slug));
      await choose(tester, screen, null);
      await show(tester, screenWith(screen, slug, initial: 'e1'));
      expect(campaign(tester, screen), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  test('a new locked campaign moves the tab, and starts the choice over', () {
    final choice = CampaignChoice()..pickAll();
    expect(choice.next(selected: 'e1', oldLocked: 'e1', locked: 'e2', initial: 'e1'), 'e2');
    expect(choice.next(selected: 'e2', oldLocked: 'e2', locked: 'e2', initial: 'e3'), isNull);
    expect(choice.next(selected: 'all', oldLocked: null, locked: null, initial: 'e3'), 'e3');
  });

  test('deleted needs the campaign shown before and the answer of the server', () {
    final choice = CampaignChoice();
    expect(choice.isDeleted('e1', ['e2'], confirmed: true), isFalse);
    expect(choice.isDeleted('e1', ['e1', 'e2'], confirmed: false), isFalse);
    expect(choice.isDeleted('e1', ['e2'], confirmed: false), isFalse);
    expect(choice.isDeleted('e1', ['e2'], confirmed: true), isTrue);
    expect(choice.isDeleted('all', ['e2'], confirmed: true), isFalse);
  });
}
