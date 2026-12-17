// TAG-153 (AIR-94): receipt 263/6/25 (Damanhour, 17/12/2026, «مهرجان السعادة»)
// was rejected with 285.5 of 345 because two campaign lines got no barcode:
// «توفكيس ساور 200» (two letters swapped, number without its unit) for
// «توفيكس ساور 200جم», and «مكفتيز بسكويت جوي» (brand and a common word
// before the product) for the three «جوي ... 6ق» items. The rules are general:
// no product name is written in the code.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

// The campaign items as Mohamed sent them on 17/12 (barcode, name).
const _campaign = <CatalogProductRef>[
  CatalogProductRef(barcode: '7622202296499', name: 'سي دي ام شوكولاتة اكياس ميني سادة 156جم- حجم جديد'),
  CatalogProductRef(barcode: '7622202296116', name: 'سي دي ام شوكولاتة اكياس ميني بندق 156جم- حجم جديد'),
  CatalogProductRef(barcode: '7622202296147', name: 'سي دي ام شوكولاتة اكياس بابلى 156جم'),
  CatalogProductRef(barcode: '7622202296529', name: 'سي دي ام شوكولاتة اكياس اوريو 145جم- حجم جديد'),
  CatalogProductRef(barcode: '7622202296550', name: 'سي دي ام شوكولاتة اكياس فليك 145جم- حجم جديد'),
  CatalogProductRef(barcode: '7622202228360', name: 'سي دي ام شوكولاته ساده 160جم'),
  CatalogProductRef(barcode: '7622202228322', name: 'سي دي ام شوكولاته لوز 160جم'),
  CatalogProductRef(barcode: '7622202229619', name: 'سي دي ام شوكولاته بندق 160جم'),
  CatalogProductRef(barcode: '7622202337017', name: 'شوكولاتة مورو اكياس ميني - حجم جديد'),
  CatalogProductRef(barcode: '7622202350085', name: 'ماندولين ويفر 33 جم'),
  CatalogProductRef(barcode: '7622202340642', name: 'بسكويت بوريو 10ق (50جرام) - حجم جديد'),
  CatalogProductRef(barcode: '7622202368233', name: 'كادبوري شوكولاته سي دي ام بندق 105جم'),
  CatalogProductRef(barcode: '7622202369308', name: 'كابدوري شوكولاته سى دى ام  طوفى كراميل مقرمش102جم'),
  CatalogProductRef(barcode: '7622202376658', name: 'كابدوري شوكولاتة  اكياس ميني طوفى كراميل136.5g'),
  CatalogProductRef(barcode: '7622202376160', name: 'كابدوري شوكولاتة  اكياس ميني بندق 136.5g'),
  CatalogProductRef(barcode: '7622201448790', name: 'كادبورى شوكولاتة مينياتير علبة 200جم'),
  CatalogProductRef(barcode: '7622201448905', name: 'كادبورى شوكولاتة مينياتير علبة 400جم'),
  CatalogProductRef(barcode: '7622202831614', name: 'اوريو بسكويت  5ق+1مجانا 48 جم'),
  CatalogProductRef(barcode: '7622202831652', name: 'اوريو بسكويت بطعم الشوكولاتة5ق+1 مجانا 48 جم'),
  CatalogProductRef(barcode: '7622202831874', name: 'اوريو بسكويت شوكولاتةوبندق 5+1 قطع 48 جم'),
  CatalogProductRef(barcode: '7622202831805', name: 'اوريو بسكويت شوكولاته 8 ق+2مجانا 80 جم'),
  CatalogProductRef(barcode: '7622202831690', name: 'اوريو بسكويت بطعم الشوكولاتة 8+2 قطع 80 جم'),
  CatalogProductRef(barcode: '7622202853142', name: 'بسكويت كادبورى فينجرز شوكولاتة 124جم'),
  CatalogProductRef(barcode: '7622202853173', name: 'بسكويت كادبورى فينجرز كراميل 120جم'),
  CatalogProductRef(barcode: '7622202848643', name: 'مندولين بسكويت مغطى بالكراميل و الشوكولاته 45جم'),
  CatalogProductRef(barcode: '7622202862250', name: 'كادبوري ديرى ميلك بالفستق 102جم'),
  CatalogProductRef(barcode: '7622202862717', name: 'كادبوري ديرى ميلك مينى بالفستق 145جم'),
  CatalogProductRef(barcode: '7622202898921', name: 'بسكويت أوريو دوم 52.5جم'),
  CatalogProductRef(barcode: '5000159609814', name: 'سيليبريشن شيرينج باج مشكل 340جم'),
  CatalogProductRef(barcode: '5000159609746', name: 'سيليبريشن شير باج مشكل 163جم'),
  CatalogProductRef(barcode: '5000159608510', name: 'سليبرشنز تشكيلة من الشوكولاتة 550g'),
  CatalogProductRef(barcode: '5000159503983', name: 'ام اند ام شوكو تريت باج 82جم'),
  CatalogProductRef(barcode: '5000159504355', name: 'أم آند أمز سوداني 82 جم'),
  CatalogProductRef(barcode: '5000159471725', name: 'ام اند امز شيكولاتة 150جم'),
  CatalogProductRef(barcode: '5000159454346', name: 'ام اند امز فول سودانى مغطى بشيكولاتة بالحليب 150جم'),
  CatalogProductRef(barcode: '6223013849723', name: 'توداى كيك سوفليه بصوص الشكولاتة مغطى بالشكولاتة 1ق'),
  CatalogProductRef(barcode: '6223013849716', name: 'توداى كيك سوفليه بصوص الكرز مغطى شكولاتة بيضاء 1ق'),
  CatalogProductRef(barcode: '6223018631194', name: 'توداى كيك سوفليه بصوص الليمون 1ق'),
  CatalogProductRef(barcode: '6223005614209', name: 'توفيكس اكليرز توفى محشوة بطعم الكاكاو 200جم'),
  CatalogProductRef(barcode: '6223005613035', name: 'توفيكس توفى محشو بطعم الفاكهة 200جم'),
  CatalogProductRef(barcode: '6223013847095', name: 'ايبون بونبوني 280جرام'),
  CatalogProductRef(barcode: '6223005616661', name: 'توفيكس ساور 200جم'),
  CatalogProductRef(barcode: '6223013849471', name: 'ايبون كوفي 280جم'),
  CatalogProductRef(barcode: '6222024104876', name: 'مكفيتيز دايجستيف مينيز 16 ق'),
  CatalogProductRef(barcode: '6222024104937', name: 'مكفيتيز شوفان ذهبى مينيز16 ق'),
  CatalogProductRef(barcode: '6222024104906', name: 'مكفيتيز مينيز لايت 16 ق'),
  CatalogProductRef(barcode: '6222024106733', name: 'مكفيتيز شوفان مينيز بنكهة القرفة والتفاح مع قطع الزبيب 12ق'),
  CatalogProductRef(barcode: '6222024106764', name: 'مكفيتيز شوفان مينيز بنكهةالشوكولا و قطع الفول السودانى12ق'),
  CatalogProductRef(barcode: '6222024106610', name: 'جوي تشيز كيك بالتوت 6ق'),
  CatalogProductRef(barcode: '6222024106672', name: 'جوي فادج البندق 6ق'),
  CatalogProductRef(barcode: '6222024106702', name: 'جوي بكريمة جوز الهند  6ق'),
  CatalogProductRef(barcode: '6222024108072', name: 'مكفيتيز شوفان ذهبى مينيز9 ق'),
  CatalogProductRef(barcode: '6222024107754', name: 'مكفيتز هالى 3 ق'),
  CatalogProductRef(barcode: '6294017140307', name: 'كيت كات شانكي لوديد شوك براوني 160جم'),
  CatalogProductRef(barcode: '6294017140277', name: 'كيت كات شانكي لوديد كراميل صنداي 160جم'),
  CatalogProductRef(barcode: '6294017143407', name: 'كيت كات شيكولاتة شانكى فراولة 41جم'),
  CatalogProductRef(barcode: '6294017143377', name: 'كيت كات شيكولاتة شانكى مانجو 41جم'),
  CatalogProductRef(barcode: '6294017120705', name: 'كيت كات شيكولاته 4 صوبع *4 شرنك'),
  CatalogProductRef(barcode: '6294017135051', name: 'كيت كات مينتشرز 94.5 جم'),
  CatalogProductRef(barcode: '8000500037874', name: 'فريرو روشيه شيكولاته بالبندق 200 جم t16'),
  CatalogProductRef(barcode: '8000500192801', name: 'فريرو روشيه شيكولاته 8ق 100جم'),
  CatalogProductRef(barcode: '8000500009673', name: 'فيريرو روشية شيكولاته 300 جم'),
  CatalogProductRef(barcode: '8000500247150', name: 'فريروروشيه كولكشن 15ق'),
];

const _toffixSour = '6223005616661';
const _joyBarcodes = ['6222024106610', '6222024106672', '6222024106702'];

ExtractedProductItem _line(String name, double price) =>
    ExtractedProductItem(name: name, price: price, quantity: 1, isTargetCompany: true, barcode: '');

PromotionalRuleItem _rule(List<CatalogProductRef> items, double minSpend) => PromotionalRuleItem.fromMap({
      'id': 'rule_1',
      'ruleTitle': 'اشتري ب $minSpend من منتجات قسم الحلويات',
      'triggerProduct': 'منتجات قسم الحلويات',
      'conditionType': 'by_spend',
      'minSpend': minSpend,
      'minQuantity': 1,
      'selectedBarcodes': [for (final i in items) i.barcode],
      'selectedProductNames': [for (final i in items) i.name],
      'matchBrandWords': false,
      'rewardType': 'voucher',
      'rewardValue': '1',
      'rewardAmount': 1,
    });

bool _eligible(List<ExtractedProductItem> lines, List<PromotionalRuleItem> rules) =>
    PromotionalRuleMatcher.matchAllWithMultipliers(
      extractedProducts: lines,
      promotionalRules: rules,
      allowCampaignMultipliers: false,
      capSpendToAiTotal: false,
      spendLadderMode: 'exclusive',
    ).isNotEmpty;

List<String> _found(String line) => CatalogBarcodeFill.candidates(line, _campaign);

void main() {
  group('TAG-153 the two lines of receipt 263/6/25', () {
    test('two swapped letters and a number without its unit', () {
      expect(_found('توفكيس ساور 200'), [_toffixSour]);
    });

    test('brand and a common word before the product name', () {
      expect(_found('مكفتيز بسكويت جوي'), [..._joyBarcodes]..sort());
    });

    test('the lines that already counted keep their products', () {
      expect(_found('ام اند ام شوكو تر'), ['5000159503983']);
      expect(_found('كيت كات شيكولاتة'), isNotEmpty);
    });
  });

  group('TAG-153 rule ج: typos in long words and bare numbers', () {
    test('a swap of two neighbouring letters in a word of 5 letters or more', () {
      expect(CatalogBarcodeFill.typoApart('توفكيس', 'توفيكس'), isTrue);
      expect(CatalogBarcodeFill.nameMatches('توفكيس ساور', 'توفيكس ساور 200جم'), isTrue);
    });

    test('short words never swap or slip two letters (جوي / جوز / جيو)', () {
      expect(CatalogBarcodeFill.typoApart('جيو', 'جوي'), isFalse);
      expect(CatalogBarcodeFill.typoApart('جوز', 'جوي'), isFalse);
      expect(CatalogBarcodeFill.typoApart('ساور', 'سوار'), isFalse, reason: '4 letters: below kTypoMinLength');
      expect(CatalogBarcodeFill.typoApart('المحلة', 'الحملة'), isFalse, reason: 'the article does not count: 4 letters each');
      expect(CatalogBarcodeFill.typoApart('الشوكولاته', 'شوكولاته'), isTrue, reason: 'only the article differs');
      expect(CatalogBarcodeFill.typoApart('الفرع', 'فرع'), isFalse);
      expect(CatalogBarcodeFill.nameMatches('جيو فادج البندق', 'جوي فادج البندق 6ق'), isFalse);
    });

    test('two letters off only in a word of 8 letters or more', () {
      expect(CatalogBarcodeFill.typoApart('سيليبريشن', 'سيليبرشنز'), isTrue);
      // 7 letters: one slip only.
      expect(CatalogBarcodeFill.typoApart('شيكولاته', 'شوكلاته'), isFalse);
    });

    test('still one slipped word per line', () {
      expect(CatalogBarcodeFill.nameMatches('توفكيس سوافر 200', 'توفيكس ساور 200جم'), isFalse);
    });

    test('a number without its unit, never another number', () {
      expect(CatalogBarcodeFill.nameMatches('ايبون بونبوني 280', 'ايبون بونبوني 280جرام'), isTrue);
      expect(CatalogBarcodeFill.nameMatches('ايبون كوفي 280 جم', 'ايبون كوفي 280جم'), isTrue);
      expect(CatalogBarcodeFill.nameMatches('سي دي ام شوكولاته لوز ١٦٠جم', 'سي دي ام شوكولاته لوز 160جم'), isTrue);
      for (final n in ['250', '28', '2800', '2000', '20']) {
        expect(CatalogBarcodeFill.nameMatches('ايبون بونبوني $n', 'ايبون بونبوني 280جرام'), isFalse, reason: n);
        expect(CatalogBarcodeFill.nameMatches('توفكيس ساور $n', 'توفيكس ساور 200جم'), isFalse, reason: n);
      }
      // A count is not a unit: «6ق» stays «6ق».
      expect(CatalogBarcodeFill.nameMatches('جوي فادج البندق 6', 'جوي فادج البندق 6ق'), isFalse);
      // A price «170 ج.م» is not a weight.
      expect(CatalogBarcodeFill.nameMatches('170 ج.م', 'زبادي المراعي 170 جم'), isFalse);
    });
  });

  group('TAG-153 rule د: extra brand / common words leading the line', () {
    test('needs the whole catalog (only through candidates)', () {
      expect(CatalogBarcodeFill.nameMatches('مكفتيز بسكويت جوي', 'جوي فادج البندق 6ق'), isFalse);
      final v = CatalogVocabulary.of(_campaign.map((c) => c.name));
      expect(v.common, contains('بسكويت'));
      expect(v.brands, contains('مكفيتيز'));
      expect(v.common, isNot(contains('جوي')));
      expect(CatalogBarcodeFill.nameMatches('مكفتيز بسكويت جوي', 'جوي فادج البندق 6ق', vocabulary: v), isTrue);
    });

    test('a one-word rest only when the till cut the line', () {
      // 10 characters: nothing was cut, so «جوي» alone is too little.
      expect(_found('بسكويت جوي'), isEmpty);
      expect(_found('مكفيتيز جوي'), isEmpty);
    });

    test('a longer rest is matched by the usual rules', () {
      expect(_found('مكفيتيز بسكويت جوي فادج'), ['6222024106672']);
      expect(_found('مكفيتيز جوي تشيز كيك'), ['6222024106610']);
    });

    test('the rest must start with the product\'s own first word', () {
      expect(_found('مكفتيز بسكويت جوز'), isEmpty);
      expect(_found('مكفتيز بسكويت فادج البندق'), isEmpty);
    });

    test('a brand that is not in the catalog is never dropped', () {
      expect(_found('بيمبو بسكويت جوي فادج'), isEmpty);
      expect(_found('ليكسوس بسكويت جوي'), isEmpty);
    });

    test('a word in the middle or at the end (flavour, size) is never dropped', () {
      final only = [
        const CatalogProductRef(barcode: '7622202228360', name: 'سي دي ام شوكولاته ساده 160جم'),
        const CatalogProductRef(barcode: '6222024106672', name: 'جوي فادج البندق 6ق'),
      ];
      expect(CatalogBarcodeFill.candidates('سي دي ام شوكولاته بندق 160', only), isEmpty);
      expect(CatalogBarcodeFill.candidates('جوي فادج كراميل', only), isEmpty);
    });

    test('a common word cannot be the product\'s own word', () {
      expect(_found('مكفيتيز بسكويت شوكولاته'), isEmpty);
    });
  });

  group('TAG-153 receipt 263/6/25 counts after the fill', () {
    final rules = [_rule(_campaign, 350)];
    final lines = [
      _line('ام اند ام شوكو تر', 97),
      _line('سي دي ام شوكولاتة', 150),
      _line('مكفتيز بسكويت جوي', 47.5),
      _line('كيت كات شيكولاتة', 38.5),
      _line('توفكيس ساور 200', 45),
    ];

    test('without the two lines it is 285.5 and rejected', () async {
      final partial = [lines[0], lines[1], lines[3]];
      final filled = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: partial,
        catalog: _campaign,
        rules: rules,
      );
      expect(_eligible(filled, rules), isFalse);
    });

    test('with the fill all five lines count (378)', () async {
      final filled = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: lines,
        catalog: _campaign,
        rules: rules,
      );
      expect(filled[2].barcode, _joyBarcodes.first, reason: 'smallest barcode of the three, same rule');
      expect(filled[4].barcode, _toffixSour);
      expect(filled[2].name, 'مكفتيز بسكويت جوي', reason: 'the name is never changed');
      expect(filled.every((l) => l.barcode.isNotEmpty), isTrue);
      expect(_eligible(filled, rules), isTrue);
    });
  });
}
