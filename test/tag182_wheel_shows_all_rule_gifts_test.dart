// TAG-182: the wheel shows every gift of the rule the receipt met, in every
// branch, also gifts that ran out, belong to other branches or have no stock
// row. Those extra gifts are for display only: what the device sends to the
// server stays the branch's own list.
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_fortune_wheel/flutter_fortune_wheel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/features/games/presentation/widgets/prize_wheel.dart';
import 'package:al_mraay/features/games/presentation/winner_celebration_dialog.dart';

AllocatedPrize row(String gift, String branch, int remaining, {String? name, double value = 0}) => AllocatedPrize(
      giftId: gift,
      name: name ?? 'هدية $gift',
      allocatedQuantity: 50,
      remainingQuantity: remaining,
      branchId: branch,
      branchName: branch.isEmpty ? '' : 'فرع $branch',
      giftType: value > 0 ? 'voucher' : 'product',
      unitValue: value,
    );

LinkedGiftAllocation gift(String id, {String? name, double value = 0}) => LinkedGiftAllocation(
      giftId: id,
      giftName: name ?? 'هدية $id',
      unitValue: value,
      giftType: value > 0 ? 'voucher' : 'product',
    );

PromotionalRuleItem rule(String id, List<LinkedGiftAllocation> gifts, {List<RewardOption> options = const []}) =>
    PromotionalRuleItem(
      id: id,
      ruleTitle: id,
      triggerProduct: 'منتج',
      rewardValue: 'لفة عجلة',
      linkedGifts: gifts,
      rewardOptions: options,
    );

EventModel campaign(List<AllocatedPrize> rows, List<PromotionalRuleItem> rules, {bool allBranches = false}) =>
    EventModel(
      id: 'e1',
      eventName: 'مهرجان',
      targetCompany: 'شركة',
      minimumSpend: 350,
      requiredProducts: const [],
      allocatedPrizes: rows,
      branchIds: allBranches ? const [] : const ['b1', 'b2'],
      branchNames: allBranches ? const [] : const ['فرع b1', 'فرع b2'],
      isAllBranches: allBranches,
      promotionalRules: rules,
    );

/// The two lists the wheel screen builds for a receipt of branch b1.
({List<String> draw, List<String> extra}) lists(
  EventModel e, {
  List<PromotionalRuleItem> applied = const [],
  List<String>? shown,
}) {
  final draw = e.wheelGiftNamesForBranch(
    shownGifts: shown ?? e.availablePrizeNamesForBranch('b1'),
    branch: 'b1',
  );
  return (draw: draw, extra: e.extraWheelGiftNames(drawNames: draw, appliedRules: applied, branch: 'b1'));
}

const _names = [
  'شنطة ظهر', 'شنطة حافظة طعام', 'لانش بوكس', 'زجاجة حرارية', 'زجاجة مياه',
  'فاوتشر بـ 50 جنيه', 'فاوتشر بـ 100 جنيه', 'فاوتشر بـ 150 جنيه', 'فاوتشر بـ 300 جنيه',
  'ساعه ذكيه اطفالي', 'موبيلات', 'الذهب', 'اير بودز', 'تابلت',
];
const _long = [
  'بسكويت أوريو كلاسيك عبوة عائلية 12 قطعة', 'كيت كات شيكولاته باللبن 4 أصابع 41.5 جم',
  'نوتيلا كريمة البندق بالكاكاو 350 جم', 'شامبو كلير للرجال ضد القشرة 400 مل',
  'عرض خاص على منتجات العناية الشخصية', 'طقم حافظات طعام زجاج 5 قطع',
  'خلاط كهربائي 600 وات بمطحنة', 'بسكويت أولكر بالشوكولاتة',
  'ساعه ذكيه اطفالي', 'موبيلات', 'الذهب', 'اير بودز', 'تابلت', 'زجاجة مياه',
];

class _FakeGifts extends CompanyGiftsService {
  _FakeGifts(super.firestore, this.answers);
  final List<String> answers;
  final List<List<String>> sent = [];
  final List<String> deviceClaims = [];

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
    final prize = answers[sent.length - 1];
    return WheelSpinResult(giftId: 'g', giftName: prize, label: prize);
  }

  @override
  Future<void> decrementCampaignPrize(
    String eventId,
    String prizeIdentifier, {
    String? branchId,
    int count = 1,
    double? unitValue,
    bool? isVoucher,
    String gameType = 'claim',
    String? receiptId,
    Map<String, dynamic>? receiptPatch,
    int? claimSlot,
  }) async {
    deviceClaims.add(prizeIdentifier);
  }
}

void main() {
  group('lists', () {
    test('other branch, no row and ran out all show; the draw list is unchanged', () {
      final r = rule('r1', [gift('g1'), gift('out'), gift('gold'), gift('tablet')]);
      final e = campaign([row('g1', 'b1', 5), row('out', 'b1', 0), row('gold', 'b2', 3)], [r]);
      final l = lists(e, applied: [r]);
      expect(l.draw, ['هدية g1', 'هدية out']);
      expect(l.extra, ['هدية gold', 'هدية tablet']);
    });

    test('stock added for a gift without a row moves it to the draw list', () {
      final r = rule('r1', [gift('g1'), gift('tablet')]);
      final before = lists(campaign([row('g1', 'b1', 5)], [r]), applied: [r]);
      expect(before.draw, ['هدية g1']);
      expect(before.extra, ['هدية tablet']);
      final after = lists(campaign([row('g1', 'b1', 5), row('tablet', 'b1', 1)], [r]), applied: [r]);
      expect(after.draw, ['هدية g1', 'هدية tablet']);
      expect(after.extra, isEmpty);
    });

    test('a gift of another rule is never added', () {
      final low = rule('low', [gift('cup'), gift('pen')]);
      final high = rule('high', [gift('gold')]);
      final e = campaign([row('cup', 'b1', 5), row('gold', 'b2', 3)], [low, high]);
      expect(lists(e, applied: [low]).extra, ['هدية pen']);
      expect(lists(e, applied: [high]).extra, ['هدية gold']);
      expect(lists(e).extra, isEmpty, reason: 'the rule is unknown and two rules link gifts');
    });

    test('one rule with gifts is used when the caller does not know the rule', () {
      final e = campaign([row('g1', 'b1', 5)], [rule('r1', [gift('g1'), gift('gold')])]);
      expect(lists(e).extra, ['هدية gold']);
    });

    test('a met rule without gifts adds nothing when another rule links gifts', () {
      final empty = rule('empty', const []);
      final e = campaign([row('g1', 'b1', 5), row('gold', 'b2', 3)], [empty, rule('r2', [gift('gold')])]);
      expect(lists(e, applied: [empty]).extra, isEmpty);
    });

    test('rules that link no gifts show every gift of the campaign', () {
      final empty = rule('empty', const []);
      final e = campaign([row('g1', 'b1', 5), row('gold', 'b2', 3), row('g1', 'b2', 3)], [empty]);
      expect(lists(e, applied: [empty]).extra, ['هدية gold']);
    });

    test('names that contain each other are different gifts', () {
      final r = rule('r1', [gift('b', name: 'زجاجة'), gift('w', name: 'زجاجة مياه')]);
      final e = campaign([row('w', 'b1', 5, name: 'زجاجة مياه'), row('b', 'b2', 5, name: 'زجاجة')], [r]);
      final l = lists(e, applied: [r]);
      expect(l.draw, ['زجاجة مياه']);
      expect(l.extra, ['زجاجة']);
    });

    test('vouchers and renamed gifts show once each', () {
      final r = rule('r1', [
        gift('v25', name: 'قسيمة شراء', value: 25),
        gift('v50', name: 'قسيمة شراء', value: 50),
        gift('v100', name: 'قسيمة شراء', value: 100),
        gift('bag', name: 'شنطة ضهر مدرسة'),
      ]);
      final e = campaign([
        row('v25', 'b1', 5, name: 'قسيمة شراء', value: 25),
        row('v25', 'b2', 5, name: 'قسيمة شراء', value: 25),
        row('v50', 'b2', 5, name: 'قسيمة شراء', value: 50),
        row('bag', 'b1', 0, name: 'شنطة ظهر'),
        row('bag', 'b2', 5, name: 'شنطة ظهر'),
      ], [r]);
      final l = lists(e, applied: [r]);
      expect(l.draw, ['قسيمة شراء (25 ج.م)', 'شنطة ظهر']);
      expect(l.extra, ['قسيمة شراء (50 ج.م)', 'قسيمة شراء (100 ج.م)']);
      // The caller may pass the rule's raw name instead of the slice text.
      final raw = lists(e, applied: [r], shown: ['شنطة ضهر مدرسة']);
      expect([...raw.draw, ...raw.extra].where((n) => n.contains('شنطة')).length, lessThanOrEqualTo(2));
      expect(raw.extra.where((n) => n.contains('شنطة')), isEmpty);
    });

    test('all reward options show, not only the first', () {
      final r = rule('r1', const [], options: const [
        RewardOption(id: 'o1', kind: 'gift', giftId: 'g1', giftName: 'هدية g1'),
        RewardOption(id: 'o2', kind: 'gift', giftId: 'g2', giftName: 'هدية g2'),
        RewardOption(id: 'o3', kind: 'gift', giftId: 'g3', giftName: 'هدية g3'),
      ]);
      final e = campaign([row('g1', 'b1', 5)], [r]);
      expect(lists(e, applied: [r]).extra, ['هدية g2', 'هدية g3']);
    });

    test('all-branches campaign shows what ran out and still draws from stock only', () {
      final r = rule('r1', [gift('g1'), gift('g2')]);
      final e = campaign([row('g1', '', 5), row('g2', '', 0)], [r], allBranches: true);
      final l = lists(e, applied: [r]);
      expect(l.draw, ['هدية g1']);
      expect(l.extra, ['هدية g2']);
    });

    test('a campaign without stock rows is unchanged', () {
      final r = rule('r1', [gift('g1'), gift('g2')]);
      expect(lists(campaign(const [], [r]), applied: [r], shown: ['هدية g1']).extra, isEmpty);
    });
  });

  group('screen', () {
    setUpAll(() async {
      GoogleFonts.config.allowRuntimeFetching = false;
      final font = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
      for (final family in ['Cairo_regular', 'Cairo_500', 'Cairo_600', 'Cairo_700', 'Cairo']) {
        await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(font)))).load();
      }
    });

    late FakeFirebaseFirestore db;

    /// Branch b1 holds the first [own] gifts; the rest are only in the rule.
    Future<_FakeGifts> open(
      WidgetTester tester, {
      Size size = const Size(412, 780),
      List<String> names = _names,
      int own = 9,
      bool campaignExists = true,
      bool demo = false,
      bool settle = true,
      int chances = 1,
      List<String> answers = const [],
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      db = FakeFirebaseFirestore();
      final met = rule('r1', [for (final (i, n) in names.indexed) gift('g$i', name: n)]);
      if (campaignExists) {
        await db.collection('events').doc('e1').set(campaign([
              for (var i = 0; i < own; i++) row('g$i', 'b1', i < 3 ? 0 : 5, name: names[i]),
              row('g11', 'b2', 5, name: names[11]),
            ], [met]).toFirestore());
      }
      final gifts = _FakeGifts(db, answers);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          soundEnabledProvider.overrideWith((ref) => false),
          firestoreProvider.overrideWithValue(db),
          companyGiftsServiceProvider.overrideWithValue(gifts),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: SpinTheWheelScreen(
            eventId: 'e1',
            transactionId: 'r1',
            branchId: 'b1',
            prizes: names.sublist(3, own),
            appliedRules: [met],
            totalChances: chances,
            isDemo: demo,
            enableWhatsAppWinnerNotification: false,
          ),
        ),
      ));
      if (settle) {
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 200));
      }
      return gifts;
    }

    List<String> slices(WidgetTester tester) => tester.widget<PrizeWheel>(find.byType(PrizeWheel)).items;

    Future<void> spin(WidgetTester tester) async {
      await tester.tap(find.byType(M3ActionButton).first);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('14 gifts show, 9 are sent, and the server gift is the one won', (tester) async {
      final gifts = await open(tester, answers: [_names[7]]);
      expect(slices(tester).toSet(), _names.toSet());
      expect(slices(tester), hasLength(14));
      await spin(tester);
      expect(gifts.sent.single.toSet(), _names.sublist(0, 9).toSet());
      expect(gifts.deviceClaims, isEmpty);
      expect(tester.widget<WinnerCelebrationDialog>(find.byType(WinnerCelebrationDialog)).prizeName, _names[7]);
      await close(tester);
    });

    testWidgets('pressed at once: the extra gifts show before the wheel turns', (tester) async {
      final gifts = await open(tester, settle: false, answers: [_names[4]]);
      await tester.tap(find.byType(M3ActionButton).first);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      expect(slices(tester), hasLength(14));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(gifts.sent.single, isNot(contains('الذهب')));
      expect(tester.widget<WinnerCelebrationDialog>(find.byType(WinnerCelebrationDialog)).prizeName, _names[4]);
      await close(tester);
    });

    testWidgets('second chance: stock added to a gift without a row joins the draw', (tester) async {
      final gifts = await open(tester, chances: 2, answers: [_names[5], 'تابلت']);
      final doc = db.collection('events').doc('e1');
      final rows = List<Map<String, dynamic>>.from((await doc.get()).data()!['allocatedPrizes'] as List);
      await doc.update({
        'allocatedPrizes': [...rows, row('g13', 'b1', 1, name: 'تابلت').toMap()],
      });
      await spin(tester);
      expect(gifts.sent.single, isNot(contains('تابلت')));
      tester.widget<WinnerCelebrationDialog>(find.byType(WinnerCelebrationDialog)).onNextChance?.call();
      Navigator.of(tester.element(find.byType(WinnerCelebrationDialog))).pop();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(slices(tester), hasLength(14));
      await spin(tester);
      expect(gifts.sent.last, contains('تابلت'));
      expect(gifts.sent.last, isNot(contains('الذهب')));
      expect(tester.widget<WinnerCelebrationDialog>(find.byType(WinnerCelebrationDialog)).prizeName, 'تابلت');
      await close(tester);
    });

    testWidgets('a campaign that did not load, and the demo, show no extra gift', (tester) async {
      await open(tester, campaignExists: false);
      expect(slices(tester), _names.sublist(3, 9));
      await close(tester);
      await open(tester, demo: true);
      expect(slices(tester), _names.sublist(3, 9));
      await close(tester);
    });

    for (final size in const [Size(360, 640), Size(412, 780), Size(812, 331)]) {
      for (final names in const [_names, _long]) {
        testWidgets('${size.width.toInt()}x${size.height.toInt()}: 14 ${names == _long ? 'long ' : ''}names are whole',
            (tester) async {
          await open(tester, size: size, names: names);
          expect(tester.takeException(), isNull);
          final labels = tester
              .renderObjectList<RenderParagraph>(
                find.descendant(of: find.byType(FortuneWheel), matching: find.byType(RichText)),
              )
              .where((l) => names.contains(l.text.toPlainText()))
              .toList();
          expect(labels, hasLength(14));
          for (final label in labels) {
            expect(label.didExceedMaxLines, isFalse, reason: '${label.text.toPlainText()} is cut');
          }
          await close(tester);
        });
      }
    }
  });
}
