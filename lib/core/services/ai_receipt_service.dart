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
import '../utils/receipt_date_text.dart';
import 'ai_model_config_service.dart';
import 'synthetic_receipt_fixture.dart';
import 'catalog_barcode_fill.dart';
import '../scan/promotional_rule_matcher.dart';
import '../scan/receipt_instructions.dart';
import '../scan/receipt_lines.dart';
import '../scan/receipt_reading.dart';
import '../scan/second_read.dart';

export '../scan/promotional_rule_matcher.dart';
export '../scan/receipt_instructions.dart' show kFullReceiptNumberRuleAr, kFullReceiptNumberRuleEn;
export '../scan/receipt_lines.dart';
export '../scan/receipt_reading.dart' show CatalogForLines, CatalogForLinesResult;

final aiReceiptServiceProvider = Provider<AiReceiptService>((ref) {
  final config = ref.watch(aiModelConfigStreamProvider).valueOrNull;
  return AiReceiptService(
    modelName: config?.effectivePrimaryModel ?? AiConfig.primaryModel,
    fastTierModelName: config?.fastTierModel ?? AiConfig.fastTierModel,
    deepAuditModelName: config?.deepAuditModel ?? AiConfig.deepAuditModel,
  );
});

class AiReceiptService {
  // What the reading is told and how its answer is judged moved to core/scan,
  // which the server runs too (TAG-273).
  static const branchSourceRule = ReceiptInstructions.branchSourceRule;
  static const posLinePairingRule = ReceiptInstructions.posLinePairingRule;
  static const posPrintedDiscountRule = ReceiptInstructions.posPrintedDiscountRule;
  static const withPosLinePairingRule = ReceiptInstructions.withPosLinePairingRule;
  static const withPosPrintedDiscountRule = ReceiptInstructions.withPosPrintedDiscountRule;
  static const withSpendShortfallReason = ReceiptReading.withSpendShortfallReason;
  static const isBelowMinimumComplaint = ReceiptReading.isBelowMinimumComplaint;
  static const reasonsAfterRuleMatch = ReceiptReading.reasonsAfterRuleMatch;
  static const companyTotalFromLines = ReceiptReading.companyTotalFromLines;
  static const deduplicateCrossSeamProducts = ReceiptReading.deduplicateCrossSeamProducts;
  static const parseReceiptDate = parseReceiptDateText;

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
  static const Duration priceReReadSkipAfter = SecondRead.skipAfter;
  static bool shouldPriceReRead(Duration firstScan) =>
      SecondRead.shouldReadAgain(firstScan);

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

  /// TAG-273: what the server's scanReceipt sends besides the photo and the
  /// instructions (functions/scan/reading_request.json).
  @visibleForTesting
  static Map<String, dynamic> readingRequest() {
    final model = _createFastTierModel(AiModels.defaultFastTier);
    return {
      'model': model.model,
      'fallbacks': [AiModels.defaultFallback],
      'systemInstruction': model.systemInstruction!.toJson(),
      'generationConfig': {...model.generationConfig!.toJson(), 'thinkingConfig': model.thinkingConfig},
    };
  }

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

      final finalPromptText = ReceiptInstructions.build(
        imageCount: allImageParts.length,
        targetCompany: targetCompany,
        minimumSpend: minimumSpend,
        requiredProducts: requiredProducts,
        registeredBarcodes: registeredBarcodes,
        registeredProductCount: registeredProductCount,
        retailChainName: retailChainName,
        allowedBranches: allowedBranches,
        isAllBranches: isAllBranches,
        registeredBranches: registeredBranches,
        customPrompt: customPrompt,
        allowMultipleChances: allowMultipleChances,
        multiplierBasis: multiplierBasis,
        maxChancesPerReceipt: maxChancesPerReceipt,
        promotionalRules: promotionalRules,
        allowComplementaryReceipts: allowComplementaryReceipts,
      );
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
        final finalResult = await ReceiptReading.judge(
          modelText,
          imageCount: 1 + additionalImagesBytes.length,
          stopwatch: stopwatch,
          aiDurationMs: aiDurationMs,
          pipelineTier: pipelineTier,
          targetCompany: targetCompany,
          minimumSpend: minimumSpend,
          requiredProducts: requiredProducts,
          catalogBarcodeMap: catalogBarcodeMap,
          catalogProducts: catalogProducts,
          catalogForLines: catalogForLines,
          retailChainName: retailChainName,
          allowedBranches: allowedBranches,
          isAllBranches: isAllBranches,
          registeredBranches: registeredBranches,
          campaignBranchIds: campaignBranchIds,
          campaignBranchNames: campaignBranchNames,
          startDate: startDate,
          endDate: endDate,
          allowMultipleChances: allowMultipleChances,
          multiplierBasis: multiplierBasis,
          maxChancesPerReceipt: maxChancesPerReceipt,
          promotionalRules: promotionalRules,
          spendLadderMode: spendLadderMode,
          allowComplementaryReceipts: allowComplementaryReceipts,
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

}
