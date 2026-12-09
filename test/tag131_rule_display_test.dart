// TAG-131: rule texts never show «[]», the reward falls back to the linked
// gifts, a product-set rule counts its items, and the admin dashboard uses
// English digits.

import 'dart:io';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_brief_dialog.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// The dev seed rule (tool/seed_dev_lib.js): no triggerProduct / rewardValue.
PromotionalRuleItem seedRule() => PromotionalRuleItem.fromMap({
      'id': 'dev-rule-150',
      'ruleTitle': 'اشتري بـ 150 جنيه',
      'conditionType': 'by_spend',
      'minSpend': 150,
      'selectedBarcodes': ['9990000000011', '9990000000028', '9990000000035'],
      'linkedGifts': [
        {'giftId': 'dev-gift-card-100', 'giftName': 'كارت مشتريات 100 جنيه (تجربة)', 'quantity': 1},
      ],
    });

void main() {
  final ar = AppStrings('ar');
  final en = AppStrings('en');

  group('seed-shaped spend rule', () {
    final rule = seedRule();

    test('reward falls back to the linked gifts', () {
      expect(rule.rewardValue, isEmpty);
      expect(rule.displayReward, 'كارت مشتريات 100 جنيه (تجربة)');
    });

    test('rep guide condition shows the spend and the item count, no []', () {
      final text = ruleConditionText(ar, rule, 'ج.م');
      expect(text, 'بقيمة 150 ج.م أو أكثر من (3 أصناف من الكتالوج)');
      expect(text, isNot(contains('[]')));
      expect(ruleConditionText(en, rule, 'EGP'), '150 EGP or more of (3 catalog items)');
    });

    test('conditionSummaryText has no []', () {
      expect(rule.conditionSummaryText, 'شراء بقيمة 150 ج.م أو أكثر من 3 أصناف من الكتالوج');
    });
  });

  test('product-set rule counts the whole set, not the loaded lists', () {
    final rule = PromotionalRuleItem(
      id: 'r',
      ruleTitle: 't',
      triggerProduct: '',
      rewardValue: '',
      conditionType: 'by_spend',
      minSpend: 200,
      productSet: const ProductSetSummary(version: 'v1', barcodeCount: 640, nameCount: 610),
      linkedGifts: [LinkedGiftAllocation(giftId: 'g', giftName: 'فاوتشر 50', quantity: 2)],
    );
    expect(rule.listedItemCount, 640);
    expect(ruleConditionText(ar, rule, 'ج.م'), 'بقيمة 200 ج.م أو أكثر من (640 صنف من الكتالوج)');
    expect(rule.displayReward, '2 × فاوتشر 50');
  });

  test('a rule with a trigger and a reward keeps today\'s texts', () {
    final rule = PromotionalRuleItem(
      id: 'q',
      ruleTitle: 't',
      triggerProduct: 'تريزيمي 600 مل',
      rewardValue: 'هدية مجانية',
      minQuantity: 2,
    );
    expect(ruleConditionText(ar, rule, 'ج.م'), ar.repGuideBuyQuantity(2, 'تريزيمي 600 مل'));
    expect(rule.displayReward, 'هدية مجانية');
    expect(rule.conditionSummaryText, contains('[تريزيمي 600 مل]'));
  });

  test('a quantity rule with no trigger and no list shows campaign products', () {
    final rule = PromotionalRuleItem(id: 'x', ruleTitle: 't', triggerProduct: '', rewardValue: '');
    expect(ruleConditionText(ar, rule, 'ج.م'), ar.repGuideBuyQuantity(1, ''));
    expect(rule.displayReward, isEmpty);
    expect(rule.conditionSummaryText, isNot(contains('[]')));
  });

  test('admin dashboard formats numbers with English digits only', () {
    final src = File('lib/features/admin/presentation/admin_dashboard_screen.dart').readAsStringSync();
    expect(src.contains("'ar_EG'"), isFalse);
    expect(RegExp(r"NumberFormat\.decimalPattern\('en'\)").allMatches(src).length, greaterThanOrEqualTo(2));
  });

  test('rule editor summary no longer prints rewardValue in brackets', () {
    final src = File('lib/features/admin/presentation/create_event_screen.dart').readAsStringSync();
    expect(src.contains(r'[${rule.rewardValue}]'), isFalse);
  });

  group('review notes (range, combo, reward once)', () {
    final hi = AppStrings('hi');
    PromotionalRuleItem range() => PromotionalRuleItem(
          id: 'r95',
          ruleTitle: 't',
          triggerProduct: '',
          rewardValue: 'فاوتشر 50',
          conditionType: 'by_spend',
          minSpend: 95,
          maxSpend: 139,
          selectedBarcodes: const ['1', '2'],
        );

    test('a spend range shows from X to Y, never «or more»', () {
      expect(ruleConditionText(ar, range(), 'ج.م'), 'بقيمة من 95 إلى 139 ج.م من (صنفين من الكتالوج)');
      expect(ruleConditionText(en, range(), 'EGP'), '95 to 139 EGP of (2 catalog items)');
      expect(ruleConditionText(hi, range(), 'EGP'), contains('95'));
      expect(ruleConditionText(hi, range(), 'EGP'), contains('139'));
      expect(ruleConditionText(ar, range(), 'ج.م'), isNot(contains('أو أكثر')));
      expect(ruleConditionText(en, range(), 'EGP'), isNot(contains('or more')));
      expect(ruleConditionText(hi, range(), 'EGP'), isNot(contains('या अधिक')));
    });

    test('a combo with brands shows them together', () {
      final rule = PromotionalRuleItem(
        id: 'c',
        ruleTitle: 't',
        triggerProduct: '',
        rewardValue: 'فاوتشر 100',
        conditionType: 'combo_spend',
        minSpend: 300,
        requiredBrands: const ['دوف', 'كلير'],
      );
      expect(ruleConditionText(ar, rule, 'ج.م'), 'بقيمة 300 ج.م أو أكثر من (دوف و كلير معاً)');
      expect(ruleConditionText(en, rule, 'EGP'), '300 EGP or more of (دوف and كلير together)');
      expect(ruleConditionText(hi, rule, 'EGP'), contains('एक साथ'));
    });

    test('an empty combo never prints «( معاً)»', () {
      final rule = PromotionalRuleItem(
        id: 'c0',
        ruleTitle: 't',
        triggerProduct: '',
        rewardValue: '',
        conditionType: 'combo_spend',
        minSpend: 300,
      );
      expect(rule.conditionSummaryText, 'شراء بقيمة 300 ج.م أو أكثر من (منتجات العرض معاً)');
      expect(rule.conditionSummaryText, isNot(contains('( معاً)')));
      expect(ruleConditionText(ar, rule, 'ج.م'), 'بقيمة 300 ج.م أو أكثر من (منتجات العرض معاً)');
    });

    testWidgets('rep guide on the seed rule: condition once, reward once, no []', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final event = EventModel(
        id: 'dev-campaign',
        eventName: 'حملة تجربة',
        targetCompany: 'DevCo',
        companySlug: 'devco-choco',
        minimumSpend: 150,
        promotionalRules: [seedRule()],
      );
      await tester.pumpWidget(ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
          firebaseAuthProvider.overrideWithValue(MockFirebaseAuth()),
          localeProvider.overrideWith((ref) => const Locale('ar')),
        ],
        child: legacy.MaterialApp(home: legacy.Scaffold(body: CampaignBriefDialog(event: event))),
      ));
      await tester.pumpAndSettle();
      expect(find.text('بقيمة 150 ج.م أو أكثر من (3 أصناف من الكتالوج)'), findsOneWidget);
      expect(find.text('كارت مشتريات 100 جنيه (تجربة)'), findsOneWidget);
      expect(find.textContaining('[]'), findsNothing);
    });
  });
}
