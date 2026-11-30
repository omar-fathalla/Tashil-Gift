# المرحلة 2: نطاق القاعدة، المنتجات في subcollection، candidates بالفهرس، وبرومبت أصغر

> تيكت فرعية مقترحة تحت TAG-99. مرتبطة بـ TAG-72 (تطابق Dart/Node) وTAG-71 (قراية المجهول) وTAG-65 (المسودات). **خطة بس. مفيش تغيير في الأهلية في الـ PR ده.**
> **شرط قبل الدمج:** fixtures فواتير يونيليفر حقيقية (من غير بيانات العملاء) في `test/fixtures/eligibility_parity.json`، تطلع نفس النتيجة في Dart وNode قبل التغيير وبعده. **مش موجودة النهارده** (التفاصيل تحت).

## السبب

* كل قاعدة بتشيل 3 قوايم بنسخة كاملة (`selectedProductIds` و`selectedBarcodes` و`selectedProductNames`، [event_model.dart#L215](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/event_model.dart#L215)–[#L217](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/event_model.dart#L217)). السيرفر بيستخدم الباركود والاسم بس (`selectedProductIds` مش مستخدم في `functions/`). حسب TAG-99: يونيليفر 3 قواعد كل واحدة فيها 3,331 منتج، وقاعدة بـ 261، وقاعدة بـ 50 ألف منتج حوالي 4.2 ميجا.
* **التلات ملاحظات اللي ما ينفعش نكسرها** (المراجعة 2 و3):
  1. `explicitMember` ([consuming_spend_ladder.js#L41](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L41)) بيقبل: باركود مطابق، أو **prefix variant** (12/13 رقم، [#L45](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L45)، والتعريف في [#L31](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L31))، أو اسم مطابق بعد `norm()`، أو **اسم براند/`triggerProduct` جوه اسم السطر** ([#L55](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L55)).
  2. `requiredProductMatches` ([campaign_eligibility.js#L260](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_eligibility.js#L260)) بيقبل: اسم مطابق، أو **الاسم بيحتوي الكلمة**، أو **كل كلماتها** موجودة.
  3. `pageCompanyLine` و`spendRuleMembers` ([#L312](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_eligibility.js#L312)، [#L324](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_eligibility.js#L324)) بيعدّوا السطر اللي `isTargetCompany == true` حسب نوع القاعدة.
* **حاجات تانية بتعتمد على القوايم** وكانت هتتكسر بصمت لو القوايم طلعت من القاعدة:

| الدالة | بتستخدم القوايم في إيه | لو القايمة طلعت من غير بديل |
|---|---|---|
| `scopeOf().texts` ([campaign_eligibility.js#L290](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_eligibility.js#L290)) ← `namesBrandOutsideCampaign` ([known_brands.js#L49](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/known_brands.js#L49)) | أسماء المنتجات بتحدد البراندات اللي العرض شاملها | سطور الشركة تتعلّم «براند برا الحملة» و`pageCompanyLine` يرفضها، والعميل يخسر |
| `ruleHasScope` ([#L248](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_eligibility.js#L248)) و`barcodeScoped` ([#L296](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_eligibility.js#L296)) | هل للقاعدة نطاق، وهل النطاق بالباركود بس | `flagCounts` يتغير، والفلاج لوحده يعدّ |
| `poolKey` ([consuming_spend_ladder.js#L69](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L69))، `barcodeKey` ([exclusive_spend_ladder.js#L26](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/exclusive_spend_ladder.js#L26))، `_spendPoolKey` في Dart ([ai_receipt_service.dart#L5873](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L5873)) | القواعد اللي ليها نفس الباركودات بتشارك نفس pool شرائح الإنفاق | شرائح 200/400/700 تتفصل عن بعض والجولات تتحسب غلط |
| `_ruleHasItemScope` ← `isCompanyWideSpendRule` ([ai_receipt_service.dart#L4857](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L4857)، [#L4915](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L4915)) | قاعدة من غير قايمة = «كل الشركة» | **توسيع:** القاعدة تعدّ أي سطر عليه فلاج (TAG-67) |
| `isBroadCompanyWideSpendRule` (≥ 20 منتج، [#L4867](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L4867))، `isBarcodeScopedSpendRule` و`_barcodeOutsideRuleCatalog` ([#L4880](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L4880)–[#L4905](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L4903)) | العدد، و«الباركود برا الكتالوج» | حارس TAG-87/TAG-69 يقف |
| `_extractCampaignBrands` ([#L3300](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L3300)) | أول كلمة من كل اسم منتج = براند | المطابقة على العميل تتغير |
| `itemCorpus` بتاع الـ roll-on (TAG-87، [campaign_ai_assistant_service.dart#L646](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/campaign_ai_assistant_service.dart#L646)) | كلمة «رول» في أسماء المنتجات | قاعدة الـ roll-on تتغير |
| `effectiveRequiredProducts` في البرومبت ([ai_receipt_service.dart#L1566](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L1566)، [client_receipt_upload_screen.dart#L1191](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/client_portal/presentation/client_receipt_upload_screen.dart#L1191)) | أسماء المنتجات في البرومبت (لحد 120، وبعدها عينة + العدد) | `isTargetCompany` من الـ AI يتغير |

* **التطبيع مش واحد:** `norm()` في Node ([consuming_spend_ladder.js#L3](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L3)) بيوحّد أ/إ/آ وة وى ويشيل الرموز. أما `_normalize` في Dart ([ai_receipt_service.dart#L5650](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L5650)) بيعمل حاجات زيادة (التشكيل، ؤ/ئ، فصل الأرقام عن الوحدات، براندات مقطوعة زي «كس» ← «اكس»...). فمطابقة الاسم بالظبط ممكن تختلف بين الاتنين **النهارده**، والفرق ده مش متغطي في `eligibility_parity.json`.
* **التكميل على العميل** بيحط `isTargetCompany = true` بمطابقة واسعة (احتواء الباركود ≥ 6 أرقام، واحتواء الاسم في الاتجاهين، [ai_receipt_service.dart#L2454](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L2454)). يعني الفلاج اللي السيرفر بيعتمد عليه النهارده جاي من الـ AI **ومن الكتالوج على العميل** مع بعض.
* **`requiredBrands` الحالية مش براندات بس.** في قواعد يونيليفر الحقيقية (`test/fixtures/tag85_unilever_rule_scope.json`) فيه كلمات عامة: `شامبو`، `كريم`، `صابون`، `معجون`، `مزيل`، `اسبراي`. وبما إن `explicitMember` بيقبل أي كلمة منهم جوه اسم السطر، شامبو من براند تاني بيعدّ النهارده. **ده سلوك موجود ومش هنغيّره هنا**، لكن ده معناه إن نطاق `brands` ما ينفعش يتعمل من `requiredBrands` زي ما هي.

## الطريقة

### 1) نطاق القاعدة (`scope`)

| `scope` | العضوية (السيرفر بيقرر) | التحويل من القواعد الحالية |
|---|---|---|
| `product_set` (الافتراضي) | **نفس `explicitMember` بالظبط** على المجموعة (باركود/prefix/اسم) + `requiredBrands`/`triggerProduct` اللي في القاعدة. و`pageCompanyLine`/`spendRuleMembers` زي ما هما | كل القواعد الحالية. **فرق صفر في النتيجة** |
| `brands` | السطر يتلاقى في كتالوج الشركة (بالـ version) **بالباركود** وبراند المنتج في الكتالوج من `rule.brands` | بس لو المجموعة = كل منتجات الكتالوج اللي البراند بتاعها في القايمة **بالظبط**، وبموافقة Mohamed على الحملة |
| `all_company` | السطر يتلاقى في كتالوج الشركة (بالـ version) **بالباركود** | بس لو المجموعة = **الكتالوج كله بالـ version بالظبط**. قواعد يونيليفر (3,331 من 3,580) **ما تتحولش**، لأنها هتضيف الـ 249 صنف اللي برا العرض |

* **في النطاقات الجديدة** (`brands` و`all_company`) `isTargetCompany` لوحده **عمره ما بيدخّل سطر**: السطر من غير باركود في الكتالوج، أو اللي مش واضح، ما بيتحسبش. وده بيطبّق «حد الصرف على البراند بس» و«مفيش تخمين».
* **في `product_set`** الفلاج بيفضل بيشتغل زي النهارده بالظبط، عشان التحويل ما يغيّرش النتيجة. ولو عايزين نقفل الفلاج في القواعد دي كمان، ده قرار لوحده محتاج Mohamed، وبـ fixtures قبل وبعد.
* **مفيش توسيع** (من `product_set` لـ `brands`/`all_company`، أو زيادة منتجات) من غير موافقة Mohamed صريحة **على الحملة دي بالاسم**، وتتسجل على القاعدة (`scopeApprovedBy`، `scopeApprovedAt`).

### 2) المجموعة في subcollection

* **`events/{id}/products/{docId}`** بنوعين من المستندات، **وكل نوع جاي من قايمته على القاعدة لوحدها**:
  * **مستند باركود** (`kind: "barcode"`): `{kind, barcode, barcodeKeys[], ruleIds[], setVersion}`. الباركود من `selectedBarcodes` نفسها (بعد `trim` بس، زي `explicitMember`). `docId` = `${setVersion}_${barcode}`. **مفيهوش `normName`**، ولو فيه `name`/`brand` للعرض بس، ومحدش بيعمل عليهم query ولا بيستخدمهم في العضوية.
  * **مستند اسم** (`kind: "name"`): `{kind, name, normName, ruleIds[], setVersion}`. `name` = النص من `selectedProductNames` **زي ما هو**، و`normName` = `norm(name)` **بتاعة Node** (المرجع، لأنها هي اللي بتقرر الصرف). `docId` = `${setVersion}_n_${sha1(normName)}`. **كل** اسم في `selectedProductNames` بياخد مستند `_n_` لوحده، حتى لو فيه باركود في القاعدة لنفس المنتج. ويتعمل من `norm` نسخة في Dart (`serverNorm`) عليها اختبار تطابق بنفس الـ fixtures.
  * `barcodeKeys` = `[barcode]`، ولو `barcode.length >= 13` كمان `barcode.slice(0, -1)`.
* **ممنوع في التحويل والحفظ:**
  * **الاسم ما يتجابش من الكتالوج** (`company_products`) ولا من مستند الباركود. `explicitMember` بيعتبر السطر عضو لو اسمه بيطابق `selectedProductNames` بالظبط ([#L48](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L48)–[#L49](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L49))، فلو الاسم جه من الكتالوج ممكن يدخل اسم ما كانش في القاعدة (توسيع)، أو يضيع اسم كان فيها.
  * **مفيش zip بالترتيب** بين `selectedBarcodes` و`selectedProductNames` (ولا `selectedProductIds`). القوايم دي مستقلة على القاعدة، وطولها وترتيبها مش مضمونين يتطابقوا.
  * الاسم الفاضي بعد `norm` ما بياخدش مستند (زي `norm(sel) && …` في `explicitMember`).
* **القاعدة في الذاكرة** (القسم 3) بتتبني من النوعين لوحدهم: `selectedBarcodes` = باركودات مستندات `barcode`، و`selectedProductNames` = `name` بتاع مستندات `name`. واستعلام الاسم (`normName in`) بيتعمل على مستندات `kind == "name"` بس.
* **على القاعدة (inline، صغير):** `scope`، `productSetVersion`، `productSetCount`، `productSetBarcodeCount`، `productSetHash` (sha256 للباركودات مترتبة، وده بيحل محل `poolKey`/`barcodeKey` **بنفس التجميع**)، `productSetCoveredBrandTokens` (معمولة بـ `hasWords` على `selectedProductNames` نفسها، مش على أسماء الكتالوج، عشان `namesBrandOutsideCampaign`)، `productSetBrandHints` (أول كلمة، عشان `_extractCampaignBrands`)، `productSetMentions` (`{rollOn: bool, …}` عشان TAG-87)، و`hasItemScope: true`.
* **الكتابة:** من السيرفر بس (callable للحفظ، بالـ Admin SDK)، batch بـ 500. الـ version الجديد يتكتب الأول، وبعدين `productSetVersion` على القاعدة يتغير في transaction واحدة مع باقي الحفظ، وبعدها يتمسح القديم. زي `contentVersion` في TAG-62. واللي بيقرا لازم يقرا الـ version اللي في القاعدة بالظبط.
* **التوافق:** لو القاعدة فيها `selectedBarcodes`/`selectedProductNames` inline ومفيهاش `productSetVersion`، تتقري زي النهارده. ولو فيها `productSetVersion`، ما يتقراش غير الـ subcollection. **ولو القاعدة فيها الاتنين، الحفظ يترفض** (مفيش قاعدة فيها مكانين).

### 3) Candidates بالفهرس، والقرار بنفس الدوال

لكل فاتورة، بعد ما Gemini يطلّع السطور:

1. **مفاتيح الباركود** لكل سطر: `b`، ولو `b.length >= 13` كمان `b.slice(0, -1)`. وبعدين query `barcodeKeys array-contains-any` على دفعات 30، مع `setVersion ==`.
2. **مفاتيح الاسم:** `norm(line.name)`، وquery `normName in` على دفعات 30.
3. من الـ candidates بنعمل **قاعدة في الذاكرة** (`selectedBarcodes` = مستندات `barcode`، و`selectedProductNames` = `name` بتاع مستندات `name`، كل واحد لوحده، من الـ candidates اللي `ruleIds` فيها القاعدة دي)، وبنندَه **`explicitMember` من غير أي تغيير**.

**ليه ده مش بيضيّع سطر كان بيتحسب** (لازم يتثبت باختبار):
* الباركود المطابق: المفتاح `b` نفسه.
* `barcodePrefixVariant(r, c)`: الأقصر ≥ 12، والفرق رقم واحد، والأطول بيبدأ بالأقصر. لو `|r| = |c| + 1` يبقى `c = r.slice(0,-1)` (مفتاح الاستعلام). ولو `|c| = |r| + 1` يبقى `r = c.slice(0,-1)` (مفتاح متخزن في `barcodeKeys`). والاتنين بيتعملوا بس لما الأطول ≥ 13، يعني الأقصر ≥ 12، وده نفس الشرط.
* الاسم المطابق: `norm(sel) === norm(name)` هو بالظبط `normName in`.
* البراند جوه الاسم: من `requiredBrands`/`triggerProduct` اللي في القاعدة، ومش محتاج فهرس.
* **`requiredProductMatches` (احتواء أو كل الكلمات) ما ينفعش يتعمل بـ `in`.** فـ `requiredProducts` (اللي على مستوى الحملة، في `content/products` من TAG-62) بتفضل تتقري كلها زي النهارده، مع كاش على السيرفر بـ `contentVersion`. ولو حبينا نحوّلها لفهرس كلمات بعدين، ده تغيير لوحده وبإثبات لوحده.

**الشغل ده:** حوالي 2 إلى 6 queries للفاتورة (40 سطر ← دفعتين باركود + دفعتين اسم). **ده تقدير ولسه ما اتقاسش.**

### 4) العميل ما بيحمّلش الكتالوج

* صفحة الرفع و`promoter_invoices_dialog` يبطّلوا ينادوا `getProductsForCompany`.
* **التكميل على العميل** (الفلاج والباركود من الكتالوج) يتنقل للسيرفر بالمفاتيح اللي فوق (مطابق/prefix/اسم بالظبط). **ده هيغيّر السلوك**، لأن المطابقة الواسعة (≥ 6 أرقام واحتواء الاسم) مش هتبقى موجودة. فلازم: (أ) نقيس على عينة الفواتير الحقيقية كام سطر الفلاج بتاعه بيتغير وكام فاتورة نتيجتها بتتغير، و(ب) Mohamed يوافق على النتيجة قبل ما يتفعّل. ولو مفيش موافقة، الحملات الحالية تفضل بالكتالوج على العميل لحد ما يتقرر.
* المعاينة («كسبت») على العميل تيجي من السيرفر: callable بيرجع عضوية كل سطر، بنفس `campaign_dry_run.js` أو امتداد ليه. وDart يفضل يحسب الباقي بنفس العضوية.
* بعدها بس: **قراية المجهول لـ `company_products` تتقفل** (TAG-71): `allow read: if isAdmin() || sameCompany(...)`.

### 5) البرومبت من غير قايمة منتجات

* البرومبت يبقى فيه البراندات بس (عشان `isTargetCompany`)، ومن غير أسماء المنتجات ولا `effectiveRequiredProducts` الطويلة. الهدف: من حوالي 70 ألف token لأقل من 5 آلاف (تقدير TAG-99، **لسه ما اتقاسش**).
* **ده بيغيّر الفلاج اللي `product_set` لسه معتمد عليه.** فقبل ما يتفعّل:
  1. نفس عينة الفواتير الحقيقية تتشغل على dev بالبرومبت القديم والجديد (`gemini-3.7-flash`، `temperature: 0.0`، القاعدة 5 و10 في `AGENTS.md`).
  2. نقارن لكل سطر: `isTargetCompany` (قبل التكميل وبعده)، وعدد السطور اللي اتعدّت، ونتيجة الأهلية النهائية.
  3. **شرط النجاح:** صفر فاتورة نتيجتها اتغيرت في العينة، وتقرير بالسطور اللي الفلاج بتاعها اتغير، وMohamed يراجعه. ولو فيه فرق، البرومبت الصغير يتفعّل بس على النطاقات الجديدة (`brands`/`all_company`، اللي ما بتعتمدش على الفلاج).
* أي قاعدة parsing جديدة تتسجل في `ai_directives_seed_data.dart` (القاعدة 11 في `AGENTS.md`).

### 6) سكربت التحويل (dev بس، شغل مستقبلي)

* لكل قاعدة: المجموعة الحالية (`selectedBarcodes` ∪ `selectedProductNames`) بتتقارن بكتالوج الشركة بالـ version (`company_products_meta` من 1أ، ويونيليفر الـ slug-ين).
  * = الكتالوج كله بالظبط ← **مرشحة** لـ `all_company`، والتحويل الفعلي محتاج موافقة.
  * غير كده ← `product_set` بنفس العناصر.
* التقرير لكل قاعدة: العدد قبل وبعد، والعناصر اللي في القاعدة ومش في الكتالوج (بتفضل في المجموعة)، و`productSetHash` قبل وبعد (لازم يبقى زي `poolKey` القديم بالظبط، و`poolKey` باركودات بس: [#L71](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L71)).
* **تساويين لازم يطلعوا في التقرير لكل قاعدة، وأي فرق يوقف التحويل:**
  * `set(norm(selectedProductNames))` قبل (من غير الفاضي) **=** `set(normName)` لمستندات `kind == "name"` بعد.
  * `set(trim(selectedBarcodes))` قبل (من غير الفاضي) **=** `set(barcode)` لمستندات `kind == "barcode"` بعد.
  * والتقرير بيكتب الفرق بالعناصر (الزيادة والناقص في كل اتجاه)، مش العدد بس.
* بيرفض أي project مش `tashil-gift-dev` أو `demo-*`، وبيبدأ بـ `--dry-run`. والإنتاج بعد User Test وموافقة Mohamed بس، والحقول القديمة ما تتمسحش قبل ما النسخ القديمة تتحدث (الشرط في [README.md](README.md)).

## الكود على GitHub

كل الروابط على `1633e90481ad431b9d7278d4fdae1c07c06b2625`.

### بيقرا `selectedBarcodes` / `selectedProductNames` / `selectedProductIds`

* **Node:** [consuming_spend_ladder.js#L43](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L43)، [#L48](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L48)، [#L70](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/consuming_spend_ladder.js#L70)؛ [campaign_eligibility.js#L250](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_eligibility.js#L250)، [#L290](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_eligibility.js#L290)، [#L296](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_eligibility.js#L296)؛ [exclusive_spend_ladder.js#L27](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/exclusive_spend_ladder.js#L27). (`selectedProductIds` مش مستخدم على السيرفر.)
* **Dart:** `ai_receipt_service.dart` (#L1566، #L3299–#L3312، #L3748–#L3756، #L4108–#L4117، #L4870–#L4983، #L5016–#L5042، #L5332، #L5341، #L5874)؛ `event_model.dart` (#L215–#L467)؛ `campaign_activation_review.dart` (#L105–#L204)؛ `client_receipt_upload_screen.dart` (#L1191، #L1206)؛ `promoter_invoices_dialog.dart` (#L3105)؛ `invoices_log_screen.dart` (#L1812)؛ `campaign_ai_assistant_service.dart` (#L646)؛ `ai_directives_seed_data.dart` (نصوص الـ directives).

### بيكتبها

* `create_event_screen.dart` (اختيار المنتجات وحفظ القواعد: #L2172–#L3257 و#L8131–#L8336)، وتحميل الكتالوج كله [#L775](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/create_event_screen.dart#L775).
* `CampaignAiAssistantService` (القواعد المقترحة، القاعدة 6 في `AGENTS.md`).
* `saveCampaignEdit` (`promotionalRules` من الحقول اللي المحرر بيملكها، [campaign_edit_save.js#L32](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_edit_save.js#L32)).
* `CampaignContentRepository.createWithContent` (الإنشاء).
* المسودات `campaign_draft.dart` (`event` و`base`، TAG-65).
* الـ fixtures والـ seeds (`tool/seed_dev_lib.js`، `maestro/support/seed_*.mjs`، `patrol_test/support/*`).

### المطابقة والتطابق

* `PromotionalRuleMatcher`: [ai_receipt_service.dart#L3297](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L3297)، و`hasExplicitSpendMembership` [#L3743](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L3743)، و`barcodePrefixVariant` [barcode_match.dart#L23](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/utils/barcode_match.dart#L23)
* fixtures التطابق: [test/fixtures/eligibility_parity.json](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/test/fixtures/eligibility_parity.json) (7 حالات، مفيش منهم فاتورة يونيليفر حقيقية)، [test/tag72_eligibility_parity_test.dart](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/test/tag72_eligibility_parity_test.dart)، [functions/test/tag72_eligibility_parity.test.js](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/test/tag72_eligibility_parity.test.js)
* البرومبت: [ai_receipt_service.dart#L1623](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L1623)، [campaign_ai_assistant_service.dart#L594](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/campaign_ai_assistant_service.dart#L594)

## الصلاحيات: `events/{id}/products/{docId}`

| الدور | قراية | كتابة |
|---|---|---|
| مجهول (العميل/المندوب) | **ممنوع**. المطابقة على السيرفر، والمعاينة من الـ callable | ممنوع |
| `rep_uploader` | مش موجود على الـ SHA ده (PR #4). لما يتدمج: ممنوع إلا لو اتضاف صراحة | ممنوع |
| شريك (`read`/`ops`، مشرف الشركة) | لنفس الشركة | ممنوع |
| أدمن | أيوه (شاشة الحملة) | **ممنوع من العميل**. callable الحفظ بس |
| Admin SDK | أيوه | أيوه |

و`company_products` بعد ما المرحلة دي تتفعّل: المجهول ممنوع (TAG-71).

## الاختبارات (بوابات التنفيذ)

### fixtures حقيقية (شرط قبل الدمج، مش موجودة)

* الموجود النهارده: `tag85_unilever_rule_scope.json` (فاتورة 202/7/272/271126، 8 سطور، قواعد 2026-11-28)، و`tag67_knorr_unilever_receipts.json` (سطور فاتورتين)، و`tag87_unilever_rules.json`. المذكور في `_note` إنهم من غير بيانات العملاء، و**مش متضافين لـ `eligibility_parity.json`**.
* اللي ناقص ولازم ييجي من بيانات حقيقية (Mohamed يطلّعها، والمصدر يتكتب في `_note`، **ومفيش اختراع**):
  1. سطر باركوده **prefix variant** (12 رقم في الفاتورة و13 في الكتالوج، أو العكس).
  2. سطر **البراند جوه اسمه** ومن غير باركود (عضوية بـ `requiredBrands`).
  3. سطر من **الـ 249** اللي برا العرض. المرشح: `6221155610669` («كلوس اب 100 مل» في `tag85`) مش في `ladderBarcodes`، لكن لازم يتأكد من الكتالوج بالـ version إنه في الكتالوج ومش في العرض.
  4. فاتورة الاسم فيها بيطابق بـ `_normalize` في Dart ومش بـ `norm` في Node (لو موجودة)، عشان نعرف فرق التطابق اللي موجود النهارده.
* **شرط النجاح:** كل حالة تطلع نفس النتيجة (`ok`، الكود، `serverUnits`) في Dart وNode، **بالشكل القديم والجديد**.

### emulator (`demo-`)

1. القاعدة بـ `productSetVersion` ← نفس النتيجة اللي بالقوايم inline في كل fixtures الأهلية الموجودة (`campaign_eligibility.test.js`، `min_spend_page_alignment`، `ladder_stock_row`، `tag72`).
2. الـ prefix في الاتجاهين، وباركود أقصر من 12 ما يعملش prefix (TAG-86).
3. `namesBrandOutsideCampaign` بـ `productSetCoveredBrandTokens` = نفس النتيجة بـ `texts` القديمة.
4. `productSetHash` = `poolKey` القديم للقواعد 2/3/4 بتاعة يونيليفر (نفس الـ pool). وده بيثبت الباركودات بس، فمعاه:
   * (ب) لكل قاعدة من قواعد يونيليفر التلاتة: `set(norm(selectedProductNames))` قبل = `set(normName)` بعد، و`set(selectedBarcodes)` قبل = `set(barcode)` بعد.
   * (ج) قاعدة فيها اسم من غير باركود، وباركود اسمه في الكتالوج مختلف عن اسمه في القاعدة، وقوايم بطول مختلف ← الاسم بتاع القاعدة بس هو اللي بيتطابق، واسم الكتالوج **ما** بيتطابقش (مفيش توسيع)، ومفيش اسم بيضيع.
5. قاعدة فيها الاتنين (inline + version) ← الحفظ يترفض.
6. rules: المصفوفة اللي فوق، و`company_products` ممنوع للمجهول بعد التفعيل.

### تجربة 50 ألف صنف (dev بس)

| القياس | خط الأساس (يتقاس الأول على dev بالشكل الحالي) | شرط النجاح |
|---|---|---|
| حفظ حملة بقاعدة فيها 50,000 منتج | متوقع يفشل (أكبر من 1 MiB) | الحفظ ينجح، ومستند الحملة < 100 KiB |
| زمن الصرف (p50/p95) لفاتورة 40 سطر | يتقاس | p95 ما يزيدش عن خط الأساس بتاع حملة 3,580 |
| القرايات لكل فاتورة | يتقاس (الكتالوج كله على العميل + المحتوى) | ≤ 50 قراية على السيرفر، و0 للكتالوج على العميل |
| حجم البرومبت (tokens) | يتقاس | < 5,000 (هدف، مش وعد) |
| الصرف في نفس الوقت (10 فواتير مع بعض) | يتقاس | مفيش `ABORTED` نهائي، ومفيش صرف مكرر |

**ممنوع ندّعي** أي تحسن قبل ما الجدول ده يتملى بأرقام من dev.

### باقي البوابات

`flutter analyze`، `flutter test`، static guards، وMaestro/Patrol لرحلة المندوب والصرف على حملة كبيرة.

## TAG-101: التنفيذ (draft، مبني على PR #120)

> **الاعتماد:** الفرع ده مبني على head بتاع PR #120 (`5d88bd0`، فرع `linear/tag-99-4-988-1-50-f220`) لأن `functions/product_set.js` مش على `dev`. PR #120 لازم يتدمج الأول (أو الـ PR ده يتدمج بعده). **شرط الـ fixtures الحقيقية لسه "قبل الدمج"** زي ما هو مكتوب فوق، ومحدش غيّره كتابةً. فالـ PR يفضل draft لحد ما fixtures يونيليفر الحقيقية تتضاف لـ `eligibility_parity.json`.

### الصرف: event واحد hydrated
* `applyCampaignPrizeClaim` بيبني event واحد بعد قراية الفاتورة (`hydrateEventProductSets`)، جوه نفس الـ transaction (`tx.get` على `_meta_{v}` وعلى queries الـ candidates)، ونفس الـ object بيروح لـ `evaluateClaimEligibility` و`planConsumingClaim` و`receiptUnitLimit`/`exclusiveLadderUnits` و`remainingAfterClaim`. لكل الـ actors: الأدمن (staff)، والمجهول (مندوب/عميل)، والشريك ops، وWhatsApp webhook (`system`). `rep_uploader` مش موجود في الكود على الـ SHA ده.
* «جرّب على فاتورة» (`dryRunCampaignEligibility`) بيعمل نفس الـ hydration.
* fail closed (`product_set_unavailable`): `_meta` ناقص، أو `complete != true`، أو version تاني، أو `productSetHash`/`productSetDigest` مختلف، أو قاعدة فيها الشكلين، أو قاعدة في `productSetRuleIds` رجعت من غير version ومن غير قوايم.

### `_meta` لكل version، وprune
* `events/{id}/products/_meta_{v}`: بيتكتب `complete:false` الأول، وبعدين كل المستندات (BulkWriter)، وبعدين `complete:true` ومعاه ملخص كل قاعدة. الحفظ الجديد ما بيلمسش الـ version القديم، فالصرف اللي شايف القديم بيكمل.
* `prune` بيشتغل بس لو كل قاعدة في الحملة بتشاور على version كامل، وبيسيب أحدث version مش مستخدم (احتياطي)، وما بيمسحش أي version عمره أقل من 15 دقيقة.

### النسخ القديمة
* مستند الحملة عليه `productSetRuleIds`. النسخ القديمة ما بتلمسوش (`saveCampaignEdit` مش بيقبله من العميل، والكتّاب المباشرين بيعدّلوا `promotionalRules` بس)، فلو نسخة قديمة شالت الـ version والملخص، الصرف والحفظ بيرفضوا بدل ما القاعدة تبقى «كل الشركة».
* `clientCapabilities.productSets = 1`: التطبيق الجديد بيبعته مع `decrementCampaignPrize` و`saveCampaignEdit` و`saveCampaignProductSet`. على حملة متحوّلة، السيرفر بيرفض أي عميل من غيره (`client_update_required` / «حدّث الصفحة»)، ما عدا WhatsApp webhook.
* **البوابة قبل أي تحويل (حتى على dev لو فيه نسخ قديمة):** النسخة اللي بتبعت الـ capability تتنشر، ومفيش استخدام للنسخ القديمة للمدة اللي Mohamed يوافق عليها. سكربت `tool/dev/campaign_product_set.js` بيطلب `--ack-client-gate`.

### الملخص: مين بيقرا إيه
| القارئ | Node / Dart | بيقرا من الملخص |
|---|---|---|
| `ruleHasScope` | Node | `hasItemScope` |
| `scopeOf().barcodeScoped` | Node | `productSetBarcodeCount > 0` |
| `scopeOf().texts` | Node | `productSetCoveredBrandTokens` بدل الأسماء |
| `poolKey` / `barcodeKey` | Node | `barcodeset:${productSetHash}` (الحملة كلها متحوّلة أو كلها inline، `saveCampaignEdit` بيرفض الخليط) |
| `_ruleHasItemScope` | Dart | `hasItemScope` (القاعدة المتحوّلة عمرها ما تبقى «كل الشركة») |
| `isBroadCompanyWideSpendRule` | Dart | `productSetListedCount` (أكبر طول خام للقايمتين، نفس الـ ≥ 20) |
| `isBarcodeScopedSpendRule` / `_barcodeOutsideRuleCatalog` | Dart | `productSetBarcodeCount`، والقايمة الـ hydrated فاضية = برا الكتالوج |
| `_spendPoolKey` | Dart | `spend_pool_set_${productSetHash}` |
| `_extractCampaignBrands` | Dart | `productSetBrandHints` = نفس المنطق بالظبط (أول كلمة بعد `trim().split(' ')`، 3 حروف أو أكتر) على `selectedProductNames` كلها |
| `itemCorpus` (roll-on/spray/tresemme/clear/oral care، TAG-87) | Dart | `productSetMentions` بنفس المفاتيح ونفس `contains` على الأسماء متوصلة بمسافة |
| `effectiveRequiredProducts` والبرومبت | Dart | `productSetBrandHints` (`promptProductTerms`) |
| المطابقة الـ fuzzy بالأسماء (0.06) وبراند الـ combo من اسم الكتالوج | Dart | **مش متاحة** للقاعدة المتحوّلة: القوايم فيها سطور الفاتورة الأعضاء بس. ده عرض بس، والسيرفر ما عندوش المطابقة دي أصلًا |

### `resolveReceiptProductSets`
App Check (callable options + فحص)، تسجيل دخول، المجهول وأي حد مش staff على حملة **نشطة** بس، والشريك لشركته بس، 200 سطر بالكتير، الاسم 300 حرف والباركود 64. بيرجّع لكل سطر اتبعت: القواعد اللي هو عضو فيها (باركود/اسم)، ومن غير أي باركود أو اسم تاني من المجموعة. للعرض بس.

### المشرفين (الشركاء)
**ملخص بس.** `events/{id}/products` بيفضل للأدمن بس في الـ rules (ما اتغيرش)، وشاشات الشريك بتعرض الملخص (`describeRule`: عدد المنتجات والبراندات).

### ترتيب النشر (من غير نشر في الـ PR ده)
1. indexes (`firestore.indexes.json`، فيها `products`) على `tashil-gift-dev`.
2. rules وfunctions على `tashil-gift-dev`.
3. الأدمن والتطبيق (النسخة اللي فيها `clientCapabilities`).
4. البوابة قبل التحويل، وبعدين `tool/dev/campaign_product_set.js --dry-run` على حملة dev، وبعدين تجربة الـ 50 ألف بالجدول اللي فوق.
5. `tashil-gift`: بعد User Test وموافقة Mohamed بس.

### لسه ناقص (مش متعمل في الـ PR ده)
* المحرر (`create_event_screen.dart`): إرسال القواعد ≥ 500 لـ `saveCampaignProductSet` قبل الحفظ، وتحميل المجموعة من الـ subcollection قبل ما الحفظ يتفتح، وبعدين `prune`. الـ API جاهز (`PromotionalRuleItem.withProductSetSummary`، الـ callable)، والربط في الشاشة ما اتعملش.
* الـ hydration جوه `AiReceiptService` (الحساب الداخلي بتاع `chancesEarned` قبل ما الصفحة ترجع) والوضع متعدد الحملات (`MultiCampaignReceiptEvaluator`): الصفحة بتـ hydrate `_activeEvent` بس.
* تطابق Dart/Node للملخص (`productSetBrandHints` و`productSetMentions`) بـ fixture مشتركة، واختبارات Dart للـ readers.
* fixtures يونيليفر الحقيقية، وتجربة الـ 50 ألف على dev (محتاجة نشر).
