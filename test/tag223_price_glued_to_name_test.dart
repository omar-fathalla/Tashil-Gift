// TAG-223 (AIR-106), «مهرجان السعاده», 27/12/2026. The reading copied the
// till's price column to the end of the name («سنيكرز منتشيرز 15225»), or put
// it in the barcode without its «.00», so the line named no product (receipt
// 58/4/247, refused twice while it qualified). The price only tells which
// digits are not the name; it never chooses the product.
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
  Future<String> barcodeOf(String name, double price, double printed, {String barcode = ''}) async =>
      (await _fill(_line(name, barcode, price, printed))).barcode;

  const snickers = '5000159558914';
  const kitkat = '6294017135051';
  const plainPesty = '6223016470672';

  test('58/4/247: size and price glued to the name', () async {
    expect(await barcodeOf('سنيكرز منتشيرز 15225', 125, 225), snickers);
    expect(await barcodeOf('سنيكرز منتشيرز 15225.00', 125, 225), snickers);
    expect(await barcodeOf('سنيكرز منتشيرز ١٥٢٢٥', 125, 225), snickers);
    expect(await barcodeOf('كيت كات مينتشرز 9160', 115, 160), kitkat);
    expect(await barcodeOf('كيت كات منتشيرز 9160', 115, 160), kitkat);
  });

  test('58/4/247 and 365/5/248: the first digit of the price only', () async {
    expect(await barcodeOf('سنيكرز منتشيرز 152', 125, 225), snickers);
    // The 3 does not start 225.
    expect(await barcodeOf('سنيكرز منتشيرز 153', 125, 225), '');
  });

  test('a name that fills the till width: the number after it is the price', () async {
    expect(await barcodeOf('بيستى بسكويت سادة 55.00', 45, 55), plainPesty);
    // 82/5/247: also one letter too many in the brand.
    expect(await barcodeOf('بيمستى بسكويت سادة 55.00', 45, 55), plainPesty);
    expect(await barcodeOf('سي دي ام شوكولاتة 199.00', 110, 199), isNotEmpty);
    expect(await barcodeOf('اوريو بسكويت شوكو 105.00', 80, 105), isNotEmpty);
    expect(await barcodeOf('اوريو بسكويت شوكو 120', 80, 120), isNotEmpty);
    // 82/5/247: the price of the line itself was misread.
    expect(await barcodeOf('ابو عوف معمول تمر 100.00', 0, 50), isNotEmpty);
  });

  test('the name stays as read', () async {
    final line = await _fill(_line('سنيكرز منتشيرز 15225', '', 125, 225));
    expect(line.name, 'سنيكرز منتشيرز 15225');
    expect(line.barcodeRead, '');
    expect(line.price, 125);
  });

  test('315/3/248: the barcode without its decimals', () async {
    final line = await _fill(_line('سنيكرز منتشيرز', '15225', 125, 225));
    expect(line.barcode, snickers);
    expect(line.barcodeRead, '15225');
    expect(_line('سنيكرز منتشيرز', '15225', 125, 225.5).sizeGluedToPrice, isNull);
    expect(_line('سنيكرز منتشيرز', '225', 125, 225).sizeGluedToPrice, isNull);
  });

  test('a real short barcode of the catalog is kept', () async {
    const code = '15225';
    final line = _line('سنيكرز منتشيرز', code, 125, 225);
    final out = await PromotionalRuleMatcher.fillMissingBarcodes(
      products: [line],
      rules: [_rule],
      catalog: const [..._catalog, CatalogProductRef(name: 'صنف بكود قصير', barcode: code)],
    );
    expect(out.single.barcode, code);
  });

  test('TAG-214: the 120 g bag never becomes the listed 156 g one', () async {
    for (final (name, printed) in [
      ('بابلى شوكولاتة 12', 110.0),
      ('بابلى شوكولاتة 12', 200.0),
      ('بابلى شوكولاتة 121', 110.0),
      ('بابلى شوكولاتة 120', 120.0),
      ('بابلى شوكولاتة 120.00', 120.0),
      ('بابلى شوكولاتة 110.00', 110.0),
      ('بابلى شوكولاتة 12110', 110.0),
      ('بابلى شوكولاتة 12110.00', 110.0),
      ('بابلى شوكولاتة 12200', 200.0),
    ]) {
      expect(await barcodeOf(name, printed, printed), '', reason: '$name @ $printed');
    }
  });

  test('a whole number is the price only when the price has no piastres', () {
    expect(_line('اوريو بسكويت شوكو 120', '', 120.5, 120.5).nameWithoutPrice, isNull);
    expect(_line('اوريو بسكويت شوكو 2.25', '', 80, 120).nameWithoutPrice, isNull);
    expect(_line('سنيكرز منتشيرز 150جم', '', 125, 225).nameWithoutPrice, isNull);
    expect(_line('سنيكرز منتشيرز', '', 125, 225).nameWithoutPrice, isNull);
    expect(_line('15225', '', 125, 225).nameWithoutPrice, isNull);
  });

  test('a name that starts with another word is not the product', () async {
    // Chocolate bars, not the listed «بسكويت كادبورى فينجرز شوكولاتة».
    expect(await barcodeOf('كادبوري شوكولاته 148', 148, 148), '');
    expect(await barcodeOf('كادبوري شوكولاته 148.00', 148, 148), '');
    expect(await barcodeOf('شيكولاته كادبوري 90.00', 54, 90), '');
    expect(await barcodeOf('بسكويت كادبوري في 90.00', 65, 90), isNotEmpty);
  });

  test('a number below the price paid is not the price', () {
    expect(_line('الضحى ارز مصرى ك 5.00', '', 175, 175).nameWithoutPrice, isNull);
  });

  test('the price never chooses the product', () async {
    for (final price in [60.0, 125.0, 990.0]) {
      final whole = price.toStringAsFixed(0);
      expect(await barcodeOf('سنيكرز منتشيرز 15$whole', price, price), snickers);
    }
  });

  test('the server gets the line as read, then without the price', () {
    expect(
      ServerReceiptCatalog.linesOf([
        _line('سنيكرز منتشيرز 15225', '', 125, 225),
        _line('كيت كات مينتشرز', '9160', 115, 160),
      ]),
      [
        {'name': 'سنيكرز منتشيرز 15225', 'barcode': ''},
        {'name': 'كيت كات مينتشرز', 'barcode': '9160'},
        {'name': 'سنيكرز منتشيرز', 'barcode': ''},
        {'name': 'كيت كات مينتشرز', 'barcode': ''},
      ],
    );
  });
}
