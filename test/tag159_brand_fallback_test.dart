// TAG-159: «barcode, then name, then brand» (PromotionalRuleItem.brandFallback)
// on the page and in the editor. The shared client/server cases are in
// test/fixtures/eligibility_parity.json (TAG-72 runner); the server twin is
// functions/test/tag159_brand_fallback.test.js.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/constants/known_brands.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/utils/receipt_scan_checks.dart';
import 'package:al_mraay/features/admin/domain/campaign_edit_save.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _words = ['ادكو', 'ديفا', 'فيبا', 'فلفيتا', 'ماكسيل ماجيك', 'سوبر ماكس'];

PromotionalRuleItem _rule({bool fallback = true, String condition = 'by_spend', List<String> words = _words}) =>
    PromotionalRuleItem.fromMap({
      'id': 'rule_1',
      'ruleTitle': 'اشتري ب 350 من منتجات ادكو',
      'conditionType': condition,
      'minSpend': 340,
      'discountTolerance': 10,
      'selectedBarcodes': ['6223000123457'],
      'selectedProductNames': ['فيبا اوتوماتيك 3 كجم روابي'],
      'matchBrandWords': false,
      'rewardValue': '50',
      if (fallback) 'brandFallback': {'brandWords': words},
    });

ExtractedProductItem _line(String name, {bool company = true, String barcode = '', double price = 350}) =>
    ExtractedProductItem(name: name, price: price, quantity: 1, isTargetCompany: company, barcode: barcode);

void main() {
  test('brandFallback round-trips through fromMap / toMap / copyWith', () {
    final rule = _rule();
    expect(rule.hasBrandFallback, isTrue);
    expect(rule.listOnlyMatching, isTrue);
    expect(rule.toMap()['brandFallback'], {'brandWords': _words});
    expect(_rule(fallback: false).toMap().containsKey('brandFallback'), isFalse);
    expect(rule.copyWith(clearBrandFallback: true).hasBrandFallback, isFalse);
    expect(rule.copyWith(ruleTitle: 'x').brandFallback!.brandWords, _words);
  });

  test('brandFallbackMember: barcode/name first, brand third, never a foreign brand', () {
    final rule = _rule();
    bool member(ExtractedProductItem l) => PromotionalRuleMatcher.brandFallbackMember(l, rule, [rule]);
    expect(member(_line('فلفيتا جيل اوتوما')), isTrue);
    expect(member(_line('ماكسيل ماجيك 1ك')), isTrue);
    expect(member(_line('فيبامكس 3 ك')), isFalse);
    expect(member(_line('منظف زجاج 1ك')), isFalse);
    expect(member(_line('فيبا 3 ك', company: false)), isFalse);
    expect(member(_line('فيبا كيت كات')), isFalse);
    expect(member(_line('فيبا دومتي')), isFalse);
    expect(member(_line('فيبا نستله')), isFalse);
    final plain = _rule(fallback: false);
    expect(PromotionalRuleMatcher.brandFallbackMember(_line('فيبا 3 ك'), plain, [plain]), isFalse);
  });

  test('the «المبلغ المؤهل» chip counts the brand line (TAG-160 path)', () {
    final rule = _rule();
    expect(isEligibleSpendLine(_line('فلفيتا جيل اوتوما'), rule, [rule]), isTrue);
    expect(isEligibleSpendLine(_line('منظف زجاج 1ك'), rule, [rule]), isFalse);
    final plain = _rule(fallback: false);
    expect(isEligibleSpendLine(_line('فلفيتا جيل اوتوما'), plain, [plain]), isFalse);
  });

  test('brandFallbackProblem mirrors assertBrandFallbacks', () {
    expect(CampaignEditSave.brandFallbackProblem([_rule()]), isNull);
    expect(CampaignEditSave.brandFallbackProblem([_rule(words: const [])]), isNotNull);
    final noItems = PromotionalRuleItem.fromMap({..._rule().toMap(), 'selectedBarcodes': [], 'selectedProductNames': []});
    expect(CampaignEditSave.brandFallbackProblem([noItems]), isNotNull);
    expect(CampaignEditSave.brandFallbackProblem([_rule(condition: 'by_quantity')]), isNotNull);
    expect(CampaignEditSave.brandFallbackProblem([_rule()], spendLadderMode: 'consuming'), isNotNull);
  });

  test('known_brands.dart is generated from functions/known_brands.json', () {
    final json = (jsonDecode(File('functions/known_brands.json').readAsStringSync()) as List).cast<Map>();
    expect(kCompanyBrands.length, json.length);
    for (var i = 0; i < json.length; i++) {
      expect(kCompanyBrands[i].company, (json[i]['company'] as List).cast<String>());
      expect(kCompanyBrands[i].brands, (json[i]['brands'] as List).cast<String>());
    }
  });
}
