// TAG-183: in a wheel campaign with several rules a receipt may only win the
// gifts of the rules it met. When those ran out in the branch the rep sees
// "no stock", never a gift of another tier.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/branch_stock_gate.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/wheel_chances.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/features/games/presentation/widgets/prize_wheel.dart';
import 'package:al_mraay/features/games/presentation/winner_celebration_dialog.dart';

AllocatedPrize row(String id, String branch, int remaining, {String? name}) => AllocatedPrize(
      giftId: id,
      name: name ?? 'هدية $id',
      allocatedQuantity: 50,
      remainingQuantity: remaining,
      branchId: branch,
      branchName: branch.isEmpty ? '' : 'فرع $branch',
    );

PromotionalRuleItem rule(String id, List<String> gifts, {String? gameType, Map<String, String> names = const {}}) =>
    PromotionalRuleItem(
      id: id,
      ruleTitle: id,
      triggerProduct: 'منتج',
      rewardValue: 'لفة عجلة',
      gameType: gameType,
      linkedGifts: [
        for (final g in gifts) LinkedGiftAllocation(giftId: g, giftName: names[g] ?? 'هدية $g'),
      ],
    );

EventModel campaign(
  List<AllocatedPrize> rows,
  List<PromotionalRuleItem> rules, {
  bool allBranches = false,
  String gameType = 'wheel',
  String ladder = 'exclusive',
}) =>
    EventModel(
      id: 'e1',
      eventName: 'مهرجان',
      targetCompany: 'شركة',
      minimumSpend: 0,
      requiredProducts: const [],
      allocatedPrizes: rows,
      branchIds: allBranches ? const [] : const ['b1', 'b2'],
      branchNames: allBranches ? const [] : const ['فرع b1', 'فرع b2'],
      isAllBranches: allBranches,
      gameType: gameType,
      spendLadderMode: ladder,
      promotionalRules: rules,
    );

MatchedPromotionalRuleResult met(PromotionalRuleItem rule, [int units = 1]) =>
    MatchedPromotionalRuleResult(rule: rule, multiplier: units, formattedPrizeSummary: '');

class _FakeGifts extends CompanyGiftsService {
  _FakeGifts(super.firestore);
  final List<List<String>> sent = [];

  @override
  Future<WheelSpinResult> claimWheelSpin({
    required String eventId,
    required String receiptId,
    required List<String> candidates,
    required int spinIndex,
    String? branchId,
    Map<String, dynamic>? receiptPatch,
  }) async {
    sent.add(candidates);
    return WheelSpinResult(label: candidates.first, giftName: candidates.first, giftId: 'g', remainingChances: 0);
  }
}

void main() {
  final low = rule('low', ['cup', 'pen']);
  final high = rule('high', ['gold']);

  group('lists', () {
    test('each tier only gets its own gifts', () {
      final e = campaign([row('cup', 'b1', 5), row('pen', 'b1', 0), row('gold', 'b1', 2)], [low, high]);
      List<String> draw(List<PromotionalRuleItem> applied) => e.wheelGiftNamesForBranch(
            shownGifts: e.availablePrizeNamesForBranch('b1'),
            branch: 'b1',
            appliedRules: applied,
          );
      List<String> stock(List<PromotionalRuleItem> applied) => e.filterGiftsByBranchStock(
            candidateGifts: const ['هدية cup', 'هدية gold'],
            branch: 'b1',
            appliedRules: applied,
          );
      expect(draw([low]), ['هدية cup', 'هدية pen']);
      expect(draw([high]), ['هدية gold']);
      expect(draw([low, high]), ['هدية cup', 'هدية pen', 'هدية gold']);
      expect(stock([low]), ['هدية cup']);
      expect(stock([high]), ['هدية gold']);
      expect(stock(const []), containsAll(['هدية cup', 'هدية gold']), reason: 'unknown rule = as before');
    });

    test('no stock in the tier gives an empty list, not another tier', () {
      for (final all in [false, true]) {
        final b = all ? '' : 'b1';
        final e = campaign([row('cup', b, 5), row('gold', b, 0)], [low, high], allBranches: all);
        expect(
          e.filterGiftsByBranchStock(candidateGifts: const ['هدية cup'], branch: 'b1', appliedRules: [high]),
          isEmpty,
        );
      }
    });

    test('names that contain each other stay in their own tier', () {
      final a = rule('a', ['x'], names: {'x': 'زجاجة'});
      final b = rule('b', ['y'], names: {'y': 'زجاجة مياه'});
      final e = campaign([row('old1', 'b1', 3, name: 'زجاجة'), row('old2', 'b1', 3, name: 'زجاجة مياه')], [a, b]);
      expect(e.filterGiftsByBranchStock(candidateGifts: const [], branch: 'b1', appliedRules: [a]), ['زجاجة']);
      expect(e.filterGiftsByBranchStock(candidateGifts: const [], branch: 'b1', appliedRules: [b]), ['زجاجة مياه']);
    });

    test('a rule without gifts gets the gifts no rule links', () {
      final open = rule('open', const []);
      final e = campaign([row('free', 'b1', 3), row('gold', 'b1', 3)], [open, high]);
      expect(e.filterGiftsByBranchStock(candidateGifts: const [], branch: 'b1', appliedRules: [open]), ['هدية free']);
    });

    test('one rule, or rules that link nothing, are unchanged', () {
      final rows = [row('cup', 'b1', 5), row('gold', 'b1', 2)];
      final both = {'هدية cup', 'هدية gold'};
      final empty = rule('r', const []);
      for (final rules in [
        [low],
        [empty, rule('r2', const [])],
      ]) {
        final e = campaign(rows, rules);
        expect(e.giftsDependOnRule, isFalse);
        expect(
          e.wheelGiftNamesForBranch(shownGifts: both.toList(), branch: 'b1', appliedRules: [rules.first]).toSet(),
          both,
        );
      }
    });
  });

  group('chances', () {
    final e = campaign([row('cup', 'b1', 5), row('gold', 'b1', 0), row('gold', 'b2', 1)], [low, high]);

    test('the cap counts only the met tiers', () {
      expect(BranchStockGate.remainingFor(e, 'b1', wheelChancesByRule(e, [met(low, 2)])), 2);
      expect(BranchStockGate.remainingFor(e, 'b1', wheelChancesByRule(e, [met(high), met(low)])), 1);
      expect(BranchStockGate.remainingFor(e, 'b2', wheelChancesByRule(e, [met(high, 3)])), 1);
    });

    test('a tier without stock blocks the receipt, another tier does not', () {
      expect(BranchStockGate.blocksBranch(e, 'b1', wheelChancesByRule(e, [met(high)])), isTrue);
      expect(BranchStockGate.blocksBranch(e, 'b1', wheelChancesByRule(e, [met(low)])), isFalse);
      expect(BranchStockGate.blocksBranch(e, 'b1'), isFalse);
    });

    test('only the wheel is capped by tier', () {
      expect(wheelChancesByRule(campaign(const [], [low, high], gameType: 'directGift'), [met(high)]), isEmpty);
      expect(wheelChancesByRule(campaign(const [], [low, high], ladder: 'consuming'), [met(high)]), isEmpty);
      expect(wheelChancesByRule(e, [met(rule('s', ['gold'], gameType: 'scratch'))]), isEmpty);
      expect(
        wheelChancesByRule(
          campaign(const [], [low, high], gameType: 'scratch'),
          [met(rule('w', ['gold'], gameType: 'wheel'), 2)],
        ).values,
        [2],
      );
    });
  });

  testWidgets('the wheel sends only its tier, and closes chances the server closed', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 780);
    addTearDown(tester.view.reset);
    final db = FakeFirebaseFirestore();
    await db.collection('events').doc('e1').set(
          campaign([row('cup', 'b1', 5), row('pen', 'b1', 5), row('gold', 'b1', 2)], [low, high]).toFirestore(),
        );
    final gifts = _FakeGifts(db);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        soundEnabledProvider.overrideWith((ref) => false),
        firestoreProvider.overrideWithValue(db),
        companyGiftsServiceProvider.overrideWithValue(gifts),
      ],
      child: MaterialApp(
        home: SpinTheWheelScreen(
          eventId: 'e1',
          transactionId: 'r1',
          branchId: 'b1',
          prizes: const ['هدية cup', 'هدية pen', 'هدية gold'],
          appliedRules: [low],
          totalChances: 3,
          enableWhatsAppWinnerNotification: false,
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.widget<PrizeWheel>(find.byType(PrizeWheel)).items.toSet(), {'هدية cup', 'هدية pen'});
    await tester.tap(find.byType(M3ActionButton).first);
    final ok = find.byKey(const ValueKey('chances_cancelled_ok'));
    for (var i = 0; i < 40 && ok.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    // TAG-186: a dialog that waits for the rep, not a SnackBar over the button.
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('لعدم وجود رصيد'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(WinnerCelebrationDialog), findsNothing);
    await tester.tap(ok);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.byType(WinnerCelebrationDialog), findsOneWidget);
    expect(gifts.sent, [
      ['هدية cup', 'هدية pen'],
    ]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
