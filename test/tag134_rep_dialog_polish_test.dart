// TAG-134: rep guide / gift balance / picker polish after TAG-113.
import 'package:al_mraay/core/design/app_localizations.dart';
import 'package:al_mraay/core/design/m3_scope.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_localizations/flutter_localizations.dart' as legacy_l10n;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _branch = 'فرع سموحة';

EventModel _event() => EventModel(
      id: 'ev_tag134',
      eventName: 'حملة الشتاء',
      targetCompany: 'Unilever',
      companySlug: 'unilever',
      minimumSpend: 100,
      branchIds: const ['b1'],
      branchNames: const [_branch],
      allocatedPrizes: [
        AllocatedPrize(
          giftId: 'v150',
          name: 'قسيمة شراء 150 جنيه',
          allocatedQuantity: 5,
          remainingQuantity: 5,
          branchId: 'b1',
          branchName: _branch,
          unitValue: 150,
          giftType: 'voucher',
        ),
      ],
    );

Future<FakeFirebaseFirestore> _db() async {
  final db = FakeFirebaseFirestore();
  await db.collection('receipts_transactions').doc('r1').set({
    'companySlug': 'unilever',
    'event_id': 'ev_tag134',
    'is_valid': true,
    'created_at': Timestamp.fromDate(DateTime.now()),
    'branch_detected': _branch,
    'claimed_gifts': [
      {'giftId': 'v150', 'giftName': 'قسيمة شراء 150 جنيه', 'quantity': 2, 'unitValue': 150, 'isVoucher': true},
    ],
  });
  return db;
}

Widget _balanceHost(FakeFirebaseFirestore db, String lang) => ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        localeProvider.overrideWith((ref) => Locale(lang)),
      ],
      child: legacy.MaterialApp(
        home: legacy.Scaffold(body: CampaignGiftBalanceDialog(event: _event())),
      ),
    );

Future<void> _size(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('plurals', () {
    test('offers count in 3 languages', () {
      final ar = AppStrings.fromLocale('ar');
      final en = AppStrings.fromLocale('en');
      final hi = AppStrings.fromLocale('hi');
      expect(ar.repGuideOffersCount(1), 'عرض واحد');
      expect(ar.repGuideOffersCount(2), 'عرضين');
      expect(ar.repGuideOffersCount(3), '3 عروض'); // Maestro / Patrol text
      expect(ar.repGuideOffersCount(11), '11 عرض');
      expect(ar.repGuideOffersCount(0), '0 عروض');
      expect(en.repGuideOffersCount(1), '1 offer');
      expect(en.repGuideOffersCount(3), '3 offers');
      expect(hi.repGuideOffersCount(3), '3 ऑफ़र');
      expect(ar.repOffersAvailable(2), 'عرضين متاحين');
      expect(ar.repOffersAvailable(4), '4 عروض متاحة');
      expect(en.repOffersAvailable(1), '1 offer available');
    });

    test('branch count in 3 languages', () {
      final ar = AppStrings.fromLocale('ar');
      expect(ar.repGuideBranchCount(1), 'فرع واحد');
      expect(ar.repGuideBranchCount(2), 'فرعين');
      expect(ar.repGuideBranchCount(5), '5 فروع');
      expect(ar.repGuideBranchCount(12), '12 فرع');
      expect(AppStrings.fromLocale('en').repGuideBranchCount(1), '1 branch');
      expect(AppStrings.fromLocale('hi').repGuideBranchCount(1), '1 शाखा');
    });
  });

  group('rule with only listed barcodes/names', () {
    test('buy line has no empty brackets in any language', () {
      for (final lang in ['ar', 'en', 'hi']) {
        final s = AppStrings.fromLocale(lang).repGuideBuyQuantity(2, '  ');
        expect(s, isNot(contains('[')), reason: lang);
        expect(s, contains('2'), reason: lang);
      }
      expect(AppStrings.fromLocale('ar').repGuideBuyQuantity(2, 'x'), '2 من [x]');
    });

    // TAG-131: a listed rule shows its item count; «منتجات العرض» only when
    // nothing is listed (one fallback for both tickets).
    test('conditionSummaryText says the listed count or «منتجات العرض» instead of []', () {
      final qty = PromotionalRuleItem.fromMap({
        'conditionType': 'by_quantity',
        'minQuantity': 3,
        'triggerProduct': '',
        'selectedBarcodes': ['6221155611154'],
      });
      expect(qty.conditionSummaryText, 'شراء كمية (3) قطعة أو أكثر من صنف واحد من الكتالوج');
      final spend = PromotionalRuleItem.fromMap({
        'conditionType': 'by_spend',
        'minSpend': 100,
        'triggerProduct': '',
      });
      expect(spend.conditionSummaryText, isNot(contains('[]')));
      expect(spend.conditionSummaryText, contains('منتجات العرض'));
    });
  });

  group('gift balance dialog', () {
    for (final (lang, rtl) in [('ar', true), ('en', false), ('hi', false)]) {
      testWidgets('$lang: previous-day arrow sits at the line start and points to it', (tester) async {
        await _size(tester);
        await tester.pumpWidget(_balanceHost(await _db(), lang));
        await tester.pumpAndSettle();

        final prev = find.byKey(const ValueKey('rep-balance-prev-day'));
        final next = find.byKey(const ValueKey('rep-balance-next-day'));
        expect(prev, findsOneWidget);
        expect(next, findsOneWidget);
        // chevron_left/right have matchTextDirection, so chevron_left points
        // to the line start in both directions.
        expect(tester.widget<Icon>(find.descendant(of: prev, matching: find.byType(Icon))).icon,
            Icons.chevron_left_rounded);
        expect(tester.widget<Icon>(find.descendant(of: next, matching: find.byType(Icon))).icon,
            Icons.chevron_right_rounded);
        expect(Icons.chevron_left_rounded.matchTextDirection, isTrue);
        final prevX = tester.getCenter(prev).dx;
        final nextX = tester.getCenter(next).dx;
        expect(rtl ? prevX > nextX : prevX < nextX, isTrue);
        expect(Directionality.of(tester.element(prev)),
            rtl ? TextDirection.rtl : TextDirection.ltr);
      });
    }

    testWidgets('label follows the period: today, a past day, all time', (tester) async {
      await _size(tester);
      await tester.pumpWidget(_balanceHost(await _db(), 'ar'));
      await tester.pumpAndSettle();
      expect(find.text('منصرف اليوم'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('rep-balance-prev-day')));
      await tester.pumpAndSettle();
      expect(find.text('منصرف اليوم'), findsNothing);
      expect(find.text('منصرف في اليوم ده'), findsOneWidget);

      await tester.tap(find.text(AppStrings.fromLocale('ar').allTimeShortcut).last);
      await tester.pumpAndSettle();
      expect(find.text('المنصرف كله'), findsOneWidget);
    });

    testWidgets('subtitle isolates a Latin company name', (tester) async {
      await _size(tester);
      await tester.pumpWidget(_balanceHost(await _db(), 'ar'));
      await tester.pumpAndSettle();
      expect(find.text('\u2068حملة الشتاء\u2069 (\u2068Unilever\u2069)'), findsOneWidget);
    });

    for (final lang in ['en', 'hi']) {
      testWidgets('$lang: an Arabic campaign name keeps an RTL subtitle line', (tester) async {
        await _size(tester);
        await tester.pumpWidget(_balanceHost(await _db(), lang));
        await tester.pumpAndSettle();
        final t = tester.widget<Text>(find.byKey(const ValueKey('rep-balance-subtitle')));
        expect(t.textDirection, TextDirection.rtl);
      });
    }

    testWidgets('en: currency code, not the Arabic symbol', (tester) async {
      await _size(tester);
      await tester.pumpWidget(_balanceHost(await _db(), 'en'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ج.م'), findsNothing);
      expect(find.textContaining('300 EGP'), findsWidgets);
    });
  });

  testWidgets('campaign picker field text follows a language switch', (tester) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final lang = ValueNotifier('ar');
    final name = TextEditingController();
    final phone = TextEditingController();
    addTearDown(name.dispose);
    addTearDown(phone.dispose);

    await tester.pumpWidget(ValueListenableBuilder<String>(
      valueListenable: lang,
      builder: (context, code, _) {
        final strings = AppStrings(code);
        return legacy.MaterialApp(
          locale: Locale(code),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            WesternDigitsMaterialLocalizations.delegate,
            legacy_l10n.GlobalMaterialLocalizations.delegate,
            legacy_l10n.GlobalWidgetsLocalizations.delegate,
            legacy_l10n.GlobalCupertinoLocalizations.delegate,
          ],
          home: legacy.Scaffold(
            body: M3Scope(
              child: RepReceiptCaptureView(
                strings: strings,
                actions: const [],
                title: strings.repWelcomeTitle,
                campaignName: 'x',
                message: strings.repUploadPrompt,
                logoUrl: '',
                minSpendText: null,
                campaigns: [
                  RepCampaignOption(id: 'auto', isAuto: true, label: strings.repAutoAllCampaigns),
                  const RepCampaignOption(id: 'a', label: 'A'),
                  const RepCampaignOption(id: 'b', label: 'B'),
                ],
                selectedCampaignId: 'auto',
                onCampaignSelected: (_) {},
                nameController: name,
                phoneController: phone,
                phoneFormatters: const [],
                onFieldsChanged: () {},
                partCount: 0,
                selectedPart: 0,
                partImageBuilder: (i, {required thumbnail}) => const SizedBox(),
                onCamera: () {},
                onGallery: () {},
                onSyntheticReceipt: null,
                onRemovePart: (_) {},
                onRetake: (_) {},
                onSelectPart: (_) {},
                onAddPart: null,
                onClearAll: () {},
                isScanning: false,
                scanProgress: null,
                scanLabel: 'scan',
                onScan: () {},
                terms: '',
              ),
            ),
          ),
        );
      },
    ));
    await tester.pump();

    String fieldText() => tester
        .widget<TextField>(find.descendant(
          of: find.byType(DropdownMenu<String>),
          matching: find.byType(TextField),
        ))
        .controller!
        .text;

    expect(fieldText(), AppStrings('ar').repAutoAllCampaigns);
    expect(find.text('عرضين متاحين'), findsOneWidget);

    lang.value = 'en';
    await tester.pump();
    expect(fieldText(), AppStrings('en').repAutoAllCampaigns);
    expect(find.text('2 offers available'), findsOneWidget);
  });
}
