import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:al_mraay/core/design/m3_scope.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/constants/country_currency_config.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_spend.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_brief_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Campaign Brief & Offer Rules Dialog Tests', () {
    test('Trilingual localization strings for Campaign Brief are present and complete', () {
      final stringsAr = AppStrings.fromLocale('ar');
      expect(stringsAr.promoterCampaignBriefTooltip, contains('فكرة وشروط'));
      expect(stringsAr.campaignBriefTitle, contains('فكرة وشروط'));
      expect(stringsAr.promotionalConditionsListTitle, contains('بنود وشروط'));
      expect(stringsAr.ruleConditionBuy, contains('الشرط: شراء'));
      expect(stringsAr.ruleConditionGet, contains('المكافأة المستحقة'));
      expect(stringsAr.campaignGeneralConditions, contains('الشروط العامة'));
      expect(stringsAr.closeBriefDialog, contains('إغلاق الدليل'));

      final stringsEn = AppStrings.fromLocale('en');
      expect(stringsEn.promoterCampaignBriefTooltip, contains('Campaign Brief'));
      expect(stringsEn.campaignBriefTitle, contains('Campaign Brief'));
      expect(stringsEn.promotionalConditionsListTitle, contains('Promotional Conditions'));
      expect(stringsEn.closeBriefDialog, contains('Close Guide'));

      final stringsHi = AppStrings.fromLocale('hi');
      expect(stringsHi.promoterCampaignBriefTooltip, isNotEmpty);
      expect(stringsHi.campaignBriefTitle, isNotEmpty);
      expect(stringsHi.promotionalConditionsListTitle, isNotEmpty);
    });

    testWidgets('CampaignBriefDialog renders company info, structured rules, and badges cleanly', (tester) async {
      final testEvent = _event();

      // The app around the dialog still uses the old flutter/material
      // MaterialApp; the dialog brings its own M3Scope (TAG-108).
      await tester.pumpWidget(_host(CampaignBriefDialog(event: testEvent)));
      await tester.pumpAndSettle();

      // Verify header and company title
      expect(find.text('فكرة وشروط العرض الترويجي'), findsOneWidget);
      expect(find.textContaining('يونيليفر'), findsWidgets);
      expect(find.textContaining('مهرجان الصيف الترويجي'), findsWidgets);

      // Verify rules titles and conditions
      expect(find.text('عرض كلير 360 مل -> هدية كلير 90 مل'), findsOneWidget);
      expect(find.textContaining('كلير 360 مل'), findsWidgets);
      expect(find.text('كلير 90 مل هدية'), findsOneWidget);

      expect(find.text('عرض اسبراي ريكسونا أو أكس (قطعتين) -> فواتشر 125 ج.م'), findsOneWidget);
      expect(find.textContaining('اسبراي ريكسونا'), findsWidgets);
      expect(find.text('قسيمة مشتريات بقيمة 125 ج.م'), findsOneWidget);

      // Verify linked gifts breakdown badges
      expect(find.text('2 × فواتشر 50 جنيه'), findsOneWidget);
      expect(find.text('1 × فواتشر 25 جنيه'), findsOneWidget);

      // Verify close button
      expect(find.text('إغلاق الدليل'), findsOneWidget);
    });

    testWidgets('dialog content uses the M3 kit theme from M3Scope', (tester) async {
      await tester.pumpWidget(_host(CampaignBriefDialog(event: _event())));
      await tester.pumpAndSettle();

      final ctx = tester.element(find.text('دليل وقواعد الحملة'));
      final expected = M3Scope.themeFor(legacy.ThemeData());
      expect(Theme.of(ctx).colorScheme.primary, expected.colorScheme.primary);
      expect(Theme.of(ctx).textTheme.titleMedium?.fontFamily,
          expected.textTheme.titleMedium?.fontFamily);
    });

    for (final dark in [false, true]) {
      testWidgets('360dp ${dark ? 'dark' : 'light'}: full-screen dialog with app bar and kept texts',
          (tester) async {
        await _setSize(tester, const Size(360, 780));
        await tester.pumpWidget(_host(CampaignBriefDialog(event: _event()), dark: dark));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byType(CloseButton), findsOneWidget);
        expect(find.text('دليل وقواعد الحملة'), findsOneWidget);
        expect(find.text('عرضين'), findsOneWidget); // TAG-134 dual
        expect(find.text('الهدايا'), findsOneWidget);
        expect(find.text('الفواتير'), findsOneWidget);
        expect(find.text('إغلاق الدليل'), findsOneWidget);
      });
    }

    testWidgets('medium width (>= 600dp): basic dialog, not full screen', (tester) async {
      await _setSize(tester, const Size(900, 900));
      await tester.pumpWidget(_host(CampaignBriefDialog(event: _event())));
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('إغلاق الدليل'), findsOneWidget);
    });

    testWidgets('show() opens the brief; «إغلاق الدليل» closes it', (tester) async {
      await _setSize(tester, const Size(360, 780));
      await tester.pumpWidget(_host(Builder(
        builder: (context) => Center(
          child: legacy.TextButton(
            onPressed: () => CampaignBriefDialog.show(context, _event()),
            child: const Text('open'),
          ),
        ),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('دليل وقواعد الحملة'), findsOneWidget);

      await tester.tap(find.text('إغلاق الدليل'));
      await tester.pumpAndSettle();
      expect(find.text('دليل وقواعد الحملة'), findsNothing);
    });

    testWidgets('a rule-less campaign shows the empty state', (tester) async {
      final empty = _event().copyWith(promotionalRules: const []);
      await tester.pumpWidget(_host(CampaignBriefDialog(event: empty)));
      await tester.pumpAndSettle();
      expect(find.text('0 عروض'), findsOneWidget);
    });

    testWidgets('Maestro texts are their own semantics nodes (web journeys match them alone)',
        (tester) async {
      final handle = tester.ensureSemantics();
      await _setSize(tester, const Size(360, 780));
      await tester.pumpWidget(_host(CampaignBriefDialog(event: _event())));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('دليل وقواعد الحملة'), findsOneWidget);
      expect(find.bySemanticsLabel('عرضين'), findsOneWidget);
      expect(find.bySemanticsLabel('كلير 90 مل هدية'), findsOneWidget);
      expect(find.bySemanticsLabel('2 × فواتشر 50 جنيه'), findsOneWidget);
      handle.dispose();
    });

    for (final (label, title) in [('الهدايا', 'رصيد ومخزون الهدايا'), ('الفواتير', 'بحث برقم الفاتورة')]) {
      testWidgets('«$label» inside the brief opens its dialog, and back closes it', (tester) async {
        await _setSize(tester, const Size(900, 900));
        await tester.pumpWidget(_host(Builder(
          builder: (context) => Center(
            child: legacy.TextButton(
              onPressed: () => CampaignBriefDialog.show(context, _event()),
              child: const Text('open'),
            ),
          ),
        )));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.textContaining(title), findsWidgets);

        // System back closes the inner dialog, then the brief.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.textContaining(title), findsNothing);
        expect(find.text('دليل وقواعد الحملة'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('دليل وقواعد الحملة'), findsNothing);
      });
    }

    testWidgets('wide: tapping the barrier closes the brief', (tester) async {
      await _setSize(tester, const Size(1000, 900));
      await tester.pumpWidget(_host(Builder(
        builder: (context) => Center(
          child: legacy.TextButton(
            onPressed: () => CampaignBriefDialog.show(context, _event()),
            child: const Text('open'),
          ),
        ),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('دليل وقواعد الحملة'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('دليل وقواعد الحملة'), findsNothing);
    });
  });

  // TAG-113: in English and Hindi the guide shows no fixed Arabic UI text.
  // Arabic left on screen may only come from the campaign's own data.
  group('TAG-113 guide language', () {
    for (final lang in ['en', 'hi']) {
      testWidgets('$lang: no fixed Arabic text', (tester) async {
        await _setSize(tester, const Size(360, 1600));
        final event = _event();
        await tester.pumpWidget(_host(CampaignBriefDialog(event: event), lang: lang));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final strings = AppStrings.fromLocale(lang);
        expect(find.text(strings.repGuideTitle), findsOneWidget);
        expect(find.text(strings.repGuideOffersCount(2)), findsOneWidget);
        expect(find.text(strings.repGuidePrizesBtn), findsOneWidget);
        expect(find.text(strings.repGuideInvoicesBtn), findsOneWidget);

        final data = <String>[
          // The currency symbol comes from the active country (data).
          CountryCurrencyConfig.defaultCountry.currencySymbol,
          event.eventName,
          event.targetCompany,
          event.retailChainName,
          ...event.branchNames,
          for (final r in event.promotionalRules) ...[
            r.ruleTitle,
            r.triggerProduct,
            r.rewardValue,
            for (final g in r.linkedGifts) g.giftName,
          ],
        ]..sort((a, b) => b.length.compareTo(a.length));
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
      });
    }

    test('Arabic keeps the exact texts the journeys look for', () {
      final ar = AppStrings.fromLocale('ar');
      expect(ar.repGuideOffersCount(3), '3 عروض');
      expect(ar.repGuideTitle, 'دليل وقواعد الحملة');
      expect(ar.repGuideBuyQuantity(2, 'x'), '2 من [x]');
      expect(ar.repBalanceInvoices(0), '0 فاتورة');
      expect(ar.repBalancePieces(3), '3 قطعة');
      expect(ar.repBalanceBackToToday, 'الرجوع لليوم الحالي');
      expect(ar.repBalanceUnpin, 'إلغاء التثبيت');
      expect(ar.repBalanceLongDate(DateTime(2026, 12, 7)), 'الإثنين، 7 ديسمبر 2026');
      expect(AppStrings.fromLocale('en').repBalanceLongDate(DateTime(2026, 12, 7)), 'Monday, 7 December 2026');
    });
  });
}

Widget _host(Widget child, {bool dark = false, String lang = 'ar'}) => ProviderScope(
      overrides: [
        branchSpendLoaderProvider.overrideWithValue((_) async => const BranchSpend(invoices: 0, gifts: [])),
        firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
        firebaseAuthProvider.overrideWithValue(MockFirebaseAuth()),
        localeProvider.overrideWith((ref) => Locale(lang)),
      ],
      child: legacy.MaterialApp(
        theme: legacy.ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        home: legacy.Scaffold(body: child),
      ),
    );

Future<void> _setSize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

EventModel _event() => EventModel(
        id: 'unilever_summer_2026',
        eventName: 'مهرجان الصيف الترويجي',
        targetCompany: 'يونيليفر',
        companySlug: 'unilever',
        companyLogoUrl: '',
        minimumSpend: 100.0,
        requiredProducts: ['كلير', 'تريزيمي', 'ريكسونا', 'أكس'],
        customPrompt: 'فحص الفواتير',
        welcomeTitle: 'أهلاً بكم',
        welcomeMessage: 'مرحباً',
        termsAndConditions: 'الشروط والأحكام',
        isPromoterActive: true,
        isManagerActive: true,
        promotionalIdea: 'شراء منتجات يونيليفر للحصول على هدايا وفواتشر',
        aiValidationSummary: 'ملخص: 4 عروض ترويجية معتمدة على منتجات يونيليفر.',
        retailChainName: 'أسواق فتح الله',
        branchNames: ['فرع سموحة'],
        promotionalRules: [
          PromotionalRuleItem(
            id: 'rule_1',
            ruleTitle: 'عرض كلير 360 مل -> هدية كلير 90 مل',
            triggerProduct: 'كلير 360 مل',
            minQuantity: 1,
            rewardType: 'free_product',
            rewardValue: 'كلير 90 مل هدية',
            rewardAmount: 0.0,
            allowMultipliers: true,
          ),
          PromotionalRuleItem(
            id: 'rule_2',
            ruleTitle: 'عرض اسبراي ريكسونا أو أكس (قطعتين) -> فواتشر 125 ج.م',
            triggerProduct: 'اسبراي ريكسونا، اسبراي أكس',
            minQuantity: 2,
            rewardType: 'voucher',
            rewardValue: 'قسيمة مشتريات بقيمة 125 ج.م',
            rewardAmount: 125.0,
            allowMultipliers: true,
            linkedGifts: [
              LinkedGiftAllocation(giftId: 'g_50', giftName: 'فواتشر 50 جنيه', quantity: 2, unitValue: 50.0, giftType: 'voucher'),
              LinkedGiftAllocation(giftId: 'g_25', giftName: 'فواتشر 25 جنيه', quantity: 1, unitValue: 25.0, giftType: 'voucher'),
            ],
          ),
        ],
      );
