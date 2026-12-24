// TAG-185: a gift two tiers share is counted once, a tier without gifts opens
// on "no stock", and chances the server closed survive a lost answer.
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
import 'package:al_mraay/features/admin/domain/playable_chances.dart';
import 'package:al_mraay/features/client_portal/domain/wheel_chances.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/features/games/presentation/widgets/prize_wheel.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';

AllocatedPrize row(String id, int remaining, {String branch = 'b1'}) => AllocatedPrize(
      giftId: id,
      name: 'هدية $id',
      allocatedQuantity: 50,
      remainingQuantity: remaining,
      branchId: branch,
      branchName: branch.isEmpty ? '' : 'فرع $branch',
    );

PromotionalRuleItem rule(String id, List<String> gifts) => PromotionalRuleItem(
      id: id,
      ruleTitle: id,
      triggerProduct: 'منتج',
      rewardValue: 'لفة عجلة',
      linkedGifts: [for (final g in gifts) LinkedGiftAllocation(giftId: g, giftName: 'هدية $g')],
    );

EventModel campaign(List<AllocatedPrize> rows, List<PromotionalRuleItem> rules, {bool allBranches = false}) => EventModel(
      id: 'e1',
      eventName: 'مهرجان',
      targetCompany: 'شركة',
      minimumSpend: 0,
      requiredProducts: const [],
      allocatedPrizes: rows,
      branchIds: allBranches ? const [] : const ['b1', 'b2'],
      branchNames: allBranches ? const [] : const ['فرع b1', 'فرع b2'],
      isAllBranches: allBranches,
      gameType: 'wheel',
      promotionalRules: rules,
    );

MatchedPromotionalRuleResult met(PromotionalRuleItem rule, [int units = 1]) =>
    MatchedPromotionalRuleResult(rule: rule, multiplier: units, formattedPrizeSummary: '');

/// The server records the spin and closes the last chance, but its answer is lost.
class _LostAnswer extends CompanyGiftsService {
  _LostAnswer(this.db) : super(db);
  final FakeFirebaseFirestore db;
  int calls = 0;

  @override
  Future<WheelSpinResult> claimWheelSpin({
    required String eventId,
    required String receiptId,
    required List<String> candidates,
    required int spinIndex,
    String? branchId,
    Map<String, dynamic>? receiptPatch,
  }) async {
    calls++;
    await db.collection('receipts_transactions').doc(receiptId).set({
      'prizes_won': [candidates.first],
      'remaining_chances': 0,
    });
    throw Exception('network');
  }
}

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('playable chances: same cases as the server', () {
    expect(playableChances([[0], [0]], [1]), 1);
    expect(playableChances([[0, 1], [0]], [1, 1]), 2);
    expect(playableChances([[0, 1], [1, 2], [0], [1]], [1, 1, 1]), 3);
    expect(playableChances([[0], [0], [0]], [2]), 2);
    expect(playableChances([[], [0]], [0]), 0);
  });

  test('a gift two tiers share is counted once for the receipt', () {
    final low = rule('low', ['cup']);
    final high = rule('high', ['cup']);
    final both = rule('both', ['gold', 'cup']);
    final shared = campaign([row('cup', 1), row('cup', 9, branch: 'b2')], [low, high]);
    expect(BranchStockGate.remainingFor(shared, 'b1', wheelChancesByRule(shared, [met(high), met(low)])), 1);
    final two = campaign([row('cup', 1), row('gold', 1)], [low, both]);
    expect(BranchStockGate.remainingFor(two, 'b1', wheelChancesByRule(two, [met(both), met(low)])), 2);
    expect(BranchStockGate.remainingFor(two, 'b1', wheelChancesByRule(two, [met(low, 5)])), 1);
  });

  test('a rule matched twice adds its chances up', () {
    final low = rule('low', ['cup']);
    final e = campaign([row('cup', 9)], [low, rule('high', ['gold'])]);
    expect(wheelChancesByRule(e, [met(low, 2), met(low)]), {low: 3});
  });

  Future<void> openWheel(
    WidgetTester tester,
    EventModel event,
    PromotionalRuleItem applied, {
    CompanyGiftsService Function(FakeFirebaseFirestore)? gifts,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 780);
    addTearDown(tester.view.reset);
    final db = FakeFirebaseFirestore();
    await db.collection('events').doc('e1').set(event.toFirestore());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        soundEnabledProvider.overrideWith((ref) => false),
        firestoreProvider.overrideWithValue(db),
        if (gifts != null) companyGiftsServiceProvider.overrideWithValue(gifts(db)),
      ],
      child: MaterialApp(
        home: SpinTheWheelScreen(
          eventId: 'e1',
          transactionId: 'r1',
          branchId: 'b1',
          prizes: const ['هدية cup', 'هدية pen'],
          appliedRules: [applied],
          totalChances: 3,
          enableWhatsAppWinnerNotification: false,
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('a tier without gifts opens on "no stock" and names the offer', (tester) async {
    final high = rule('high', ['gold']);
    final low = rule('low', ['cup']);
    for (final event in [
      campaign([row('cup', 5)], [low, high]),
      campaign([row('cup', 5, branch: ''), row('gold', 0, branch: '')], [low, high], allBranches: true),
    ]) {
      await openWheel(tester, event, high);
      expect(find.byType(PrizeWheel), findsNothing);
      expect(find.textContaining('نفدت هدايا العرض الذي حققته الفاتورة'), findsOneWidget);
      expect(find.textContaining('جميع أصناف الهدايا المخصصة'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('a lost answer still closes the chances the server closed', (tester) async {
    late _LostAnswer gifts;
    await openWheel(
      tester,
      campaign([row('cup', 5), row('gold', 1)], [rule('low', ['cup']), rule('high', ['gold'])]),
      rule('low', ['cup']),
      gifts: (db) => gifts = _LostAnswer(db),
    );
    await tester.tap(find.byType(M3ActionButton).first);
    final ok = find.byKey(const ValueKey('chances_cancelled_ok'));
    for (var i = 0; i < 40 && ok.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(ok, findsOneWidget);
    expect(gifts.calls, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('admin recheck shows "no stock" when the met tier ran out', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 900);
    addTearDown(tester.view.reset);
    final high = rule('high', ['gold']);
    await tester.pumpWidget(ProviderScope(
      overrides: [firestoreProvider.overrideWithValue(FakeFirebaseFirestore())],
      child: const MaterialApp(home: Scaffold(body: InvoicesLogScreen(isEmbedded: true))),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    for (final left in [0, 3]) {
      (tester.state(find.byType(InvoicesLogScreen)) as dynamic).debugShowRecheckSuccess(
        winningCampaign: campaign([row('gold', left), row('cup', 5)], [high, rule('low', ['cup'])]),
        docId: 'r1',
        resolvedBranchId: 'b1',
        resolvedBranchName: 'فرع b1',
        appliedRules: [high],
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey('recheck_no_rule_stock')), left == 0 ? findsOneWidget : findsNothing);
      Navigator.of(tester.element(find.byType(AlertDialog))).pop();
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
