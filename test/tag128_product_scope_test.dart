// TAG-128: «every company product except the items of rule X» on the page
// (PromotionalRuleMatcher) and in the campaign editor. The shared client /
// server cases are in test/fixtures/eligibility_parity.json (TAG-72 runner);
// the server twin is functions/test/tag128_product_scope.test.js.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/utils/barcode_match.dart';
import 'package:al_mraay/features/admin/domain/campaign_activation_review.dart';
import 'package:al_mraay/features/admin/domain/campaign_edit_save.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _scope = {
  'type': 'all_company_except',
  'excludeRuleIds': ['rule_1'],
  'brandWords': ['يونيليفر', 'دوف', 'لوكس'],
};

PromotionalRuleItem _rule1() => PromotionalRuleItem.fromMap({
      'id': 'rule_1',
      'ruleTitle': 'اشترى ب300ج من الاصناف التالية فقط',
      'conditionType': 'by_spend',
      'minSpend': 300,
      'selectedBarcodes': ['6221155137111', '6221155115003'],
      'matchBrandWords': false,
      'rewardValue': '50',
    });

PromotionalRuleItem _ladder(String id, double min, {Map<String, dynamic>? scope = _scope}) =>
    PromotionalRuleItem.fromMap({
      'id': id,
      'ruleTitle': 'اشتري ب $min من منتجات شركه يونيلفر',
      'conditionType': 'by_spend',
      'minSpend': min,
      'selectedBarcodes': ['6221155607584'],
      'requiredBrands': ['دوف'],
      'rewardValue': '50',
      'productScope': ?scope,
    });

ExtractedProductItem _line(String name, double price, String barcode, {bool company = true}) =>
    ExtractedProductItem(name: name, price: price, quantity: 1, isTargetCompany: company, barcode: barcode);

void main() {
  group('model', () {
    test('productScope round-trips and keeps the old fields as they are', () {
      final rule = _ladder('rule_2', 200);
      expect(rule.hasProductScope, isTrue);
      expect(rule.listOnlyMatching, isFalse);
      final map = rule.toMap();
      expect(map['productScope'], {
        'type': 'all_company_except',
        'excludeRuleIds': ['rule_1'],
        'brandWords': ['يونيليفر', 'دوف', 'لوكس'],
      });
      expect(map['selectedBarcodes'], ['6221155607584']);
      expect(map['requiredBrands'], ['دوف']);
      expect(map.containsKey('matchBrandWords'), isFalse);
      expect(PromotionalRuleItem.fromMap(map).productScope!.excludeRuleIds, ['rule_1']);
    });

    test('a rule without the field has no scope and stays exactly as before', () {
      final rule = _ladder('rule_2', 200, scope: null);
      expect(rule.hasProductScope, isFalse);
      expect(rule.toMap().containsKey('productScope'), isFalse);
      expect(rule.copyWith(productScope: const ProductScope()).copyWith(clearProductScope: true).hasProductScope, isFalse);
    });
  });

  group('GTIN-14 carton', () {
    test('matches its EAN-13 item with pack digit 0 and not 0', () {
      expect(gtin14CartonMatch('06221155137114', '6221155137111'), isTrue);
      expect(gtin14CartonMatch('16221155137111', '6221155137111'), isTrue);
      expect(gtin14CartonMatch('16221155137211', '6221155137111'), isFalse);
      expect(gtin14CartonMatch('6221155137111', '6221155137111'), isFalse);
    });
  });

  group('membership', () {
    final rules = [_rule1(), _ladder('rule_2', 200), _ladder('rule_3', 400), _ladder('rule_4', 700)];
    final ladder = rules[1];

    test('a new company product on no list is in the ladder', () {
      expect(PromotionalRuleMatcher.productScopeMember(_line('دوف شامبو جديد', 210, '6221155999990'), ladder, rules), isTrue);
    });

    test('a 14-digit carton of a non-rule_1 item is in the ladder', () {
      expect(PromotionalRuleMatcher.productScopeMember(_line('صابون كرتونة', 1110, '06221155215987'), ladder, rules), isTrue);
    });

    test('rule_1 items, their cartons and their exact names stay out', () {
      for (final barcode in ['6221155137111', '06221155137114', '16221155137111']) {
        expect(PromotionalRuleMatcher.productScopeMember(_line('اكس اسبراي', 250, barcode), ladder, rules), isFalse,
            reason: barcode);
      }
    });

    test('a competitor line (not the company) is out; unknown rules fail closed', () {
      expect(PromotionalRuleMatcher.productScopeMember(_line('اريال', 250, '1', company: false), ladder, rules), isFalse);
      expect(PromotionalRuleMatcher.productScopeMember(_line('دوف', 250, '6221155999990'), ladder, null), isFalse);
      final missing = [_ladder('rule_2', 200)];
      expect(PromotionalRuleMatcher.productScopeMember(_line('دوف', 250, '6221155999990'), missing.first, missing), isFalse);
    });

    test('the scoped rule counts as covering the whole company', () {
      expect(PromotionalRuleMatcher.isCompanyWideSpendRule(ladder), isTrue);
    });
  });

  group('editor', () {
    test('productScopeProblem refuses bad references and consuming campaigns', () {
      final ok = [_rule1(), _ladder('rule_2', 200)];
      expect(CampaignEditSave.productScopeProblem(ok), isNull);
      expect(CampaignEditSave.productScopeProblem(ok, spendLadderMode: 'consuming'), isNotNull);
      Map<String, dynamic> scope(Map<String, dynamic> patch) => {..._scope, ...patch};
      final bad = <List<PromotionalRuleItem>>[
        [_rule1(), _ladder('rule_2', 200, scope: scope({'excludeRuleIds': ['rule_9']}))],
        [_rule1(), _ladder('rule_2', 200, scope: scope({'excludeRuleIds': ['rule_2']}))],
        [_rule1(), _ladder('rule_2', 200, scope: scope({'excludeRuleIds': <String>[]}))],
        [_rule1(), _ladder('rule_2', 200, scope: scope({'brandWords': <String>[]}))],
        [_rule1(), _ladder('rule_2', 200), _ladder('rule_3', 400, scope: scope({'excludeRuleIds': ['rule_2']}))],
      ];
      for (final rules in bad) {
        expect(CampaignEditSave.productScopeProblem(rules), isNotNull);
      }
    });

    test('converting an existing listed rule keeps requiredBrands and matchBrandWords as stored', () {
      final stored = _ladder('rule_2', 200, scope: null); // list + brand words, matchBrandWords null
      expect(stored.matchBrandWords, isNull);
      final fields = CampaignEditSave.ruleMatchFields(
        existing: stored,
        scoped: true,
        conditionType: 'by_spend',
        hasPickedProducts: true,
        requiredBrands: const [],
      );
      final converted = stored.copyWith(
        requiredBrands: fields.requiredBrands,
        productScope: const ProductScope(excludeRuleIds: ['rule_1'], brandWords: ['دوف']),
      );
      final map = converted.toMap();
      expect(map['requiredBrands'], ['دوف']);
      expect(map.containsKey('matchBrandWords'), isFalse);
      expect(map['selectedBarcodes'], ['6221155607584']);
      expect(map['productScope'], isNotNull);
      // Without a scope the dialog still applies TAG-102 (picked products only).
      final plain = CampaignEditSave.ruleMatchFields(
        existing: stored,
        scoped: false,
        conditionType: 'by_spend',
        hasPickedProducts: true,
        requiredBrands: const ['دوف'],
      );
      expect(plain.requiredBrands, isEmpty);
      expect(plain.matchBrandWords, isFalse);
    });

    test('the old matcher on a converted rule gives today\'s answer (fields unchanged)', () {
      // An older app ignores productScope: same rule without the field.
      final rules = [_rule1(), _ladder('rule_2', 200), _ladder('rule_3', 400)];
      final legacy = [for (final r in rules) PromotionalRuleItem.fromMap(Map.of(r.toMap())..remove('productScope'))];
      final before = [_rule1(), _ladder('rule_2', 200, scope: null), _ladder('rule_3', 400, scope: null)];
      final line = [_line('دوف شامبو 400 مل', 210, '6221155607584')];
      int units(List<PromotionalRuleItem> r) => PromotionalRuleMatcher.matchAllWithMultipliers(
            extractedProducts: line,
            promotionalRules: r,
            allowCampaignMultipliers: true,
            capSpendToAiTotal: false,
            spendLadderMode: 'exclusive',
          ).fold<int>(0, (s, m) => s + m.multiplier);
      expect(units(legacy), units(before));
      expect(legacy.map((r) => r.toMap()).toList(), before.map((r) => r.toMap()).toList());
    });

    test('a scope removed in this editor is sent as productScopeCleared', () {
      final opened = EventModel.fromFirestoreMap('e1', {'promotionalRules': [_rule1().toMap(), _ladder('rule_2', 200).toMap()]});
      final draft = EventModel.fromFirestoreMap('e1', {
        'promotionalRules': [_rule1().toMap(), _ladder('rule_2', 200, scope: null).toMap()],
      });
      expect(CampaignEditSave.productScopeCleared(draft: draft, opened: opened), ['rule_2']);
      expect(CampaignEditSave.productScopeCleared(draft: opened, opened: opened), isEmpty);
    });

    test('the activation summary names the excluded rule', () {
      expect(CampaignActivationReview.describeRule(_ladder('rule_2', 200)), contains('ما عدا أصناف: rule_1'));
    });
  });
}
