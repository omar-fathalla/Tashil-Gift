// TAG-139: multi-campaign claim — gift chips no longer squeeze the reason
// line, a linked gift without type/value takes them from the campaign's stock
// row, and claimed_at is written in UTC.

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/services/multi_campaign_receipt_evaluator.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/multi_campaign_claim_runner.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/unified_multi_campaign_claim_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SilentAudio extends GameAudioService {
  _SilentAudio(super.ref);
  @override
  Future<void> playWinFanfare() async {}
}

AllocatedPrize _card100({String branch = 'b1'}) => AllocatedPrize(
      giftId: 'card-100',
      name: 'كارت مشتريات 100 جنيه (تجربة)',
      allocatedQuantity: 10,
      remainingQuantity: 10,
      branchId: branch,
      giftType: 'voucher',
      unitValue: 100,
    );

void main() {
  group('fillFromAllocatedPrizes', () {
    test('a typeless 0-value gift takes voucher and 100 from its stock row', () {
      final out = LinkedGiftAllocation.fillFromAllocatedPrizes(
        [LinkedGiftAllocation.fromMap({'giftId': 'card-100', 'giftName': 'كارت مشتريات 100 جنيه', 'quantity': 1})],
        [_card100()],
      );
      expect(out.single.isVoucher, isTrue);
      expect(out.single.unitValue, 100);
      expect(out.single.quantity, 1);
    });

    test('a gift with no stock row, or with its own value, stays as is', () {
      final mug = LinkedGiftAllocation(giftId: 'mug', giftName: 'مج', quantity: 2);
      final own = LinkedGiftAllocation(giftId: 'card-100', giftName: 'كارت', giftType: 'voucher', unitValue: 50);
      final out = LinkedGiftAllocation.fillFromAllocatedPrizes([mug, own], [_card100()]);
      expect(out[0].giftType, 'product');
      expect(out[0].unitValue, 0);
      expect(out[1].unitValue, 50);
    });

    test('the evaluator hands the screen the filled gift', () {
      final campaign = EventModel(
        id: 'c1',
        eventName: 'حملة',
        targetCompany: 'DevCo',
        companySlug: 'devco',
        minimumSpend: 0,
        startDate: DateTime.now().subtract(const Duration(days: 1)),
        endDate: DateTime.now().add(const Duration(days: 5)),
        isAllBranches: true,
        allocatedPrizes: [_card100(branch: '')],
        promotionalRules: [
          PromotionalRuleItem(
            id: 'r1',
            ruleTitle: 'سيجنال',
            triggerProduct: 'سيجنال',
            conditionType: 'by_quantity',
            minQuantity: 1,
            rewardType: 'free_product',
            rewardValue: '',
            linkedGifts: [LinkedGiftAllocation.fromMap({'giftId': 'card-100', 'giftName': 'كارت مشتريات 100 جنيه', 'quantity': 1})],
          ),
        ],
      );
      final r = MultiCampaignReceiptEvaluator.evaluateCampaign(
        campaign: campaign,
        result: AiReceiptAnalysisResult(
          isValid: true,
          receiptNumber: 'R-1',
          targetCompanyTotal: 90,
          message: 'ok',
          branchDetected: 'فرع',
          extractedProducts: [ExtractedProductItem(name: 'معجون سيجنال', quantity: 1, price: 90, isTargetCompany: true)],
        ),
      );
      expect(r.isQualified, isTrue);
      expect(r.resolvedLinkedGifts.single.isVoucher, isTrue);
      expect(r.resolvedLinkedGifts.single.unitValue, 100);
    });
  });

  test('claimTimestampUtc ends with Z', () {
    final s = claimTimestampUtc(DateTime(2026, 12, 7, 10, 22, 57));
    expect(s.endsWith('Z'), isTrue);
    expect(DateTime.parse(s).isUtc, isTrue);
  });

  testWidgets('375dp: a long gift chip does not squeeze the reason line', (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const longGift = 'كارت مشتريات 100 جنيه (تجربة) لعملاء الفرع';
    final rule = PromotionalRuleItem(
      id: 'r1',
      ruleTitle: 'عرض',
      triggerProduct: 'سيجنال',
      conditionType: 'by_spend',
      minSpend: 150,
      rewardType: 'voucher',
      rewardValue: '',
    );
    final q = CampaignQualificationResult(
      campaign: EventModel(id: 'a', eventName: 'حملة أ', targetCompany: 'Co', companySlug: 'co', minimumSpend: 0),
      isQualified: true,
      designatedPrize: longGift,
      matchedRules: [
        MatchedPromotionalRuleResult(
          rule: rule,
          formattedPrizeSummary: 'كارت مشتريات',
          qualifyingProductNames: const ['شوكولاتة تجربة بالبندق 50 جم'],
          qualifyingSpend: 160,
          multipliedLinkedGifts: [LinkedGiftAllocation(giftId: 'card-100', giftName: longGift, giftType: 'voucher', unitValue: 100)],
        ),
      ],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [gameAudioServiceProvider.overrideWith((ref) => _SilentAudio(ref))],
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        home: UnifiedMultiCampaignClaimScreen(
          bundleGroupId: 'bundle',
          receiptNumber: '123',
          customerPhone: '',
          customerName: '',
          qualifiedCampaigns: [q, q],
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final reason = find.textContaining('استحقاق لمشتريات').first;
    final chip = find.text('1 × $longGift').first;
    // The reason gets most of the card width, and the chip sits below it.
    expect(tester.getSize(reason).width, greaterThan(200));
    expect(tester.getTopLeft(chip).dy, greaterThan(tester.getBottomLeft(reason).dy - 1));
  });
}
