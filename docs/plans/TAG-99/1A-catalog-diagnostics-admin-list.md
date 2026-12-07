# المرحلة 1أ: تشخيص الكتالوج، كاش بالـ version، تحذير الحجم، ولوحة الأدمن محدودة

> تيكت فرعية مقترحة تحت TAG-99. خطرها قليل: مفيش تغيير في الرصيد ولا في حسبة الأهلية على السيرفر. **خطة بس.**

## السبب

1. **الكتالوج بيفشل بصمت.** صفحة الرفع بتنادي `getProductsForCompany` مع كل فاتورة، وعليها timeout 8 ثواني، ولو فشلت بترجع قايمة فاضية (`catchError((_) => [])`) ومن غير ما حد يعرف ([client_receipt_upload_screen.dart#L1127](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/client_portal/presentation/client_receipt_upload_screen.dart#L1127)–[#L1144](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/client_portal/presentation/client_receipt_upload_screen.dart#L1144)). ونفس الكلام في `promoter_invoices_dialog.dart` ([#L3066](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart#L3066)).
   * الكتالوج ده **بيأثر على النتيجة**، مش بس على العرض. بعد ما Gemini يرجع، العميل بيكمّل السطور من الكتالوج: يحط الاسم المعتمد ويخلّي `isTargetCompany = true` لو الباركود مطابق أو بيحتوي باركود من الكتالوج (6 أرقام أو أكتر)، أو لو الاسم بيحتوي اسم من الكتالوج أو العكس ([ai_receipt_service.dart#L2454](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L2454)–[#L2490](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L2490)). والسيرفر بيعتمد على الفلاج ده في `pageCompanyLine` ([campaign_eligibility.js#L312](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_eligibility.js#L312)). يعني لو الكتالوج فشل بصمت، ممكن الفاتورة تتحسب غير الفاتورة اللي الكتالوج فيها اتحمّل. ومثال على السطور المكمّلة: `test/fixtures/tag85_unilever_rule_scope.json` (الاسم متكرر مرتين).
   * الفروع عندها تشخيص بالفعل (`branch_load` بيتحفظ على الفاتورة، [#L1147](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/client_portal/presentation/client_receipt_upload_screen.dart#L1147) و[#L2006](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/client_portal/presentation/client_receipt_upload_screen.dart#L2006))، والكتالوج لأ.
2. **كاش الجلسة مش هيفرق** (ملاحظة المراجعة 4): الصفحة دي هي كمان صفحة العميل المجهول، وأغلب العملاء جلسة واحدة لفاتورة واحدة. ومفيش version للكتالوج النهارده، فمفيش مفتاح للكاش يعدّي الجلسات.
3. **مفيش تحذير قبل حد 1 ميجا.** الحفظ بيفشل لما المستند يعدّي الحد، ومفيش أي تحذير قبلها.
4. **لوحة الأدمن بتسمع على كل `events`** من غير فلتر ولا limit ([admin_dashboard_screen.dart#L71](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/admin_dashboard_screen.dart#L71))، وكمان `get()` كامل وقت أول تحميل ([#L80](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/admin_dashboard_screen.dart#L80)). وده ضد القاعدة 9 في `AGENTS.md`. حتى بعد 1ب، أول تحميل بينزّل كل الحملات بالقواعد اللي جواها.

## الطريقة

### أ) تشخيص الكتالوج (الأولوية)

* `_lastCatalogLoad` زي `_lastBranchLoad`: `{status: ok|empty|timeout|error, count, ms, version, slugs, error?}`. ويتحفظ على الفاتورة في `catalog_load` جنب `branch_load` (في المكانين #L1618 و#L2006).
* **رسالة ظاهرة** للمندوب/العميل لو `status != ok`: «تعذر تحميل كتالوج منتجات الشركة، والفاتورة هتتراجع على السيرفر». ما بتوقفش الرفع، لكن ما ينفعش تعدّي من غير ما تتشاف.
* `catchError((_) => [])` يتشال من الاتنين (`client_receipt_upload_screen.dart` و`promoter_invoices_dialog.dart`)، ويتحط مكانه نتيجة فيها الحالة.
* **في التحقق اليدوي:** فلتر على `catalog_load.status != 'ok'` في سجل الفواتير، عشان الأدمن يلاقي الفواتير اللي اتحسبت من غير كتالوج.
* **مفيش تغيير في الحسبة:** لو الكتالوج فشل، العميل يكمّل زي النهارده (من غير تكميل). اللي بيتغير إن ده بيتسجل ويبان. لكن تغيير السلوك ده نفسه (مثلًا نوقف الصرف) قرار منتج محتاج Mohamed.

### ب) كاش بالـ version (مش للجلسة)

* مستند صغير **`company_products_meta/{slug}`**: `{version, count, updatedAt}`. السيرفر يزوّد `version` مع أي كتابة على `company_products` للشركة دي (trigger `onDocumentWritten` بيعمل debounce بـ transaction، أو كل اللي بيكتبوا ينادوا helper واحد).
* اللي بيكتبوا `company_products` النهارده (لازم يزوّدوا الـ version): `company_products_service.dart` [#L184](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_products_service.dart#L184) و[#L304](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_products_service.dart#L304) و[#L393](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_products_service.dart#L393) و[#L425](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_products_service.dart#L425) (import وdedupe وحذف)، و`company_catalog_screen.dart` [#L848](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/company_catalog_screen.dart#L848) و[#L867](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/company_catalog_screen.dart#L867) و[#L3903](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/company_catalog_screen.dart#L3903)، والموافقة على المنتجات المكتشفة (`ai_product_discovery_service.dart`). الـ trigger أضمن من إننا نعتمد إن كلهم يتعدّلوا.
* **يونيليفر على slug-ين** (`512` و`unilever`، [company_products_service.dart#L483](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_products_service.dart#L483)): مفتاح الكاش هو الـ slugs كلها مع الـ version بتاع كل واحد.
* الكاش: في الذاكرة (static map، زي `CampaignContentRepository._cache`) + على الجهاز (IndexedDB/`shared_preferences` على الويب) بمفتاح `slugs@versions`، **وبحد أقصى للحجم** (اقتراح 1.5 ميجا). لو الكتالوج أكبر يفضل في الذاكرة بس. والكاش ده للمرحلة 1 بس، لأن بعد المرحلة 2 الصفحة ما بتحمّلش الكتالوج خالص.
* **التشغيل:** قراية واحدة للـ meta في كل فاتورة. ولو الـ version زي ما هو، مفيش قراية للكتالوج.

### ج) تحذير حجم الحملة

* في شاشة الحفظ: حساب تقريبي لحجم المستند بالمعادلة بتاعة Firestore (اسم الحقل + القيمة + 32 بايت للمستند)، مش بطول الـ JSON. (TAG-99 بيقول إن `promotionalRules` لوحدها 1.12 ميجا من مستند حجمه 1,035,598 بايت، يعني المقياسين مختلفين، وده يتوضح قبل ما نحدد الأرقام.)
* **تحذير فوق 800 KiB** (الرسالة تقول الحجم والسبب: «القواعد فيها X منتج متكرر»). **ومنع الحفظ فوق 1,000 KiB** برسالة واضحة بدل الخطأ العام (TAG-50). نفس الحساب في `saveCampaignEdit` على السيرفر.
* المسودات (TAG-65): نفس التحذير على `event_drafts`. **TAG-65 ما اتقفلتش هنا.** PR #99 نقل المنتجات والبرومبت بس، والمسودة لسه بتشيل `promotionalRules` مرتين (`event` و`base`، [campaign_draft.dart#L113](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/campaign_draft.dart#L113)).

### د) لوحة الأدمن محدودة

النهارده الـ stream ده بيغذّي ([#L962](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/admin_dashboard_screen.dart#L962)–[#L1005](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/admin_dashboard_screen.dart#L1005)):

| اللي بيستخدمه | النهارده | المقترح |
|---|---|---|
| تبويب «الفعالة» (`isWithinValidDates` = `isActive` + بدأت + ما خلصتش) | فلتر على العميل | query `where('isActive', '==', true)` (index موجود: `isActive` + `endDate`) وبعدين فلتر التاريخ على العميل. العدد صغير لأن الإغلاق التلقائي بيقفل الحملة لما تخلص |
| تبويب «غير الفعالة» و«الكل» (التاريخ) | كل المستندات | `orderBy('createdAt', 'desc').limit(25)` + «تحميل المزيد» بـ `startAfterDocument` |
| كارت عدد الحملات | `allEvents.length` | `count()` aggregation |
| كارت الفعالة | `where(isWithinValidDates)` | من query الفعالة نفسها |
| كارت «الشركات الشريكة» (`companySlug` المختلفة) | من كل المستندات | **قرار Mohamed:** `count()` على `companies` (المعنى بيتغير: كل الشركات مش الشركات اللي عندها حملات)، أو نشيل الكارت ده |
| البحث (الاسم، الشركة، الـ slug، السلسلة) | على كل المستندات | على الصفحات اللي اتحملت + زرار «دوّر في الأقدم» بيحمل صفحات لحد ما يلاقي أو لحد حد معين. والبحث الكامل في المرحلة 3 |
| التفاصيل (القواعد، الرصيد، التقارير) | من نفس المستند | تتقري لما الحملة تتفتح (`get` لمستند واحد + `CampaignContentRepository.hydrate`) |

* **مخاطرة لازم تتقاس على dev الأول:** `orderBy('createdAt')` بيشيل المستندات اللي مفيهاش `createdAt` (الكود النهارده بيحطها في الآخر). فلازم يتعد على dev كام حملة مفيهاش الحقل. لو فيه، يتعمل backfill بموافقة، أو الترتيب يبقى بـ `startDate`.
* الـ streams التانية من غير فلتر لما الـ slug يبقى فاضي (الأدمن جوه بوابة الشركة): [company_customers_marketing_screen.dart#L168](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/company_portal/presentation/company_customers_marketing_screen.dart#L168)، [branch_stock_balances_screen.dart#L92](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/company_portal/presentation/branch_stock_balances_screen.dart#L92)، [company_manager_portal_screen.dart#L118](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/company_portal/presentation/company_manager_portal_screen.dart#L118)، [daily_branch_sales_screen.dart#L95](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/company_portal/presentation/daily_branch_sales_screen.dart#L95)، و`get()` لكل الحملات في [daily_sales_aggregation_service.dart#L556](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/daily_sales_aggregation_service.dart#L556) (مع إن الـ slug موجود). كلهم يدخلوا في نفس التيكت: الـ slug إجباري، أو query محدودة.

## الكود على GitHub

كل الروابط على `1633e90481ad431b9d7278d4fdae1c07c06b2625`:

* التحميل الصامت: [client_receipt_upload_screen.dart#L1127](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/client_portal/presentation/client_receipt_upload_screen.dart#L1127)، [promoter_invoices_dialog.dart#L3066](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart#L3066)
* الـ timeout: [ai_receipt_service.dart#L1264](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L1264)
* قراية الكتالوج كله: [company_products_service.dart#L480](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_products_service.dart#L480)
* التكميل من الكتالوج: [ai_receipt_service.dart#L2454](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L2454)
* الكتالوج في البرومبت (العدد بس لو فوق 25): [ai_receipt_service.dart#L1630](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/ai_receipt_service.dart#L1630)
* حدود المحتوى الحالية: [campaign_content_repository.dart#L99](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/data/campaign_content_repository.dart#L99)
* لوحة الأدمن: [admin_dashboard_screen.dart#L68](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/admin_dashboard_screen.dart#L68)–[#L83](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/admin_dashboard_screen.dart#L83)، [#L903](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/admin_dashboard_screen.dart#L903)
* الـ indexes الموجودة على `events`: [firestore.indexes.json](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/firestore.indexes.json)

### الحقول الجديدة (مفيش حاجة بتتنقل في 1أ)

| الحقل | بيكتبه | بيقراه |
|---|---|---|
| `company_products_meta/{slug}` (`version`، `count`) | السيرفر بس (trigger على `company_products`) | صفحة الرفع، `promoter_invoices_dialog`، شاشة إنشاء الحملة |
| `receipts_transactions/{id}.catalog_load` | صفحة الرفع (مع الفاتورة نفسها) | سجل الفواتير، التحقق اليدوي |

## الصلاحيات

| الدور | `company_products_meta/{slug}` | `company_products` (النهارده، [firestore.rules#L173](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/firestore.rules#L173)) |
|---|---|---|
| مجهول | قراية (زي `company_products` لحد المرحلة 2) | قراية **لكل الشركات** (TAG-71). بتتقفل في المرحلة 2 بعد ما الصفحة تبطّل تحمّل الكتالوج، مش قبلها، عشان التكميل ما يقفش |
| `rep_uploader` | مش موجود على الـ SHA ده (PR #4) | — |
| شريك | نفس الشركة | نفس الشركة |
| أدمن | قراية، **ومن غير كتابة** | قراية وكتابة (زي ما هي) |
| Admin SDK | كتابة | — |

## الاختبارات (بوابات التنفيذ)

1. widget test: الكتالوج timeout ← `catalog_load.status == 'timeout'` على الفاتورة والرسالة ظاهرة. وفي حالة الخطأ نفس الكلام، والرفع ما بيقفش.
2. unit test: الكاش بالـ version: version زي ما هو ← مفيش قراية للكتالوج. version اتغير ← يتقري تاني. ويونيليفر بالـ slug-ين.
3. unit test: حساب الحجم بمعادلة Firestore، والتحذير عند 800 KiB والمنع عند 1,000 KiB (Dart وNode نفس الرقم).
4. rules على `demo-`: `company_products_meta` حسب المصفوفة اللي فوق، ومحدش بيكتب فيه من العميل.
5. لوحة الأدمن: widget test بـ 60 حملة وهمية ← أول صفحة 25، و«تحميل المزيد»، والعدادات من `count()`. والحملة اللي مفيهاش `createdAt` تفضل ظاهرة (لو قررنا `startDate`) أو الاختبار يوثّق إنها بتختفي.
6. `flutter analyze`، `flutter test`، Maestro/Patrol رحلة المندوب (مع كتالوج بيفشل).

**قياس بس، من غير وعود:** عدد القرايات وحجم أول تحميل للوحة الأدمن على dev، قبل وبعد.
