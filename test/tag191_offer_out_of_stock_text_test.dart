// TAG-191: the rep is told that the offer's gifts ran out, not that the whole
// branch is empty, when the branch still holds gifts of another offer.
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/branch_stock_gate.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

PromotionalRuleItem rule(String id) => PromotionalRuleItem(
      id: id,
      ruleTitle: id,
      triggerProduct: 'منتج',
      rewardValue: 'لفة عجلة',
      linkedGifts: [LinkedGiftAllocation(giftId: id, giftName: 'هدية $id')],
    );

void main() {
  final gold = rule('gold');
  final cup = rule('cup');

  EventModel campaign({required int gold1, required int cup1}) => EventModel(
        id: 'e1',
        eventName: 'مهرجان',
        targetCompany: 'شركة',
        minimumSpend: 0,
        requiredProducts: const [],
        branchIds: const ['b1', 'b2'],
        branchNames: const ['سموحة', 'فرع ميامي'],
        isAllBranches: false,
        gameType: 'wheel',
        promotionalRules: [gold, cup],
        allocatedPrizes: [
          for (final (id, units) in [('gold', gold1), ('cup', cup1)])
            AllocatedPrize(
              giftId: id,
              name: 'هدية $id',
              allocatedQuantity: 5,
              remainingQuantity: units,
              branchId: 'b1',
              branchName: 'سموحة',
            ),
        ],
      );

  test('only the offer is out, against an empty or unlisted branch', () {
    final chances = {gold: 1};
    bool offerOnly(EventModel e, String branch) => BranchStockGate.onlyOfferIsOut(e, branch, chances);

    expect(offerOnly(campaign(gold1: 0, cup1: 5), 'سموحة'), isTrue);
    expect(offerOnly(campaign(gold1: 0, cup1: 0), 'سموحة'), isFalse);
    expect(offerOnly(campaign(gold1: 1, cup1: 5), 'سموحة'), isFalse);
    // The branch has no stock rows of its own.
    expect(offerOnly(campaign(gold1: 0, cup1: 5), 'فرع ميامي'), isFalse);
    // Unknown branch: the stock of every branch says nothing about it.
    expect(offerOnly(campaign(gold1: 0, cup1: 5), ' '), isFalse);
  });

  test('the text names the branch once, in the three languages', () {
    final ar = AppStrings.fromLocale('ar');
    expect(ar.repOfferNoStock('سموحة'), 'هدايا العرض ده خلصت في فرع سموحة. برجاء إدخال رصيد ليها.');
    expect(ar.repOfferNoStock('فرع سموحة'), ar.repOfferNoStock('سموحة'));
    expect(ar.repBranchNoStock(''), 'الفرع مفيهوش رصيد هدايا وبرجاء إدخال رصيد.');
    for (final lang in ['en', 'hi']) {
      final s = AppStrings.fromLocale(lang);
      expect(s.repOfferNoStock('Smouha'), contains('Smouha'));
      expect(s.repOfferNoStock(''), isNot(startsWith(' ')));
      expect(s.repOfferNoStockTitle, isNot(s.repBranchNoStockTitle));
    }
  });

  for (final lang in ['ar', 'en', 'hi']) {
    testWidgets('the dialog shows its own title in $lang', (tester) async {
      final s = AppStrings.fromLocale(lang);
      await tester.pumpWidget(MaterialApp(
        home: ReceiptIssueDialog(
          kind: ReceiptIssueKind.branchNoStock,
          isArabic: lang == 'ar',
          titleOverride: s.repOfferNoStockTitle,
          subtitleOverride: s.repOfferNoStock('سموحة'),
        ),
      ));
      expect(find.text(s.repOfferNoStockTitle), findsOneWidget);
      expect(find.text(s.repOfferNoStock('سموحة')), findsOneWidget);
      final spec = receiptIssueSpecs[ReceiptIssueKind.branchNoStock]!;
      expect(find.text(spec.titleAr), findsNothing);
      expect(find.text(spec.titleEn), findsNothing);
    });
  }
}
