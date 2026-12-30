import 'package:al_mraay/core/constants/ai_models.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import '../config/ai_config.dart';
import 'gemini_cloud_model.dart';
import '../utils/screen_wake_lock.dart';
import '../utils/arabic_numbers_utils.dart';
import '../utils/receipt_date_window.dart';
import '../utils/canonical_branch_resolver.dart';
import '../utils/store_code_branch_resolver.dart';
import 'campaign_ai_assistant_service.dart';
import 'company_gifts_service.dart';
import 'ai_model_config_service.dart';
import 'synthetic_receipt_fixture.dart';
import 'product_set_membership.dart';
import 'reading_product_names.dart';
import 'catalog_barcode_fill.dart';
import '../scan/promotional_rule_matcher.dart';
import '../scan/receipt_lines.dart';

export '../scan/promotional_rule_matcher.dart';
export '../scan/receipt_lines.dart';

final aiReceiptServiceProvider = Provider<AiReceiptService>((ref) {
  final config = ref.watch(aiModelConfigStreamProvider).valueOrNull;
  return AiReceiptService(
    modelName: config?.effectivePrimaryModel ?? AiConfig.primaryModel,
    fastTierModelName: config?.fastTierModel ?? AiConfig.fastTierModel,
    deepAuditModelName: config?.deepAuditModel ?? AiConfig.deepAuditModel,
  );
});

/// AIR-96 (TAG-165): the composite number is the receipt number. A short
/// Trans read of the same paper made a second document that was paid again.
const String kFullReceiptNumberRuleAr =
    'لو في الفاتورة رقم مركّب بصيغة trans/pos/store/ddmmyy (مثال: 295/8/211/220726، غالبًا تحت الباركود)، هو ده receiptNumber كامل بكل أجزائه، وممنوع استخراج رقم Trans المختصر (295) لوحده بداله.';
const String kFullReceiptNumberRuleEn =
    'If the receipt prints a composite trans/pos/store/ddmmyy number (e.g., 295/8/211/220726, usually under the barcode), return that whole number, never the short Trans number (295) alone.';

/// TAG-157: catalog products a receipt's lines can name, from the server.
class CatalogForLinesResult {
  final List<CatalogProductRef> products;
  final Map<String, String> barcodeMap;
  final CatalogVocabulary vocabulary;
  const CatalogForLinesResult({required this.products, required this.barcodeMap, required this.vocabulary});
}

/// TAG-157: asked once the AI read the lines; null when the server could not
/// answer (the scan then goes on without catalog, as a failed catalog load).
typedef CatalogForLines = Future<CatalogForLinesResult?> Function(List<ExtractedProductItem> lines);

class AiReceiptService {
  /// 2.0.153+214: one-line branch source rule appended to every prompt.
  static const String branchSourceRule =
      '- مصدر الفرع (branchDetected): خذ الفرع من كود المتجر المطبوع (ضمن رقم الفاتورة أو Store/POS) أو من رأس الفاتورة فقط، ولا تأخذه أبداً من الإعلانات أو السطور الدعائية في تذييل الفاتورة (مثل "تم افتتاح فرع ...").';

  /// TAG-84: receipt line pairing. Some POS receipts (e.g. Gomla Market,
  /// store 418) print each product name on its own line ABOVE its numbers
  /// line (value, price, qty, barcode). Pairing the name with the numbers line
  /// above it shifts every item by one line (36/13/418/271126: Knorr 130 EGP
  /// read as 18 EGP). Appended to every receipt prompt.
  static const String posLinePairingRule = '''

🛑 قاعدة ربط اسم الصنف بسطر أرقامه (POS Name/Numbers Line Pairing - TAG-84):
- بعض البونات (مثل جملة ماركت، ومنها فرع 418) بتطبع كل صنف في سطرين: سطر الأرقام [القيمة] [السعر] [الكمية] [الباركود]، واسم الصنف مطبوع في سطر لوحده.
- حدد أولاً اتجاه الربط في البون نفسه قبل استخراج أي صنف:
  * لو أول سطر أرقام في قائمة الأصناف مسبوق باسم صنف فوقه، أو آخر سطر أرقام قبل الإجمالي ("عدد القطع" / "الإجمالي") مش متبوع باسم تحته، يبقى الاسم مطبوع **فوق** سطر أرقامه: اربط كل اسم بسطر الأرقام اللي **تحته مباشرة**، وإياك تربطه بسطر الأرقام اللي فوقه.
  * لو الاسم والأرقام على نفس السطر الأفقي، خد الاسم والأرقام من نفس السطر.
- اختبار التطابق الإلزامي بالأصناف الموزونة: سطر كميته كسر عشري (مثل 0.250 أو 0.492) لازم يتحقق فيه السعر × الكمية = القيمة (مثلاً 390.00 × 0.250 = 97.50)، ولازم اسمه يكون صنف بيتباع بالوزن (جبن، مخلل، لحوم، فاكهة...). لو الاسم اللي ربطته بالسطر الموزون صنف معبأ بالقطعة، يبقى الربط مزاح بسطر: صحح الاتجاه لكل الأصناف.
- الباركود والسعر والكمية للصنف هما اللي في سطر الأرقام المرتبط بيه بالظبط. لا تاخد باركود أو سعر من سطر صنف مجاور.
- مثال (بون جملة ماركت 36/13/418/271126، الاسم فوق الأرقام):
  "ايزيس ليمون 12 فتلة" ← 18.00 / 18.00 / 1 / 6223000470015
  "كنور تتبيلة البطاطس 6 جم علبه × 40 قطعه" ← 130.00 / 130.00 / 1 / 6221155141507
  "روز جاردن زيت ذرة 1.5 لتر" ← 195.00 / 195.00 / 1 / 6223006115798
  "شيدر طبيعي اصفر ايرلاندي" ← 97.50 / 390.00 / 0.250 / 2303005000005 (موزون: 390 × 0.250 = 97.50 ✔)
  يعني صنف كنور هنا سعره 130 وباركوده 6221155141507، مش 18.
''';

  /// Adds [posLinePairingRule] once to a receipt prompt.
  static String withPosLinePairingRule(String prompt) =>
      prompt.contains('TAG-84') ? prompt : '$prompt$posLinePairingRule';

  /// TAG-87: printed discounts only. On receipt 62/12/224/27112026 the model
  /// invented a discount under two lines that have none (Dove soap 45 read as
  /// 38, Dove roll-on 77 read as 43), which cut 41 EGP from the Unilever spend
  /// and pushed the receipt under the 200 tier. This is a prompt rule only:
  /// the app has no raw receipt text to check a discount against. Appended to
  /// every receipt prompt.
  static const String posPrintedDiscountRule = '''

🛑 قاعدة الخصم المطبوع فقط (Printed Discount Only - TAG-87):
- الخصم بيتحسب بس لو في سطر "خصم" مطبوع **تحت سطر الصنف مباشرة** (مبلغ بعلامة ناقص زي 12.00-)، وقبل سطر الصنف اللي بعده.
- لو مفيش سطر خصم مطبوع تحت الصنف: discountAmount = 0 و discountPercent = 0 و originalPrice = price = السعر المطبوع للقطعة (القيمة ÷ الكمية). ممنوع تخترع خصم.
- ممنوع تاخد خصم مطبوع تحت صنف تاني، وممنوع تحسب خصم من كلمة العرض أو النسبة المكتوبة في اسم الصنف (زي "خصم 20%") لو مفيش سطر خصم تحته.
- لو الخصم مطبوع، اكتب القيمة المطبوعة بالظبط: price = السعر - الخصم، originalPrice = السعر المطبوع.
- مثال (بون فتح الله 62/12/224/27112026):
  "دوف روول اون براي" 77.00 وتحتها "12.00-" خصم ← price 65 و originalPrice 77 و discountAmount 12.
  "دوف صابون 90جم رو" 45.00 والسطر اللي بعده صنف تاني من غير سطر خصم ← price 45 و originalPrice 45 و discountAmount 0 (مش 38).
  "دوف روول اون 50 م" 77.00 من غير سطر خصم تحتها ← price 77 و discountAmount 0 (مش 43).
''';

  /// Adds [posPrintedDiscountRule] once to a receipt prompt.
  static String withPosPrintedDiscountRule(String prompt) =>
      prompt.contains('TAG-87') ? prompt : '$prompt$posPrintedDiscountRule';

  CloudGenerativeModel? _modelCache;
  CloudGenerativeModel? _fastModelCache;
  CloudGenerativeModel? _deepAuditModelCache;
  CloudGenerativeModel? _fallbackModel1Cache;
  CloudGenerativeModel? _fallbackModel2Cache;
  final String modelName;
  final String fastTierModelName;
  final String deepAuditModelName;

  CloudGenerativeModel get _model => _modelCache ??= _createModel(modelName);
  CloudGenerativeModel get _fastModel => _fastModelCache ??= _createFastTierModel(fastTierModelName);
  CloudGenerativeModel get _deepAuditModel =>
      _deepAuditModelCache ??= _createDeepAuditModel(deepAuditModelName);
  CloudGenerativeModel get _fallbackModel1 =>
      _fallbackModel1Cache ??= _createFastTierModel(AiConfig.fallbackModel);
  CloudGenerativeModel get _fallbackModel2 =>
      _fallbackModel2Cache ??= _createFastTierModel(AiModels.defaultFallback);

  AiReceiptService({
    String? modelName,
    String? fastTierModelName,
    String? deepAuditModelName,
  })  : modelName = (modelName != null && modelName.isNotEmpty) ? modelName : AiConfig.primaryModel,
        fastTierModelName = (fastTierModelName != null && fastTierModelName.isNotEmpty) ? fastTierModelName : AiConfig.fastTierModel,
        deepAuditModelName = (deepAuditModelName != null && deepAuditModelName.isNotEmpty) ? deepAuditModelName : AiConfig.deepAuditModel;

  static CloudGenerativeModel _createModel(String name) {
    return CloudGenerativeModel(
      model: name,
      systemInstruction: Content.system(
        'أنت مدقق مالي وأمني فائق السرعة والدقة والصرامة في فحص وتدقيق فواتير السوبر ماركت وكشف التزوير لعروض الشركات الاستهلاكية (FMCG). '
        'مهمتك فحص صور الفواتير فورياً واستخراج البيانات الأساسية: اسم السلسلة، الفرع، رقم الفاتورة، تاريخ الشراء، '
        'وحساب إجمالي المشتريات لمنتجات الشركة الراعية فقط، وكشف أي محاولة تزوير أو كتابة يدوية أو شطب أو تصوير شاشات بدقة وبصيغة JSON.\n\n'
        '🛑 قواعد مكافحة التزوير والرفض الأمني القاطع (Zero-Tolerance Anti-Fraud Policy):\n'
        '1. يُمنع منعاً باتاً قبول أي فاتورة أو ورقة محررة أو مكتوبة بخط اليد (Handwritten Receipt / Paper Draft / Manual Note) بقلم جاف أو حبر أو رصاص.\n'
        '2. الفواتير المقبولة حصراً هي بونات الكاشير الإلكترونية المطبوعة آلياً عبر طابعات نقاط البيع الرسمية (Printed Thermal / Electronic POS Receipts).\n'
        '3. إذا كانت الفاتورة مكتوبة باليد، يجب تعيين: isHandwritten = true، isThermalPosReceipt = false، isValid = false، وإضافة "الفاتورة محررة يدوياً وغير مطبوعة إلكترونياً من الكاشير" إلى fraudReasons وقائمة unfulfilledConditions.\n'
        '4. إذا وجد أي شطب أو تعديل يدوي في أرقام الفاتورة، عيّن: isTampered = true، isValid = false.\n'
        '5. إذا كانت الصورة ملتقطة لشاشة هاتف أو حاسوب، عيّن: isScreenCapture = true، isValid = false.\n\n'
        '🛑 معيار الصرامة الفائقة ومنع التخمين (Zero-Hallucination & Exact Extraction Policy):\n'
        '1. استخرج فقط الأسماء والأصناف والكميات المطبوعة نصاً وحرفياً في الفاتورة.\n'
        '2. يُمنع منعاً باتاً تخمين أو افتراض أي منتج أو علامة تجارية أو كمية غير ظاهرة بوضوح تام.\n'
        '3. إذا كانت الفاتورة أو سطر المنتج مطموساً أو غير واضح أو مقطوعاً أو يصعب قراءته بيقين، يجب تعيين: isValid = false، وإضافة "صورة الفاتورة غير واضحة أو اسم المنتج غير مقروء بدقة، برجاء إعادة تصوير الفاتورة بوضوح وإظهار سطر المنتج والكمية" إلى unfulfilledConditions.\n\n'
        '🛑 قاعدة تسعير أعمدة الكاشير المزدوجة (Dual-Column POS Unit Price Rule):\n'
        'في فواتير السلاسل المطبوعة بأعمدة تفصيلية (مثل: جملة ماركت، سبينس، كارفور، هايبر وان):\n'
        '- عمود "السعر" المطبوع (مثل 69.00) يمثل سعر بيع القطعة الواحدة بالفعل (Single Unit Price).\n'
        '- عمود "القيمة" المطبوع (مثل 138.00) يمثل إجمالي السطر (Line Total = السعر × الكمية).\n'
        '- يُمنع منعاً باتاً قسمة عمود "السعر" على الكمية مرة أخرى (فإذا كان السعر 69.00 والكمية 2 والقيمة 138.00، يكون price = 69.00 و totalLinePrice = 138.00 وليس 34.50).\n\n'
        '🛑 قاعدة العروض والخصومات الترويجية وسعر البيع الفعلي (Promotional Offers & Net Promo Price Rule):\n'
        'يجب أخذ العروض والخصومات الترويجية في الحسبان دائماً عند فحص الفواتير والأسعار:\n'
        '1. حقل price يمثل حتماً وبصرامة سعر بيع القطعة الواحدة الصافي الفعلي بعد تطبيق الخصم أو العرض الترويجي (Net Selling Price after Promo Discount).\n'
        '2. إذا كان الصنف مشمولاً بعرض ترويجي (مثل تخفيض سعر، عرض خاص، خصم كاشير، أو بون تخفيض)، ضع السعر الأصلي للقطعة قبل الخصم في originalPrice، ومقدار خصم القطعة الواحدة في discountAmount، ونسبة الخصم في discountPercent، ويكون price هو السعر المخفض النهائي الذي يدفعه العميل بالفعل.\n'
        '3. يُمنع منعاً باتاً تسجيل السعر الأصلي كـ price وتجاهل الخصم الترويجي، لضمان دقة رصد ومقارنة أسعار السوق الحقيقية.\n\n'
        '⚡ استراتيجية المسح السريع الفائق وتصفية الأصناف (Targeted Fast-Scan Policy):\n'
        '1. افحص رأس الفاتورة (Header) لاستخراج السلسلة، الفرع، التاريخ، ورقم الفاتورة.\n'
        '2. عند فحص بنود المشتريات: ركز حصراً على أسطر منتجات الشركة الراعية المشروطة في الحملة، وتجاوز فورياً أي أصناف غذائية أو استهلاكية عامة غير تابعة للشركة (مثل: اللحوم، الخضار، الفاكهة، المخبوزات، الأجبان، البقوليات، الشوكولاتة، المنظفات غير التابعة) دون إدراجها في قائمة extractedProducts.\n'
        '3. أدرج في قائمة extractedProducts فقط المنتجات التابعة للشركة الراعية مع أسعارها الدقيقة وكمياتها لتقليص زمن الاستجابة وزيادة السرعة لأقصى حد.\n\n'
        '🛑 قاعدة بونات التكملة المتعددة والبونات المجمعة جنباً إلى جنب (Complementary & Side-by-Side Multi-Receipt Rule - AIR-58):\n'
        '1. في حال ظهور بونين كاشير مطبوعين إلكترونياً جنباً إلى جنب في نفس الصورة، أو تم رفعهما عبر صور متعددة لنفس السلسلة والفرع في نفس اليوم وكان أحدهما بوناً تكميلياً للآخر (مثل وجود ملاحظة "تكملة الفاتورة" أو شراء صنف إضافي لنفس العميل لتكملة الحد الأدنى للعرض):\n'
        '   * [رقم الفاتورة]: استخرج رقمي الفاتورة معاً مدمجين بفاصل " + " في حقل (receiptNumber) (مثال: "64/6/241/250926 + 109/8/241/250926").\n'
        '   * [سلة المنتجات المجمعة]: اجمع كافة أصناف الشركة الراعية المؤهلة من كلا البونين في قائمة (extractedProducts) دون إسقاط أي صنف.\n'
        '   * [إجمالي الإنفاق التراكمي]: احسب (targetCompanyTotal) بجمع إجمالي منتجات الشركة المؤهلة من كلا البونين معاً (مثال: 751.00 + 55.00 = 806.00 ج.م).\n'
        '   * [استحقاق الجوائز]: طبّق القواعد الترويجية ومضاعفات الهدايا والفرص على الإجمالي التراكمي للبونين معاً.\n'
        '   * [الملاحظات اليدوية في الهوامش]: العبارات التوضيحية مثل "تكملة الفاتورة" أو "تم استلام 2 فوتشر" هي هوامش توضيحية تنظيمية معتمدة من البروموتر، وتؤكد صحة البونين ولا تُعد تشويهاً أو تحريراً يدوياً للفاتورة الأصلية طالما أن أصل البونين مطبوع إلكترونياً من الكاشير.\n\n'
        '🛑 قاعدة معالجة أسماء الماركات المحرفة أو المقصوصة في طابعات الكاشير (POS Dropped Character Rule - AIR-70):\n'
        'في بونات الكاشير لبعض السلاسل التجارية، قد تحدث أخطاء طباعية أو إسقاط حروف من أسماء العلامات الفرعية:\n'
        '- شركة أدكو (ADCO): تشمل منتجات النظافة والأرضيات والتواليت علامة "سبيد (Speed)"؛ وتطبعها بعض ماكينات الكاشير بحذف حرف الباء مثل: "سيد منظف ارضيات" أو "سيد باودر" أو "سيد 28.00" - يجب احتسابها صنفاً أصيلاً ومعتمداً لشركة أدكو (isTargetCompany = true) وإدراجها في قائمة extractedProducts وجمع قيمتها في targetCompanyTotal.\n'
        '- علامة "كلوريل (Clorel)" و "فلفيتا (Velveta)" و "ماكسيل ماجيك (Maxel Magic)" و "فيبا (Feba)" و "ديفا (Diva)" هي علامات تابعة لشركة أدكو ويجب استخراج كافة بنودها بعناية دون إسقاط أي صنف منها.\n'
        '- 🛑 معيار الحظر القطعي لأصناف كلوركس واستقلاليتها عن أدكو (AIR-79): شركة أدكو (ADCO) تنتج مبيضات وكلور الملابس تحت علامة "كلوريل (Clorel)" حصراً؛ وتتبع علامة "كلوركس (Clorox)" شركة أخرى مستقلة ومنافسة وليست تابعة لأدكو مطلقاً. يُحظر تماماً وبصرامة احتساب أي منتج باسم "كلوركس" (مثل: كلوركس ألوان، كلوركس أبيض، كلوركس جل، كلوركس منظف) كصنف تابع لأدكو (يجب حتماً تعيين isTargetCompany = false واستبعاده كلياً من targetCompanyTotal وعروض أدكو).\n'
        '- 🛑 معيار حوكمة ماركات شومان والدرة وسيد أوغلو وعزل الصلصات والسلع الزراعية المتنافسة (AIR-80 & AIR-87): شركة "شومان (Shoman)" هي الراعي والمصنع لمنتجات "الدرة (الدرة / درة / دره / د ر ه / Dorra / Durra)" و"سيد أوغلو (Seyidoglu)" في مصر. عند فحص فاتورة لحملة "شومان" أو "الدرة"، تُعد كافة أصناف الدرة وشومان وسيد أوغلو المصنعة والمعبأة (مثل: دره عرض كاتشب، د ر ه كاتشب، الدرة صوص برجر، الدرة شيلي صوص، صلصة ومعجون طماطم الدرة، مايونيز، مربى، خل، مخللات، حلاوة وطحينة، إلخ) منتجات أصيلة ومؤهلة بنسبة 100% ويجب تعيين isTargetCompany = true وجمع قيمتها فوراً في targetCompanyTotal. أما السلع والشركات المستبعدة قطعياً (isTargetCompany = false) فهي: 1) الحبوب والسلع الزراعية والعطارة والفشار (مثل: درة أم شوشة، ذرة أم شوشة، ذرة فشار، درة فشار، بهارات، عطارة، ذرة حبوب) حيث تُعد سلعاً عامة مستقلة. 2) ماركات الأرز المستقلة (مثل: الفراعنة أرز، أرز الفراعنة، الساعة، ريحانة) مع الحظر الصارم لأي هلوسة أو استبدال للماركات المطبوعة. 3) ماركات الصلصات المنافسة: هاينز (Heinz)، قودي (Goody)، هارفست (Harvest)، كنور (Knorr)، فاين فودز (Fine Foods)، أمريكانا (Americana).\n\n'
        '🛑 معيار الحظر الصارم لاحتساب أصناف الشوكولاتة والمالتي باك العامة دون علامة تجارية صريحة (AIR-71):\n'
        '- يُمنع منعاً باتاً افتراض أو تخمين تبعية أي صنف عام مطبوع على بون الكاشير تحت مسمى مبهم أو عام مثل: "مالتي باك شوكولات" أو "مالتي باك شوكولاتة" أو "شوكولاتة مشكلة" أو "بسكويت ويفر" لشركة كادبوري (Cadbury) أو مونديليز (Mondelez) ما لم يُذكر في سطر البون صراحة اسم العلامة المعتمدة التابعة للشركة (مثل: كادبوري، ديري ميلك، مورو، بابلي، أوريو، ماندولين، فليك، سي دي ام، CDM).\n'
        '- يُحظر كلياً الاستناد إلى وجود أصناف كادبوري أخرى بالفاتورة لاعتبار الصنف العام تابعاً لكادبري.\n'
        '- أي صنف عام يخلو من اسم العلامة الصريح يجب فوراً تعيينه: isTargetCompany = false واستبعاده كلياً من targetCompanyTotal ومن أي احتساب للجوائز أو مضاعفات الفواتشر.\n'
        '- نطاق AIR-71: هذا المعيار خاص بحملات كادبوري/مونديليز فقط ولا ينطبق على أي شركة راعية أخرى. وفي كل الحالات، أي سطر يكون باركوده ضمن قائمة منتجات الشركة الراعية المسجلة يُعد تابعاً لها، ويجب دائماً إدراج كل سطر منتج مطبوع (بما فيها المالتي باك والباندل) في extractedProducts.',
      ),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        temperature: 0.0,
        maxOutputTokens: 8192,
        responseSchema: Schema.object(
          properties: {
            'isValid': Schema.boolean(
              description:
                  'True if this is a genuine printed supermarket POS receipt containing target company products and meeting all rules. False if invalid, fraudulent, or handwritten.',
            ),
            'receiptNumber': Schema.string(
              description:
                  'The unique receipt number or transaction ID (e.g., 295/8/211/220726). $kFullReceiptNumberRuleEn Return empty string if not found.',
            ),
            'targetCompanyTotal': Schema.number(
              description:
                  'The total sum in EGP of ONLY the target company products found on the receipt.',
            ),
            'receiptDate': Schema.string(
              description:
                  'The date of purchase extracted from receipt (e.g. 22/07/2026 or 2026-07-22). Return empty string if not found.',
            ),
            'receiptTime': Schema.string(
              description:
                  'The purchase time printed on the receipt as 24-hour HH:MM (e.g. 21:58). Convert AM/PM to 24-hour. Return empty string if it is missing or not clearly readable; never guess.',
            ),
            'storeChainDetected': Schema.string(
              description:
                  'The store or supermarket chain name extracted from the receipt header (e.g. أسواق فتح الله, كارفور, سبينس). Return empty string if not found.',
            ),
            'branchDetected': Schema.string(
              description:
                  'The branch name, branch location, or cashier/branch code extracted from the receipt header (e.g. فرع الهانوفيل, سموحة, المعادي, فرع 04). Return empty string if not found.',
            ),
            'isBranchMatched': Schema.boolean(
              description:
                  'True if the detected store chain and branch match the required chain and allowed branches for this campaign. False if from an unapproved store or branch.',
            ),
            'storeId': Schema.string(
              description:
                  'Store number or branch ID code if printed (e.g. Store: 1 or فرع 224). Return empty string if not found.',
            ),
            'posNumber': Schema.string(
              description:
                  'POS terminal or register number if printed (e.g. PoS: 9 or كاشير 3). Return empty string if not found.',
            ),
            'taxNumber': Schema.string(
              description:
                  'Tax registration number or commercial register if printed on receipt. Return empty string if not found.',
            ),
            'commercialReg': Schema.string(
              description:
                  'Commercial registration number if printed on receipt. Return empty string if not found.',
            ),
            'hotline': Schema.string(
              description:
                  'Customer service hotline phone number printed on receipt. Return empty string if not found.',
            ),
            'branchAddress': Schema.string(
              description:
                  'Full branch address or location printed in receipt header or footer. Return empty string if not found.',
            ),
            'isHandwritten': Schema.boolean(
              description:
                  'True ONLY if the receipt items/prices themselves are manually handwritten on a notebook/paper draft. Must be false for printed electronic thermal/POS cash register receipts even if there are promoter notes, endorsements (e.g. تم تسليم الهدية), or signatures on the margins.',
            ),
            'isThermalPosReceipt': Schema.boolean(
              description:
                  'True ONLY if this is a genuine printed electronic POS / thermal cash register receipt.',
            ),
            'isTampered': Schema.boolean(
              description:
                  'True ONLY if there is fraudulent alteration, forged/scratched-out printed numbers or prices to alter purchase values. Normal promoter notes, signatures, or endorsement checkmarks in margins do NOT count as tampering.',
            ),
            'isScreenCapture': Schema.boolean(
              description:
                  'True if this is a photo of a computer or phone display screen rather than a physical paper receipt.',
            ),
            'fraudRiskScore': Schema.integer(
              description:
                  'Fraud probability score from 0 (genuine printed receipt) to 100 (blatantly forged/handwritten).',
            ),
            'fraudReasons': Schema.array(
              description:
                  'List of fraud or suspicious triggers detected (e.g. فاتورة مكتوبة بخط اليد, تلاعب وشطب وتعديل بأرقام الأصناف, تصوير شاشة إلكترونية). Empty if clean.',
              items: Schema.string(),
            ),
            'extractedProducts': Schema.array(
              description:
                  'List of target company promoted products found on the receipt with strictly single unit prices, quantities, and matched barcodes. Skip unrelated general grocery items to maximize response speed.',
              items: Schema.object(
                properties: {
                  'name': Schema.string(
                    description: 'Product name as printed on receipt.',
                  ),
                  'price': Schema.number(
                    description:
                        'Net actual selling unit price per single piece in EGP/AED AFTER any promotional discounts or offers. In dual-column receipts with "السعر" and "القيمة", use the "السعر" column directly without re-dividing.',
                  ),
                  'quantity': Schema.integer(
                    description: 'Quantity purchased (e.g. 1, 2, 3).',
                  ),
                  'isTargetCompany': Schema.boolean(
                    description:
                        'True if this product belongs to the target company being promoted.',
                  ),
                  'barcode': Schema.string(
                    description:
                        'The barcode or item code printed on this line: copy every digit exactly as printed. Never invent or guess a barcode that is not printed (AIR-91); return empty string if none is printed.',
                  ),
                  'originalPrice': Schema.number(
                    description:
                        'Original gross unit price per single piece before discount (e.g. 115.0). Null or 0 if not discounted.',
                  ),
                  'discountAmount': Schema.number(
                    description:
                        'Monetary discount amount per single piece (e.g. 16.0 for 32 EGP discount on 2 pieces). 0 if no discount.',
                  ),
                  'discountPercent': Schema.number(
                    description:
                        'Percentage discount if printed on line item (e.g. 15 for 15%). 0 if no discount.',
                  ),
                  'totalLinePrice': Schema.number(
                    description:
                        'Total line amount paid for this item in receipt (e.g. 198.0 for 2 pieces).',
                  ),
                },
                requiredProperties: [
                  'name',
                  'price',
                  'quantity',
                  'isTargetCompany',
                ],
              ),
            ),
            'chancesEarned': Schema.integer(
              description:
                  'The number of lottery/draw chances earned based on minimum spend multipliers. Default is 1 if valid, 0 if invalid.',
            ),
            'message': Schema.string(
              description:
                  'A concise report in Arabic explaining the validation result, or the exact errors if conditions fail.',
            ),
            'matchedRuleId': Schema.string(
              description:
                  'The exact ID of the primary matched promotional rule (e.g. rule_1, rule_2, rule_3, rule_4, rule_5), or empty string if no specific rule matched.',
            ),
            'matchedRuleIds': Schema.array(
              description:
                  'List of ALL matched promotional rule IDs if multiple distinct products/offers matched in this receipt (e.g. ["rule_3", "rule_5"]). Return empty array if none.',
              items: Schema.string(),
            ),
            'matchedRuleTitle': Schema.string(
              description:
                  'The title of the matched promotional rule, or empty string if none.',
            ),
            'matchedRewardValue': Schema.string(
              description:
                  'The exact reward title/description earned from the matched rule (e.g. فواتشر بقيمة 125 جنيه, تريزيمي 250 مل هدية, كلير 90 مل هدية), or empty string.',
            ),
            'matchedRewardAmount': Schema.number(
              description:
                  'The total voucher or monetary amount earned from the matched rule if applicable, or 0.',
            ),
            'matchedRewardType': Schema.string(
              description:
                  'The type of reward: voucher, free_product, or game_spin. Return empty string if none.',
            ),
            'unfulfilledConditions': Schema.array(
              description:
                  'List of specific unmet conditions or errors explaining why the receipt is invalid (e.g. date out of range, minimum spend not reached, wrong store/branch, no target products found). Return empty array if all conditions are met.',
              items: Schema.string(),
            ),
          },
          requiredProperties: [
            'isValid',
            'receiptNumber',
            'targetCompanyTotal',
            'receiptDate',
            'receiptTime',
            'storeChainDetected',
            'branchDetected',
            'isBranchMatched',
            'isHandwritten',
            'isThermalPosReceipt',
            'extractedProducts',
            'message',
          ],
        ),
      ),
      // TAG-111: forensic / main-model reads keep their own model on the server.
      requestTier: CloudGenerativeModel.receiptDeepTier,
    );
  }

  static final Schema _fastTierSchema = Schema.object(
    properties: {
      'isValid': Schema.boolean(
        description:
            'True if this is a genuine printed supermarket POS receipt containing target company products and meeting all rules. False if invalid, fraudulent, or handwritten.',
      ),
      'receiptNumber': Schema.string(
        description:
            'The unique receipt number or transaction ID (e.g., 295/8/211/220726). $kFullReceiptNumberRuleEn Return empty string if not found.',
      ),
      'targetCompanyTotal': Schema.number(
        description:
            'The total sum in EGP/AED of ONLY the target company products found on the receipt.',
      ),
      'receiptDate': Schema.string(
        description:
            'The date of purchase extracted from receipt (e.g. 22/07/2026 or 2026-07-22). Return empty string if not found.',
      ),
      'receiptTime': Schema.string(
        description:
            'The purchase time printed on the receipt as 24-hour HH:MM (e.g. 21:58). Convert AM/PM to 24-hour. Return empty string if it is missing or not clearly readable; never guess.',
      ),
      'storeChainDetected': Schema.string(
        description:
            'The store or supermarket chain name extracted from the receipt header (e.g. أسواق فتح الله, كارفور, سبينس). Return empty string if not found.',
      ),
      'branchDetected': Schema.string(
        description:
            'The branch name, branch location, or cashier/branch code extracted from the receipt header (e.g. فرع الهانوفيل, سموحة, المعادي, فرع 04). Return empty string if not found.',
      ),
      'isBranchMatched': Schema.boolean(
        description:
            'True if the detected store chain and branch match the required chain and allowed branches for this campaign. False if from an unapproved store or branch.',
      ),
      'storeId': Schema.string(
        description:
            'Store number or branch ID code if printed (e.g. Store: 1 or فرع 224). Return empty string if not found.',
      ),
      'posNumber': Schema.string(
        description:
            'POS terminal or register number if printed (e.g. PoS: 9 or كاشير 3). Return empty string if not found.',
      ),
      'taxNumber': Schema.string(
        description:
            'Tax registration number or commercial register if printed on receipt. Return empty string if not found.',
      ),
      'commercialReg': Schema.string(
        description:
            'Commercial registration number if printed on receipt. Return empty string if not found.',
      ),
      'hotline': Schema.string(
        description:
            'Customer service hotline phone number printed on receipt. Return empty string if not found.',
      ),
      'branchAddress': Schema.string(
        description:
            'Full branch address or location printed in receipt header or footer. Return empty string if not found.',
      ),
      'isHandwritten': Schema.boolean(
        description:
            'True ONLY if the receipt items/prices themselves are manually handwritten on a notebook/paper draft.',
      ),
      'isThermalPosReceipt': Schema.boolean(
        description:
            'True ONLY if this is a genuine printed electronic POS / thermal cash register receipt.',
      ),
      'isTampered': Schema.boolean(
        description:
            'True ONLY if there is fraudulent alteration, forged/scratched-out printed numbers or prices to alter purchase values.',
      ),
      'isScreenCapture': Schema.boolean(
        description:
            'True if this is a photo of a computer or phone display screen rather than a physical paper receipt.',
      ),
      'fraudRiskScore': Schema.integer(
        description:
            'Fraud probability score from 0 (genuine printed receipt) to 100 (blatantly forged/handwritten).',
      ),
      'fraudReasons': Schema.array(
        description:
            'List of fraud or suspicious triggers detected. Empty if clean.',
        items: Schema.string(),
      ),
      'extractedProducts': Schema.array(
        description:
            'List of target company promoted products found on the receipt with strictly single unit prices, quantities, and matched barcodes. Skip unrelated general grocery items.',
        items: Schema.object(
          properties: {
            'name': Schema.string(
              description: 'Product name as printed on receipt.',
            ),
            'price': Schema.number(
              description:
                  'Net actual selling unit price per single piece in EGP/AED AFTER any promotional discounts or offers.',
            ),
            'quantity': Schema.integer(
              description: 'Quantity purchased (e.g. 1, 2, 3).',
            ),
            'isTargetCompany': Schema.boolean(
              description:
                  'True if this product belongs to the target company being promoted.',
            ),
            'barcode': Schema.string(
              description:
                  'The barcode or item code printed on this line: copy every digit exactly as printed. Never invent or guess a barcode that is not printed (AIR-91); return empty string if none is printed.',
            ),
            'originalPrice': Schema.number(
              description:
                  'Original gross unit price per single piece before discount. Null or 0 if not discounted.',
            ),
            'discountAmount': Schema.number(
              description:
                  'Monetary discount amount per single piece. 0 if no discount.',
            ),
            'discountPercent': Schema.number(
              description:
                  'Percentage discount if printed on line item. 0 if no discount.',
            ),
            'totalLinePrice': Schema.number(
              description:
                  'Total line amount paid for this item in receipt.',
            ),
          },
          requiredProperties: [
            'name',
            'price',
            'quantity',
            'isTargetCompany',
          ],
        ),
      ),
      'message': Schema.string(
        description:
            'A concise report in Arabic explaining the validation result, or the exact errors if conditions fail.',
      ),
      'unfulfilledConditions': Schema.array(
        description:
            'List of specific unmet conditions or errors explaining why the receipt is invalid. Return empty array if all conditions are met.',
        items: Schema.string(),
      ),
    },
    requiredProperties: [
      'isValid',
      'receiptNumber',
      'targetCompanyTotal',
      'receiptDate',
      'receiptTime',
      'storeChainDetected',
      'branchDetected',
      'isBranchMatched',
      'isHandwritten',
      'isThermalPosReceipt',
      'extractedProducts',
      'message',
    ],
  );

  static CloudGenerativeModel _createFastTierModel(String name) {
    return CloudGenerativeModel(
      model: name,
      systemInstruction: Content.system(
        'أنت فاحص ومستخرج بيانات فواتير التجزئة والسوبرماركت فائق السرعة والدقة (Gemini Ultra-Fast POS Scanner Tier).\n'
        'مهمتك: فحص صورة بون الكاشير المطبوع واستخراج البيانات الأساسية بأقصى سرعة ممكنة وبأعلى دقة OCR وبصيغة JSON نقية وموجزة.\n\n'
        '🛑 قواعد مكافحة التزوير القاطعة (Zero-Tolerance Anti-Fraud):\n'
        '1. يُمنع منعاً باتاً قبول أي ورقة أو فاتورة محررة بخط اليد (isHandwritten = true, isThermalPosReceipt = false, isValid = false).\n'
        '2. الفواتير المقبولة حصراً هي بونات الكاشير الإلكترونية المطبوعة آلياً عبر طابعات نقاط البيع (isThermalPosReceipt = true).\n'
        '3. إذا وجد أي شطب أو تعديل يدوي في أرقام الفاتورة: isTampered = true, isValid = false.\n'
        '4. إذا كانت الصورة ملتقطة لشاشة حاسوب أو هاتف: isScreenCapture = true, isValid = false.\n\n'
        '🛑 استخراج المنتجات والأسعار بدقة (Single Unit Price Rule):\n'
        '1. في حقل price: ضع سعر بيع القطعة الواحدة الصافي فقط بعد الخصم الترويجي، وليس إجمالي السطر.\n'
        '2. في فواتير الأعمدة المزدوجة (السعر / القيمة): عمود "السعر" يمثل سعر بيع القطعة الواحدة، وعمود "القيمة" يمثل إجمالي السطر.\n'
        '3. ركز حصراً على منتجات الشركة الراعية المشروطة وعلاماتها الفرعية، وتجاوز فورياً أي أصناف غذائية أو استهلاكية عامة غير تابعة للشركة لتسريع الاستجابة.\n'
        '4. استخرج رقم الفاتورة الصريح، التاريخ، اسم السلسلة، الفرع، وكود المتجر Store ID بدقة تامة.\n'
        '5. التزم التزاماً مطلقاً ببنية JSON المعرفة في responseSchema وتجنب أي نصوص خارج الهيكل.',
      ),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        temperature: 0.0,
        maxOutputTokens: 8192,
        responseSchema: _fastTierSchema,
      ),
      thinkingConfig: fastTierThinkingConfig(name),
      requestTier: CloudGenerativeModel.receiptFastTier,
    );
  }

  /// 2.0.148+208: bounded reasoning for the fast OCR tier. Gemini 3.x models
  /// take `thinkingLevel`; 2.x models take a token `thinkingBudget`. Output
  /// schema and maxOutputTokens are unchanged. The deep-audit tier keeps the
  /// model's default thinking.
  @visibleForTesting
  static Map<String, dynamic> fastTierThinkingConfig(String modelName) {
    final n = modelName.toLowerCase();
    if (n.contains('gemini-2')) return {'thinkingBudget': 1024};
    return {'thinkingLevel': 'low'};
  }

  /// 2.0.150+211: strict client wait for one Gemini call (was 90s). Server
  /// aborts upstream at 38s, callable cap 45s.
  static const Duration geminiCallTimeout = Duration(seconds: 40);

  /// 2.0.150+211: total cap for the first check incl. 429 back-offs and
  /// fallback models. Worst case AI stage = 60s (no second check).
  static const Duration firstCheckBudget = Duration(seconds: 60);

  /// 2.0.150+211: overall ceiling for stage 2 (lookups 8s + first check 60s
  /// + parsing). On expiry the rep sees [stage2TimeoutMessage] and can retry.
  static const Duration stage2Ceiling = Duration(seconds: 75);
  static const String stage2TimeoutMessage =
      'الفحص أخد وقت أطول من المعتاد (timeout). اضغط "حاول تاني" لإعادة الفحص.';

  /// TAG-107: the price re-read (a second full Gemini call) runs only when
  /// the first read took less than this; otherwise the rep would wait twice.
  static const Duration priceReReadSkipAfter = Duration(seconds: 25);
  static bool shouldPriceReRead(Duration firstScan) =>
      firstScan < priceReReadSkipAfter;

  /// Catalog/branch lookups before the AI call (were unbounded).
  static const Duration preScanLookupTimeout = Duration(seconds: 8);

  /// TAG-149: one budget for the whole company-catalog load (meta + catalog +
  /// permission retry), used only when the offer rules can't give the scan
  /// its products (CampaignRuleCatalog).
  static const Duration catalogLoadBudget = Duration(seconds: 5);

  /// Per-attempt wait given a deadline: min(perCall, remaining). Throws
  /// [TimeoutException] when under 3s remain so timeouts never stack.
  @visibleForTesting
  static Duration attemptTimeout(DateTime? deadline, Duration perCall, {DateTime? now}) {
    if (deadline == null) return perCall;
    final remaining = deadline.difference(now ?? DateTime.now());
    if (remaining < const Duration(seconds: 3)) {
      throw TimeoutException('Gemini scan budget exhausted', remaining);
    }
    return remaining < perCall ? remaining : perCall;
  }

  /// TAG-111: the request tier each scan model sends to geminiGenerate.
  @visibleForTesting
  static Map<String, String?> scanModelTiersForTest(String name) => {
        'fast': _createFastTierModel(name).requestTier,
        'main': _createModel(name).requestTier,
        'deep': _createDeepAuditModel(name).requestTier,
      };

  static CloudGenerativeModel _createDeepAuditModel(String name) {
    return CloudGenerativeModel(
      model: name,
      systemInstruction: Content.system(
        'أنت كبير المدققين الجنائيين والماليين لفواتير السوبرماركت المعقدة (Gemini Deep Forensic Audit Tier).\n'
        'تُستدعى مهامك في حالات الاشتباه الأمني، وتضارب أرقام الكاشير، وفحص الفواتير المركبة أو المشكوك في تلاعبها.\n'
        'مهمتك: إجراء فحص مجهري فائق التدقيق للصورة لكشف أي تلاعب رقمي خفي، أو تعديل في الفواصل والكسور، أو عدم اتساق بين كود المتجر ورقم ماكينة الـ POS، أو تداخل غير شرعي بين بونات متعددة.\n'
        'قواعد التدقيق الجنائي:\n'
        '1. دقق في حواف الأرقام المطبوعة وخط الطابعة الحرارية للتأكد من عدم وجود تعديل أو تركيب رقمي.\n'
        '2. فحص البونات المتجاورة ومنع دمج بونات منفصلة (AIR-61).\n'
        '3. التحقق من اتساق إجمالي الفاتورة مع مجموع البنود الفردية.\n'
        '4. إرجاع تقرير جنائي تفصيلي في message وقائمة fraudReasons.',
      ),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        temperature: 0.0,
        maxOutputTokens: 8192,
        responseSchema: _fastTierSchema,
      ),
      // TAG-111: forensic / main-model reads keep their own model on the server.
      requestTier: CloudGenerativeModel.receiptDeepTier,
    );
  }

  // ==========================================
  // LRU In-Memory Cache & Fingerprinting (AIR-74)
  // ==========================================
  static final Map<String, AiReceiptAnalysisResult> _receiptAnalysisLruCache = {};
  static const int _maxLruCacheEntries = 100;

  /// Computes a fast deterministic fingerprint for receipt image bytes
  static String computeBytesFingerprint(List<Uint8List> allBytesList) {
    if (allBytesList.isEmpty) return '';
    int hash = 0;
    int totalBytes = 0;
    for (final bytes in allBytesList) {
      totalBytes += bytes.length;
      final step = math.max(1, bytes.length ~/ 100);
      for (int i = 0; i < bytes.length; i += step) {
        hash = (hash * 31 + bytes[i]) & 0x7fffffff;
      }
    }
    return '${totalBytes}_$hash';
  }

  static void cacheReceiptAnalysis(String fingerprint, AiReceiptAnalysisResult result) {
    if (fingerprint.isEmpty) return;
    if (_receiptAnalysisLruCache.length >= _maxLruCacheEntries) {
      _receiptAnalysisLruCache.remove(_receiptAnalysisLruCache.keys.first);
    }
    _receiptAnalysisLruCache[fingerprint] = result;
  }

  static AiReceiptAnalysisResult? getCachedReceiptAnalysis(String fingerprint) {
    if (fingerprint.isEmpty) return null;
    return _receiptAnalysisLruCache[fingerprint];
  }

  static void clearReceiptAnalysisCache() {
    _receiptAnalysisLruCache.clear();
  }

  // ==========================================
  // Client-Side Throttling & Exponential Backoff
  // ==========================================
  static DateTime? _lastAiCallTimestamp;
  static const int _minInterRequestIntervalMs = 250;

  static Future<void> _throttleClientRequest() async {
    if (_lastAiCallTimestamp != null) {
      final elapsed = DateTime.now().difference(_lastAiCallTimestamp!).inMilliseconds;
      if (elapsed < _minInterRequestIntervalMs) {
        await Future.delayed(Duration(milliseconds: _minInterRequestIntervalMs - elapsed));
      }
    }
    _lastAiCallTimestamp = DateTime.now();
  }

  // 2.0.148+209: in-flight / recent scan dedupe (see analyzeReceiptImage).
  static final Map<String, Future<CloudGenerateContentResponse>> _inflightScans = {};

  @visibleForTesting
  static String scanCacheKeyForTest(String model, String prompt, List<Uint8List> images) =>
      _scanCacheKey(model, prompt, [for (final b in images) DataPart('image/jpeg', b)]);

  static String _scanCacheKey(String model, String prompt, List<Part> parts) {
    int h = 0x811c9dc5;
    void add(List<int> data) {
      for (final v in data) {
        h ^= v & 0xff;
        h = (h * 0x01000193) & 0xffffffff;
      }
    }
    add(utf8.encode(model));
    add(utf8.encode(prompt));
    int total = 0;
    for (final p in parts) {
      if (p is DataPart) {
        add(utf8.encode(p.mimeType));
        add(p.bytes);
        total += p.bytes.length;
      }
    }
    return '${h.toRadixString(16)}_$total';
  }

  static Future<CloudGenerateContentResponse> _dedupedGenerate(
    String? key,
    Future<CloudGenerateContentResponse> Function() run,
  ) {
    if (key == null) return run();
    // 2.0.171+232: only an IN-FLIGHT call is shared (double tap / app switch
    // during the same submit = one Gemini call, no double billing). A finished
    // answer is never reused: every new upload gets a fresh read.
    final pending = _inflightScans[key];
    if (pending != null) return pending;
    // 2.0.150+211: hard cap so a stuck call can never pin the in-flight entry
    // (a re-tap would otherwise join it forever). Entry is removed on success,
    // failure, timeout or cancel (whenComplete); failures are never cached.
    late final Future<CloudGenerateContentResponse> f;
    // TAG-118: only visible time counts, so a locked screen cannot expire it.
    f = PageVisibility.visibleTimeout(
      run(),
      firstCheckBudget + const Duration(seconds: 5),
    ).then((r) {
      return r;
    // 2.0.151+212: block body on purpose. The arrow form returned the removed
    // map value (this very future) to whenComplete, which then awaited itself:
    // f could never complete, so every rep scan hung after the AI answered
    // until the stage-2 ceiling fired (forever on 2.0.149).
    }).whenComplete(() {
      if (identical(_inflightScans[key], f)) _inflightScans.remove(key);
    });
    _inflightScans[key] = f;
    return f;
  }

  @visibleForTesting
  static Future<CloudGenerateContentResponse> dedupedGenerateForTest(
    String? key,
    Future<CloudGenerateContentResponse> Function() run,
  ) => _dedupedGenerate(key, run);

  @visibleForTesting
  static void clearScanDedupeForTest() {
    _inflightScans.clear();
  }

  /// Executes Gemini generateContent with automatic exponential backoff retry on HTTP 429 quota errors.
  ///
  /// TAG-118: the per-call wait and the [deadline] count only time while the
  /// page is visible ([hiddenMark] = [PageVisibility.hiddenTotal] when the
  /// deadline was set). A scan whose screen locked keeps its budget, so the
  /// resumed call inside [CloudGenerativeModel] is not cut off on unlock.
  static Future<CloudGenerateContentResponse> _executeWithExponentialBackoff(
    CloudGenerativeModel model,
    List<Content> contents, {
    int maxRetries = 3,
    int initialBackoffMs = 1500,
    DateTime? deadline,
    Duration hiddenMark = Duration.zero,
    Duration perCall = geminiCallTimeout,
  }) async {
    int attempt = 0;
    while (true) {
      attempt++;
      final visibleNow =
          DateTime.now().subtract(PageVisibility.hiddenTotal - hiddenMark);
      final wait = attemptTimeout(deadline, perCall, now: visibleNow);
      try {
        await _throttleClientRequest();
        return await PageVisibility.visibleTimeout(
          model.generateContent(contents),
          wait,
        );
      } catch (e) {
        final errStr = e.toString().toLowerCase();
        final isQuotaExhausted = errStr.contains('429') ||
            errStr.contains('resource_exhausted') ||
            errStr.contains('resourceexhausted') ||
            errStr.contains('quota');

        if (isQuotaExhausted && attempt <= maxRetries) {
          final backoff = (initialBackoffMs * (1 << (attempt - 1))) + math.Random().nextInt(400);
          debugPrint('⚠️ [AiReceiptService] Gemini 429 quota hit on attempt $attempt. Retrying in ${backoff}ms with exponential backoff...');
          await Future.delayed(Duration(milliseconds: backoff));
        } else {
          rethrow;
        }
      }
    }
  }

  /// The first check: primary model, then the two fallbacks on a model
  /// fault, all within [budget] of visible time (TAG-118).
  static Future<CloudGenerateContentResponse> _firstCheck(
    CloudGenerativeModel targetModel,
    CloudGenerativeModel primaryFallback,
    CloudGenerativeModel fallbackModel2,
    List<Content> contentParts, {
    Duration budget = firstCheckBudget,
    Duration perCall = geminiCallTimeout,
  }) async {
    PageVisibility.ensureListening();
    final hiddenMark = PageVisibility.hiddenTotal;
    final firstDeadline = DateTime.now().add(budget);
    CloudGenerateContentResponse r;
    try {
      r = await _executeWithExponentialBackoff(targetModel, contentParts,
          deadline: firstDeadline, hiddenMark: hiddenMark, perCall: perCall);
    } catch (e1) {
      // 2.0.148+208: a timeout after 90s is not a model fault; re-running the
      // same images on a fallback model only doubles the wait.
      if (e1 is TimeoutException) rethrow;
      debugPrint('⚠️ [AiReceiptService] Primary model failed: $e1. Escalating to primary fallback...');
      try {
        r = await _executeWithExponentialBackoff(primaryFallback, contentParts,
            deadline: firstDeadline, hiddenMark: hiddenMark, perCall: perCall);
      } catch (e2) {
        if (e2 is TimeoutException) rethrow;
        debugPrint('⚠️ [AiReceiptService] Primary fallback failed: $e2. Escalating to secondary fallback...');
        r = await _executeWithExponentialBackoff(fallbackModel2, contentParts,
            deadline: firstDeadline, hiddenMark: hiddenMark, perCall: perCall);
      }
    }
    return r;
  }

  @visibleForTesting
  static Future<CloudGenerateContentResponse> firstCheckForTest(
    CloudGenerativeModel targetModel,
    CloudGenerativeModel primaryFallback,
    CloudGenerativeModel fallbackModel2,
    List<Content> contentParts, {
    required Duration budget,
    required Duration perCall,
  }) =>
      _firstCheck(targetModel, primaryFallback, fallbackModel2, contentParts,
          budget: budget, perCall: perCall);

  /// TAG-179: a receipt read as accepted, then refused here because the final
  /// company total is under [minimumSpend], still carries the reading's «the
  /// receipt met the minimum». This replaces it with the final amounts. Texts
  /// only: [AiReceiptAnalysisResult.isValid] never changes. With rules
  /// ([hasRules]) the conditions stay empty, so the screen builds its own
  /// reasons from the rules.
  @visibleForTesting
  static AiReceiptAnalysisResult withSpendShortfallReason(
    AiReceiptAnalysisResult result, {
    required double minimumSpend,
    required bool hasRules,
  }) {
    if (result.isValid ||
        !result.isBranchMatched ||
        result.unfulfilledConditions.isNotEmpty ||
        minimumSpend <= 0 ||
        result.targetCompanyTotal >= minimumSpend) {
      return result;
    }
    String amount(double v) =>
        v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
    final reason =
        'إجمالي منتجات الشركة ${amount(result.targetCompanyTotal)} ج.م، أقل من الحد الأدنى المطلوب ${amount(minimumSpend)} ج.م.';
    return result.copyWith(
      message: reason,
      unfulfilledConditions: hasRules ? null : [reason],
    );
  }

  /// Whether a refusal reason of the reading says that the spend is below the
  /// minimum. The caller drops such a reason only once a rule matched and the
  /// final total reached the minimum.
  ///
  /// TAG-208: Arabic joins the preposition to the word («للحد الأدنى» has no
  /// alef), so looking for «الحد الأدنى» alone kept a wrong reason and refused
  /// a deserving receipt. The joined and indefinite forms count only when the
  /// reason names nothing else, so a photo, date or branch reason stays.
  @visibleForTesting
  static bool isBelowMinimumComplaint(String reason) {
    if (reason.contains('الحد الأدنى') || reason.contains('أقل من')) return true;
    final text = reason.replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ى', 'ي');
    if (!RegExp(r'(^|[^\u0621-\u064A])[وف]?(الحد|للحد|بالحد|لحد|بحد|حد)\s+(ال)?ادني').hasMatch(text)) {
      return false;
    }
    const otherReasons = [
      'صور', 'شاش', 'واضح', 'مقلوب', 'تاريخ', 'فرع', 'فروع', 'سلسل',
      'تلاعب', 'شطب', 'خط اليد', 'يدوي', 'بون', 'مكرر', 'كمي', 'قطع',
    ];
    return !otherReasons.any(text.contains);
  }

  /// The refusal reasons that stay after a promotional rule matched: the ones
  /// about the offer's own conditions go, and the ones about the spend go when
  /// the final total [reachedMinimum]. Photo, fraud and date reasons stay.
  @visibleForTesting
  static List<String> reasonsAfterRuleMatch(
    List<String> reasons, {
    required bool reachedMinimum,
  }) {
    return reasons.where((c) {
      final isPromoRuleComplaint = c.contains('شرط عرض') ||
          c.contains('الكمية المشتراة') ||
          c.contains('غير مستوفى') ||
          c.contains('قطعة فقط') ||
          c.contains('قطعتين') ||
          c.contains('شراء 2') ||
          c.contains('غير مشمول');
      return !isPromoRuleComplaint && !(reachedMinimum && isBelowMinimumComplaint(c));
    }).toList();
  }

  /// The company total that agrees with the company lines (outside a
  /// consuming ladder). A sum above [readTotal] always wins (AIR-58). A sum
  /// below it wins only when there are company lines and each has a price and
  /// a quantity (TAG-177): with an unpriced line the read total may hold what
  /// the lines miss. [alwaysFromLines] is for the companies whose guard takes
  /// other brands out of the lines, so their total always follows the lines.
  @visibleForTesting
  static double companyTotalFromLines({
    required List<ExtractedProductItem> products,
    required double readTotal,
    required bool alwaysFromLines,
  }) {
    final lines = [
      for (final p in products)
        if (p.isTargetCompany) p,
    ];
    final sum = lines.fold<double>(0.0, (total, p) => total + p.price * p.quantity);
    if (sum > readTotal || alwaysFromLines) return sum;
    final allPriced = lines.isNotEmpty && lines.every((p) => p.price > 0 && p.quantity > 0);
    // Half a piastre, as on the server: a rounding tail is not a wrong total.
    return allPriced && readTotal - sum > 0.005 ? sum : readTotal;
  }

  Future<AiReceiptAnalysisResult> analyzeReceiptImage(
    Uint8List imageBytes,
    String mimeType, {
    List<Uint8List> additionalImagesBytes = const [],
    List<String> additionalMimeTypes = const [],
    required String targetCompany,
    required double minimumSpend,
    List<String> requiredProducts = const [],
    List<String> registeredBarcodes = const [],
    Map<String, String> catalogBarcodeMap = const {},
    List<CatalogProductRef> catalogProducts = const [],
    int registeredProductCount = 0,
    CatalogForLines? catalogForLines,
    String retailChainName = '',
    List<String> allowedBranches = const [],
    bool isAllBranches = true,
    List<BranchModel> registeredBranches = const [],
    List<String> campaignBranchIds = const [],
    List<String> campaignBranchNames = const [],
    DateTime? startDate,
    DateTime? endDate,
    String customPrompt = '',
    bool allowMultipleChances = false,
    String multiplierBasis = 'both',
    int maxChancesPerReceipt = 0,
    List<PromotionalRuleItem> promotionalRules = const [],
    String spendLadderMode = 'exclusive',
    bool allowComplementaryReceipts = false,
    bool forceDeepAudit = false,
    bool forceRefresh = false,
    bool reuseStoredAnalysis = false,
  }) {
    // TAG-77: one scan = one matcher memo (see PromotionalMatchScope).
    return PromotionalMatchScope.run(() => _analyzeReceiptImageInScope(
          imageBytes,
          mimeType,
          additionalImagesBytes: additionalImagesBytes,
          additionalMimeTypes: additionalMimeTypes,
          targetCompany: targetCompany,
          minimumSpend: minimumSpend,
          requiredProducts: requiredProducts,
          registeredBarcodes: registeredBarcodes,
          catalogBarcodeMap: catalogBarcodeMap,
          catalogProducts: catalogProducts,
          registeredProductCount: registeredProductCount,
          catalogForLines: catalogForLines,
          retailChainName: retailChainName,
          allowedBranches: allowedBranches,
          isAllBranches: isAllBranches,
          registeredBranches: registeredBranches,
          campaignBranchIds: campaignBranchIds,
          campaignBranchNames: campaignBranchNames,
          startDate: startDate,
          endDate: endDate,
          customPrompt: customPrompt,
          allowMultipleChances: allowMultipleChances,
          multiplierBasis: multiplierBasis,
          maxChancesPerReceipt: maxChancesPerReceipt,
          promotionalRules: promotionalRules,
          spendLadderMode: spendLadderMode,
          allowComplementaryReceipts: allowComplementaryReceipts,
          forceDeepAudit: forceDeepAudit,
          forceRefresh: forceRefresh,
          reuseStoredAnalysis: reuseStoredAnalysis,
        ));
  }

  Future<AiReceiptAnalysisResult> _analyzeReceiptImageInScope(
    Uint8List imageBytes,
    String mimeType, {
    List<Uint8List> additionalImagesBytes = const [],
    List<String> additionalMimeTypes = const [],
    required String targetCompany,
    required double minimumSpend,
    List<String> requiredProducts = const [],
    List<String> registeredBarcodes = const [],
    Map<String, String> catalogBarcodeMap = const {},
    List<CatalogProductRef> catalogProducts = const [],
    int registeredProductCount = 0,
    CatalogForLines? catalogForLines,
    String retailChainName = '',
    List<String> allowedBranches = const [],
    bool isAllBranches = true,
    List<BranchModel> registeredBranches = const [],
    List<String> campaignBranchIds = const [],
    List<String> campaignBranchNames = const [],
    DateTime? startDate,
    DateTime? endDate,
    String customPrompt = '',
    bool allowMultipleChances = false,
    String multiplierBasis = 'both',
    int maxChancesPerReceipt = 0,
    List<PromotionalRuleItem> promotionalRules = const [],
    String spendLadderMode = 'exclusive',
    bool allowComplementaryReceipts = false,
    bool forceDeepAudit = false,
    bool forceRefresh = false,
    bool reuseStoredAnalysis = false,
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      final allImagesBytesList = [imageBytes, ...additionalImagesBytes];
      final String fingerprint = computeBytesFingerprint(allImagesBytesList);

      // 2.0.171+232: a new scan/upload is ALWAYS a fresh AI read. Serving a
      // stored result here meant a re-upload of the same photo could never
      // correct a misread (rep saw the same wrong total every time). The LRU
      // is only consulted when a caller explicitly opts in.
      if (reuseStoredAnalysis && !forceRefresh && fingerprint.isNotEmpty) {
        final cached = getCachedReceiptAnalysis(fingerprint);
        if (cached != null) {
          debugPrint('⚡ [AiReceiptService] In-Memory Cache Hit for fingerprint $fingerprint (0ms)');
          return cached.copyWith(
            pipelineTierUsed: 'lru_cache',
            aiDurationMs: 0,
            dartDurationMs: 0,
          );
        }
      }

      // TAG-256: the reading gets one name per product; the added spellings
      // stay in resolvedRequiredProducts (company detection and matching).
      final productNames = ReadingProductNames.of(requiredProducts, promotionalRules);
      final resolvedRequiredProducts = productNames.all;

      // Emulator fixture only. Production builds take the model path below.
      final syntheticModelText = SyntheticReceiptFixture.modelTextFor(imageBytes);
      CloudGenerateContentResponse? remoteResponse;
      var aiDurationMs = 0;
      var pipelineTier = 'synthetic_fixture';
      if (syntheticModelText == null) {
      final List<Part> allImageParts = [
        DataPart(mimeType, imageBytes),
      ];
      for (int i = 0; i < additionalImagesBytes.length; i++) {
        final mType = i < additionalMimeTypes.length
            ? additionalMimeTypes[i]
            : mimeType;
        allImageParts.add(DataPart(mType, additionalImagesBytes[i]));
      }

      String multiPartInstructions = '';
      if (additionalImagesBytes.isNotEmpty) {
        final totalParts = allImageParts.length;
        if (!allowComplementaryReceipts) {
          multiPartInstructions = '''

🧩 تعليمات دمج وتدقيق الفاتورة الطويلة متعددة الأجزاء وحظر دمج الفواتير المنفصلة (Strict Single Long Receipt Stitching & Anti-Merging Policy - AIR-61):
- المرفق يحتوي على ($totalParts) صور متتالية:
  * [معيار الفاتورة الواحدة الطويلة حصراً]: يُسمح بتعدد الصور حصراً إذا كانت تمثل فاتورة فيزيائية واحدة طويلة (Single Continuous Receipt) تم تصويرها على أجزاء متتابعة من الأعلى إلى الأسفل نظراً لطولها (الجزء الأول يحتوي الترويسة والفرع ورقم الفاتورة، والجزء التالي لباقي الأصناف، والجزء الأخير يحتوي الإجمالي النهائي والباركود).
  * [مطابقة هوية الفاتورة الواحدة]: يجب أن تتطابق في كافة الأجزاء هوية الفاتورة (نفس رقم الفاتورة، نفس الفرع، نفس ماكينة الـ POS، نفس التاريخ والتوقيت، نفس نوع ورق الكاشير).
  * [منع تكرار الأسطر المتداخلة (Cross-Seam Deduplication)]: عند التقاط أجزاء متتابعة، قد يظهر السطر الأخير من الصورة الأولى في بداية الصورة الثانية نتيجة تداخل الكاميرا؛ يجب حتماً عد الصنف مرة واحدة فقط وعدم تكرار كميته أو قيمته مطلقاً.
  * [حظر دمج بونات منفصلة (Zero Tolerance for Multi-Receipt Splicing)]: إذا كانت الصور تمثل فواتير أو بونات مختلفة بأرقام بونات مختلفة أو توقيتات مختلفة أو ترويسات متعددة، فهذه مخالفة جسيمة وتزوير؛ عيّن فوراً:
    isValid = false
    status = "rejected"
    واكتب في (unfulfilledConditions): ["مخالفة معايير الأهلية: تم رصد محاولة دمج بونات شراء منفصلة ذات أرقام أو توقيتات مختلفة في معاملة واحدة. يشترط النظام استيفاء شروط العرض في فاتورة شراء واحدة مستقلة."]
    ولا تدمج أرقام الفواتير برابط "+" ولا تجمع إجماليات بونات منفصلة مطلقاً.
''';
        } else {
          multiPartInstructions = '''

🧩 تعليمات دمج وتدقيق الفواتير المقسمة أو بونات التكملة المتعددة (Multi-Part & Complementary Receipts Stitching):
- المرفق يحتوي على ($totalParts) صور متتالية:
  * [النمط 1: أجزاء فاتورة واحدة طويلة]: تم التقاطها على أجزاء متتابعة من الأعلى إلى الأسفل. قم بدمج الأجزاء ومنع تكرار الأسطر المتداخلة عند فواصل الصور (Cross-Seam Deduplication).
  * [النمط 2: بونات مشتريات متعددة / بون مكمل لنفس العميل لتكملة القيمة (Complementary Receipts)]: إذا كانت الصور تمثل بونات كاشير مطبوعة لنفس السلسلة والفرع في نفس اليوم (أحدها بون أساسي والآخر بون تكميلي مثل "تكملة الفاتورة" لزيادة القيمة والوصول للحد الأدنى للعرض):
    - ادمج أرقام الفواتير في (receiptNumber) برابط " + " (مثال: "64/6/241/250926 + 109/8/241/250926").
    - اجمع كافة المنتجات المؤهلة المشروطة للشركة الراعية الموزعة عبر جميع الأجزاء ($totalParts صور) في سلة واحدة مجمعة متكاملة في (extractedProducts).
    - احسب إجمالي (targetCompanyTotal) التراكمي المشترك لكافة البونات بدقة، وطبّق عليه قواعد الجوائز ومضاعفات الفرص.
    - الملاحظات اليدوية مثل "تكملة الفاتورة" أو "تم استلام 2 فوتشر" هي هوامش توضيحية تنظيمية معتمدة من البروموتر وليست تزويراً.
''';
        }
      }

      final productsCondition = productNames.condition(targetCompany);

      String catalogCondition = '';
      // TAG-157: with the server catalog only its size is known before the
      // read when it has more than 25 products ([registeredProductCount]).
      final catalogSize = registeredBarcodes.isNotEmpty ? registeredBarcodes.length : registeredProductCount;
      if (catalogSize > 0) {
        if (registeredBarcodes.isNotEmpty && registeredBarcodes.length <= 25) {
          catalogCondition =
              'قائمة كروت منتجات/باركودات الشركة المعتمدة: ${registeredBarcodes.join(", ")}.';
        } else {
          catalogCondition =
              'العرض يشمل كافة منتجات وباركودات شركة "$targetCompany" المعتمدة (إجمالي $catalogSize صنف مسجل بالكتالوج). ابحث عن أي منتج تابع للعلامة التجارية.';
        }
      }

      final resolvedSubBrands = CampaignAiAssistantService.resolveCompanySubBrands(
        targetCompany,
        productNames: resolvedRequiredProducts,
      );
      // AIR-71 is a Cadbury/Mondelez-only rule. For every other company a
      // multipack/bundle line is a regular product; a line whose barcode is in
      // the company's registered product list always belongs to the company.
      final bool isMondelezPromptTenant = isMondelezTargetCompany(targetCompany);
      final String multipackRuleCondition = isMondelezPromptTenant
          ? '- 🛑 قاعدة أصناف المالتي باك والشوكولاتة العامة (AIR-71 - خاصة بكادبوري/مونديليز): إذا كان الصنف يحمل اسماً عاماً مثل "مالتي باك شوكولات" أو "مالتي باك شوكولاتة" دون ذكر صريح لماركة معتمدة تابعة لـ "$targetCompany" ولم يكن باركوده ضمن قائمة منتجات الشركة المسجلة، يُحظر اعتباره تابعاً للشركة الراعية ويجب تعيين isTargetCompany = false. أي سطر باركوده ضمن قائمة منتجات الشركة المسجلة يُعد تابعاً لها (isTargetCompany = true).'
          : '- 🛑 أصناف المالتي باك / الباندل / العروض المجمعة: هي منتجات عادية. يجب إدراج كل سطر منتج مطبوع في الفاتورة في extractedProducts دون حذف أو دمج. أي سطر يكون باركوده أو اسمه ضمن قائمة منتجات "$targetCompany" المسجلة يُعد تابعاً للشركة (isTargetCompany = true) ويُحتسب سعره × الكمية ضمن targetCompanyTotal، حتى لو كان اسمه عاماً مثل "مالتي باك شوكولات". قاعدة AIR-71 خاصة بحملات كادبوري/مونديليز فقط ولا تنطبق هنا.';
      String subBrandsCondition = '';
      if (resolvedSubBrands.isNotEmpty) {
        subBrandsCondition = '''
🏷️ حوكمة تفكيك وتوريث العلامات التجارية الفرعية للشركة الراعية (Umbrella Sub-Brands Inheritance - AIR-59):
- نظراً لأن أنظمة الكاشير (POS) في السوبرماركت تطبع أسماء الماركات والعلامات الفرعية فقط دون اسم الشركة القابضة "$targetCompany":
- العلامات والماركات التجارية المعتمدة التابعة لشركة "$targetCompany" في هذه الحملة تشمل صراحةً:
  [${resolvedSubBrands.join("، ")}]
- ⚠️ إلزام قطعي لنموذج الذكاء الاصطناعي: أي صنف بالفاتورة يتبع أياً من هذه العلامات المعتمدة (مثال: صابون أو سائل أو شامبو أو مسحوق أو مناديل يحمل اسماً من القائمة أعلاه مثل: ${resolvedSubBrands.take(3).join("، ")}) هو صنف شرعي وأصيل ومعتمد لشركة "$targetCompany" بنسبة 100% (عيّن: isTargetCompany = true)، ويجب إدراجه فوراً في (extractedProducts) وجمع قيمته في (targetCompanyTotal) وتطبيق قواعد العروض الترويجية والجوائز ومضاعفات الفرص عليه دون أي استبعاد.
''';
      }

      String promotionalRulesCondition = '';
      if (promotionalRules.isNotEmpty) {
        final rulesListFormatted = promotionalRules
            .asMap()
            .entries
            .map((entry) {
              final idx = entry.key + 1;
              final r = entry.value;
              final id = r.id.isNotEmpty ? r.id : 'rule_$idx';
              final voucherVal = r.totalVoucherValue > 0
                  ? ' [قيمة نقدية: ${r.totalVoucherValue.toInt()} ج.م]'
                  : (r.rewardAmount > 0
                        ? ' [قيمة نقدية: ${r.rewardAmount.toInt()} ج.م]'
                        : '');
              String conditionDetails;
              if (r.isSpendBased) {
                final minVal = r.effectiveMinSpend > 0
                    ? r.effectiveMinSpend.toInt()
                    : r.minSpend.toInt();
                final tolText = r.discountTolerance > 0
                    ? ' (سماحية خصم ${r.discountTolerance.toInt()} ج.م، أي تقبل الفاتورة بمشتريات صافية $minVal ج.م أو أكثر)'
                    : '';
                if (r.isCombo && r.requiredBrands.isNotEmpty) {
                  conditionDetails =
                      'شراء بقيمة إجمالية ($minVal ج.م$tolText) أو أكثر تشمل منتجات (${r.requiredBrands.join(" و ")}) معاً من أصناف [${r.triggerProduct}]';
                } else if (r.hasSpendRange &&
                    r.maxSpend != null &&
                    r.maxSpend! > r.minSpend) {
                  conditionDetails =
                      'إنفاق في النطاق من ($minVal ج.م$tolText) حتى (${r.maxSpend!.toInt()} ج.م) من أصناف [${r.triggerProduct}]';
                } else {
                  conditionDetails =
                      'إنفاق بقيمة ($minVal ج.م$tolText) أو أكثر من أصناف [${r.triggerProduct}]';
                }
              } else {
                conditionDetails =
                    'شراء (${r.minQuantity}) أو أكثر من [${r.triggerProduct}]';
              }
              return '$idx. [معرف ID: "$id"] "${r.ruleTitle}" ➔ الشرط: $conditionDetails ➔ الجائزة المستحقة: [${r.rewardValue}$voucherVal] (نوع: ${r.rewardType})';
            })
            .join('\n');

        final bool isUnileverOrPersonalCare = targetCompany.toLowerCase().contains('unilever') ||
            targetCompany.contains('يونيليفر') ||
            promotionalRules.any((r) =>
                r.ruleTitle.contains('ريكسونا') ||
                r.ruleTitle.contains('تريزيمي') ||
                r.ruleTitle.contains('كلير') ||
                r.ruleTitle.contains('أكس') ||
                r.ruleTitle.contains('اكس') ||
                r.ruleTitle.contains('رول') ||
                r.ruleTitle.contains('اسبراي') ||
                r.triggerProduct.contains('ريكسونا') ||
                r.triggerProduct.contains('تريزيمي') ||
                r.triggerProduct.contains('كلير') ||
                r.triggerProduct.contains('أكس') ||
                r.triggerProduct.contains('اكس'));

        String categoryPackagingGuard = '';
        if (isUnileverOrPersonalCare) {
          categoryPackagingGuard = '''
1. [حارس العزل الصارم للشكل الفيزيائي للعبوة (Physical Packaging & Form Guard)]:
   - **الرول أون (Roll-on / Stick بحجم 50 مل)**: أي صنف رول أون / روول / ستيك (مثل "ريكسونا رول اون" أو "اكس رول اون" 50 مل) يطابق **حصراً** قواعد الرول أون المعتمدة (مثل شراء 2 رول أون -> فواتشر 50 ج.م)، ويُحظر تماماً ومطلقاً مطابقته مع أي قاعدة تخص الاسبراي (مثل عروض الـ 125 ج.م للقطعتين) حتى لو تضمنت كلمات القاعدة اسم "ريكسونا" أو "أكس" أو "حريمي" أو "رجالي".
   - **الاسبراي (Aerosol Bodyspray بحجم 150 مل)**: أي صنف اسبراي / بخاخ مزيل عرق يطابق **حصراً** عروض الاسبراي (فواتشر 50 ج.م للقطعة أو 125 ج.م للقطعتين/الشرنك المزدوج)، ويُحظر من مطابقة عروض الرول أون.
   - **الشامبو والبلسم (400 مل و 360 مل)**: عبوات تريزيمي 400 مل تطابق حصراً عروض تريزيمي (2 قطعة -> هدية 250 مل). عبوات كلير 360 مل تطابق حصراً عروض كلير (1 قطعة -> هدية 90 مل).
   - **معجون الأسنان والمنتجات المستبعدة**: أي منتج معجون أسنان (مثل سنسوداين أو سيجنال غير مشروط) أو منظفات (مثل كلوركس) يُستبعد كلياً ولا يُمنح أي هدايا.
   - **حزم البندل المزدوجة والشرنك (Twin Bundles)**: إذا احتوت الفاتورة على صنف حزمة مزدوجة أو شرنك (مثل عبوة أكس 2 قطعة أو سعر 335 ج.م بصافي 270 ج.م، أو ريكسونا 150 مل 275 ج.م، أو تريزيمي شامبو+بلسم 400 مل كود 6221155612182، أو صانسيلك شامبو+بلسم 350 مل كود 6221155611154 بسعر 184 ج.م، أو أي صنف يتضمن شامبو + بلسم معاً في نفس السطر)، يُعامل الصنف كـ (2 قطعة فيزيائية) ويطابق فوراً قاعدة الـ 2 قطعة وتمنح الجائزة المقررة مباشرة حتى لو طُبعت الكمية = 1 في بون الكاشير.
   - **حظر مضاعفة العبوات الفردية الكبيرة (Single Large Bottle Invariant - AIR-63)**: العبوات الفردية الكبيرة (بحجم 600 مل، 700 مل، 900 مل، 1 لتر، مثل "تريزيمي شامبو 600مل" أو "كلير 600مل" أو "صانسيلك 700مل") هي عبوات فردية عادية تباع بسعر مرتفع بطبيعتها (200-350 ج.م للعبوة الواحدة). يُحظر تماماً معاملتها كحزم مزدوجة أو مضاعفة كميتها (quantity) بناءً على سعرها المرتفع طالما لم يذكر في سطر الصنف صراحة أنه عرض مزدوج (مثل "شامبو + بلسم" أو "عرض 2ق" أو "باندل"). شراء 1 عبوة 600 مل = 1 قطعة فقط وتمنح فرصة/هدية واحدة فقط.
''';
        } else {
          categoryPackagingGuard = '''
1. [حوكمة أصناف وسلات شركة "$targetCompany" والعزل التام]:
   - كافة الأصناف المشتراة التابعة لشركة "$targetCompany" (سواء ألبان، زبادي، حليب، أجبان، عصائر، بقوليات، إلخ) والمشمولة بشروط العرض تُدرج في (extractedProducts) وتحسب في (targetCompanyTotal).
   - في عروض الإنفاق الإجمالي (by_spend): يُحسب إجمالي صافي الإنفاق لمنتجات شركة "$targetCompany" لمقارنته بالحد الأدنى المطلوب.
''';
        }

        promotionalRulesCondition =
            '''
- محرك القواعد والعروض الترويجية والجوائز المعتمدة (Promotional Rules Engine):
$rulesListFormatted

⚠️ تعليمات مطابقة القواعد الترويجية والعزل الصارم للشركات والعلامات (Strict Dynamic Rules & Tenant Isolation):
$categoryPackagingGuard
2. افحص بدقة أسماء الأصناف في الفاتورة مع مراعاة كافة الاختلافات الإملائية والطباعية في بونات الكاشير.
3. [تجميع العروض المتزامنة (Multi-Offer Bundling)]: إذا اشترى العميل أصنافاً تحقق أكثر من عرض ترويجي مختلف في نفس الفاتورة، قم بتضمين كافة معرفات القواعد المطابقة في حقل (matchedRuleIds) كقائمة (مثل: ["rule_3", "rule_5"])، وجمع إجمالي قيمة المكافآت المستحقة في (matchedRewardAmount)، وكتابة ملخص الجوائز في (matchedRewardValue).
4. [الهدية الأعلى قيمة أولاً]: إذا انطبقت أكثر من قاعدة على نفس المنتجات أو نفس مبلغ الإنفاق، ابدأ بالقاعدة ذات الهدية الأعلى قيمة (الفواتشر بقيمته النقدية، والهدية العينية بقيمتها في الكتالوج، والهدية بدون قيمة تأتي بعدها مرتبة بالمستوى الأعلى). امنحها ثم اخصم المبلغ الذي استخدمته، ولا تُمنح القاعدة الأقل إلا من المبلغ المتبقي فقط. لا تجمع أبداً هدية أقل على نفس المبلغ (مثال: 627 ج.م مع قواعد 450 و350 و150 = فواتشر قاعدة 450 مرة واحدة + هدية قاعدة 150 مرة واحدة من الباقي 177، وليس 4 × هدية قاعدة 150).
5. [مضاعفة الجوائز والفرص]: إذا كانت القاعدة تتيح المضاعفة، احسب عدد مرات تكرار العرض من المبلغ أو الكمية المتاحة لها فقط (بعد خصم ما استخدمته القواعد الأعلى قيمة) واضرب المكافأة بعدد المرات.
6. قم بتعبئة حقل (matchedRuleId) بمعرف القاعدة المطابقة الأولى، و(matchedRuleTitle) بعنوان القاعدة، و(matchedRewardType) بنوع المكافأة.
7. [العزل الصارم للأصناف واستهلاك الكميات]: كل صنف يطابق قاعدة علامته التجارية والشركة الراعية فقط، وتُخصم الكمية المستهلكة فوراً من السلة لمنع احتساب نفس القطعة في أكثر من عرض.
8. إذا لم تنطبق أي من هذه القواعد، اترك حقل (matchedRuleId) فارغاً "" وحقل (matchedRuleIds) كقائمة فارغة [].
''';
      }

      String branchSignaturesText = '';
      if (registeredBranches.isNotEmpty) {
        final sigsList = registeredBranches
            .map((b) {
              final s = b.receiptSignature;
              final codePart = b.branchCode.isNotEmpty
                  ? 'كود: "${b.branchCode}", '
                  : '';
              final cityPart = b.city.isNotEmpty
                  ? 'المدينة: "${b.city}", '
                  : '';
              final addrPart = b.address.isNotEmpty
                  ? 'العنوان: "${b.address}", '
                  : '';
              String sigPart = '';
              if (s != null && s.hasSignature) {
                sigPart =
                    'Store ID: "${s.storeId}", نسق الفاتورة/الباركود: "${s.receiptPattern}", نسق الـ POS: "${s.posNumberPattern}", الرقم الضريبي: "${s.taxNumber}", الهاتف: "${s.hotline}", كلمات الرأس: ${s.headerKeywords.join("/")}';
              }
              return '  * فرع "${b.branchName}" (${b.retailChainName}): [$codePart$cityPart$addrPart$sigPart]';
            })
            .join('\n');
        branchSignaturesText =
            '''
- دليل الفروع والبصمات الهيكلية المعتمدة لنقاط البيع (Store Branches & POS Signatures):
$sigsList

⚠️ تعليمات وقواعد أولوية مطابقة الفرع المعتمد (Mandatory Branch Matching Rules):
1. [أولوية مطلقة رقم 1]: طابق كود المتجر ورقم الـ POS المطبوع على الفاتورة (مثل "Store: 224" أو "Store: 243" أو "POS: 224" أو رقم المتجر ضمن كود المعاملة/الباركود مثل "93/3/224/...") مع دليل أكواد وبصمات الفروع المعتمدة أعلاه.
2. [تجاهل نصوص الإعلانات والافتتاحات في التذييل]: لا تستخدم أبداً العبارات الدعائية أو الإعلانات المطبوعة في تذييل الفاتورة أو أسفلها (مثل: "تم افتتاح فرع مدينة بدر" أو "زوروا فرعنا الجديد") لتحديد الفرع؛ فهذه إعلانات تسويقية عامة لجميع الفروع وليست الفرع الذي أصدر الفاتورة. الفرع الحقيقي المصدر هو المكتوب في رأس الفاتورة والمطابق لرقم المتجر (Store Code / POS).
3. [النتيجة]: إذا تطابق كود المتجر مع أي فرع من الفروع المعتمدة في القائمة (مثال: Store 224 يطابق فرع عجمي ستار المعتمد)، فيجب تعيين (isBranchMatched = true) وتعيين (branchDetected = اسم الفرع المعتمد المطابق للكود).
''';
      }

      String branchCondition = '';
      if (retailChainName.trim().isNotEmpty) {
        final chainList = retailChainName
            .split(RegExp(r'[\•\,\،\/\-\|\+]'))
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
        final chainClarification = chainList.length > 1
            ? 'تشمل أياً من السلاسل الآتية: [${chainList.join(" أو ")}] (أي فاتورة صادرة من أي سلسلة من هذه السلاسل معتمدة ومشمولة بالكامل، ويُحظر اعتبارها سلسلة غير مشمولة)'
            : '"$retailChainName"';

        if (!isAllBranches && allowedBranches.isNotEmpty) {
          branchCondition =
              '''
- السلسلة/السلاسل المعتمدة للحملة: $chainClarification.
- الفروع المعتمدة حصراً لهذا العرض: [${allowedBranches.join("، ")}].
- المطلوب للفرع والسلسلة: افحص رأس الفاتورة وكود المتجر (Store ID / POS) بدقة واستخرج اسم السلسلة في (storeChainDetected) واسم الفرع أو عنوانه أو رقمه في (branchDetected). إذا كانت الفاتورة صادرة من أحد الفروع المعتمدة المذكورة أعلاه أو تحمل كود المتجر لفرع معتمد، حدد (isBranchMatched = true). إذا كانت الفاتورة تابعة لأيٍّ من السلاسل المعتمدة المذكورة أعلاه (${chainList.join(" أو ")}), فلا تعتبرها أبداً سلسلة غير مشمولة بل حدد (isBranchMatched = true) طالما الفرع أو كود المتجر معتمد.
$branchSignaturesText
''';
        } else {
          branchCondition =
              '''
- السلسلة/السلاسل المعتمدة للحملة: $chainClarification (كافة الفروع مشمولة).
- المطلوب للفرع: استخرج اسم السلسلة في (storeChainDetected) والفرع في (branchDetected)، وحدد (isBranchMatched = true) إذا كانت تابعة لأيٍّ من هذه السلاسل المعتمدة.
$branchSignaturesText
''';
        }
      } else if (branchSignaturesText.isNotEmpty) {
        branchCondition = branchSignaturesText;
      }
      // 2.0.153: branch source rule (store code / header only, never footer ads).
      branchCondition = '$branchCondition\n${AiReceiptService.branchSourceRule}\n';

      String chancesCondition = '';
      if (allowMultipleChances) {
        final maxCapText = maxChancesPerReceipt > 0
            ? ' بحد أقصى $maxChancesPerReceipt بالفاتورة الواحدة'
            : '';
        if (multiplierBasis == 'quantity') {
          chancesCondition =
              '''
- مضاعفة الجوائز والفرص بناءً على كميات المنتجات: تتضاعف الجوائز والفرص طردياً مع تكرار ومضاعفة كمية المنتج المشروط بالفاتورة (مثال: شراء 1 قطعة = 1 هدية/فرصة، شراء 2 قطعة = 2 هدية/فرصتان، شراء 3 قطع = 3 هدايا/فرص)$maxCapText.
''';
        } else if (multiplierBasis == 'spend') {
          chancesCondition =
              '''
- مضاعفة فرص السحب واللعب بناءً على المبلغ: الحد الأدنى المطلوب هو $minimumSpend ج.م. كل مضاعف لهذا المبلغ من منتجات الشركة يمنح العميل فرصة إضافية$maxCapText.
''';
        } else {
          chancesCondition =
              '''
- مضاعفة الجوائز والفرص: تتضاعف الجوائز الفورية بمضاعفة كميات الأصناف المشروطة، وتتضاعف فرص السحب بمضاعفة قيمة الشراء ($minimumSpend ج.م)$maxCapText.
''';
        }
      }

      final String antiFraudMultiReceiptRule = allowComplementaryReceipts
          ? '- [بونات التكملة المتعددة في كادر واحد جنباً إلى جنب]: إذا احتوت الصورة على بونين كاشير مطبوعين إلكترونياً جنباً إلى جنب لنفس السوبرماركت واليوم لتكملة القيمة (أحدهما بون أساسي والآخر بون تكميلي مثل مدون عليه "تكملة الفاتورة"): استخرج رقمي البونين مدمجين بفاصل " + " في (receiptNumber) (مثال: "64/6/241/250926 + 109/8/241/250926")، واجمع كافة أصناف الشركة الراعية المؤهلة من كلا البونين في (extractedProducts)، واحسب إجمالي مجموع قيمتهما المشترك في (targetCompanyTotal) (مثال: 751.00 + 55.00 = 806.00 ج.م)، وطبّق العرض ومضاعفات الجوائز على الإجمالي التراكمي.'
          : '''- [معيار نزاهة واستقلالية الفاتورة الواحدة وحظر دمج البونات المنفصلة - AIR-61]:
  * يُحظر تماماً دمج أو جمع أكثر من بون كاشير منفصل (سواء تم تصويرهما جنباً إلى جنب في كادر واحد أو تم رفعهما كأجزاء منفصلة) لتجميع القيمة أو الوصول للحد الأدنى للإنفاق.
  * كل مطالبة أو معاملة يجب أن تستند إلى [فاتورة كاشير واحدة مستقلة بذاتها] برأس واحدة ورقم فاتورة واحد وتاريخ وتوقيت واحد وإجمالي واحد.
  * إذا ظهر في الصورة أو المرفقات أكثر من بون كاشير بأرقام مختلفة أو توقيتات مختلفة: عيّن فوراً isValid = false، ولا تجمع قيمهما، ولا تضع فاصل "+" في رقم الفاتورة، واكتب في (unfulfilledConditions): ["مخالفة معايير الأهلية: تم رصد محاولة دمج بونات شراء منفصلة ذات أرقام أو توقيتات مختلفة في معاملة واحدة. يشترط النظام استيفاء شروط العرض في فاتورة شراء واحدة مستقلة."]
  * الاستثناء الوحيد للصور المتعددة هو: التقاط [أجزاء متتابعة لنفس الفاتورة الفيزيائية الواحدة الطويلة] التي لا يتسع لها كادر الكاميرا، مع التطابق التام لرقم الفاتورة والفرع والتوقيت ومنع تكرار السطور المتداخلة (Cross-Seam Deduplication).''';

      String finalPromptText;
      if (customPrompt.trim().isNotEmpty) {
        String processedPrompt = customPrompt
            .replaceAll('{TARGET_COMPANY}', targetCompany)
            .replaceAll(
              '{REQUIRED_PRODUCTS}',
              productNames.withoutSpellings(requiredProducts).join(", "),
            )
            .replaceAll('{RETAIL_CHAIN}', retailChainName)
            .replaceAll('{BRANCHES}', allowedBranches.join(", "));

        if (minimumSpend > 0) {
          processedPrompt = processedPrompt.replaceAll(
            '{MIN_SPEND}',
            minimumSpend.toString(),
          );
        } else {
          // If no minimum spend is configured, clean up any {MIN_SPEND} clauses gracefully
          processedPrompt = processedPrompt
              .replaceAll(
                RegExp(
                  r'\n?-?\s*إجمالي المنتجات يجب أن يلبي الحد الأدنى\s*\{MIN_SPEND\}[^\n]*',
                ),
                '',
              )
              .replaceAll('{MIN_SPEND}', '0');
        }
        finalPromptText = processedPrompt;

        finalPromptText +=
            '''

تنبيهات إضافية هامة جداً:
1. ابحث عن تاريخ الشراء (Date / التاريخ) بالفاتورة واستخرجه بوضوح في حقل receiptDate (مثال: 22/07/2026)، ووقت الطباعة بنظام 24 ساعة في حقل receiptTime (مثال: 21:58)، ولو الوقت غير واضح اتركه فارغاً ولا تخمنه.
2. استخرج رقم الفاتورة أو Transaction ID أو كود العملية في حقل receiptNumber (مثال: TP0001000420897 أو 07611-019260005484 أو 120001000420897). $kFullReceiptNumberRuleAr إياك واستخراج رقم البطاقة الضريبية (ب.ض / Tax ID) أو السجل التجاري (س.ت / CR) كرقم للفاتورة.
3. استخرج اسم السلسلة والفرع من رأس الفاتورة بدقة.
$branchCondition
$catalogCondition
$productsCondition
$promotionalRulesCondition
$chancesCondition$multiPartInstructions

$subBrandsCondition
🛑 حوكمة العزل الحصري لعلامات الشركة الراعية والسلع الزراعية (AIR-71 & AIR-87):
- الفاتورة يتم تدقيقها حصرياً لصالح شركة: "$targetCompany".
- أي منتج بالفاتورة يتبع علامة تجارية أو شركة منافسة أو غير تابعة لـ "$targetCompany" (مثلاً: إذا كانت الشركة الراعية المراعي، فلا تحتسب منتجات جهينة أو لمار؛ وإذا كانت الراعية الدرة، فلا تحتسب هاينز أو قودي أو هارفست أو فاين فودز) يجب فوراً تعيينه: isTargetCompany = false واستبعاده كلياً من targetCompanyTotal ومن أي عرض ترويجي.
- 🛑 استبعاد الحبوب الزراعية والعطارة والفشار وأرز الشركات المستقلة (AIR-87):
  * شركة "الدرة" (Al-Durra / Dorra) هي شركة منتجات غذائية معبأة (صلصة، كاتشب، مايونيز، صصوصات، خل، مخلل، مربى، طحينة). يُحظر تماماً وبصرامة احتساب أي حبوب زراعية أو بهارات أو عطارة تحمل كلمة "ذرة" أو "درة" (مثل: "درة أم شوشة"، "ذرة أم شوشة"، "ذرة فشار"، "درة فشار"، "ذرة حب"، "فشار"، "بهارات"، "عطارة") كمنتج للدرة، ويجب تعيين isTargetCompany = false واستبعادها كلياً.
  * يُحظر تماماً على الذكاء الاصطناعي تخمين أو استبدال ماركات الأرز المطبوعة على الفاتورة (Zero-Hallucination)؛ فإذا كان الصنف المطبوع هو "الفراعنة ارز" أو "أرز الفراعنة" أو "أرز الساعة" أو "أرز ريحانة"، يجب نقله كما هو باسمه الحقيقي مع تعيين isTargetCompany = false لعدم تبعيته للدرة، ويُمنع منعاً باتاً تسميته "الدرة ارز".
$multipackRuleCondition
- الأصناف المشروعة في (extractedProducts) مع (isTargetCompany = true) هي فقط الأصناف التابعة لشركة "$targetCompany".

🛑 استراتيجية الفلترة الموجهة والمسح السريع الفائق (Targeted Fast-Scan Strategy):
- ركز فورياً على رأس الفاتورة (Header) لاستخراج السلسلة والفرع وتاريخ الشراء ورقم الفاتورة.
- عند قراءة أسطر المشتريات: ركز حصراً على أسطر منتجات وععلامات شركة "$targetCompany" المشروطة، وتجاهل أي أسطر عامة أخرى (كاللحوم والخضار والفاكهة والمخبوزات والمنظفات غير التابعة) ولا تدرجها في extractedProducts، وذلك لتسريع الاستجابة والتركيز على منتجات العرض فقط.

🛑 تعليمات مكافحة التزوير والرفض الأمني (Anti-Fraud & Genuine Receipt Policy):
- [بون الكاشير الإلكتروني]: الفواتير المقبولة فقط (isValid = true) هي بونات الكاشير الحرارية أو الإلكترونية المطبوعة آلياً من أنظمة ونقاط البيع المعتمدة (Thermal POS Receipts).
- [ملاحظات وهوامش البروموتر/الكاشير]: إذا كان أصل الفاتورة بون كاشير مطبوع إلكترونياً، وتوجد عليه كتابة يدوية في الهوامش أو الرأس مثل "تم تسليم الهدية" أو "تكملة الفاتورة" أو "تم استلام 2 فوتشر" أو توقيع أو علامة استلام أو رقم تليفون أو علامات صح، فهذا بون كاشير أصلي معتمد وسليم (isThermalPosReceipt = true و isHandwritten = false و isTampered = false) ويجب قبوله.
$antiFraudMultiReceiptRule
- [كشف الفواتير المحررة يدوياً]: إذا كانت الفاتورة نفسها مسودة أو محررة بالكامل في دفتر يدوي وبنودها وأسعارها مكتوبة باليد، عيّن isHandwritten = true و isThermalPosReceipt = false و isValid = false واكتب رسالة رفض واضحة: "عذراً، تم رفض الفاتورة لأنها محررة بخط اليد. العرض يشترط بون كاشير مطبوع إلكترونياً من ماكينة السوبرماركت."
- [كشف الشطب والتلاعب في الأرقام]: إذا وجد شطب أو تلاعب وتعديل يدوي في أرقام وأسعار الأصناف المطبوعة لتغيير قيمتها، عيّن isTampered = true و isValid = false.
- [كشف تصوير الشاشات]: إذا كانت الصورة ملتقطة لشاشة هاتف أو حاسوب، عيّن isScreenCapture = true و isValid = false.

⚠️ تعليمات استخراج أسعار الأصناف والكميات والخصومات بدقة (Strict Unit Price & Discount Rules):
- يجب أن يحتوي حقل (price) دائماً على سعر بيع القطعة الواحدة فقط (Unit Price).
- [محاذاة السطور والباركود والكمية الحسابية - POS Row Alignment & AIR-26]:
  * في بونات السوبرماركت (خاصة جملة ماركت وفتح الله وكارفور)، تقع الكمية وسعر الوحدة والباركود في سطر أرقام الصنف: [القيمة] [السعر] [الكمية] [الباركود]، إما على نفس سطر الاسم أو في السطر اللي تحت الاسم مباشرة لو الاسم مطبوع في سطر لوحده (راجع قاعدة ربط اسم الصنف بسطر أرقامه - TAG-84).
  * احذر بشدة من قراءة كمية من السطر الذي يعلو أو يلي سطر الصنف! (مثلاً: إذا كان السطر السابق يحتوي على كمية 3 وسعر 3.33 وإجمالي 10.00، والسطر الحالي هو "(كلير شامبو رجالى 360مل (وفر JR)" بسعر 134.00 وإجمالي 134.00 وكمية 1 وباركود 6221155210517، فالكمية حتماً 1 قطعة فقط).
  * تحقق دائماً من المعادلة: الكمية = إجمالي السطر ÷ سعر الوحدة. إذا كان الإجمالي 134.00 والسعر 134.00 فالكمية = 1 وتمنح 1 هدية كلير 90 مل.
- إذا اشترى العميل كمية (quantity = 2 أو أكثر)، وكان المطبوع في الفاتورة هو إجمالي السطر (مثل 2 × 115 = 230 أو 198 بعد الخصم)، فيجب وضع سعر القطعة الصافي في (price) = 99.0 ج.م، وسعر القطعة الأصلي في (originalPrice) = 115.0 ج.م، وقيمة الخصم للقطعة الواحدة في (discountAmount) = 16.0 ج.م، وإجمالي السطر في (totalLinePrice) = 198.0 ج.م.
- إياك أن تضع إجمالي السطر كسعر للقطعة في حقل price عند وجود كمية أكبر من 1!

تأكد من إرجاع النتيجة بصيغة JSON المحتوي على الحقول المفروضة:
isValid (boolean), receiptNumber (string), targetCompanyTotal (number), receiptDate (string), receiptTime (string), storeChainDetected (string), branchDetected (string), isBranchMatched (boolean), isHandwritten (boolean), isThermalPosReceipt (boolean), isTampered (boolean), isScreenCapture (boolean), chancesEarned (integer), message (string).
''';
      } else {
        finalPromptText =
            '''
        أنت مساعد ذكي ومدقق مالي وأمني فائق الدقة متخصص في فحص وتدقيق فواتير السوبر ماركت وكشف التزوير لعروض "$targetCompany".
        قم بتحليل صورة الفاتورة المرفقة فورياً وبأقصى سرعة واستخرج البيانات التالية:
        
        1. "رأس الفاتورة والفرع": استخرج اسم سلسلة السوبرماركت في (storeChainDetected)، واسم أو رقم أو عنوان الفرع في (branchDetected).
        $branchCondition
        2. "رقم الفاتورة" (Receipt Number أو Transaction ID). قد يكون رقم البون أو التركيبة المطبوعة في الأعلى أو الأسفل (مثال: 295/8/211/220726)، ابحث عنه بدقة واستخرجه. $kFullReceiptNumberRuleAr
        3. "تاريخ الشراء" (Receipt Date). استخرج تاريخ اليوم في حقل receiptDate (مثال: 22/07/2026)، ووقت الطباعة بنظام 24 ساعة في حقل receiptTime (مثال: 21:58)، ولو الوقت غير واضح اتركه فارغاً ولا تخمنه.
        4. $catalogCondition
        5. $productsCondition
        6. $promotionalRulesCondition
        7. احسب الإجمالي المؤهل للحملة في حقل (targetCompanyTotal).
        8. $chancesCondition$multiPartInstructions
        
        $subBrandsCondition
        🛑 حوكمة العزل الحصري لعلامات الشركة الراعية والسلع الزراعية (AIR-71 & AIR-87):
        - الفاتورة يتم تدقيقها حصرياً لصالح شركة: "$targetCompany".
        - أي منتج بالفاتورة يتبع علامة تجارية أو شركة منافسة أو غير تابعة لـ "$targetCompany" (مثلاً: إذا كانت الشركة الراعية المراعي، فلا تحتسب منتجات جهينة أو لمار؛ وإذا كانت الراعية الدرة، فلا تحتسب هاينز أو قودي أو هارفست أو فاين فودز) يجب فوراً تعيينه: isTargetCompany = false واستبعاده كلياً من targetCompanyTotal ومن أي عرض ترويجي.
        - 🛑 استبعاد الحبوب الزراعية والعطارة والفشار وأرز الشركات المستقلة (AIR-87):
          * شركة "الدرة" (Al-Durra / Dorra) هي شركة منتجات غذائية معبأة (صلصة، كاتشب، مايونيز، صوصات، خل، مخلل، مربى، طحينة). يُحظر تماماً وبصرامة احتساب أي حبوب زراعية أو بهارات أو عطارة تحمل كلمة "ذرة" أو "درة" (مثل: "درة أم شوشة"، "ذرة أم شوشة"، "ذرة فشار"، "درة فشار"، "ذرة حب"، "فشار"، "بهارات"، "عطارة") كمنتج للدرة، ويجب تعيين isTargetCompany = false واستبعادها كلياً.
          * يُحظر تماماً على الذكاء الاصطناعي تخمين أو استبدال ماركات الأرز المطبوعة على الفاتورة (Zero-Hallucination)؛ فإذا كان الصنف المطبوع هو "الفراعنة ارز" أو "أرز الفراعنة" أو "أرز الساعة" أو "أرز ريحانة"، يجب نقله كما هو باسمه الحقيقي مع تعيين isTargetCompany = false لعدم تبعيته للدرة، ويُمنع منعاً باتاً تسميته "الدرة ارز".
        - الأصناف المشروعة في (extractedProducts) مع (isTargetCompany = true) هي فقط الأصناف التابعة لشركة "$targetCompany".

        🛑 استراتيجية الفلترة الموجهة والمسح السريع الفائق (Targeted Fast-Scan Strategy):
        - ركز فورياً على رأس الفاتورة (Header) لاستخراج السلسلة والفرع وتاريخ الشراء ورقم الفاتورة.
        - عند قراءة أسطر المشتريات: ركز حصراً على أسطر منتجات وعلامات شركة "$targetCompany" المشروطة، وتجاهل أي أسطر عامة أخرى (كاللحوم والخضار والفاكهة والمخبوزات والمنظفات غير التابعة) ولا تدرجها في extractedProducts، وذلك لتسريع الاستجابة والتركيز على منتجات العرض فقط.
        
        🛑 تعليمات مكافحة التزوير والرفض الأمني (Anti-Fraud & Genuine Receipt Policy):
        - [بون الكاشير الإلكتروني]: الفواتير المقبولة فقط (isValid = true) هي بونات الكاشير الحرارية أو الإلكترونية المطبوعة آلياً من أنظمة ونقاط البيع المعتمدة (Thermal POS Receipts).
        - [ملاحظات وهوامش البروموتر/الكاشير]: إذا كان أصل الفاتورة بون كاشير مطبوع إلكترونياً، وتوجد عليه كتابة يدوية في الهوامش أو الرأس مثل "تم تسليم الهدية" أو "تكملة الفاتورة" أو "تم استلام 2 فوتشر" أو توقيع أو علامة استلام أو رقم تليفون أو علامات صح، فهذا بون كاشير أصلي معتمد وسليم (isThermalPosReceipt = true و isHandwritten = false و isTampered = false) ويجب قبوله.
        $antiFraudMultiReceiptRule
        - [كشف الفواتير المحررة يدوياً]: إذا كانت الفاتورة نفسها مسودة أو محررة بالكامل في دفتر يدوي وبنودها وأسعارها مكتوبة باليد، عيّن isHandwritten = true و isThermalPosReceipt = false و isValid = false واكتب رسالة رفض واضحة: "عذراً، تم رفض الفاتورة لأنها محررة بخط اليد. العرض يشترط بون كاشير مطبوع إلكترونياً من ماكينة السوبرماركت."
        - [كشف الشطب والتلاعب في الأرقام]: إذا وجد شطب أو تلاعب وتعديل يدوي في أرقام وأسعار الأصناف المطبوعة لتغيير قيمتها، عيّن isTampered = true و isValid = false.
        - [كشف تصوير الشاشات]: إذا كانت الصورة ملتقطة لشاشة هاتف أو حاسوب، عيّن isScreenCapture = true و isValid = false.
        
        ⚠️ تعليمات استخراج أسعار الأصناف والكميات والخصومات بدقة (Strict Unit Price & Discount Rules):
        - يجب أن يحتوي حقل (price) دائماً على سعر بيع القطعة الواحدة فقط (Unit Price).
        - [محاذاة السطور والباركود والكمية الحسابية - POS Row Alignment & AIR-26]:
          * في بونات السوبرماركت (خاصة جملة ماركت وفتح الله وكارفور)، تقع الكمية وسعر الوحدة والباركود في سطر أرقام الصنف: [القيمة] [السعر] [الكمية] [الباركود]، إما على نفس سطر الاسم أو في السطر اللي تحت الاسم مباشرة لو الاسم مطبوع في سطر لوحده (راجع قاعدة ربط اسم الصنف بسطر أرقامه - TAG-84).
          * احذر بشدة من قراءة كمية من السطر الذي يعلو أو يلي سطر الصنف! (مثلاً: إذا كان السطر السابق يحتوي على كمية 3 وسعر 3.33 وإجمالي 10.00، والسطر الحالي هو "(كلير شامبو رجالى 360مل (وفر JR)" بسعر 134.00 وإجمالي 134.00 وكمية 1 وباركود 6221155210517، فالكمية حتماً 1 قطعة فقط).
          * تحقق دائماً من المعادلة: الكمية = إجمالي السطر ÷ سعر الوحدة. إذا كان الإجمالي 134.00 والسعر 134.00 فالكمية = 1 وتمنح 1 هدية كلير 90 مل.
        - إذا اشترى العميل كمية (quantity = 2 أو أكثر)، وكان المطبوع في الفاتورة هو إجمالي السطر (مثل 2 × 115 = 230 أو 198 بعد الخصم)، فيجب:
          * وضع سعر القطعة الواحدة الصافي في (price) = 99.0 ج.م (وليس 198).
          * وضع سعر القطعة الأصلي قبل الخصم في (originalPrice) = 115.0 ج.م (وليس 230).
          * وضع قيمة الخصم للقطعة الواحدة في (discountAmount) = 16.0 ج.م (وليس 32).
          * وضع إجمالي السطر المدفوع في (totalLinePrice) = 198.0 ج.م.
        - إياك أن تضع إجمالي السطر كسعر للقطعة في حقل price عند وجود كمية أكبر من 1!
        
        شروط الموافقة (isValid = true):
        - يجب أن تكون الصورة لبون كاشير إلكتروني مطبوع أصلي وحقيقي ومقروء وغير مكتوب باليد (isThermalPosReceipt = true و isHandwritten = false).
        - يجب أن يكون "رقم الفاتورة" واضحاً وموجوداً.
        - يجب أن تكون الفاتورة سارية وتحتوي على تاريخ شراء واضح.
        - يجب أن تشتمل الفاتورة على منتجات مؤهلة للعرض من "$targetCompany" وفق الشروط المحددة أعلاه.
        - يجب أن تكون صادرة من السلسلة والفرع المعتمدين للعرض (isBranchMatched = true).
        
        في حقل الـ (message)، قم بكتابة تقرير باللغة العربية موجز ودقيق بنتيجة الفحص.
      ''';
      }

      finalPromptText = AiReceiptService.withPosLinePairingRule(finalPromptText);
      finalPromptText = AiReceiptService.withPosPrintedDiscountRule(finalPromptText);
      final prompt = TextPart(finalPromptText);

      final aiStopwatch = Stopwatch()..start();
      final targetModel = forceDeepAudit ? _deepAuditModel : _fastModel;
      final primaryFallback = forceDeepAudit ? _model : _fallbackModel1;
      final contentParts = [
        Content.multi([prompt, ...allImageParts]),
      ];

      // 2.0.148+209 / 2.0.171+232: a re-tap while the same call is still
      // running joins it; once it has finished, the next upload re-reads.
      // Fast tier only; forensic unchanged.
      // Admin forced deep re-scan always runs fresh.
      final scanKey = forceDeepAudit
          ? null
          : _scanCacheKey(targetModel.model, finalPromptText, allImageParts);
      remoteResponse = await _dedupedGenerate(
        scanKey,
        () => _firstCheck(
          targetModel,
          primaryFallback,
          _fallbackModel2,
          contentParts,
        ),
      );
      aiStopwatch.stop();
      aiDurationMs = aiStopwatch.elapsedMilliseconds;
      pipelineTier = forceDeepAudit ? 'deep_reasoning_tier' : 'fast_tier';
      }

      final String? modelText = syntheticModelText ?? remoteResponse?.text;
      if (modelText != null && modelText.trim().isNotEmpty) {
        final dartStopwatch = Stopwatch()..start();
        final Map<String, dynamic> jsonMap = _cleanAndParseJson(modelText);
        var result = AiReceiptAnalysisResult.fromJson(
          jsonMap,
          durationMs: stopwatch.elapsedMilliseconds,
          targetCompany: targetCompany,
          targetBrands: resolvedRequiredProducts,
        );

        // 🛑 Strict Dart Anti-Fraud Gatekeeper
        if (result.isHandwritten ||
            !result.isThermalPosReceipt ||
            result.isTampered ||
            result.isScreenCapture) {
          final List<String> reasons = List<String>.from(
            result.unfulfilledConditions,
          );
          String fraudMsg = '';
          if (result.isHandwritten) {
            fraudMsg =
                'عذراً، تم رفض الفاتورة لأنها محررة بخط اليد. العرض يشترط حصراً بون كاشير مطبوع إلكترونياً من ماكينة السوبرماركت.';
            if (!reasons.contains(
              'فاتورة محررة يدوياً وغير مطبوعة إلكترونياً من الكاشير',
            )) {
              reasons.insert(
                0,
                'فاتورة محررة يدوياً وغير مطبوعة إلكترونياً من الكاشير',
              );
            }
          } else if (result.isTampered) {
            fraudMsg =
                'عذراً، تم رفض الفاتورة لوجود اشتباه في تلاعب أو شطب وتعديل يدوي في الأرقام والأسعار.';
            if (!reasons.contains('اشتباه في تلاعب أو تعديل يدوي للأرقام')) {
              reasons.insert(0, 'اشتباه في تلاعب أو تعديل يدوي للأرقام');
            }
          } else if (result.isScreenCapture) {
            fraudMsg =
                'عذراً، تم رفض الصورة لأنها ملتقطة من شاشة إلكترونية. يرجى تصوير أصل الفاتورة الورقية المطبوعة مباشرة.';
            if (!reasons.contains('صورة ملتقطة من شاشة إلكترونية')) {
              reasons.insert(0, 'صورة ملتقطة من شاشة إلكترونية');
            }
          } else if (!result.isThermalPosReceipt) {
            fraudMsg =
                'عذراً، المستند المرفق ليس بون كاشير إلكتروني مطبوع معتمد.';
            if (!reasons.contains(
              'المستند المرفق ليس بون كاشير إلكتروني معتمد',
            )) {
              reasons.insert(0, 'المستند المرفق ليس بون كاشير إلكتروني معتمد');
            }
          }

          result = result.copyWith(
            isValid: false,
            chancesEarned: 0,
            message: fraudMsg.isNotEmpty ? fraudMsg : result.message,
            unfulfilledConditions: reasons,
          );
        }

        // 🛑 Strict Dart Anti-Fraud & Single-Receipt Integrity Gatekeeper (AIR-61)
        if (!allowComplementaryReceipts) {
          final rawReceiptNum = result.receiptNumber.trim();
          final hasMultiReceiptDelimiter = rawReceiptNum.contains('+') ||
              rawReceiptNum.contains(' + ') ||
              rawReceiptNum.contains(' و ') ||
              rawReceiptNum.contains(' AND ') ||
              rawReceiptNum.contains(' and ');

          final hasMultiReceiptInMessage = result.message.contains('بونين') ||
              result.message.contains('بونات مدمجة') ||
              result.message.contains('فاتورتين') ||
              result.message.contains('بون تكميلي') ||
              result.message.contains('تكملة الفاتورة');

          final hasMultiReceiptViolation = result.unfulfilledConditions.any(
            (c) => c.contains('دمج بونات') || c.contains('بونات شراء منفصلة') || c.contains('فاتورة واحدة مستقلة'),
          );

          if (hasMultiReceiptDelimiter || (hasMultiReceiptInMessage && result.isValid) || hasMultiReceiptViolation) {
            final List<String> reasons = List<String>.from(result.unfulfilledConditions);
            const violationReason = 'مخالفة معايير الأهلية: تم رصد محاولة دمج بونات شراء منفصلة ذات أرقام أو توقيتات مختلفة في معاملة واحدة. يشترط النظام استيفاء شروط العرض في فاتورة شراء واحدة مستقلة.';
            if (!reasons.contains(violationReason)) {
              reasons.insert(0, violationReason);
            }

            result = result.copyWith(
              isValid: false,
              chancesEarned: 0,
              message: 'عذراً، تم رفض العملية: غير مسموح بدمج أو تجميع أكثر من بون شراء منفصل لاستيفاء قيمة العرض. يشترط النظام استيفاء شروط العرض في فاتورة شراء واحدة مستقلة.',
              unfulfilledConditions: reasons,
            );
          }
        }

        // TAG-179: the message was written for an accepted receipt, so it is
        // wrong if the final amount turns out to be short.
        var acceptedText = result.isValid;

        // Cross-seam line deduplication for genuine multi-part long receipts (AIR-39 & AIR-61)
        // When allowComplementaryReceipts is enabled, separate receipts legitimately contain repeated purchases
        // of the same product (e.g. buying another CDM chocolate to complete the required spend).
        if (!allowComplementaryReceipts && additionalImagesBytes.isNotEmpty && result.extractedProducts.isNotEmpty) {
          result = result.copyWith(
            extractedProducts: deduplicateCrossSeamProducts(result.extractedProducts),
          );
        }

        // TAG-157: the catalog products these lines can name come from the
        // server (the phone no longer reads the whole catalog), with the
        // whole catalog's vocabulary. Everything below runs on them as it did
        // on the whole catalog.
        CatalogVocabulary? serverVocabulary;
        if (catalogForLines != null &&
            catalogProducts.isEmpty &&
            catalogBarcodeMap.isEmpty &&
            result.extractedProducts.isNotEmpty) {
          final fromServer = await catalogForLines(result.extractedProducts);
          if (fromServer != null) {
            catalogProducts = fromServer.products;
            catalogBarcodeMap = fromServer.barcodeMap;
            serverVocabulary = fromServer.vocabulary;
          }
        }

        // AIR-71: Generic Multipack Brand Isolation Guard
        // If target company is Cadbury / Mondelez, generic multipacks (like "مالتي باك شوكولات")
        // without an explicit brand token must be disqualified (isTargetCompany = false).
        final isMondelezTenant = isMondelezTargetCompany(targetCompany);
        final Set<String> catalogBarcodeSet = catalogBarcodeMap.values
            .map((b) => b.trim())
            .where((b) => b.isNotEmpty)
            .toSet();

        if (isMondelezTenant && result.extractedProducts.isNotEmpty) {
          const mondelezTokens = [
            'كادبوري', 'كدبوري', 'cadbury',
            'ديري ميلك', 'ديرى ميلك', 'dairy milk',
            'مورو', 'moro',
            'بابلي', 'بابلى', 'bubbly',
            'اوريو', 'أوريو', 'oreo',
            'بوريو',
            'ماندولين', 'مندولين', 'mandolin',
            'فليك', 'flake',
            'سي دي ام', 'سى دى ام', 'cdm',
            'توك', 'tuc',
            'ترايدنت', 'trident',
            'كلورتس', 'clorets',
            'هولز', 'halls',
            'تانج', 'tang',
          ];

          final sanitizedProducts = result.extractedProducts.map((p) {
            final nameLower = p.name.toLowerCase();
            final isGenericMultipack = (nameLower.contains('مالتي باك') || nameLower.contains('مالتى باك')) &&
                (nameLower.contains('شوكول') || nameLower.contains('شكول') || nameLower.contains('choc'));

            if (isGenericMultipack && p.isTargetCompany &&
                !catalogBarcodeSet.contains(p.barcode.trim())) {
              final hasExplicitBrand = mondelezTokens.any((token) => nameLower.contains(token));
              if (!hasExplicitBrand) {
                return p.copyWith(isTargetCompany: false);
              }
            }
            return p;
          }).toList();

          result = result.copyWith(extractedProducts: sanitizedProducts);
        }

        // AIR-79: ADCO Tenant Guard - Strictly exclude Clorox items (Clorox is not ADCO; ADCO brand is Clorel)
        final isAdcoTenant = targetCompany.contains('ادكو') ||
            targetCompany.contains('إدكو') ||
            targetCompany.toLowerCase().contains('adco');

        if (isAdcoTenant && result.extractedProducts.isNotEmpty) {
          final sanitizedProducts = result.extractedProducts.map((p) {
            final nameLower = p.name.toLowerCase();
            final isClorox = nameLower.contains('كلوركس') || nameLower.contains('clorox');

            if (isClorox && p.isTargetCompany) {
              return p.copyWith(isTargetCompany: false);
            }
            return p;
          }).toList();

          result = result.copyWith(extractedProducts: sanitizedProducts);
        }

        // AIR-80: Shoman & Al-Dorra Umbrella Brand Governance and Competitor Sauce Isolation Guard
        final isShomanTenant = targetCompany.contains('شومان') ||
            targetCompany.toLowerCase().contains('shoman') ||
            targetCompany.toLowerCase().contains('shouman');
        final isDorraTenant = targetCompany.contains('الدرة') ||
            targetCompany.contains('الدره') ||
            targetCompany.contains('درة') ||
            targetCompany.contains('دره') ||
            targetCompany.toLowerCase().contains('dorra') ||
            targetCompany.toLowerCase().contains('durra');

        if ((isShomanTenant || isDorraTenant) && result.extractedProducts.isNotEmpty) {
          final sanitizedProducts = result.extractedProducts.map((p) {
            final nameLower = p.name.toLowerCase();
            final hasDorra = RegExp(
              r'(^|\s)(الدرة|الدره|درة|دره|د\s*ر\s*[هة]|dorra|durra)(\s|$)',
              caseSensitive: false,
            ).hasMatch(nameLower);
            final hasSeyidoglu = nameLower.contains('سيد اوغلو') ||
                nameLower.contains('سيد أوغلو') ||
                nameLower.contains('اوغلو') ||
                nameLower.contains('seyidoglu');
            final hasShoman = nameLower.contains('شومان') ||
                nameLower.contains('shoman') ||
                nameLower.contains('shouman');
            final hasAuthorizedBrand = hasShoman || hasDorra || hasSeyidoglu;

            final hasOtherCompetitor = nameLower.contains('هاينز') ||
                nameLower.contains('heinz') ||
                nameLower.contains('قودي') ||
                nameLower.contains('goody') ||
                nameLower.contains('هارفست') ||
                nameLower.contains('harvest') ||
                nameLower.contains('فاين فودز') ||
                nameLower.contains('كنور') ||
                nameLower.contains('امريكانا') ||
                nameLower.contains('أمريكانا');

            final isAgriculturalCornOrSpice = nameLower.contains('شوشة') ||
                nameLower.contains('شوشه') ||
                nameLower.contains('فشار') ||
                nameLower.contains('حبوب') ||
                nameLower.contains('عطارة') ||
                nameLower.contains('عطاره') ||
                nameLower.contains('بهارات') ||
                nameLower.contains('بذور') ||
                nameLower.contains('فلفل ص') ||
                nameLower.contains('باودر') ||
                nameLower.contains('كمون') ||
                nameLower.contains('فانيليا') ||
                nameLower.contains('دريم') ||
                nameLower.contains('شوكولاتة') ||
                nameLower.contains('شوكولاته') ||
                nameLower.contains('كاكاو') ||
                (nameLower.contains('ذرة') &&
                    !nameLower.contains('صلصة') &&
                    !nameLower.contains('كاتشب') &&
                    !nameLower.contains('صوص') &&
                    !nameLower.contains('مربى') &&
                    !nameLower.contains('معجون') &&
                    !nameLower.contains('خل') &&
                    !nameLower.contains('مايونيز') &&
                    !nameLower.contains('طحينة') &&
                    !nameLower.contains('حلاوة'));

            final isIndependentGrainOrRice = nameLower.contains('فراعنة') ||
                nameLower.contains('الفراعنة') ||
                nameLower.contains('الساعة') ||
                nameLower.contains('الساعه') ||
                nameLower.contains('ريحانة') ||
                nameLower.contains('ريحانه') ||
                nameLower.contains('ارز') ||
                nameLower.contains('أرز');

            if (hasOtherCompetitor || isAgriculturalCornOrSpice || isIndependentGrainOrRice) {
              return p.copyWith(isTargetCompany: false);
            }
            if (hasAuthorizedBrand) {
              return p.copyWith(isTargetCompany: true);
            }
            return p;
          }).toList();

          result = result.copyWith(extractedProducts: sanitizedProducts);
          if (!result.extractedProducts.any((p) => p.isTargetCompany)) {
            result = result.copyWith(
              targetCompanyTotal: 0.0,
              matchedRuleId: '',
              matchedRuleIds: const [],
              matchedRuleTitle: '',
              matchedRewardValue: '',
              matchedRewardAmount: 0.0,
            );
          }
        }

        // TAG-126 (AIR-91): a line read with no barcode gets its catalog
        // barcode before the rules judge it (strict TAG-102 matching).
        final List<CatalogProductRef> fillCatalog = catalogProducts.isNotEmpty
            ? catalogProducts
            : [
                for (final e in catalogBarcodeMap.entries)
                  CatalogProductRef(name: e.key, barcode: e.value),
              ];
        // TAG-153 (AIR-94): the catalog's own words, built once for all lines.
        late final fillVocabulary = serverVocabulary ??
            CatalogVocabulary.of([
              for (final c in fillCatalog)
                if (c.barcode.trim().isNotEmpty) c.name,
            ]);
        if (promotionalRules.isNotEmpty && result.extractedProducts.isNotEmpty) {
          final catalog = fillCatalog;
          final filled = await PromotionalRuleMatcher.fillMissingBarcodes(
            products: result.extractedProducts,
            catalog: catalog,
            rules: promotionalRules,
            vocabulary: serverVocabulary,
          );
          if (!identical(filled, result.extractedProducts)) {
            result = result.copyWith(extractedProducts: filled);
          }
        }

        // TAG-101: set-backed rules (products in events/{id}/products) get the
        // members these lines hit, as the claim does on the server.
        if (ProductSetMembership.needsMembers(promotionalRules) && result.extractedProducts.isNotEmpty) {
          promotionalRules = await ProductSetMembership.hydrate(promotionalRules, result.extractedProducts);
        }

        if (spendLadderMode == 'consuming') {
          final hasSpendRules = promotionalRules.any(PromotionalRuleMatcher.isConsumingSpendRule);
          if (!hasSpendRules) {
            result = result.copyWith(
              extractedProducts: [
                for (final product in result.extractedProducts)
                  if (product.isTargetCompany) product.copyWith(isTargetCompany: false) else product,
              ],
              targetCompanyTotal: 0,
              chancesEarned: 0,
              isValid: false,
              unfulfilledConditions: [
                ...result.unfulfilledConditions,
                PromotionalRuleMatcher.missingSpendRulesMessage,
              ],
            );
          } else {
            final cleared = PromotionalRuleMatcher.clearUnprovenCompanyFlags(
              products: result.extractedProducts,
              rules: promotionalRules,
            );
            final totals = PromotionalRuleMatcher.spendTotals(
              products: cleared,
              rules: promotionalRules,
              spendLadderMode: spendLadderMode,
            );
            result = result.copyWith(
              extractedProducts: cleared,
              targetCompanyTotal: totals.eligibleNet,
            );
          }
        }

        // Auto-heal targetCompanyTotal if sum of extracted target products exceeds it (AIR-58).
        // A consuming ladder already stored the net of explicit members. This gross
        // sum stays on the exclusive path.
        // TAG-177 (AIR-99): a total read higher than its own lines is lowered too.
        if (spendLadderMode != 'consuming') {
          result = result.copyWith(
            targetCompanyTotal: companyTotalFromLines(
              products: result.extractedProducts,
              readTotal: result.targetCompanyTotal,
              alwaysFromLines: isMondelezTenant || isAdcoTenant || isShomanTenant || isDorraTenant,
            ),
          );
        }

        // Calculate / enforce chances & rewards earned based on quantity and spend multipliers (AIR-83)
        int calculatedChances = result.chancesEarned;
        // Exclusive ladders keep the remainder tier even when Smart Multipliers
        // is off, so the final chance clamp must not fold that award back to 1.
        final bool exclusiveLadder = EventModel.normalizeSpendLadderMode(spendLadderMode) != 'consuming' &&
            PromotionalRuleMatcher.hasExclusiveSpendLadder(promotionalRules);
        if (result.isValid) {
          // Pre-resolve deterministic rule matches from Dart engine (AIR-83)
          final dartMatchedRules = promotionalRules.isNotEmpty
              ? PromotionalRuleMatcher.matchAllWithMultipliers(
                  result: result,
                  promotionalRules: promotionalRules,
                  allowCampaignMultipliers: allowMultipleChances,
                  maxUnitsPerReceipt: maxChancesPerReceipt,
                  spendLadderMode: spendLadderMode,
                )
              : <MatchedPromotionalRuleResult>[];

          final hasSpendRuleMatch = dartMatchedRules.any((r) => r.rule.isSpendBased);
          final hasAnyRuleMatch = dartMatchedRules.isNotEmpty;

          if (hasSpendRuleMatch) {
            // Spend-rule quantity isolation (AIR-83): When a rule is spend-based
            // (e.g. 150 EGP with Halawa prerequisite), chances MUST strictly depend on spend.
            // Piece counts (quantity) in the basket must NEVER inflate chances!
            final ruleTotalChances = dartMatchedRules.fold<int>(0, (sum, r) => sum + PromotionalRuleMatcher.matchedRuleUnits(r));
            calculatedChances = ruleTotalChances > 0 ? ruleTotalChances : 1;
            // A cap of 1 is the old "multipliers off" clamp and must not drop
            // the remainder tier. A cap the campaign set above 1 still binds.
            final bool keepRemainder = exclusiveLadder && maxChancesPerReceipt <= 1;
            if (!keepRemainder && maxChancesPerReceipt > 0 && calculatedChances > maxChancesPerReceipt) {
              calculatedChances = maxChancesPerReceipt;
            }
          } else if (hasAnyRuleMatch) {
            // Pure quantity-based rules (e.g. buy 2 get 1)
            final ruleTotalChances = dartMatchedRules.fold<int>(0, (sum, r) => sum + PromotionalRuleMatcher.matchedRuleUnits(r));
            calculatedChances = ruleTotalChances > 0 ? ruleTotalChances : 1;
            if (maxChancesPerReceipt > 0 && calculatedChances > maxChancesPerReceipt) {
              calculatedChances = maxChancesPerReceipt;
            }
          } else if (promotionalRules.isNotEmpty) {
            // Campaign has promotional rules, but none matched -> zero fallback prize (Rule 10)
            calculatedChances = 0;
          } else {
            // Campaign without promotional rules: evaluate based on general campaign spend & quantity settings
            int spendChances = 1;
            if (minimumSpend > 0 && result.targetCompanyTotal >= minimumSpend) {
              if (allowMultipleChances &&
                  (multiplierBasis == 'spend' || multiplierBasis == 'both')) {
                final computed = (result.targetCompanyTotal / minimumSpend).floor();
                spendChances = computed > 0 ? computed : 1;
                if (maxChancesPerReceipt > 0 && spendChances > maxChancesPerReceipt) {
                  spendChances = maxChancesPerReceipt;
                }
              }
            }

            int quantityMultiplier = 1;
            if (allowMultipleChances &&
                (multiplierBasis == 'quantity' || multiplierBasis == 'both')) {
              final targetItems = result.extractedProducts
                  .where((p) => p.isTargetCompany)
                  .toList();
              final totalTargetQty = targetItems.fold<int>(
                0,
                (sum, p) => sum + PromotionalRuleMatcher.getEffectiveProductQuantity(p),
              );
              if (totalTargetQty > 1) {
                quantityMultiplier = totalTargetQty;
                if (maxChancesPerReceipt > 0 &&
                    quantityMultiplier > maxChancesPerReceipt) {
                  quantityMultiplier = maxChancesPerReceipt;
                }
              }
            }

            if (multiplierBasis == 'quantity') {
              calculatedChances = quantityMultiplier;
            } else if (multiplierBasis == 'spend') {
              calculatedChances = spendChances;
            } else {
              calculatedChances = math.max(quantityMultiplier, spendChances);
            }

            if (calculatedChances <= 0) {
              calculatedChances = result.chancesEarned > 0
                  ? result.chancesEarned
                  : 1;
            }
            if (maxChancesPerReceipt > 0 &&
                calculatedChances > maxChancesPerReceipt) {
              calculatedChances = maxChancesPerReceipt;
            }
          }
        } else {
          calculatedChances = 0;
        }
        // Smart Multipliers OFF => at most 1 chance, except an exclusive ladder,
        // which keeps its top tier plus one remainder tier. ON => the cap.
        calculatedChances = settleCampaignChances(
          calculatedChances,
          allowMultipleChances: allowMultipleChances,
          maxChancesPerReceipt: maxChancesPerReceipt,
          exclusiveLadder: exclusiveLadder,
        );
        result = result.copyWith(chancesEarned: calculatedChances);

        // Enrich extractedProducts with matched barcodes and canonical names from catalog bidirectionally
        if (catalogBarcodeMap.isNotEmpty &&
            result.extractedProducts.isNotEmpty) {
          final enrichedProducts = result.extractedProducts.map((item) {
            final itemBarcode = item.barcode.trim();

            // 1. If barcode is present from receipt OCR, resolve canonical catalog name
            if (itemBarcode.isNotEmpty) {
              final canonicalName = PromotionalRuleMatcher.catalogNameOfBarcode(itemBarcode, catalogBarcodeMap);
              if (canonicalName == null) return item;
              return item.copyWith(
                name: PromotionalRuleMatcher.catalogEnrichedName(item.name, canonicalName),
                isTargetCompany: true,
              );
            }

            // TAG-126: a line with no barcode was already filled (or left
            // empty on purpose) by fillMissingBarcodes before the rules ran.
            // The old name->barcode `contains` fill is gone; a line whose name
            // safely names a catalog product keeps the company flag it used
            // to get, without a barcode.
            if (!item.isTargetCompany &&
                CatalogBarcodeFill.candidates(item.name, fillCatalog, vocabulary: fillVocabulary).isNotEmpty) {
              return item.copyWith(isTargetCompany: true);
            }
            return item;
          }).toList();
          result = result.copyWith(extractedProducts: enrichedProducts);
          // Catalog enrichment can flag registered-barcode lines as company
          // products after the AIR-58 auto-heal ran; raise the total again so
          // those lines count (only raises).
          final double enrichedTargetSum = result.extractedProducts
              .where((p) => p.isTargetCompany)
              .fold<double>(0.0, (sum, p) => sum + (p.price * p.quantity));
          if (enrichedTargetSum > result.targetCompanyTotal) {
            result = result.copyWith(targetCompanyTotal: enrichedTargetSum);
          }
        }

        // 2.0.153: branch from the store code printed in the receipt number.
        // Overrides the AI branch (e.g. footer ads "تم افتتاح فرع ..."); no
        // match keeps the AI's branch.
        //
        // TAG-225: a number with no store code («116») leaves the one printed
        // on its own line («Store:245») to name the branch, before the branch
        // name: «كفر الدوار» is also the start of «كفر الدوار مول».
        final storeLine =
            StoreCodeBranchResolver.defaultStoreCode(result.receiptNumber).isEmpty ? result.storeId : '';
        String? campaignBranchByCode() => campaignBranchIds.isEmpty
            ? null
            : StoreCodeBranchResolver.campaignBranchName(
                    result.receiptNumber, campaignBranchIds, campaignBranchNames) ??
                StoreCodeBranchResolver.campaignBranchNameOfStoreId(
                    storeLine, campaignBranchIds, campaignBranchNames);
        BranchModel? storeCodeBranch;
        if (registeredBranches.isNotEmpty) {
          final byCode = storeCodeBranch = StoreCodeBranchResolver.resolve(
                result.receiptNumber,
                registeredBranches,
              ) ??
              StoreCodeBranchResolver.resolveStoreId(storeLine, registeredBranches);
          if (byCode != null && byCode.branchName.trim().isNotEmpty) {
            final prev = result.branchDetected;
            result = result.copyWith(
              branchDetected: byCode.branchName,
              message: prev.trim().isNotEmpty && prev != byCode.branchName
                  ? result.message.replaceAll(prev, byCode.branchName)
                  : result.message,
            );
          }
        }

        // Deterministic POS & Store Code Reconciler in Dart
        if (registeredBranches.isNotEmpty) {
          final combinedReceiptText =
              '${result.receiptNumber} ${result.branchDetected} ${result.message} ${result.storeChainDetected}'
                  .toEnglishDigits();

          BranchModel? matchedBranchByCode = storeCodeBranch;

          for (final branch in registeredBranches) {
            if (matchedBranchByCode != null) break;
            final storeId = (branch.receiptSignature?.storeId ?? '')
                .trim()
                .toEnglishDigits();
            final branchCode = branch.branchCode.trim().toEnglishDigits();

            bool matches = false;

            if (storeId.isNotEmpty && storeId != '0') {
              final storeRegex = RegExp(
                r'(?:Store|المتجر|فرع|POS|Pos|pos)[\s:]*' +
                    RegExp.escape(storeId) +
                    r'\b|' +
                    r'[\/\-_]' +
                    RegExp.escape(storeId) +
                    r'[\/\-_]',
                caseSensitive: false,
              );
              if (storeRegex.hasMatch(combinedReceiptText) ||
                  combinedReceiptText.contains('/$storeId/')) {
                matches = true;
              }
            }

            if (!matches &&
                branchCode.isNotEmpty &&
                branchCode != '0' &&
                branchCode != 'DEF') {
              final codeRegex = RegExp(
                r'(?:Store|كود|فرع|POS|Pos|pos)[\s:]*' +
                    RegExp.escape(branchCode) +
                    r'\b|' +
                    r'[\/\-_]' +
                    RegExp.escape(branchCode) +
                    r'[\/\-_]',
                caseSensitive: false,
              );
              if (codeRegex.hasMatch(combinedReceiptText) ||
                  combinedReceiptText.contains('/$branchCode/')) {
                matches = true;
              }
            }

            if (matches) {
              matchedBranchByCode = branch;
              break;
            }
          }

          if (matchedBranchByCode != null) {
            // Exact or longest campaign name. A shorter sibling that merely
            // shares a token (طنطا inside طنطا اوت ليت) is not a match.
            final String? matchedCanonicalAllowedBranch =
                CanonicalBranchResolver.pickCampaignName(
              matchedBranchByCode.branchName,
              allowedBranches,
            );

            final isAllowed =
                isAllBranches ||
                allowedBranches.isEmpty ||
                matchedCanonicalAllowedBranch != null;

            final fixedBranchName =
                matchedCanonicalAllowedBranch ?? matchedBranchByCode.branchName;
            final prevBranchName = result.branchDetected;

            if (isAllowed) {
              final wasBranchFailure = !result.isBranchMatched;
              if (wasBranchFailure && result.message.contains('فرع')) {
                acceptedText = true;
              }

              result = result.copyWith(
                isBranchMatched: true,
                branchDetected: fixedBranchName,
                storeChainDetected:
                    matchedBranchByCode.retailChainName.isNotEmpty
                    ? matchedBranchByCode.retailChainName
                    : result.storeChainDetected,
                isValid: wasBranchFailure
                    ? (result.targetCompanyTotal >=
                              (minimumSpend > 0 ? minimumSpend : 0) &&
                          (promotionalRules.isEmpty ||
                              result.extractedProducts.isNotEmpty ||
                              result.matchedRuleId.isNotEmpty))
                    : result.isValid,
                message: wasBranchFailure
                    ? (result.message.contains('فرع')
                          ? 'تم التحقق من الفاتورة ومطابقة الفرع بنجاح بناءً على كود المتجر المعتمد ($fixedBranchName).'
                          : result.message)
                    : (prevBranchName.isNotEmpty
                          ? result.message.replaceAll(
                              prevBranchName,
                              fixedBranchName,
                            )
                          : result.message),
              );
            } else {
              // The branch doc is not one of this campaign's names. The receipt
              // number is checked next and rejects only when that is not a
              // unique campaign branch either.
              result = result.copyWith(
                isBranchMatched: false,
                branchDetected: fixedBranchName,
                storeChainDetected:
                    matchedBranchByCode.retailChainName.isNotEmpty
                    ? matchedBranchByCode.retailChainName
                    : result.storeChainDetected,
              );
            }
          }
        }

        // A unique store code wins over the detected name. Name picking is
        // exact, then one longest contained name, never the first short sibling.
        if (allowedBranches.isNotEmpty) {
          final detectedRaw = result.branchDetected.trim();
          final detectedClean = CompanyGiftsService.normalizeBranchToken(detectedRaw);
          final picked = CanonicalBranchResolver.pickCampaignName(detectedRaw, allowedBranches);
          final codeName = campaignBranchByCode();
          if (codeName != null) {
            result = result.copyWith(
              isBranchMatched: true,
              branchDetected: codeName,
              unfulfilledConditions: result.unfulfilledConditions
                  .where((c) => !c.contains('فرع') && !c.contains('الفروع'))
                  .toList(),
            );
          } else if (picked != null) {
            result = result.copyWith(
              isBranchMatched: true,
              branchDetected: picked,
            );
          } else if (!isAllBranches && detectedClean.isNotEmpty) {
            result = result.copyWith(
              isBranchMatched: false,
              isValid: false,
            );
          }
        }

        // Sanitize any nested or outer wrapper parentheses on branchDetected (e.g. ((المنصورة (المنصورة))) -> المنصورة (المنصورة))
        if (result.branchDetected.contains('(') || result.branchDetected.contains(')')) {
          var bNorm = result.branchDetected.trim();
          while (bNorm.startsWith('(') && bNorm.endsWith(')') && '('.allMatches(bNorm).length > 1) {
            bNorm = bNorm.substring(1, bNorm.length - 1).trim();
          }
          while (bNorm.startsWith('(') && '('.allMatches(bNorm).length > ')'.allMatches(bNorm).length) {
            bNorm = bNorm.substring(1).trim();
          }
          while (bNorm.endsWith(')') && ')'.allMatches(bNorm).length > '('.allMatches(bNorm).length) {
            bNorm = bNorm.substring(0, bNorm.length - 1).trim();
          }
          result = result.copyWith(branchDetected: bNorm);
        }

        // Store code again after parenthesis cleanup, still ahead of any name.
        if (campaignBranchIds.isNotEmpty) {
          final codeName = campaignBranchByCode();
          if (codeName != null && result.branchDetected != codeName) {
            result = result.copyWith(
              isBranchMatched: true,
              branchDetected: codeName,
              unfulfilledConditions: result.unfulfilledConditions
                  .where((c) => !c.contains('فرع') && !c.contains('الفروع'))
                  .toList(),
            );
          }
        }

        // Multi-chain matching reconciliation
        final allowedChains = retailChainName
            .split(RegExp(r'[\•\,\،\/\-\|\+]'))
            .map((s) => s.trim().toLowerCase())
            .where((s) => s.isNotEmpty)
            .toList();
        final detChainNorm = result.storeChainDetected.trim().toLowerCase();
        final isChainMatched = allowedChains.isEmpty || allowedChains.any((ac) {
          return detChainNorm.contains(ac) ||
              ac.contains(detChainNorm) ||
              (detChainNorm.contains('جملة') && ac.contains('جملة')) ||
              (detChainNorm.contains('فتح') && ac.contains('فتح')) ||
              (detChainNorm.contains('كارفور') && ac.contains('كارفور')) ||
              (detChainNorm.contains('سبينس') && ac.contains('سبينس')) ||
              (detChainNorm.contains('خير') && ac.contains('خير')) ||
              (detChainNorm.contains('بيت') && ac.contains('بيت'));
        });

        // If the branch and chain are matched, strip any spurious chain/branch rejection errors from AI unfulfilledConditions
        if (result.isBranchMatched && isChainMatched) {
          final cleanedUnfulfilled = result.unfulfilledConditions.where((c) {
            final lower = c.toLowerCase();
            final isSpuriousChainError = lower.contains('سلسلة غير مشمولة') ||
                lower.contains('سلسله غير مشموله') ||
                lower.contains('غير مشمولة بالعرض') ||
                lower.contains('غير مشموله بالعرض') ||
                (lower.contains('فرع غير مشمول') && !lower.contains('أقل من')) ||
                lower.contains('فرع غير معتمد');
            return !isSpuriousChainError;
          }).toList();
          // The refusal was only about the branch, and the branch is right.
          if (cleanedUnfulfilled.isEmpty && result.unfulfilledConditions.isNotEmpty) {
            acceptedText = true;
          }

          final isStillFailed = cleanedUnfulfilled.isNotEmpty ||
              (minimumSpend > 0 && result.targetCompanyTotal < minimumSpend);

          result = result.copyWith(
            unfulfilledConditions: cleanedUnfulfilled,
            isValid: !isStillFailed,
            message: !isStillFailed && (result.message.contains('فرع غير مشمول') || result.message.contains('سلسلة غير مشمولة'))
                ? 'تم التحقق من الفاتورة ومطابقة الفرع بنجاح.'
                : result.message,
          );
        }

        // TAG-101: reload the set-backed members for the final lines (the
        // barcodes were filled before the first match, TAG-126).
        if (ProductSetMembership.needsMembers(promotionalRules) && result.extractedProducts.isNotEmpty) {
          promotionalRules = await ProductSetMembership.hydrate(promotionalRules, result.extractedProducts);
        }

        // Promotional rules deterministic reconciliation in Dart
        if (promotionalRules.isNotEmpty && result.extractedProducts.isNotEmpty) {
          // Spend comes from the item totals, not capped by the AI's own
          // targetCompanyTotal (AIR-37 cap), so an AI under-count can't hide a
          // qualifying tier. The total below is only ever raised.
          final dartMatches = PromotionalRuleMatcher.matchAllWithMultipliers(
            result: result,
            promotionalRules: promotionalRules,
            allowCampaignMultipliers: allowMultipleChances,
            capSpendToAiTotal: false,
            spendLadderMode: spendLadderMode,
          );
          if (dartMatches.isNotEmpty) {
            // Trust the deterministic matcher over the AI's own total: when a
            // spend rule matched, its qualifying pool spend (barcode/scope
            // filtered, after discounts) is the company total. Only raises it;
            // scope, competitor filtering and exclusive tiers are unchanged.
            final matcherSpend = qualifyingSpendFromMatches(dartMatches);
            if (matcherSpend > result.targetCompanyTotal) {
              result = result.copyWith(targetCompanyTotal: matcherSpend);
            }
            final double promoMinSpendThreshold = promotionalRules
                .where((r) => r.isSpendBased)
                .map((r) => r.effectiveMinSpend)
                .fold<double>(minimumSpend, (min, s) => s > 0 && (min <= 0 || s < min) ? s : min);

            final cleanedUnfulfilled = reasonsAfterRuleMatch(
              result.unfulfilledConditions,
              reachedMinimum: promoMinSpendThreshold <= 0 || result.targetCompanyTotal >= promoMinSpendThreshold,
            );

            final isStillFailed = cleanedUnfulfilled.isNotEmpty ||
                (promoMinSpendThreshold > 0 && result.targetCompanyTotal < promoMinSpendThreshold) ||
                !result.isBranchMatched;

            final firstMatch = dartMatches.first;
            result = result.copyWith(
              isValid: !isStillFailed,
              unfulfilledConditions: cleanedUnfulfilled,
              matchedRuleId: firstMatch.rule.id,
              matchedRuleTitle: firstMatch.rule.ruleTitle,
              matchedRewardValue: dartMatches.map((m) => m.formattedPrizeSummary).join(' + '),
              matchedRewardAmount: dartMatches.fold<double>(0.0, (sum, m) => sum + m.totalRewardAmount),
              matchedRewardType: firstMatch.rule.rewardType,
              message: !isStillFailed
                  ? 'تم التحقق من الفاتورة ومطابقة العرض الترويجي بنجاح (${firstMatch.rule.ruleTitle}).'
                  : result.message,
            );
          }
        }

        dartStopwatch.stop();
        int dartDurationMs = dartStopwatch.elapsedMilliseconds;

        // 2.0.150+211: the automatic second forensic check (AIR-72, risk >= 40
        // / isTampered -> deep model) was removed on Mohamed's request; the
        // first check's result is final. Admin forced deep re-scan
        // (forceDeepAudit) is unchanged.

        stopwatch.stop();
        final int finalDurationMs = stopwatch.elapsedMilliseconds;
        final double finalDurationSeconds = finalDurationMs / 1000.0;

        // Branch matching fallback validation
        if (retailChainName.trim().isNotEmpty &&
            !isAllBranches &&
            allowedBranches.isNotEmpty) {
          if (!result.isBranchMatched) {
            final detected = result.branchDetected.trim().isNotEmpty
                ? result.branchDetected
                : "فرع غير معتمد";
            return result.copyWith(
              isValid: false,
              isBranchMatched: false,
              durationMs: finalDurationMs,
              durationSeconds: finalDurationSeconds,
              aiDurationMs: aiDurationMs,
              dartDurationMs: dartDurationMs,
              pipelineTierUsed: pipelineTier,
              message:
                  'عذراً، الفاتورة صادرة من ($detected) بينما العرض سارٍ حصرياً في فروع: [${allowedBranches.join("، ")}].',
            );
          }
        }

        // Perform strict Dart-level Date validation if startDate and endDate are set
        if (startDate != null || endDate != null) {
          final rawDateStr = result.receiptDate.trim();
          if (rawDateStr.isNotEmpty) {
            DateTime? parsedDate = _parseReceiptDate(
              rawDateStr,
              startDate: startDate,
              endDate: endDate,
            );
            if (parsedDate != null) {
              if (receiptDayBeforeStart(parsedDate, startDate)) {
                final startStr = campaignFirstDayLabel(startDate);
                return result.copyWith(
                  isValid: false,
                  durationMs: finalDurationMs,
                  durationSeconds: finalDurationSeconds,
                  aiDurationMs: aiDurationMs,
                  dartDurationMs: dartDurationMs,
                  pipelineTierUsed: pipelineTier,
                  message:
                      'تاريخ الشراء بالفاتورة ($rawDateStr) أقدم من تاريخ بداية الحملة ($startStr). الشراء غير مشمول بالعرض.',
                );
              }
              // 2.0.162: the end day is the last inclusive day (Cairo).
              if (receiptDayAfterEnd(parsedDate, endDate)) {
                final endStr = campaignLastDayLabel(endDate);
                return result.copyWith(
                  isValid: false,
                  durationMs: finalDurationMs,
                  durationSeconds: finalDurationSeconds,
                  aiDurationMs: aiDurationMs,
                  dartDurationMs: dartDurationMs,
                  pipelineTierUsed: pipelineTier,
                  message:
                      'تاريخ الشراء بالفاتورة ($rawDateStr) متأخر عن تاريخ نهاية الحملة ($endStr). عذراً، انتهى العرض.',
                );
              }
              // Store normalized and auto-healed date string
              final normalizedDateStr =
                  "${parsedDate.day.toString().padLeft(2, '0')}/${parsedDate.month.toString().padLeft(2, '0')}/${parsedDate.year}";
              result = result.copyWith(receiptDate: normalizedDateStr);
            }
          }
        }

        if (acceptedText) {
          result = withSpendShortfallReason(
            result,
            minimumSpend: minimumSpend,
            hasRules: promotionalRules.isNotEmpty,
          );
        }

        final finalResult = result.copyWith(
          durationMs: finalDurationMs,
          durationSeconds: finalDurationSeconds,
          aiDurationMs: aiDurationMs,
          dartDurationMs: dartDurationMs,
          pipelineTierUsed: pipelineTier,
        );
        if (fingerprint.isNotEmpty && finalResult.isValid) {
          cacheReceiptAnalysis(fingerprint, finalResult);
        }
        return finalResult;
      } else {
        throw Exception(
          "تعذر قراءة بيانات الفاتورة من نموذج الذكاء الاصطناعي. يرجى إعادة المحاولة.",
        );
      }
    } on GenerativeAIException catch (e) {
      stopwatch.stop();
      throw Exception("تعذر الاتصال بخدمة الذكاء الاصطناعي: ${e.message}");
    } catch (e) {
      stopwatch.stop();
      if (e is Exception) {
        rethrow;
      }
      throw Exception(e.toString());
    }
  }

  /// Performs cross-seam line deduplication for genuine multi-part long receipts (AIR-39 & AIR-61).
  /// If an item appears consecutively across the seam boundary of adjacent photos with identical
  /// name, price, and barcode, it is counted once only to prevent double counting.
  static List<ExtractedProductItem> deduplicateCrossSeamProducts(
    List<ExtractedProductItem> products,
  ) {
    if (products.length <= 1) return products;
    final List<ExtractedProductItem> deduplicated = [];
    for (int i = 0; i < products.length; i++) {
      final current = products[i];
      if (deduplicated.isNotEmpty) {
        final prev = deduplicated.last;
        final isSameName = current.name.trim().toLowerCase() ==
            prev.name.trim().toLowerCase();
        final isSamePrice = (current.price - prev.price).abs() < 0.01;
        final isSameBarcode = current.barcode.isNotEmpty &&
            current.barcode == prev.barcode;
        final isSameQuantity = current.quantity == prev.quantity;

        // If consecutive duplicate item on seam boundary, avoid double counting
        if (isSameName &&
            isSamePrice &&
            (isSameBarcode ||
                (current.barcode.isEmpty && prev.barcode.isEmpty)) &&
            isSameQuantity) {
          continue;
        }
      }
      deduplicated.add(current);
    }
    return deduplicated;
  }

  static Map<String, dynamic> _cleanAndParseJson(String raw) {
    var text = raw.trim();
    if (text.startsWith('```json')) {
      text = text.substring(7);
    } else if (text.startsWith('```')) {
      text = text.substring(3);
    }
    if (text.endsWith('```')) {
      text = text.substring(0, text.length - 3);
    }
    text = text.trim();

    final firstBrace = text.indexOf('{');
    final lastBrace = text.lastIndexOf('}');
    if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
      text = text.substring(firstBrace, lastBrace + 1);
    }

    try {
      return Map<String, dynamic>.from(jsonDecode(text));
    } catch (_) {
      final repaired = _attemptRepairJson(text);
      if (repaired != null) {
        return repaired;
      }
      return _extractFieldsViaRegex(raw);
    }
  }

  static Map<String, dynamic>? _attemptRepairJson(String text) {
    try {
      var sanitized = text.replaceAll(RegExp(r',\s*([\}\]])'), r'$1');
      int openBraces = 0;
      int openBrackets = 0;
      bool inString = false;
      bool escape = false;

      for (int i = 0; i < sanitized.length; i++) {
        final char = sanitized[i];
        if (escape) {
          escape = false;
          continue;
        }
        if (char == r'\') {
          escape = true;
          continue;
        }
        if (char == '"') {
          inString = !inString;
          continue;
        }
        if (!inString) {
          if (char == '{') openBraces++;
          if (char == '}') openBraces--;
          if (char == '[') openBrackets++;
          if (char == ']') openBrackets--;
        }
      }

      var buffer = StringBuffer(sanitized);
      if (inString) buffer.write('"');
      while (openBrackets > 0) {
        buffer.write(']');
        openBrackets--;
      }
      while (openBraces > 0) {
        buffer.write('}');
        openBraces--;
      }

      return Map<String, dynamic>.from(jsonDecode(buffer.toString()));
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> _extractFieldsViaRegex(String text) {
    final isValidMatch = RegExp(
      r'"isValid"\s*:\s*(true|false)',
      caseSensitive: false,
    ).firstMatch(text);
    final receiptNumMatch = RegExp(
      r'"receiptNumber"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final totalMatch = RegExp(
      r'"targetCompanyTotal"\s*:\s*([\d\.]+)',
    ).firstMatch(text);
    final dateMatch = RegExp(r'"receiptDate"\s*:\s*"([^"]*)"').firstMatch(text);
    final timeMatch = RegExp(r'"receiptTime"\s*:\s*"([^"]*)"').firstMatch(text);
    final storeMatch = RegExp(
      r'"storeChainDetected"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final branchMatch = RegExp(
      r'"branchDetected"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final branchMatchedMatch = RegExp(
      r'"isBranchMatched"\s*:\s*(true|false)',
      caseSensitive: false,
    ).firstMatch(text);
    final messageMatch = RegExp(r'"message"\s*:\s*"([^"]*)"').firstMatch(text);
    final matchedRuleIdMatch = RegExp(
      r'"matchedRuleId"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final matchedRuleTitleMatch = RegExp(
      r'"matchedRuleTitle"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final matchedRewardValueMatch = RegExp(
      r'"matchedRewardValue"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final matchedRewardAmountMatch = RegExp(
      r'"matchedRewardAmount"\s*:\s*([\d\.]+)',
    ).firstMatch(text);
    final matchedRewardTypeMatch = RegExp(
      r'"matchedRewardType"\s*:\s*"([^"]*)"',
    ).firstMatch(text);

    return {
      'isValid': isValidMatch?.group(1)?.toLowerCase() == 'true',
      'receiptNumber': receiptNumMatch?.group(1) ?? '',
      'targetCompanyTotal': double.tryParse(totalMatch?.group(1) ?? '') ?? 0.0,
      'receiptDate': dateMatch?.group(1) ?? '',
      'receiptTime': timeMatch?.group(1) ?? '',
      'storeChainDetected': storeMatch?.group(1) ?? '',
      'branchDetected': branchMatch?.group(1) ?? '',
      'isBranchMatched': branchMatchedMatch?.group(1)?.toLowerCase() != 'false',
      'message':
          messageMatch?.group(1) ??
          (isValidMatch?.group(1)?.toLowerCase() == 'true'
              ? 'تمت قراءة الفاتورة بنجاح'
              : 'الفاتورة غير مطابقة للشروط'),
      'matchedRuleId': matchedRuleIdMatch?.group(1) ?? '',
      'matchedRuleTitle': matchedRuleTitleMatch?.group(1) ?? '',
      'matchedRewardValue': matchedRewardValueMatch?.group(1) ?? '',
      'matchedRewardAmount':
          double.tryParse(matchedRewardAmountMatch?.group(1) ?? '') ?? 0.0,
      'matchedRewardType': matchedRewardTypeMatch?.group(1) ?? '',
      'extractedProducts': <Map<String, dynamic>>[],
      'unfulfilledConditions': <String>[],
    };
  }

  DateTime? _parseReceiptDate(
    String dateStr, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return parseReceiptDate(dateStr, startDate: startDate, endDate: endDate);
  }

  /// Disambiguates and parses receipt dates supporting both DD/MM/YYYY and MM/DD/YYYY formats.
  /// When ambiguous (e.g. 09/10/26), cross-references against current time and campaign window.
  static DateTime? parseReceiptDate(
    String dateStr, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    // 2.0.162: compare against Cairo calendar days, end day inclusive.
    final DateTime? sDay = campaignFirstDay(startDate);
    final DateTime? eDay = campaignLastDay(endDate);
    try {
      // 2.0.155: take only the first date token (ignores a trailing time such
      // as "17:37") and accept '/', '-' or '.' separators. Year-first dates
      // (yyyy/mm/dd) are matched before dd/mm/yy.
      final ymd = RegExp(r'(\d{4})\s*[/\-.]\s*(\d{1,2})\s*[/\-.]\s*(\d{1,2})(?!\d)')
          .firstMatch(dateStr);
      final dmy = ymd == null
          ? RegExp(r'(?<!\d)(\d{1,2})\s*[/\-.]\s*(\d{1,2})\s*[/\-.]\s*(\d{2,4})(?!\d)')
              .firstMatch(dateStr)
          : null;
      final clean = ymd != null
          ? '${ymd.group(1)}/${ymd.group(2)}/${ymd.group(3)}'
          : dmy != null
              ? '${dmy.group(1)}/${dmy.group(2)}/${dmy.group(3)}'
              : dateStr.replaceAll(RegExp(r'[^\d/\-]'), '');
      if (clean.contains('/')) {
        final parts = clean.split('/');
        if (parts.length >= 3) {
          int a = int.parse(parts[0]);
          int b = int.parse(parts[1]);
          int year = int.parse(parts[2]);
          if (year < 100) year += 2000;

          DateTime resolveHealedDate(int y, int m, int d) {
            final direct = DateTime(y, m, d);
            if (sDay != null && direct.isBefore(sDay)) {
              final healedYear = sDay.year;
              if (y != healedYear) {
                final healedDate = DateTime(healedYear, m, d);
                final startBound = DateTime(sDay.year, sDay.month, sDay.day);
                final endBound = eDay != null
                    ? DateTime(eDay.year, eDay.month, eDay.day)
                    : DateTime(2100);
                final tomorrow = DateTime.now().add(const Duration(days: 1));
                if (!healedDate.isBefore(startBound) &&
                    !healedDate.isAfter(endBound) &&
                    !healedDate.isAfter(tomorrow)) {
                  // Auto-heal thermal print digit confusion (e.g. broken loop '6' misread as '4' or '5')
                  return healedDate;
                }
              }
            }
            return direct;
          }

          // Case 1: YYYY/MM/DD format.
          // 2.0.155: the third part is the day here; it was read as a 2-digit
          // year (+2000), so 2026/10/30 became day 2030 -> 2032-04-21.
          if (a > 1000) {
            return resolveHealedDate(a, b, int.parse(parts[2]));
          }

          // Case 2: Unambiguous day/month
          if (a > 12 && b <= 12) {
            // Must be DD/MM/YYYY
            return resolveHealedDate(year, b, a);
          }
          if (b > 12 && a <= 12) {
            // Must be MM/DD/YYYY
            return resolveHealedDate(year, a, b);
          }

          // Case 3: Ambiguous (both a <= 12 and b <= 12, e.g. 09/10/26)
          // Candidate 1: DD/MM/YYYY (day=a, month=b)
          // Candidate 2: MM/DD/YYYY (month=a, day=b)
          final candidateDDMM = resolveHealedDate(year, b, a);
          final candidateMMDD = resolveHealedDate(year, a, b);

          final now = DateTime.now();
          final tomorrow = now.add(const Duration(days: 1));

          // A receipt cannot be issued in the future
          final bool ddmmInFuture = candidateDDMM.isAfter(tomorrow);
          final bool mmddInFuture = candidateMMDD.isAfter(tomorrow);

          if (ddmmInFuture && !mmddInFuture) {
            return candidateMMDD;
          }
          if (mmddInFuture && !ddmmInFuture) {
            return candidateDDMM;
          }

          // Check against campaign window [sDay, eDay]
          if (sDay != null || eDay != null) {
            final startBound = sDay != null
                ? DateTime(sDay.year, sDay.month, sDay.day)
                : DateTime(2000);
            final endBound = eDay != null
                ? DateTime(eDay.year, eDay.month, eDay.day)
                : DateTime(2100);

            final bool ddmmInWindow = !candidateDDMM.isBefore(startBound) &&
                !candidateDDMM.isAfter(endBound);
            final bool mmddInWindow = !candidateMMDD.isBefore(startBound) &&
                !candidateMMDD.isAfter(endBound);

            if (mmddInWindow && !ddmmInWindow) {
              return candidateMMDD;
            }
            if (ddmmInWindow && !mmddInWindow) {
              return candidateDDMM;
            }
          }

          // Prefer candidate closest to current date
          final diffDDMM = (now.difference(candidateDDMM).inDays).abs();
          final diffMMDD = (now.difference(candidateMMDD).inDays).abs();
          if (diffMMDD < diffDDMM && diffMMDD <= 60) {
            return candidateMMDD;
          }

          return candidateDDMM;
        }
      } else if (clean.contains('-')) {
        final parts = clean.split('-');
        if (parts.length >= 3) {
          int a = int.parse(parts[0]);
          int b = int.parse(parts[1]);
          int c = int.parse(parts[2]);

          DateTime resolveHealedDate(int y, int m, int d) {
            final direct = DateTime(y, m, d);
            if (sDay != null && direct.isBefore(sDay)) {
              final healedYear = sDay.year;
              if (y != healedYear) {
                final healedDate = DateTime(healedYear, m, d);
                final startBound = DateTime(sDay.year, sDay.month, sDay.day);
                final endBound = eDay != null
                    ? DateTime(eDay.year, eDay.month, eDay.day)
                    : DateTime(2100);
                final tomorrow = DateTime.now().add(const Duration(days: 1));
                if (!healedDate.isBefore(startBound) &&
                    !healedDate.isAfter(endBound) &&
                    !healedDate.isAfter(tomorrow)) {
                  return healedDate;
                }
              }
            }
            return direct;
          }

          if (a > 1000) {
            return resolveHealedDate(a, b, c);
          } else {
            int year = c < 100 ? c + 2000 : c;
            if (a > 12 && b <= 12) return resolveHealedDate(year, b, a);
            if (b > 12 && a <= 12) return resolveHealedDate(year, a, b);

            final candidateDDMM = resolveHealedDate(year, b, a);
            final candidateMMDD = resolveHealedDate(year, a, b);
            final now = DateTime.now();
            final tomorrow = now.add(const Duration(days: 1));

            if (candidateDDMM.isAfter(tomorrow) && !candidateMMDD.isAfter(tomorrow)) {
              return candidateMMDD;
            }
            if (candidateMMDD.isAfter(tomorrow) && !candidateDDMM.isAfter(tomorrow)) {
              return candidateDDMM;
            }

            if (sDay != null || eDay != null) {
              final startBound = sDay != null
                  ? DateTime(sDay.year, sDay.month, sDay.day)
                  : DateTime(2000);
              final endBound = eDay != null
                  ? DateTime(eDay.year, eDay.month, eDay.day)
                  : DateTime(2100);

              final bool ddmmInWindow = !candidateDDMM.isBefore(startBound) &&
                  !candidateDDMM.isAfter(endBound);
              final bool mmddInWindow = !candidateMMDD.isBefore(startBound) &&
                  !candidateMMDD.isAfter(endBound);

              if (mmddInWindow && !ddmmInWindow) return candidateMMDD;
              if (ddmmInWindow && !mmddInWindow) return candidateDDMM;
            }

            return candidateDDMM;
          }
        }
      }
    } catch (_) {}
    return null;
  }
}
