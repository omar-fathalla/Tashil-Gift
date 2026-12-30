// TAG-299: the prize pages follow the rep's language. No Arabic of the page's
// own is left in English or Hindi, and the Arabic is what it always was.
import 'dart:io';

import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/services/multi_campaign_receipt_evaluator.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/unified_multi_campaign_claim_screen.dart';
import 'package:al_mraay/features/company_portal/domain/whatsapp_gateway_service.dart';
import 'package:al_mraay/features/games/presentation/choose_gift_screen.dart';
import 'package:al_mraay/features/games/presentation/direct_gift_claim_screen.dart';
import 'package:al_mraay/features/games/presentation/scratch_card_screen.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/features/games/presentation/widgets/prize_wheel.dart';
import 'package:al_mraay/features/games/presentation/winner_celebration_dialog.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_fortune_wheel/flutter_fortune_wheel.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Silent extends GameAudioService {
  _Silent(super.ref);
  @override
  Future<void> play(GameSoundEffect effect, {bool triggerHaptic = true}) async {}
}

final _arabic = RegExp(r'[\u0600-\u06FF]');

Future<void> _show(WidgetTester t, String lang, Widget page,
    {bool app = true, FakeFirebaseFirestore? db}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(412, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        firestoreProvider.overrideWithValue(db ?? FakeFirebaseFirestore()),
        gameAudioServiceProvider.overrideWith(_Silent.new),
        localeProvider.overrideWith((ref) => Locale(lang)),
      ],
      child: MaterialApp(
        locale: Locale(lang),
        supportedLocales: const [Locale('ar'), Locale('en'), Locale('hi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (_, c) => app ? RepAppScope(child: c!) : c!,
        home: page,
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 700));
}

List<String> _texts(WidgetTester t) => [
      for (final w in t.widgetList<Text>(find.byType(Text, skipOffstage: false)))
        w.data ?? w.textSpan?.toPlainText() ?? '',
      for (final w in t.widgetList<Tooltip>(find.byType(Tooltip))) w.message ?? '',
      for (final w in t.widgetList<Semantics>(find.byType(Semantics))) w.properties.label ?? '',
    ];

void _noArabic(WidgetTester t, String what) =>
    expect([for (final s in _texts(t)) if (_arabic.hasMatch(s)) s], isEmpty, reason: what);

/// [en] is English wording Hindi must not show.
void _hindi(WidgetTester t, String lang, List<String> en) {
  if (lang != 'hi') return;
  final all = _texts(t).join('\n').replaceAll('Tashil Gift', '');
  for (final s in en) {
    expect(all, isNot(contains(s)));
  }
}

TextDirection _direction(WidgetTester t, String text) => Directionality.of(t.element(find.text(text).first));

TextDirection _expected(String lang) => lang == 'ar' ? TextDirection.rtl : TextDirection.ltr;

const _wheel = SpinTheWheelScreen(
  eventId: 'e',
  transactionId: 'r',
  prizes: ['Mug', 'Pen', 'Bag'],
  totalChances: 2,
  isDemo: true,
);
const _scratch = ScratchCardScreen(eventId: 'e', prizes: ['Mug', 'Pen'], totalChances: 2, isDemo: true);

Future<void> _close(WidgetTester t) => t.pumpWidget(const SizedBox());

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final font = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
    for (final family in ['Cairo_regular', 'Cairo_500', 'Cairo_600', 'Cairo_700', 'Cairo_800', 'Cairo_900', 'Cairo']) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(font)))).load();
    }
  });

  for (final app in [true, false]) {
    final where = app ? 'app' : 'web';
    for (final lang in ['ar', 'en', 'hi']) {
      final s = AppStrings(lang);

      testWidgets('wheel: $where $lang', (t) async {
        await _show(t, lang, _wheel, app: app);
        if (lang != 'ar') _noArabic(t, 'before the spin');
        expect(find.text(s.wheelSubtitle), findsOneWidget);
        final hint = app ? s.wheelPressHint : s.wheelUseChance(1);
        expect(_direction(t, hint), _expected(lang));
        // The drawing itself never turns: the slice under the pointer is the
        // same in every language.
        expect(Directionality.of(t.element(find.byType(FortuneWheel))), TextDirection.rtl);
        expect(find.byType(PrizeWheel), findsOneWidget);
        _hindi(t, lang, ['Spin', 'chance', 'gift']);
        await t.tap(find.byType(M3ActionButton).first);
        await t.pump(const Duration(milliseconds: 500));
        if (lang != 'ar') _noArabic(t, 'while it spins');
        for (var i = 0; i < 900; i++) {
          await t.pump(const Duration(milliseconds: 20));
        }
        expect(find.text(s.winnerYouWon), findsOneWidget);
        if (lang != 'ar') _noArabic(t, 'the win');
        await _close(t);
      });

      testWidgets('wheel with no gifts left: $where $lang', (t) async {
        // The receipt met the "Gold" tier, and its only gift has no stock.
        PromotionalRuleItem rule(String id) => PromotionalRuleItem(
              id: id,
              ruleTitle: id,
              triggerProduct: 'Item',
              rewardValue: 'Spin',
              linkedGifts: [LinkedGiftAllocation(giftId: id, giftName: id)],
            );
        AllocatedPrize row(String id, int left) => AllocatedPrize(
            giftId: id, name: id, allocatedQuantity: 9, remainingQuantity: left, branchId: '', branchName: '');
        final event = EventModel(
          id: 'e',
          eventName: 'Offer',
          targetCompany: 'Co',
          minimumSpend: 0,
          requiredProducts: const [],
          allocatedPrizes: [row('Mug', 5), row('Gold', 0)],
          isAllBranches: true,
          gameType: 'wheel',
          promotionalRules: [rule('Mug'), rule('Gold')],
        );
        final db = FakeFirebaseFirestore();
        await db.collection('events').doc('e').set(event.toFirestore());
        await _show(
            t,
            lang,
            SpinTheWheelScreen(
              eventId: 'e',
              transactionId: 'r',
              prizes: const ['Mug'],
              branchId: 'b1',
              branchName: 'Smouha',
              appliedRules: [rule('Gold')],
              enableWhatsAppWinnerNotification: false,
            ),
            app: app,
            db: db);
        expect(find.text(s.wheelNoGiftsTitle(tier: true)), findsOneWidget);
        if (lang != 'ar') _noArabic(t, 'no gifts');
        await _close(t);
      });

      testWidgets('scratch card: $where $lang', (t) async {
        await _show(t, lang, _scratch, app: app);
        if (lang != 'ar') _noArabic(t, 'scratch');
        expect(find.text(s.scratchSubtitle), findsOneWidget);
        expect(_direction(t, app ? s.scratchHint : s.scratchUseChance(1)), _expected(lang));
        _hindi(t, lang, ['Scratch', 'chance']);
        await _close(t);
      });

      testWidgets('direct gift, one gift and a bundle: $where $lang', (t) async {
        await _show(t, lang, const DirectGiftClaimScreen(prizeName: 'Mug', quantity: 3, isDemo: true), app: app);
        if (lang != 'ar') _noArabic(t, 'one gift');
        expect(find.text(s.directEarned(3)), findsOneWidget);
        await _show(
          t,
          lang,
          DirectGiftClaimScreen(
            prizeName: 'Mug + Card',
            isDemo: true,
            linkedGifts: [
              LinkedGiftAllocation(giftId: 'm', giftName: 'Mug', quantity: 1, unitValue: 0, giftType: 'physical_gift'),
              LinkedGiftAllocation(giftId: 'v', giftName: 'Card', quantity: 2, unitValue: 50, giftType: 'voucher'),
            ],
          ),
          app: app,
        );
        if (lang != 'ar') _noArabic(t, 'bundle');
        expect(find.text(s.directVoucherEach(50)), findsOneWidget);
        expect(find.text(s.directVouchersTotal(100)), findsOneWidget);
        _hindi(t, lang, ['Gift', 'Voucher', 'Offers']);
        await _close(t);
      });

      testWidgets('direct gift without a name shows the fallback in the language: $where $lang', (t) async {
        await _show(
          t,
          lang,
          const DirectGiftClaimScreen(prizeName: '', isVoucher: true, unitValue: 50, isDemo: true),
          app: app,
        );
        expect(find.text(s.directVoucherName(50)), findsOneWidget);
        if (lang != 'ar') _noArabic(t, 'fallback name');
        await _close(t);
      });

      testWidgets('choose gift: $where $lang', (t) async {
        for (final chances in [1, 3]) {
          await _show(
            t,
            lang,
            ChooseGiftScreen(
              prizes: const ['Mug', 'Pen'],
              totalChances: chances,
              isDemo: true,
              roundPrizeNames: chances == 1 ? const [] : const [['Mug'], ['Pen']],
              roundTierMinSpends: chances == 1 ? const [] : const [500, 200],
            ),
            app: app,
          );
          if (lang != 'ar') _noArabic(t, 'choose gift $chances');
          await t.tap(find.text('Mug').last);
          await t.pump(const Duration(milliseconds: 400));
          if (lang != 'ar') _noArabic(t, 'picked, $chances');
          expect(find.textContaining(chances == 1 ? s.chooseSelected : s.chooseSelectedFor(1, 3)), findsOneWidget);
          _hindi(t, lang, ['Choose', 'Gift', 'Pick', 'Round', 'tier']);
        }
        await _close(t);
      });

      testWidgets('winner: $where $lang', (t) async {
        const sent = WhatsAppGatewayResult(isSuccess: true, recipientPhone: '010');
        const failed = WhatsAppGatewayResult(isSuccess: false, recipientPhone: '010');
        final cards = <String, (WinnerCelebrationDialog, String)>{
          'off': (_winner(enabled: false), s.winnerWaOffTitle),
          'no phone': (_winner(enabled: true), s.winnerWaNoPhoneTitle),
          'later': (_winner(enabled: true, phone: '010', left: 2), s.winnerWaLaterTitle),
          'unknown': (_winner(enabled: true, phone: '010'), s.winnerWaUnknownTitle),
          'sent': (_winner(enabled: true, phone: '010', result: Future.value(sent)), s.winnerWaSentTitle),
          'failed': (_winner(enabled: true, phone: '010', result: Future.value(failed)), s.winnerWaFailedTitle('010')),
          'voucher': (_winner(name: '', voucher: true, value: 50), s.winnerVoucherName(50)),
          'card': (_winner(name: '', voucher: true), s.gameVoucherCard),
          'gift': (_winner(name: ''), s.gameInstantGift),
        };
        for (final MapEntry(key: name, value: (dialog, shown)) in cards.entries) {
          await _show(t, lang, Scaffold(body: dialog), app: app);
          await t.pump(const Duration(milliseconds: 300));
          expect(find.text(shown), findsOneWidget, reason: name);
          expect(_direction(t, s.winnerCongrats), _expected(lang));
          if (lang != 'ar') _noArabic(t, name);
          _hindi(t, lang, ['gift', 'Gift', 'message', 'chance', 'customer']);
        }
        await _close(t);
      });

      testWidgets('prizes page: $where $lang', (t) async {
        final rule = PromotionalRuleItem(
          id: 'r',
          ruleTitle: 'Offer',
          conditionType: 'by_spend',
          triggerProduct: 'Clear',
          minSpend: 150,
          rewardType: 'game_spin',
          rewardValue: 'لفة على عجلة الحظ',
        );
        await _show(
          t,
          lang,
          UnifiedMultiCampaignClaimScreen(
            bundleGroupId: 'b',
            receiptNumber: '123',
            customerPhone: '',
            customerName: '',
            qualifiedCampaigns: [
              for (final rules in [
                [
                  MatchedPromotionalRuleResult(
                    rule: rule,
                    multiplier: 2,
                    totalTriggerQuantity: 1,
                    totalRewardAmount: 0,
                    formattedPrizeSummary: '2 × لفة على عجلة الحظ',
                  ),
                ],
                <MatchedPromotionalRuleResult>[],
              ])
                CampaignQualificationResult(
                  campaign: EventModel(
                    id: 'c${rules.length}',
                    eventName: 'Winter',
                    targetCompany: 'Co',
                    companySlug: 'co',
                    minimumSpend: 0,
                  ),
                  isQualified: true,
                  matchedRules: rules,
                  designatedPrize: 'لفة على عجلة الحظ',
                ),
            ],
          ),
          app: app,
        );
        expect(find.text('2 × ${s.repGuideWheelSpin}'), findsOneWidget);
        expect(find.text(s.repGuideWheelSpin), findsOneWidget);
        if (lang != 'ar') _noArabic(t, 'prizes');
        // Icons.arrow_back points back in both directions by itself. The web
        // keeps its Arabic arrow until the running campaign ends.
        final wrong = find.byIcon(Icons.arrow_forward_rounded);
        expect(wrong, !app && lang == 'ar' ? findsNWidgets(2) : findsNothing);
        expect(find.byIcon(Icons.arrow_back_rounded), !app && lang == 'ar' ? findsNothing : findsNWidgets(2));
        await _close(t);
      });
    }
  }

  test('only fixed rewards are translated, gift names stay', () {
    final en = AppStrings('en');
    expect(en.shownReward('شنطة'), 'شنطة');
    expect(en.shownReward('فواتشر 50 جنيه'), 'فواتشر 50 جنيه');
    expect(en.shownReward('لفة على عجلة الحظ الكبيرة'), 'لفة على عجلة الحظ الكبيرة');
    expect(en.shownReward('شنطة + 2 × لفة على عجلة الحظ'), 'شنطة + 2 × A spin of the prize wheel');
    expect(en.shownReward('2 × Card (إجمالي 100 جنيه)'), '2 × Card (total 100 EGP)');
    expect(en.shownReward('Winter: هدية فورية معتمدة'), 'Winter: Approved instant gift');
    for (final x in ['2 × لفة على عجلة الحظ (إجمالي 100 جنيه)', 'هدية فورية معتمدة']) {
      expect(AppStrings('ar').shownReward(x), x);
    }
  });

  test('the Arabic is letter for letter what the pages had', () {
    final s = AppStrings('ar');
    expect([
      s.wheelSubtitle,
      s.wheelQualified,
      '🎲 ${s.gameChanceOf(1, 3, 2)}',
      s.wheelUseChance(1),
      s.wheelPressHint,
      s.wheelSpinningHint,
      s.wheelPrizeReceived,
      s.wheelTooltip,
      s.wheelSpinningButton,
      s.wheelSpinButton,
      s.gameBack,
      s.wheelNoGiftsTitle(tier: true),
      s.wheelNoGiftsTitle(tier: false),
      s.wheelNoGiftsBody(tier: true, branch: 'سموحة'),
      s.wheelNoGiftsBody(tier: false),
      s.scratchSubtitle,
      s.scratchTitle,
      s.scratchUseChance(2),
      s.scratchHint,
      s.scratchProgress(30),
      s.winnerCongrats,
      s.winnerYouWon,
      s.winnerVoucherName(50),
      s.gameVoucherCard,
      s.gameInstantGift,
      s.winnerVoucherApproved,
      s.gameItemApproved,
      s.gameWorth('50'),
      s.winnerUseAtCashier,
      s.winnerTakeFromRep,
      s.winnerChancesLeft(1),
      s.winnerChancesLeft(2),
      s.winnerNextChance(2),
      s.winnerDone,
      s.winnerWhatsAppToast('010'),
      s.winnerWhatsAppToast(''),
      s.directSubtitle,
      s.directVoucherName(50),
      s.directPrizeTimes('كوب', 2),
      s.directBundle(3),
      s.directVouchersTotal(100.0),
      s.directVoucherEach(50),
      s.directGiftSemantics('كوب', 2, voucher: true),
      s.directEarned(3),
      s.chooseTitle(1),
      s.chooseTitle(2),
      s.chooseTotalWins(2),
      s.chooseTotalWins(4),
      s.chooseRoundHeading(1, 3, s.chooseTierSuffix('500')),
      s.chooseRoundNow(1, '${s.chooseTierPrefix('500')}كوب'),
      s.chooseConfirmLast(2, 2),
    ], [
      'عجلة الحظ التفاعلية — السحب الفوري',
      'مبروك! لقد تأهلت للسحب الفوري',
      '🎲 الفرصة 1 من إجمالي 3 فرص (متبقي: 2)',
      'اسحب العجلة لاستخدام الفرصة رقم (1)',
      'اضغط على زر "لف العجلة" لتدوير العجلة وربح هديتك فوراً',
      'العجلة تدور الآن... ترقّب هديتك القيمة!',
      'تم استلام الجائزة بنجاح',
      'اضغط هنا لتدوير العجلة الفائزة',
      'العجلة تدور الآن...',
      'لف العجلة واربح!',
      'الرجوع للشاشة السابقة',
      'عذراً، نفدت هدايا العرض الذي حققته الفاتورة في هذا الفرع',
      'عذراً، نفدت كمية الهدايا في هذا الفرع حالياً',
      'هدايا العرض الذي حققته الفاتورة لـ (سموحة) رصيدها صفر حالياً. يرجى التواصل مع إدارة الحملة لإعادة تعبئة رصيد الهدايا.',
      'جميع أصناف الهدايا المخصصة لـ (الفرع المحدد) رصيدها صفر حالياً. يرجى التواصل مع إدارة الحملة لإعادة تعبئة رصيد الهدايا.',
      'بطاقة الخدش والمكافآت الفورية',
      'أنت عميل مميز! بطاقة الكشط الذهبية',
      'قم بحك البطاقة الفضية لاستخدام الفرصة رقم (2)',
      'قم بحك البطاقة الفضية بيدك لاكتشاف هديتك الفورية',
      'تم كشط 30% من البطاقة...',
      'تهانينا! ألف مبروك',
      'لقد فزت بـ:',
      'فواتشر 50 جنيه',
      'كارت فواتشر مشتريات',
      'هدية فورية معتمدة',
      'كارت فواتشر مشتريات معتمد',
      'هدية عينية فورية معتمدة',
      'بقيمة 50 ج.م',
      'صالحة للاستخدام الفوري لدى الكاشير',
      'يرجى استلام هديتك من ممثل الشركة في الفرع',
      '✨ متبقي لديك 1 فرصة سحب أخرى!',
      '✨ متبقي لديك 2 فرص سحب إضافية!',
      'سحب الفرصة التالية (متبقي 2)',
      'تم (العميل التالي)',
      '✅ تنبيه للمندوبة: تم إرسال تهنئة الهدية للعميل على الواتساب (010) 📲',
      '✅ تنبيه للمندوبة: تم إرسال تهنئة الهدية للعميل على الواتساب بنجاح 📲',
      'استحقاق الهدية الفورية المباشرة',
      'فواتشر بقيمة 50 جنيه',
      'كوب (عدد 2)',
      'سلة هدايا مجمعة (3 هدايا مستحقة)',
      'إجمالي قيمة الفواتشرات: 100 ج.م',
      'فواتشر معتمد بقيمة 50 ج.م للقطعة',
      'كوب, فواتشر, الكمية 2',
      'عدد الهدايا المستحقة: 3 قطع',
      'اختر هديتك (1 هدية مستحقة)',
      'اختر هديتك (2 هدايا مستحقة)',
      'عدد مرات الفوز: مرتان (هديتان)',
      'عدد مرات الفوز: 4 مرات (4 هدايا)',
      'الفرصة الحالية: اختيار الهدية رقم (1) من إجمالي (3) هدايا — شريحة 500',
      'الجولة 1 — شريحة 500: كوب — اختر الآن',
      'تأكيد الهدية الأخيرة (2 من 2) 🎁',
    ]);
  });
}

WinnerCelebrationDialog _winner({
  String name = 'Mug',
  bool? enabled,
  String? phone,
  int left = 0,
  bool voucher = false,
  double? value,
  Future<WhatsAppGatewayResult?>? result,
}) =>
    WinnerCelebrationDialog(
      prizeName: name,
      onNextCustomer: () {},
      remainingChances: left,
      onNextChance: () {},
      isVoucher: voucher,
      unitValue: value,
      recipientPhone: phone,
      whatsappEnabled: enabled,
      whatsappDispatchFuture: result,
    );
