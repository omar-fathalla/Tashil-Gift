// TAG-212 (AIR-105), «مهرجان السعاده», 26/12/2026. The till cuts the size off
// the name and glues it to the price («كيت كات مينتشرز 9» + 160.00), and the
// reading put 9160.00 in the barcode, so the line was never matched by its
// name (receipt 183/3/232, refused at 240 instead of 355). The size has to
// count: without it «بابلى شوكولاتة 12» (120 g, not in the
// campaign, receipt 193/1/212) names the listed 156 g bag.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/core/services/server_receipt_catalog.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _catalog = [
  CatalogProductRef(name: 'مكفتيزبسكويت مينى قرفة و التفاح وقطع زبيب45جم', barcode: '6222024106733'),
  CatalogProductRef(name: 'ويكس ميكس بسكويت ويفر بكريمة الفراولة 30جم', barcode: '6223016470153'),
  CatalogProductRef(name: 'كيت كات مينتشرز 94.5 جم', barcode: '6294017135051'),
  CatalogProductRef(name: 'ابو عوف معمول تمر شيكولاته 1ق', barcode: '6223006311473'),
  CatalogProductRef(name: 'سيليبريشن شير باج مشكل 163جم', barcode: '5000159609746'),
  CatalogProductRef(name: 'كورونا شوكولاتة دارك بالقهوة بدون لبن 1ق 27جم', barcode: '6221073000498'),
  CatalogProductRef(name: 'توداى كيك سوفليه بصوص الليمون 1ق', barcode: '6223018631194'),
  CatalogProductRef(name: 'بسكويت بوريو 10ق (50جرام) - حجم جديد', barcode: '7622202340642'),
  CatalogProductRef(name: 'ببيمبو سكويت شوفان توت مشكل 1ق', barcode: '6221073000146'),
  CatalogProductRef(name: 'ابو عوف معمول فراولة 20جم', barcode: '6223011437243'),
  CatalogProductRef(name: 'اوريو بسكويت شوكولاته 8 ق+2مجانا 80 جم', barcode: '7622202831805'),
  CatalogProductRef(name: 'توينكز شكولاتة سوبر 10ج', barcode: '6223000557013'),
  CatalogProductRef(name: 'بينسون مارشيميلو صوابع فانيليا 50 جم', barcode: '6223006319530'),
  CatalogProductRef(name: 'كورونا شوكولاتة اكسترا ميلك قطعه واحده', barcode: '6221073010442'),
  CatalogProductRef(name: 'مكفتيز مينى بسكويت قمح 60جم', barcode: '6222024104876'),
  CatalogProductRef(name: 'كيت كات شيكولاتة شانكى مانجو 41جم', barcode: '6294017143377'),
  CatalogProductRef(name: 'ايبون بونبوني 280جرام', barcode: '6223013847095'),
  CatalogProductRef(name: 'مكفتيز بسكويت جوي فادج البندق6ق', barcode: '6222024106672'),
  CatalogProductRef(name: 'توفيكس اكليرز توفى محشوة بطعم الكاكاو 200جم', barcode: '6223005614209'),
  CatalogProductRef(name: 'كورونا شيكولاته بالكرسبي قطعة واحدة', barcode: '6221073010343'),
  CatalogProductRef(name: 'ام اند امز شيكولاتة 150جم', barcode: '5000159471725'),
  CatalogProductRef(name: 'كيت كات شيكولاته 4 صوبع *4 شرنك', barcode: '6294017120705'),
  CatalogProductRef(name: 'كورونا شيكولاتة ميلك قطعة واحدة', barcode: '6221073011241'),
  CatalogProductRef(name: 'بيمبو بسكويت شوفان 1ق', barcode: '6221073008029'),
  CatalogProductRef(name: 'فرسكا ميني شوكو بار شير باك 21ق', barcode: '6223000557815'),
  CatalogProductRef(name: 'هوهوز كينج غير مغطى شوكولاته', barcode: '6223000556498'),
  CatalogProductRef(name: 'تودو بومب كيك شيكولاتة محشو كريمة الفانيليا 1ق', barcode: '6223000494875'),
  CatalogProductRef(name: 'اونيرو كوكيز 2 قطعة - شوكولاتة', barcode: '6223000559932'),
  CatalogProductRef(name: 'اوريو بسكويت بطعم الشوكولاتة 8+2 قطع 80 جم', barcode: '7622202831690'),
  CatalogProductRef(name: 'ابو عوف معمول تمر ساده 1ق', barcode: '6223006311459'),
  CatalogProductRef(name: 'بينسون مارشيميلو فراولة 60 جرام', barcode: '6223006319509'),
  CatalogProductRef(name: 'مكفتيز مينى بسكويت الشوفان 60جم', barcode: '6222024104937'),
  CatalogProductRef(name: 'سي دي ام شوكولاته لوز 160جم', barcode: '7622202228322'),
  CatalogProductRef(name: 'بيمبو بسكويت لارج نباتي 1ق', barcode: '6221073000085'),
  CatalogProductRef(name: 'سي دي ام شوكولاته ساده 160جم', barcode: '7622202228360'),
  CatalogProductRef(name: 'سي دي ام شوكولاتة اكياس ميني بندق 156جم- حجم جديد', barcode: '7622202296116'),
  CatalogProductRef(name: 'سي دي ام شوكولاتة اكياس ميني سادة 156جم- حجم جديد', barcode: '7622202296499'),
  CatalogProductRef(name: 'مكفتيز بسكويت جوي بارفيه بجوز الهند 6 ق', barcode: '6222024106702'),
  CatalogProductRef(name: 'ويكس ميكس بسكويت ويفر بكريمة الشوكولاتة 30جم', barcode: '6223016470115'),
  CatalogProductRef(name: 'كورونا شيكولاتة لايت قطعة واحدة', barcode: '6221073011340'),
  CatalogProductRef(name: 'ابو عوف بسكويت محشو تمر 4ق', barcode: '6223001690283'),
  CatalogProductRef(name: 'بيستى بسكويت سادة 9ق', barcode: '6223016470672'),
  CatalogProductRef(name: 'ابو عوف معمول تمر شيكولاته بيضاء 1ق', barcode: '6223006311480'),
  CatalogProductRef(name: 'سي دي ام شوكولاته بندق 160جم', barcode: '7622202229619'),
  CatalogProductRef(name: 'بيمبو بسكويت شوفان كلاسيك استيفيا 1ق', barcode: '6221073008111'),
  CatalogProductRef(name: 'توداى كيك سوفليه بصوص الشكولاتة مغطى بالشكولاتة 1ق', barcode: '6223013849723'),
  CatalogProductRef(name: 'سليبرشنز تشكيلة من الشوكولاتة 550g', barcode: '5000159608510'),
  CatalogProductRef(name: 'بينسون مارشيميلو مانجو 60 جرام', barcode: '6223006319523'),
  CatalogProductRef(name: 'فريسكا سكويرويفر مغطي بالشوكولاتة وكريمة كاكاو1ق', barcode: '6223000558508'),
  CatalogProductRef(name: 'توداى كيك سوفليه بصوص الكرز مغطى شكولاتة بيضاء 1ق', barcode: '6223013849716'),
  CatalogProductRef(name: 'سي دي ام شوكولاتة اكياس فليك 145جم- حجم جديد', barcode: '7622202296550'),
  CatalogProductRef(name: 'بسكويت كادبورى فينجرز كراميل 120جم', barcode: '7622202853173'),
  CatalogProductRef(name: 'كورونا شيكولاتة دارك قطعة واحدة', barcode: '6221073011371'),
  CatalogProductRef(name: 'فريسكا شوكو بار ويفر مغطى ومحشو بكريمة شوكولاتة 2ق', barcode: '6223000558317'),
  CatalogProductRef(name: 'كيت كات شيكولاتة شانكى فراولة 41جم', barcode: '6294017143407'),
  CatalogProductRef(name: 'فريروروشيه كولكشن', barcode: '8000500247150'),
  CatalogProductRef(name: 'ام اند ام شوكو تريت باج 82جم', barcode: '5000159503983'),
  CatalogProductRef(name: 'بسكويت كادبورى فينجرز شوكولاتة 124جم', barcode: '7622202853142'),
  CatalogProductRef(name: 'مكفتيز مينى لايت بسكويت القمح الخفيف 60جم', barcode: '6222024104906'),
  CatalogProductRef(name: 'فريرو روشيه شيكولاته 8ق 100جم', barcode: '8000500192801'),
  CatalogProductRef(name: 'مكفتيزبسكويت مينى شيكولاتة وزبدة فول سودانى45جم', barcode: '6222024106764'),
  CatalogProductRef(name: 'أم آند أمز سوداني 82 جم', barcode: '5000159504355'),
  CatalogProductRef(name: 'سي دي ام شوكولاتة اكياس بابلى 156جم', barcode: '7622202296147'),
  CatalogProductRef(name: 'ام اند امز فول سودانى مغطى بشيكولاتة بالحليب 150جم', barcode: '5000159454346'),
  CatalogProductRef(name: 'مكفتيز بسكويت جوي تشيز كيك بالتوت 6ق', barcode: '6222024106610'),
  CatalogProductRef(name: 'ابو عوف معمول تمر قرفه 1ق', barcode: '6223006311466'),
  CatalogProductRef(name: 'بيمبو بسكويت شوفان زبيب استيفيا 1ق', barcode: '6221073008142'),
  CatalogProductRef(name: 'فريرو روشيه شيكولاته بالبندق 200 جم t16', barcode: '8000500037874'),
  CatalogProductRef(name: 'سيليبريشن شيرينج باج مشكل 340جم', barcode: '5000159609814'),
  CatalogProductRef(name: 'اونيرو كوكيز 2 قطعة - فانيليا', barcode: '6223000559963'),
  CatalogProductRef(name: 'ويكس ميكس بسكويت ويفر بكريمة الفانيليا 30جم', barcode: '6223016470139'),
  CatalogProductRef(name: 'سي دي ام شوكولاتة اكياس اوريو 145جم- حجم جديد', barcode: '7622202296529'),
  CatalogProductRef(name: 'توفيكس توفى محشو بطعم الفاكهة 200جم', barcode: '6223005613035'),
  CatalogProductRef(name: 'بينسون مارشيميلو بطيخ 60 جرام', barcode: '6223006319516'),
  CatalogProductRef(name: 'فيريرو روشية شيكولاته 300 جم', barcode: '8000500009673'),
  CatalogProductRef(name: 'مكفيتيز شوفان ذهبى مينيز9 ق', barcode: '6222024108072'),
  CatalogProductRef(name: 'باونتى منتشيرز شيكولاتة 150جم', barcode: '5000159557429'),
  CatalogProductRef(name: 'مارس مينتشرز 150جم', barcode: '5000159558556'),
  CatalogProductRef(name: 'سنيكرز منتشيرز 150جم', barcode: '5000159558914'),
  CatalogProductRef(name: 'تويكس مينى منتشيرز شيكولاتة 150جم', barcode: '5000159559409'),
  CatalogProductRef(name: 'جلاكسي شيكولاتة بالحليب 56جم', barcode: '6221134005394'),
  CatalogProductRef(name: 'جلاكسى شوكولاتة مينى بالحليب 162.5جم', barcode: '6294001832591'),
  CatalogProductRef(name: 'جلاكسى شوكولاتة مينى بالبندق 162.5جم', barcode: '6294001832638'),
  CatalogProductRef(name: 'تويكس مينيز 180جم', barcode: '6221134030884'),
  CatalogProductRef(name: 'جلاكسى مينى كراميل 11 ق', barcode: '6221134014860'),
  CatalogProductRef(name: 'جلاكسي فلوتس شيكولاتة 22.5جم', barcode: '6221134000108'),
  CatalogProductRef(name: 'ابو عوف معمول تمر فراوله', barcode: '6223011437236'),
  CatalogProductRef(name: 'ابو عوف بروتين بار شيكولاته 70 جم', barcode: '6223006312388'),
  CatalogProductRef(name: 'ابو عوف بروتين بار بندق 70 جم', barcode: '6223006315389'),
  CatalogProductRef(name: 'ابو عوف بروتين بار موز و كاجو 70 جم', barcode: '6223006315358'),
  CatalogProductRef(name: 'جلاكسى مينيشرز 117 جم', barcode: '6221134012279'),
];

final _rule = PromotionalRuleItem(
  id: 'rule_2',
  ruleTitle: 'اشتري ب 350',
  triggerProduct: 'أصناف',
  conditionType: 'by_spend',
  minSpend: 350,
  matchBrandWords: false,
  selectedProductNames: [for (final c in _catalog) c.name],
  selectedBarcodes: [for (final c in _catalog) c.barcode],
  rewardValue: 'هدية',
);

ExtractedProductItem _line(String name, String barcode, double price, double printed, {int quantity = 1}) =>
    ExtractedProductItem.fromJson({
      'name': name,
      'price': price,
      'originalPrice': printed,
      'discountAmount': printed - price,
      'quantity': quantity,
      'isTargetCompany': true,
      'isUnitNormalized': true,
      'barcode': barcode,
    });

Future<ExtractedProductItem> _fill(ExtractedProductItem line) async =>
    (await PromotionalRuleMatcher.fillMissingBarcodes(
      products: [line],
      rules: [_rule],
      catalog: _catalog,
    )).single;

void main() {
  test('183/3/232: the line is matched by its name and the size before the price', () async {
    final line = await _fill(_line('كيت كات مينتشرز', '9160.00', 115, 160));
    expect(line.barcode, '6294017135051');
    expect(line.barcodeRead, '9160.00');
    expect(line.name, 'كيت كات مينتشرز', reason: 'the name stays as read');
  });

  test('193/1/212: the 120 g bag is not the listed 156 g bag', () async {
    for (final name in ['با بلى شوكولاتة', 'بابلى شوكولاتة']) {
      final line = await _fill(_line(name, '12110.00', 110, 110, quantity: 7));
      expect(line.barcode, '12110.00', reason: name);
      expect(PromotionalRuleMatcher.listedItemMatch(line, _rule), isFalse, reason: name);
    }
  });

  test('31/8/268 (accepted): its three lines name their own products', () async {
    expect((await _fill(_line('مارس مينتشرز', '15225.00', 125, 225))).barcode, '5000159558556');
    expect((await _fill(_line('سنيكرز منتشيرز', '15225.00', 125, 225))).barcode, '5000159558914');
    expect((await _fill(_line('جلاكسى مينيتشرز', '11190.00', 110, 190))).barcode, '6221134012279');
  });

  test('167/2/241: a number that ends with another price is left alone', () async {
    final line = _line('اوريو بسكويت شوكولاته', '12110.00', 80, 120, quantity: 8);
    expect(line.sizeGluedToPrice, isNull);
    expect((await _fill(line)).barcode, '12110.00');
  });

  test('a real code is never taken for a price', () {
    for (final code in ['', '6294017135051', '2308663000008', '9160', '160', '9160.0']) {
      expect(_line('صنف', code, 160, 160).sizeGluedToPrice, isNull, reason: code);
    }
  });

  test('a price with no size before it: the line goes by its name', () async {
    final line = _line('تويكس مينيز 180جم', '222.00', 120, 222);
    expect(line.sizeGluedToPrice, '');
    expect((await _fill(line)).barcode, '6221134030884');
  });

  test('the size is the start of a number, never its decimals', () {
    expect(CatalogBarcodeFill.hasNumberStarting('9', 'كيت كات مينتشرز 94.5 جم'), isTrue);
    expect(CatalogBarcodeFill.hasNumberStarting('5', 'كيت كات مينتشرز 94.5 جم'), isFalse);
    expect(CatalogBarcodeFill.hasNumberStarting('12', 'بابلى ١٢٠جم'), isTrue);
  });

  test('the server looks the line up by its name', () {
    expect(ServerReceiptCatalog.linesOf([_line('كيت كات مينتشرز', '9160.00', 115, 160)]), [
      {'name': 'كيت كات مينتشرز', 'barcode': ''},
    ]);
    expect(ServerReceiptCatalog.linesOf([_line('كيت كات مينتشرز', '6294017135051', 115, 160)]).single['barcode'],
        '6294017135051');
  });
}
