// TAG-154: in a campaign with stock per branch, the wheel shows every gift of
// the branch, even one whose stock ran out, looking normal. The server picks
// among the gifts that still have stock.
import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';

AllocatedPrize row(String gift, String branch, int remaining,
        {String giftType = 'product', double unitValue = 0, String? name}) =>
    AllocatedPrize(
      giftId: gift,
      name: name ?? 'هدية $gift',
      allocatedQuantity: 50,
      remainingQuantity: remaining,
      branchId: branch,
      branchName: branch.isEmpty ? '' : 'فرع $branch',
      giftType: giftType,
      unitValue: unitValue,
    );

EventModel campaign(List<AllocatedPrize> rows,
        {List<String> branches = const [], List<PromotionalRuleItem> rules = const []}) =>
    EventModel(
      id: 'e1',
      eventName: 'مهرجان',
      targetCompany: 'شركة',
      minimumSpend: 350,
      requiredProducts: const [],
      allocatedPrizes: rows,
      branchIds: branches,
      branchNames: [for (final b in branches) 'فرع $b'],
      isAllBranches: branches.isEmpty,
      promotionalRules: rules,
    );

PromotionalRuleItem ruleLinking(List<String> giftIds) => PromotionalRuleItem(
      id: 'r1',
      ruleTitle: 'عرض',
      triggerProduct: 'منتج',
      rewardValue: '',
      linkedGifts: [
        for (final g in giftIds) LinkedGiftAllocation(giftId: g, giftName: 'هدية $g'),
      ],
    );

void main() {
  test('strict campaign: zero-stock gift of the branch stays on the wheel', () {
    final e = campaign([
      row('g1', 'b1', 5),
      row('g2', 'b1', 0),
      row('g3', 'b1', 7),
      row('g4', 'b2', 9),
    ], branches: ['b1', 'b2']);
    final shown = e.availablePrizeNamesForBranch('b1');
    expect(shown, ['هدية g1', 'هدية g3']);
    final wheel = e.wheelGiftNamesForBranch(shownGifts: shown, branch: 'b1');
    expect(wheel.toSet(), {'هدية g1', 'هدية g2', 'هدية g3'});
    expect(wheel, isNot(contains('هدية g4')));
  });

  test('strict campaign: the list never shrinks after a gift runs out', () {
    final e = campaign([row('g1', 'b1', 0), row('g2', 'b1', 0)], branches: ['b1']);
    final wheel = e.wheelGiftNamesForBranch(shownGifts: ['هدية g1', 'هدية g2'], branch: 'b1');
    expect(wheel, ['هدية g1', 'هدية g2']);
  });

  test('rules that link gifts keep other branch gifts off the wheel', () {
    final e = campaign([row('g1', 'b1', 5), row('g2', 'b1', 0), row('g3', 'b1', 0)],
        branches: ['b1'], rules: [ruleLinking(['g1', 'g2'])]);
    final wheel = e.wheelGiftNamesForBranch(shownGifts: ['هدية g1'], branch: 'b1');
    expect(wheel, ['هدية g1', 'هدية g2']);
  });

  test('voucher rows keep their value in the slice text', () {
    final e = campaign([
      row('v25', 'b1', 3, giftType: 'voucher', unitValue: 25, name: 'قسيمة شراء'),
      row('v50', 'b1', 0, giftType: 'voucher', unitValue: 50, name: 'قسيمة شراء'),
    ], branches: ['b1']);
    final shown = e.availablePrizeNamesForBranch('b1');
    expect(shown, ['قسيمة شراء (25 ج.م)']);
    final wheel = e.wheelGiftNamesForBranch(shownGifts: shown, branch: 'b1');
    expect(wheel, ['قسيمة شراء (25 ج.م)', 'قسيمة شراء (50 ج.م)']);
  });

  test('all-branches campaign keeps showing in-stock gifts only', () {
    final e = campaign([row('g1', '', 5), row('g2', '', 0)]);
    expect(e.strictBranchStock, isFalse);
    expect(e.wheelGiftNamesForBranch(shownGifts: ['هدية g1'], branch: 'b1'), ['هدية g1']);
  });

  test('legacy campaign without stock rows is unchanged', () {
    final e = campaign([]);
    expect(e.wheelGiftNamesForBranch(shownGifts: ['أ', 'ب', 'أ'], branch: 'b1'), ['أ', 'ب']);
  });
}
