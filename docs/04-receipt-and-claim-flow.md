# 04 — رحلة الفاتورة: من التصوير لحد صرف الهدية

ده أهم flow في المنتج، وأغلب البلاجات في Linear بتيجي منه. الكود الأساسي في `ClientReceiptUploadScreen._submitAndValidateReceiptImpl` (`features/client_portal/presentation/client_receipt_upload_screen.dart`).

## الخطوات (`ReceiptSaveStep`)

1. **الجلسة (`session`)**: التأكد إن التاب لسه فيه جلسة anonymous للمندوب (`_restoreRepSession`)، وإن الحملة جوه مواعيدها (`receipt_date_window.dart`، أيام كاملة بتوقيت القاهرة).
2. **تجهيز الصورة**: `receipt_image_calibrator.dart` (تباين الفواتير الحرارية) وتصغير الصورة على الويب. الفاتورة ممكن تبقى أكتر من جزء (parts).
3. **البحث (`lookup`)**: تحميل كتالوج باركودات الشركة وتوقيعات الفروع بالتوازي، ومنتجات/برومبت الحملة من `events/{id}/content` (TAG-62) عن طريق `CampaignContentRepository`.
4. **الـ AI (`ai`)**: `AiReceiptService.analyzeReceiptImage` ← `GeminiCloudModel` ← callable `geminiGenerate`. بيرجّع رقم الفاتورة، التاريخ، الفرع، السطور (سعر الوحدة)، الإجمالي، و`isValid`. لو سطر سعره بعيد عن الكتالوج بيتعمل re-read مركّز مرة واحدة.
5. **قواعد العروض**: `PromotionalRuleMatcher.matchAllWithMultipliers` (في `ai_receipt_service.dart`) بيحسب الهدايا النهائية. لو الحملة ليها قواعد ومفيش قاعدة اتحققت، الفاتورة **بتترفض** بسبب واضح (`getUnfulfilledPromotionReasons`) ومفيش هدية بديلة. الفاتورة المرفوضة بتتسجّل للمراجعة (`_recordRejectedReceipt`).
6. **منع التكرار (`dupCheck`)**: `ReceiptDeduplicationHelper.checkReceiptDuplicate` ← callable `checkReceiptDuplicate` (السيرفر بس يقدر يشوف فواتير مستخدمين تانيين). الـ ID ثابت: `rcpt_{campaignId}_{receiptNo}`. الفاتورة المعتمدة مقفولة لغير الأدمن؛ إعادة الرفع بتعدي على `replaceReceipt`.
7. **الرفع (`storage`)**: الصورة على `receipts/{companySlug}/...` (create-only).
8. **الحفظ**: مستند في `receipts_transactions` بشروط `validAnonymousReceipt`. لو فشل الحفظ بيتسجّل عن طريق `logReceiptSaveFailure`.
9. **أعمال جانبية async**: تجميع منتجات جديدة لـ `discovered_products_inbox`، تحديث أسعار السلاسل، تجهيز بيانات فروع جديدة للمراجعة.
10. **تحديد الفرع**: `SmartBranchMatcherService` و `canonical_branch_resolver` و `store_code_branch_resolver` (كود الفرع من رقم الفاتورة). ممنوع نخمّن «أول فرع».
11. **اللعبة**: حسب `gameType` الخاص بالقاعدة أو الحملة:
    * `directGift` ← `DirectGiftClaimScreen`
    * `chooseGift` أو حملة `consuming` ← `ChooseGiftScreen`
    * `scratch` (أو إجمالي ≥ 500 لو مفيش نوع) ← `ScratchCardScreen`
    * غير كده ← `SpinTheWheelScreen`
    * وفيه `MysteryBoxScreen`، و`WinnerCelebrationDialog` في الآخر.
12. **صرف الهدية**: `CompanyGiftsService.decrementCampaignPrize` ← callable `decrementCampaignPrize` (`functions/security_functions.js` → `applyCampaignPrizeClaim`).

## اللي بيحصل على السيرفر وقت الصرف

`applyCampaignPrizeClaim` جوه transaction:

1. App Check + لازم يكون مسجّل.
2. **إعادة التحقق من الأهلية** (`campaign_eligibility.js`): الحملة نشطة، الفاتورة جوه المواعيد، المنتجات المطلوبة موجودة، الحد الأدنى للإنفاق محسوب على منتجات الحملة بس (مش إجمالي الفاتورة ولا براندات تانية لنفس الشركة — TAG-67)، وعدد الهدايا المستحقة (`serverUnits`). لو مش أهل بيرمي error بـ reason code من غير ما يكتب أي حاجة.
3. **الشرائح**: `exclusive_spend_ladder.js` (أعلى شريحة + الباقي يشتري شريحة أقل مرة واحدة) أو `consuming_spend_ladder.js` (كل شريحة بتستهلك من المبلغ).
4. **اختيار صف المخزون**: `resolveLadderStockRow` / `resolvePrizeIndexForDecrement` حسب الفرع (من كود الفرع في رقم الفاتورة) والهدية والقيمة. فيه shared pool اختياري. **TAG-152:** لو الحملة فيها صفوف فروع، الفرع بياخد من صفه بس (لا صف عام، لا فرع تاني، لا pool من حملة فيها صفوف فروع)، والفرع اللي مالوش صف بيرجع `NO_BRANCH_STOCK_MESSAGE` من غير كتابة. حملة كل صفوفها عامة فضلت بالـ pool.
5. الخصم مرة واحدة بس لكل فاتورة (claim ledger)، وتقليم الكميات للحد المسموح (`trimDecrementsToLimit`).
6. تحديث الفاتورة بالهدايا المصروفة والعدادات الموزّعة (`recordShards`).
7. لو فشل بيتسجّل `recordClaimFailure`. العميل عنده retry و resume (`claim_retry.dart`, `claim_ledger_resume.dart`, `claim_callable_fallback.dart`).

بعد الصرف: إشعار WhatsApp للفائز (`sendWinnerWhatsApp`) لو `enableWhatsAppWinnerNotification`.

## قواعد لازم تفضل صح (invariants)

* الكميات في `linkedGifts` نهائية؛ ممنوع تتضرب في عدد الفرص تاني.
* مفيش هدية بديلة لو القواعد ما اتحققتش.
* سعر الوحدة = صافي السطر ÷ الكمية.
* الـ AI بيرفض الفاتورة المش واضحة بدل ما يخمّن (`temperature: 0`).
* الفلترة بالفرع بالمساواة على `canonical_branch` وبس فروع الحملة.
* TAG-152: في حملة فيها صفوف فروع، رصيد الفرع = صفوفه هو بس، على العميل (`availablePrizesForBranch`، `findBestPrizeMatchIndex`، `BranchStockGate`) وعلى السيرفر بنفس القاعدة.
* العميل بيحسب للعرض بس؛ السيرفر هو المرجع في الأهلية والمخزون.
* **مطابقة الصنف بالقاعدة (TAG-102):** القاعدة اللي فيها أصناف متحددة و`matchBrandWords: false` (الافتراضي في أي قاعدة جديدة) بتطابق بالباركود (أو فرق رقم 12/13)، ولو مفيش بالاسم الكامل بس. لا كلمة براند، ولا علامة «صنف الشركة». القواعد اللي اتحفظت قبل TAG-102 (من غير الحقل) فاضلة على كلمات البراند لحد ما الأدمن يفتحها ويحفظها، ساعتها بتتحفظ بالأصناف بس (مفيش عروض بالبراند في المحرر). `explicitMember`/`listOnlyMatching` على السيرفر، و`listedItemMatch` في الصفحة.
* **تكميل باركود السطر الناقص (TAG-126، AIR-91):** قبل المطابقة، السطر اللي اتقرا من غير باركود بياخد باركود منتجه من كتالوج شركة الحملة (`PromotionalRuleMatcher.fillMissingBarcodes` + `CatalogBarcodeFill`). توحيد الحروف بس (أ/إ/آ، ة/ه، ى/ي)؛ كل كلمة تطابق بالظبط، أو بداية كلمة مقطوعة (3 حروف+)، أو بفرق حرف في كلمة واحدة بس؛ الكلمة الأولى من غير قطع، والأرقام بالظبط، وكلمتين على الأقل. بيتكمّل لو مرشح واحد، أو لحد 30 مرشح كلهم في نفس القواعد بالظبط (أصغر باركود)، وكل مرشح لازم يكون متليست في قاعدة. عضوية القواعد الكبيرة بتيجي من `resolveReceiptProductSets` لباركودات المرشحين، ولو فشلت ما بيتكمّلش. الاسم ما بيتغيرش، والسطر بيتعلّم `barcodeSource: catalog_fill`، والسيرفر بيقبل السطر بالباركود المكمّل (مش بيكمّل لوحده). التكميل ما بيطلّعش السطر من قاعدة كان بيتحسب فيها قبله (زي قاعدة كل الشركة اللي بتليست باركودات من غيره)، ولو هيطلّعه ما بيتكمّلش. **TAG-151 (AIR-93):** لو القواعد دي رفضت السطر، آخر كلمة ممكن تكون حرف أو حرفين (سطر 17 حرف+ و3 كلمات+ والباقي بالظبط)، وكلمتين جنب بعض (واحدة حرفين أو أقل) بيتلزقوا لو الناتج كلمة كتالوج 4 حروف+ بالظبط؛ التفاصيل في `CatalogBarcodeFill`. **TAG-153 (AIR-94):** لو كل اللي فوق رفض، حرفين متبدّلين أو فرق حرف في كلمة 5 حروف+ (حرفين في 8+، من غير عدّ «ال»، وكلمة واحدة بس)، والرقم من غير وحدة زي نفس الرقم بوحدة، ولحد كلمتين في أول السطر (براند أو كلمة عامة في الكتالوج) بيتشالوا لو الباقي بيبدأ بأول كلمة في اسم المنتج بالظبط. التكميل القديم بالاسم بعد المطابقة (`contains`) اتشال، والسطر اللي اسمه بيطابق منتج كتالوج بنفس القواعد الآمنة بياخد علامة الشركة (`isTargetCompany`) من غير باركود.
* **الصنف في عرض واحد بس، والأعلى قيمة (TAG-102):** لو عرض خاص (مش على الشركة كلها) حاجز صنف شركة، والحملة فيها قاعدة إنفاق على الشركة كلها، الصفحة بتحسب الحالتين (بالعرض الخاص ومن غيره) وبتاخد اللي قيمته أكبر (`matchAllWithMultipliers`). السيرفر بيفضل حد أعلى لعدد الهدايا (`serverUnits`).
* **صنف برا قوايم القواعد والعرض الضيق (TAG-127):** لو العرض الضيق (قاعدة إنفاق بقايمة أصناف ومش على الشركة كلها، زي «300 → 50 من الأصناف التالية فقط») مسك سطر **برا قايمته** بكلمة براند، والسطر ده قاعدة إنفاق عامة للشركة بتقبله بقايمتها أو بكلماتها (من غير علامة «صنف الشركة» لوحدها)، زي صنف ناقص من القوايم أو باركود كرتونة 14 رقم، الصفحة بتحسب كمان حسبتين: العرض الضيق على قايمته بس للسطور دي، والحملة من غير العروض الضيقة الماسكة، وبتاخد الأعلى قيمة من الكل. يعني الفاتورة عمرها ما تاخد أقل من الحسبة القديمة. (`linesAcceptedByGeneralSpendRule` و`narrowRulesHoldingGeneralLines` في `matchAllWithMultipliers`، والوضع `consuming` من غير تغيير.)
* **«كل منتجات الشركة ما عدا» (TAG-128):** قاعدة إنفاق عليها `productScope` (`all_company_except`) بتعد أي سطر للشركة باسم مقروء، حتى منتج جديد أو كرتونة مش في أي قايمة، ما عدا أصناف القواعد المستثناة (الباركود، فرق 12/13 رقم، كرتونة GTIN-14 بخانات 2-13، أو الاسم الكامل). القواعد اللي بتستثني نفس القواعد سلم واحد. السيرفر بيرفض كمان سطر اسمه ماركة برا `brandWords`. الحقل بيكسب على القايمة و`matchBrandWords`، واللي فاضلين للنسخ القديمة بس. (`functions/product_scope.js`، `PromotionalRuleMatcher.productScopeMember`.)

## مسارات تانية لنفس الفكرة

* **تعدد الحملات**: لو الرابط بتاع شركة وفيها أكتر من حملة، `MultiCampaignReceiptEvaluator.evaluateAll` بيقيّم الفاتورة على كل الحملات و`UnifiedMultiCampaignClaimScreen` بيصرف.
* **التحقق اليدوي**: `InvoicesLogScreen` (الأدمن والشريك ops) بيعيد التحليل ويعدّل.
* **WhatsApp**: `wahaWebhook` بيستقبل صورة فاتورة ويستخدم نفس `verifyReceiptImage`.
* **جرّب على فاتورة** (C-05): `dryRunCampaignEligibility` بيشغّل الأهلية على حملة لسه ما اتحفظتش.
