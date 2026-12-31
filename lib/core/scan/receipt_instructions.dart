/// The text the receipt reading is given (TAG-273: moved out of
/// AiReceiptService unchanged, so the server can build the same text).
library;

import '../../features/admin/domain/promotional_rule.dart';
import '../services/reading_product_names.dart';
import 'company_sub_brands.dart';
import 'promotional_rule_matcher.dart';
import 'receipt_branch.dart';

/// AIR-96 (TAG-165): the composite number is the receipt number. A short
/// Trans read of the same paper made a second document that was paid again.
const String kFullReceiptNumberRuleAr =
    'لو في الفاتورة رقم مركّب بصيغة trans/pos/store/ddmmyy (مثال: 295/8/211/220726، غالبًا تحت الباركود)، هو ده receiptNumber كامل بكل أجزائه، وممنوع استخراج رقم Trans المختصر (295) لوحده بداله. ولو الرقم المختصر هو الموجود بس، اكتب الرقم من غير كلمة Trans قبله (203 مش Trans:203).';
const String kFullReceiptNumberRuleEn =
    'If the receipt prints a composite trans/pos/store/ddmmyy number (e.g., 295/8/211/220726, usually under the barcode), return that whole number, never the short Trans number (295) alone. If only the short number is printed, return the number without the word Trans (203, not Trans:203).';

abstract final class ReceiptInstructions {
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

  /// The whole text for one receipt. The indentation inside the texts is part
  /// of what is sent: do not reformat them.
  static String build({
    required int imageCount,
    required String targetCompany,
    required double minimumSpend,
    List<String> requiredProducts = const [],
    List<String> registeredBarcodes = const [],
    int registeredProductCount = 0,
    String retailChainName = '',
    List<String> allowedBranches = const [],
    bool isAllBranches = true,
    List<ReceiptBranch> registeredBranches = const [],
    String customPrompt = '',
    bool allowMultipleChances = false,
    String multiplierBasis = 'both',
    int maxChancesPerReceipt = 0,
    List<PromotionalRuleItem> promotionalRules = const [],
    bool allowComplementaryReceipts = false,
  }) {
      // The live link (JavaScript) writes 350, an Android build would write
      // 350.0: one text everywhere, the live one.
      final spendText =
          minimumSpend == minimumSpend.roundToDouble() ? '${minimumSpend.toInt()}' : '$minimumSpend';
      // TAG-256: the reading gets one name per product; the added spellings
      // stay in resolvedRequiredProducts (company detection and matching).
      final productNames = ReadingProductNames.of(requiredProducts, promotionalRules);
      final resolvedRequiredProducts = productNames.all;

      String multiPartInstructions = '';
      if (imageCount > 1) {
        final totalParts = imageCount;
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

      final resolvedSubBrands = resolveCompanySubBrands(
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
      branchCondition = '$branchCondition\n${branchSourceRule}\n';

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
- مضاعفة فرص السحب واللعب بناءً على المبلغ: الحد الأدنى المطلوب هو $spendText ج.م. كل مضاعف لهذا المبلغ من منتجات الشركة يمنح العميل فرصة إضافية$maxCapText.
''';
        } else {
          chancesCondition =
              '''
- مضاعفة الجوائز والفرص: تتضاعف الجوائز الفورية بمضاعفة كميات الأصناف المشروطة، وتتضاعف فرص السحب بمضاعفة قيمة الشراء ($spendText ج.م)$maxCapText.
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
            spendText,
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

      finalPromptText = withPosLinePairingRule(finalPromptText);
      finalPromptText = withPosPrintedDiscountRule(finalPromptText);
      return finalPromptText;
  }
}
