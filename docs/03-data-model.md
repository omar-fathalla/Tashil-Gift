# 03 — نموذج البيانات والصلاحيات

## مجموعات Firestore

| المجموعة | فيها إيه | مين يقرا | مين يكتب |
|---|---|---|---|
| `events/{eventId}` | الحملة (`EventModel`) | الأدمن، الـ anonymous لو الحملة `isActive`، الشريك لنفس الشركة | الأدمن |
| `events/{id}/content/{docId}` | منتجات الحملة والبرومبت (`products`, `products_N`, `prompt`) — TAG-62 | زي الحملة | الأدمن |
| `events/{id}/sharded_counters/.../shards` | عدادات موزّعة للحملة | الأدمن والشريك | الأدمن |
| `receipts_transactions/{txId}` | كل فاتورة اترفعت ونتيجة الـ AI والهدايا المصروفة | الأدمن، صاحب الرفع، الشريك لنفس الشركة | anonymous بشروط `validAnonymousReceipt`، الشريك ops، الأدمن. صرف الهدايا من السيرفر. `superseded_by` = محاولة مرفوضة مخفية ورا السجل المقبول لنفس الورقة (TAG-207) |
| `receipts_transactions/{txId}/pending_photos/{uploadId}_p{part}_{chunk}` | TAG-221: أجزاء صورة رفعها فشل (`uploadId`, `part`, `chunk`, `chunks`, `size`, `bytes` لحد 900,000 بايت للمستند و6 ميجا للفاتورة) | زي الفاتورة نفسها | create لصاحب الفاتورة الـ anonymous بس، وطول ما `photo_upload.pending` شغال بنفس الـ `id`. مفيش update، والمسح للأدمن والسيرفر |
| `companies/{id}` | الشركات (فيها بيانات دخول البوابات) | الأدمن | الأدمن |
| `company_products_meta/{slug}` | `version` و`updatedAt` لكتالوج الشركة (TAG-99) | الأدمن، والشريك لشركته، والمجهول لو الشركة في `public_company_slugs` (TAG-71) | السيرفر بس (trigger) |
| `company_catalog_packed/{slugs}_{part}` | نسخة مجمّعة من كتالوج شركة كبيرة (TAG-315): `catalog`، `key` (`slug@version`)، `part`، `parts`، `builtAtMs`، `items` (JSON نص) | السيرفر بس |
| `company_product_spellings/{slug}__{hash}` | كتابة تانية لاسم صنف (TAG-308): `companySlug`، `spelling`، `normSpelling`، `barcode`، `chain`، `campaignId`، `addedBy`، `addedAt`، `active`. الـ id من الاسم بعد التوحيد، فالكتابة لصنف واحد بس. `company_spellings_meta/{slug}.version` بيزيد مع كل تغيير، والحملة بتقراها بس لو `events/{id}.companySpellings == true` (مفتاح السيرفر بس) | قراية للأدمن، والكتابة للسيرفر بس |
| `public_company_slugs/{slug}` | الشركات اللي ليها حملة شغالة (`slug`, `eventIds`, `updatedAt`)، مستند لكل slug كتالوج (يونيليفر: `512` و`unilever`). الشرط: `(isActive ?? true) && (isPromoterActive ?? isActive ?? true)` (TAG-71). المستند `_ready` مش شركة: ده مفتاح تشغيل القيود الجديدة في الـ rules (من غيره قراية المجهول زي قبل TAG-71) | الأدمن | السيرفر بس (trigger `onEventWrittenPublicSlugs` وسكربت `reconcile_public_company_slugs.js`) |
| `events/{id}/products/{docId}` | مجموعة منتجات القاعدة (TAG-99 المرحلة 2): `kind: barcode` (`barcode`, `barcodeKeys`, `ruleIds`, `setVersion`) أو `kind: name` (`name`, `normName`, `ruleIds`, `setVersion`)، و`_meta_{version}` (`complete`, `summaries`) بيتكتب آخر حاجة. القاعدة بتشيل الملخص بس (`productSetVersion`, `productSetCount`, `productSetBarcodeCount`, `productSetNameCount`, `productSetHash`, `productSetCoveredBrandTokens`, `productSetBrandHints`...). متوصلة بالصرف والتجربة والمحرر وصفحة المندوب (TAG-101) | الأدمن | السيرفر بس |
| `company_products/{id}` | كتالوج منتجات الشركة (باركود، اسم، براند) | الأدمن، والشريك لشركته، والمجهول لشركة في `public_company_slugs` بس، والاستعلام لازم يحدد `companySlug` (TAG-71) | الأدمن |
| `company_gifts/{giftId}` | مخزون الهدايا والفواتشر (`CompanyGiftModel`، دفعات توريد) | الأدمن والشريك | الأدمن |
| `gift_stock_movements/{id}` | حركات المخزون. `performedBy`، و`performedByUid` لصاحب حساب شخصي (TAG-322) | الأدمن والشريك | الأدمن |
| `retail_chains/{id}` | السلاسل (`RetailChainModel`؛ `nameEn` اختياري: الاسم في أبلكيشن المندوب، TAG-270) | الأدمن والشريك؛ المجهول `get` بالـ id بس (TAG-71) | الأدمن |
| `branches/{id}` | الفروع (`BranchModel`، توقيع الفاتورة، كود الفرع) | الأدمن والشريك؛ المجهول `get` بالـ id، و`list` بس بفلتر `retailChainId` (`==`/`in`). حملة «كل الفروع» من غير سلسلة: callable `listCampaignBranches` (TAG-71) | الأدمن |
| `chain_products_catalog/{id}` | أسعار المنتجات في السلاسل | الأدمن | الأدمن |
| `daily_campaign_branch_sales/{id}` | ملخص جاهز لكل حملة وفرع ويوم (الشكل تحت الجدول). TAG-267 | الأدمن، والشريك لشركته، ويوزر الحملة لحملته بس | السيرفر بس، ولا حتى الأدمن |
| `daily_summary_receipts/{receiptId}` | نصيب كل فاتورة من الملخص (TAG-263) | محدش | السيرفر بس |
| `campaign_stock_settlements/{id}` | تسويات مخزون الحملة. `settledBy`، و`settledByUid` لصاحب حساب شخصي (TAG-322) | الأدمن والشريك | الأدمن |
| `company_supervisors/{id}` | مشرفين الشركة (لـ WhatsApp) | الأدمن | الأدمن (بتحقق من الشكل) |
| `marketing_contacts/{id}` | أرقام العملاء للتسويق | الأدمن والشريك | الأدمن، وشركة الدعاية (`ops`) باليوزر المشترك بس (TAG-322) |
| `discovered_products_inbox/{id}` | منتجات اكتشفها الـ AI ومستنية مراجعة | الأدمن | الأدمن |
| `ai_brain_directives/{id}` | قواعد عقل الـ AI (`AIR-XX`) | الأدمن | الأدمن |
| `system_settings/{id}` | إعدادات عامة (منها الموديل النشط، و`stock_alerts.lowBranchStockThreshold` حد تنبيه رصيد الفرع، افتراضي 10، TAG-152، و`claims.rejectLegacyWheel` رفض صرف العجلة بالطريقة القديمة، مقفول افتراضيًا، TAG-175) | الأدمن | الأدمن |
| `branch_stock_alerts/{eventId}__{branchKey}` | TAG-152: تنبيه رصيد فرع قليل (`eventId`, `eventName`, `companySlug`, `branchId`, `branchName`, `remaining`, `allocated`, `threshold`, `status` = `open`/`resolved`, `updatedAt`, `resolvedAt`) | الأدمن | السيرفر بس (trigger `onEventWrittenBranchStockAlerts`) |
| `admins/{email}` | قائمة الأدمنز | super_admin | super_admin |
| `portal_credentials/{id}` | بيانات دخول البوابات (مش مستخدمة في الكود) | super_admin | super_admin |
| `portal_secrets/{company__slug__role \| event__id}` | hash باسورد البوابة (scrypt) + اليوزر + `credentialVersion` + `sessionUid` (TAG-70) | ممنوع | ممنوع (السيرفر بس) |
| `portal_secrets_by_user/{sha256(slug\|role\|user)}` | lookup بيشاور على `portal_secrets` | ممنوع | ممنوع (السيرفر بس) |
| `portal_people/{uid}` | TAG-319: شخص بحساب لوحده: `name`, `phone` (E.164), `status` = `pending`/`approved`/`disabled`, `credVersion`, `companies: {slug: {role, access, eventId?}}` (`eventId` = الحملة دي بس، لشركة الدعاية، TAG-321)، `roles` (للبحث بس)، `lastLoginAt`. TAG-323: تسويق الفرع `kind: 'marketing'` و`branchIds` (فرع واحد من TAG-367) ومن غير شركات، و`manager: true` = مدير بيشوف كل فروع السلسلة. TAG-395: `email` (اختياري، للتواصل بس، ومش بيتكتب على Authentication) و`authPhonePending` (الرقم الجديد لسه ما اتنقلش على Authentication، و`me` بتكمّله) | ممنوع | ممنوع (السيرفر بس) |
| `portal_people_secrets/{uid}` | TAG-319: hash كلمة السر (scrypt) | ممنوع | ممنوع (السيرفر بس) |
| `portal_join_requests/{id}` | TAG-319: طلب لكل شخص وشركة ونوع: `personId`, `status` = `pending`/`approved`/`rejected`, `approvedSlugs`, `trackHash`. طلب التسويق (TAG-323) `role: 'marketing'` و`branchId` و`approvedBranchIds`. الرقم بيتمسح مع الرفض | ممنوع | ممنوع (السيرفر بس) |
| `portal_people_log/{id}` | TAG-321: كل اللي السوبر أدمن عمله: `action`, `personId`, `name`, `by`, `byName`, `before`, `after`, `at`. من غير رقم موبايل ولا لينك | ممنوع | ممنوع (السيرفر بس) |
| `portal_invites/{sha256(token)}` | TAG-319: لينك دعوة: `companySlug`, `role`, `status`, `expiresAt`, `requests` | ممنوع | ممنوع (السيرفر بس) |
| `portal_access_logs/{id}` | سجل دخول البوابات | الأدمن | الأدمن/الشريك باليوزر المشترك create |
| `event_drafts/{id}` | مسودات الحملات (C-05) | الأدمن | الأدمن |
| `whatsapp_*` (inbound, status, outbox, sender_links, webhook_config, webhook_campaigns) | WhatsApp | الأدمن | السيرفر بس |
| `rateLimits`, `loginThrottle` | حماية من الإساءة | محدش | السيرفر بس |
| `receipt_claim_locks/{campaignId}_{branch}_{yyyymmdd}_{trans}` | قفل صرف نفس البون برقمين، كامل ومختصر (TAG-165). وللرقم الكامل `print` = الوقت والإجمالي والسطور وقت أول صرف (TAG-234) | محدش | السيرفر بس، جوه transaction الصرف |
| `rep_branch_access/{branchId}__{companySlug}` | TAG-270، TAG-317: كود دخول شركة واحدة في الفرع (`branchId`, `companySlug`, `codeHmac`, `codeVersion`, `sessionEpoch`, `status`: `active`/`disabled`/`replaced`). الكود نفسه مش متخزن مكشوف: `codeSealed` (TAG-379) مشفّر بمفتاح من `REP_CODE_SECRET`، وبيتمسح مع الإيقاف | محدش | السيرفر بس (`setRepBranchCode`) |
| `rep_code_views/{autoId}` | TAG-379: مين شاف كود فرع تاني وإمتى (`by`, `at`, `branchId`, `companySlug`, `codeVersion`)، من غير الكود | محدش | السيرفر بس |
| `rep_device_links/{uid}` | TAG-270: الموبايل اللي دخل بكود (`accessId`, `branchId`, `companySlug`, `sessionEpoch`, `lastSeenAt`, `expireAt` بـ TTL) | محدش | السيرفر بس (`repAccess`) |
| `rep_app_config/sign_in` | TAG-270: `defaultChainId`، السلسلة اللي الأبلكيشن بيفتح عليها | محدش | السيرفر بس |
| `rep_app_config/android`, `rep_app_config/ios` | TAG-271, TAG-245, TAG-350: `offlineQueueEnabled`، `minVersion`، `latestVersion`، مستند لكل متجر | المندوب والأدمن | الأدمن |
| `events/{id}/rep_view/{doc}` | TAG-277: نسخة صغيرة لأبلكيشن المناديب. `base`: حقول الحملة من غير `allocatedPrizes`، ومعاها `repView` (`schemaVersion` = 1، `tracksStock`، `strictBranchStock`، `anyStockLeft`، `giftUnits` = مجموع المخصص للحملة كلها (TAG-365)، `gifts` من غير كميات، `stockBranches`). مستند لكل فرع (نفس اسم bucket بتاع `stock_used`): `branchId`، `branchName`، `rows` بعد طرح المستنّي. `general` لحملة مخزونها مشترك | زي الحملة نفسها. الكتابة للسيرفر بس |
| `events/{id}/stock_used/{bucket}` | هدايا اتصرفت ولسه ما اتخصمتش من `allocatedPrizes`، مستند لكل فرع (TAG-218) | زي الحملة نفسها (TAG-266): الأدمن، الـ anonymous لو الحملة شغالة، ونفس الشركة مع قفل يوزر الحملة | السيرفر بس، جوه transaction الصرف |
| `receipt_scan_results` | نتيجة فحص فاتورة لمدة 15 دقيقة عشان الاستكمال بعد قفل الشاشة (TAG-118) | محدش | السيرفر بس |
| `receipt_scans/{id}` | TAG-273: قراية السيرفر لصورة الفاتورة (`uid`, `campaignIds`, `receiptNumber`, `products`, `targetCompanyTotal`, `readings`, `rulesVersion`, `expiresAt` بـ TTL) | محدش | السيرفر بس |
| `shards`, `sharded_counters` (root) | عدادات قديمة | الأدمن | الأدمن |

### شكل مستند `daily_campaign_branch_sales` (TAG-267)

الكاتب الوحيد هو السيرفر (`functions/daily_summary.js`، TAG-263)، وبيكتب المستند كله من غير merge. مقفول لحد ما `system_settings/daily_summary.write` يبقى `true`. `DailySalesAggregationService` في التطبيق بيجمع في الذاكرة بس، ومفيش كود في التطبيق بيكتب هنا. تعريف المقبولة والمبيعات واليوم والفرع والتشغيل في `docs/05`.

* **الـ id:** `v2_{campaignId}_{branchKey}_{yyyy-MM-dd}` ليوم الفاتورة، و`v2u_...` ليوم الرفع. `branchKey` = الـ `branchId` بحروف صغيرة، أو `n-` وhash للفرع اللي مالوش id، أو `unknown` لو الفرع مش مؤكد. من غير تاريخ = `nodate`.
* **الهوية:** `schema: 2`, `dayType` (`receipt` أو `upload`), `dateStr`, `campaignId`, `companySlug`, `branchKey`, `branchId`, `branchName` (للعرض بس), `updatedAt`.
* **الأرقام:** `receiptsCount` (مقبول ومرفوض), `invoicesCount` (المقبول), `rejectedCount`, `totalSalesAmount`, `totalUnits`, `totalGiftsCount`, `totalVouchersValue`، و`accepted/rejectedDurationSum` و`accepted/rejectedDurationCount` (وقت القراية).
* **القوايم (المقبول بس، و`dayType: receipt` بس):** `gifts` من `{key, giftId, name, type, unitValue, count, totalValue, rows}`، و`products` (كل الأصناف) من `{name, barcode, isTarget, quantity, totalSales, rows}`، و`chains` من `{name, invoicesCount, totalSalesAmount, rows}`. `rows` = عدد المرات اللي الصف اتضاف فيها، والصف بيتشال لما يبقى صفر. قوايم مش maps، لأن الأسماء العربي مش مفاتيح آمنة.
* **أكواد العملاء (TAG-377):** `dayType: shopper` و`v2s_...`، مستند لكل فرع ويوم فاتورة فيه `shoppers: {كود: عدد الفواتير}` و`receiptsCount`، لعدد العملاء المختلفين في «المقارنة» بس. الكود HMAC من الحملة والرقم، والمفتاح في `daily_summary_receipts/_shopper_key` (السيرفر بس)، فنفس العميل ليه كود تاني في كل حملة. لو المفتاح اتمسح، زوّد `REV` علشان كل الفواتير تتحسب بالمفتاح الجديد.
* **مستند الحالة `state_{campaignId}`:** `kind: state`, `ready`, `rev`, `reason`, `campaignId`, `companySlug`, `updatedAt`. الشاشات بتقرا الملخص بس لو `ready == true`. و`rev` = القاعدة اللي كل الفواتير اتحسبت بيها؛ الأكواد كاملة بس لو `rev >= 2`.
* **أي قارئ لازم يفلتر** بـ `companySlug` و`campaignId`، ومعاهم `dayType` أو `kind`. من غير `campaignId` استعلام يوزر الحملة بيترفض لما `ep_lock` شغال، ومن غير `dayType` بتظهر مستندات قديمة أرقامها مش مضمونة، أو الفاتورة تتعد مرتين (يوم الفاتورة ويوم الرفع). كله مساواة فمش محتاجين composite index؛ ترتيب أو مدى على `dateStr` محتاج index.

أي مسار مش مذكور مقفول (`allow read, write: if false`).

ملاحظة: `firestore.indexes.json` فيه index لـ `validation_transactions` ومفيش rules ولا كود بيستخدم المجموعة دي، غالبًا بقايا.

## الصلاحيات (helpers في `firestore.rules`)

* `isAdmin()` = مسجّل ومش anonymous و `role` في الـ token يا `admin` يا `super_admin`.
* `isPartner()` = `role == 'partner'`، والشركة من `companySlug` في الـ token، و`partnerAccess == 'ops'` للعمليات.
* `validAnonymousReceipt()` = الفاتورة تبع الحملة النشطة ونفس الشركة، `submittedByUid` = المستخدم، `timestamp == request.time`، حدود على الحجم (80 حقل، 80 منتج). القاعدة صغيرة عمدًا عشان حد الـ 1000 expression.
* اختبارات الـ rules في `rules-tests/` (Jest على الـ emulator).

## Storage (`storage.rules`)

| المسار | القراية | الكتابة |
|---|---|---|
| `receipts/{companySlug}/**` | الأدمن/الشريك أو اللي رفع | create للي رافع صورة؛ update/delete للـ staff |
| `company_logos/**`, `company_gifts/**` | عام | الـ staff (صور بس) |
| `whatsapp_campaign_media/{uid}/{file}` | الـ staff (get) | الـ staff |
| أي حاجة تانية | ممنوع | ممنوع |

## موديل الحملة `EventModel` (`features/admin/domain/event_model.dart`)

أهم الحقول:

* الهوية: `id`, `eventName`, `targetCompany`, `companySlug`, `companyLogoUrl`.
* شكل صفحة العجلة (اختياري، TAG-169): `brandColor` (`#RRGGBB` أو فاضي)، `wheelLogoUrls` (لحد 8 روابط https).
* شركة الدعاية (اختياري، TAG-323): `agencyName` (لحد 80 حرف، والفاضي = مش مكتوبة). مش بيتنسخ في `rep_view`.
* الوقت والحالة: `startDate`, `endDate`, `isActive`، وتشغيل كل بوابة: `isPromoterActive`, `isAgencyActive`, `isManagerActive`. الحملة بتتقفل تلقائي بعد يوم النهاية بتوقيت القاهرة (`autoCloseExpiredCampaigns`).
* الشروط: `minimumSpend`, `requiredProducts`, `customPrompt` (برومبت الـ AI)، `promotionalIdea`, `aiValidationSummary`.
* `promotionalRules: List<PromotionalRuleItem>`: كل قاعدة ليها `conditionType` (`by_quantity` | `by_spend` | `combo_spend`)، `minQuantity`/`minSpend`/`maxSpend`, `matchMode` (`OR`/`AND`)، `requiredBrands`, `selectedProductIds/Barcodes/Names`، `rewardType` (`voucher` | `free_product` | `game_spin`)، `allowMultipliers`، `linkedGifts: List<LinkedGiftAllocation>` (الكميات نهائية ومش بتتضرب تاني)، `gameType` خاص بالقاعدة، و`rewardOptions` (العميل يختار واحدة).
* الهدايا: `allocatedPrizes: List<AllocatedPrize>` (لكل فرع: `giftId`, `allocatedQuantity`, `remainingQuantity`, `branchId`, `giftType`, `unitValue`).
* الفروع: `retailChainId`, `branchIds`, `branchNames`, `isAllBranches`. الفروع المعتمدة بس هي اللي تظهر في الفلاتر.
* المضاعفات: `allowMultipleChances`, `multiplierBasis`, `maxChancesPerReceipt`, `spendLadderMode` (`exclusive` الافتراضي | `consuming`).
* الفواتشر: `voucherSerialMode` (`required` | `optional` | `hidden`).
* `allowComplementaryReceipts` (تجميع أكتر من فاتورة، مقفول افتراضيًا)، `enableWhatsAppWinnerNotification`.
* يوزر بوابة العمليات الخاص بالحملة: `hasCustomAgencyCredentials` و`customAgencyCredentialVersion` بس. اليوزر والـ hash في `portal_secrets` (TAG-70)، والتفعيل والإلغاء من `setPortalCredentials` بس. الـ rules بتمنع العميل يغيّر الـ flag أو يكتب باسورد.
* `contentInfo: CampaignContentInfo`: هل المنتجات والبرومبت جوه المستند ولا في `content/` (`external`, `version`, `chunks`, `productsInline`, `promptInline`).

موديلات تانية مهمة: `CompanyModel`, `CompanyProductModel`, `CompanyGiftModel` (+ `GiftSupplyBatch`, `GiftStockMovement`)، `RetailChainModel`, `BranchModel` (+ `BranchReceiptSignature`)، `ChainProductItem`، `AiDirectiveModel`.

## الفاتورة (`receipts_transactions`)

مستند الفاتورة ID بتاعه غالبًا ثابت `rcpt_{campaignId}_{رقم الفاتورة}` (عشان منع التكرار). فيه: `campaignId`, `companySlug`, `submittedByUid`, `timestamp`, `receipt_number`, `total_value`, `extracted_products` (سعر الوحدة مش إجمالي السطر)، بيانات العميل، الفرع (`canonical_branch` بيتحسب وقت التحميل)، حالة التحقق، والهدايا المصروفة (`claimed_gifts`) اللي السيرفر بيكتبها.

## تفاصيل المجموعات والحملة والفاتورة (من القسم 5)

الكلام متنقل بالنص من `CLAUDE.md` (TAG-405)، وأرقام الأقسام فيه هي أرقام `CLAUDE.md`. أي تغيير في السلوك المكتوب هنا يتحدّث هنا في نفس الـ PR.

التفاصيل الكاملة والصلاحيات في `docs/03-data-model.md`. أهم المجموعات:

| المجموعة | المحتوى | ملاحظات |
|---|---|---|
| `companies/{slug}` | الشركة: الاسم، اللوجو، يوزرات البوابات (`brandManagerUsername`, `agencyOpsUsername`, `brand/agencyCredentialVersion`)، `whatsappGatewayConfig` | الباسوردات في `portal_secrets` (TAG-70)، والـ rules بترفض كتابة باسورد هنا. أدمن بس |
| `company_products_meta/{slug}` | `version` للكتالوج (TAG-99)، السيرفر بس بيكتبه | قراية زي `company_products`، مفيش كتابة من العميل |
| `public_company_slugs/{slug}` | الشركات اللي ليها حملة شغالة (TAG-71)، السيرفر بس بيكتبه | المندوب الـ anonymous بيقرا كتالوج الشركة دي بس. بعد تفعيل حملة لشركة جديدة الـ trigger بيكتبه في ثواني، والكتالوج بيعيد القراية مرة لو اترفض. **مفتاح التشغيل:** القيود دي بتشتغل بس لما مستند `public_company_slugs/_ready` يكون موجود (`reconcile_public_company_slugs.js --enable-rules` بعد الـ `--apply` وبعد ما الـ Hosting الجديد ينزل)؛ من غيره المندوب بيقرا زي قبل TAG-71، و`--disable-rules` هو الرجوع |
| `company_catalog_packed/{slugs}_{part}` | TAG-315: كتالوج الشركة كله (500 صنف وطالع) في مستندات قليلة، علشان instance جديد ما يقراش مستند لكل صنف | السيرفر بس، ولا حتى الأدمن (فيه الأسعار). بيتبني في `loadCatalog` بعد قراية كاملة، وبيتقرا بس لو كل الأجزاء موجودة والـ version مساوي لـ `company_products_meta` وعمره أقل من يوم |
| `company_product_spellings/{slug}__{hash}` و`company_spellings_meta/{slug}` | TAG-308: كتابات القراية الغلط لأسماء الأصناف (`spelling`, `barcode`, `active`)، مرة واحدة للشركة بدل ما تتكتب في كل حملة | السيرفر بس بيكتب، والأدمن يقرا. بتتقري بس للحملة اللي عليها `companySpellings: true` |
| `events/{id}/products/{docId}` | مجموعة منتجات القاعدة (TAG-99 المرحلة 2: مستند `barcode` ومستند `name`) | السيرفر بس، والأدمن يقرا. متوصلة بالصرف والتجربة وحفظ التعديل وصفحة المندوب والمحرر (TAG-101). القاعدة بتشيل ملخص (`productSetVersion`, `productSetCount`, `productSetHash`...) مش القوايم. مستند `_meta_{version}` بيتكتب آخر حاجة، ولو مش موجود الصرف بيترفض (`campaign_product_set_unavailable`) |
| `company_products` | كتالوج الشركة: اسم، باركود، براند، مجموعة، حجم، `chainAliases` (اسم الصنف في كاشير كل سلسلة) | منع تكرار الاسم/الباركود للشركة |
| `company_gifts/{giftId}` | مخزون الهدايا والفواتشر (`CompanyGiftModel`): منتج مادي أو فاوتشر بقيمة فئة، دفعات توريد | `syncCompanyGiftsAvailableQuantities` بعد حفظ الحملة |
| `gift_stock_movements` | سجل حركات المخزون | |
| `rep_branch_access/{branchId}__{companySlug}`, `rep_device_links/{uid}`, `rep_app_config/sign_in` | TAG-270، TAG-317: كود دخول كل شركة في كل فرع (HMAC، و`codeSealed` مشفّر لزرار «إظهار»، TAG-379)، والموبايلات الداخلة (TTL على `expireAt`)، والسلسلة اللي الأبلكيشن بيفتح عليها | السيرفر بس، ولا حتى الأدمن. الفروع المكررة بتتعامل كمجموعة واحدة (`branchKey`) |
| `retail_chains` / `branches` | السلاسل (`nameEn` = الاسم في الأبلكيشن، TAG-270) والفروع (`BranchModel`: كود المتجر، POS، رقم ضريبي، سجل تجاري، خط ساخن، عنوان، «توقيع» الفاتورة) | تحديد الفرع من الفاتورة بيعتمد عليها |
| `events/{eventId}` | الحملة (`EventModel`، `features/admin/domain/event_model.dart`) | شوف تحت |
| `events/{id}/content/{products,products_N,prompt}` | منتجات وبرومبت الحملة لما يكبروا (TAG-62) | `CampaignContentRepository` (عميل) و`campaign_content.js` (سيرفر) |
| `event_drafts` | مسودات الحملات (C-05) | محدش بيقراها غير شاشة الإنشاء |
| `receipts_transactions/{id}` | كل فاتورة اترفعت (مقبولة أو مرفوضة) | ID ثابت `rcpt_{campaignId}_{receiptNo}` لمنع التكرار |
| `receipts_transactions/{id}/pending_photos/{uploadId}_p{part}_{chunk}` | صورة فاتورة رفعها على Storage فشل، مستنية السيرفر ينقلها (TAG-221) | المندوب صاحب الفاتورة بس بيكتبها، والسيرفر بيمسحها بعد النقل. القراية زي الفاتورة |
| `daily_campaign_branch_sales` | ملخص جاهز لكل حملة × فرع × يوم (TAG-263، `functions/daily_summary.js`، `schema: 2`) | السيرفر بس بيكتبه من triggers الفواتير، والـ rules بترفض أي كتابة من التطبيق حتى من الأدمن (TAG-267)، والشكل في `docs/03`. مقفول افتراضيًا (`system_settings/daily_summary.write`)، والشاشات تقراه بس لو `state_{campaignId}.ready` = true. «التحليلات» و«المبيعات اليومية» لحملة واحدة في بوابة شركة بيقروا منه بدل الفواتير (`dailySummaryReadyProvider` في `company_portal/domain/daily_summary.dart`)، ولو مش جاهز أو ما ردش في 6 ثواني أو رد بخطأ يرجعوا للفواتير، والتصدير بينزّل الفواتير وقتها. لوحة الأدمن من الفواتير دايمًا. **TAG-377:** «مخزون الهدايا» لحملة واحدة كمان من الملخص (بـ `DailySummaryRow.asReceipt`)، ماعدا عرض «الأرصدة حسب الفعاليات»: بيعدّ بلحظة الصرف اللي مش موجودة في الملخص، فبيفتح استعلام الفواتير طول ما هو مفتوح بس. و«المقارنة»: كل حملة ملخصها جاهز وفيه أكواد العملاء (`rev >= 2` في مستند الحالة) بتتقري منه، والباقي كل واحدة من فواتيرها بس، والاتنين بيبقوا `CampaignDay` (`company_portal/domain/campaign_day.dart`) قبل أي حساب. الأكواد (`dayType: shopper`) HMAC بمفتاح على السيرفر بس، والرقم نفسه عمره ما يتكتب في الملخص. أي رقم جديد في الشاشات دي لازم يتحسب من الاتنين (`test/tag263_portal_summary_screens_test.dart`). التعريفات والتشغيل في `docs/05` |
| `daily_summary_receipts` | اللي كل فاتورة ضافته للملخص (TAG-263) | السيرفر بس |
| `campaign_stock_settlements` | تسويات «نهاية الأسبوع» للأرصدة | من شاشة أرصدة الفروع |
| `chain_products_catalog` | أسعار المنتجات في السلاسل (من الفواتير) | ذكاء الأسعار |
| `discovered_products_inbox` | منتجات جديدة لقاها الـ AI في الفواتير ومستنية اعتماد | |
| `ai_brain_directives` | قواعد عقل الـ AI `AIR-NN` | seed من `ai_directives_seed_data.dart` |
| `system_settings` | الموديل النشط وإعدادات عامة (ومنها `claims.rejectLegacyWheel`، TAG-175، و`claims.recountMisreadReceipts`، TAG-227) | `AiModelConfigService` |
| `marketing_contacts`, `company_supervisors` | جمهور WhatsApp التسويقي ومشرفين الشركة | |
| `whatsapp_*` | inbound، status، outbox، sender_links، webhook_config، webhook_campaigns | السيرفر بيكتب |
| `admins`, `portal_credentials`, `portal_access_logs` | إدارة الدخول | super_admin |
| `portal_secrets`, `portal_secrets_by_user` | hash باسوردات البوابات (TAG-70) | السيرفر بس، ولا حتى الأدمن |
| `portal_people`, `portal_people_secrets`, `portal_join_requests`, `portal_invites`, `portal_people_log` | TAG-319: حساب لكل شخص (رقم الموبايل، الحالة، شركاته)، والـ hash، وطلبات التسجيل، ولينكات الدعوة (sha256 بس) | السيرفر بس، ولا حتى السوبر أدمن |
| `rules_switches/ep_lock` | مفتاح قفل يوزر الحملة الخاص على حملته (TAG-135) | السيرفر بس. لما يكون موجود، الجلسة اللي فيها `lockedEventId` بتوصل لحملتها بس (الحملة ومحتواها، الفواتير، التسويات، المبيعات اليومية بـ `campaignId`)، ومرفوض عليها `marketing_contacts` و`gift_stock_movements` و`portal_access_logs`. بيتعمل بـ `functions/scripts/ep_lock_switch.js --on` بعد ما الـ Hosting الجديد ينزل، و`--off` هو الرجوع. الـ callables التلاتة (`decrementCampaignPrize`، `replaceReceipt`، `updateBranchAllocations`) مقفولة على الحملة من غير المفتاح |
| `rateLimits`, `loginThrottle` | حماية | السيرفر بس |
| `receipt_claim_locks/{campaignId}_{branch}_{yyyymmdd}_{trans}` | قفل صرف نفس البون برقمين (TAG-165): `receipts: {receiptId: {kind, pos}}` | السيرفر بس، بيتكتب جوه transaction الصرف |
| `events/{id}/stock_used/{bucket}` | هدايا اتصرفت ولسه ما اتخصمتش من `allocatedPrizes` (TAG-218)، مستند لكل فرع: `used: {rowKey: {n, ...}}`, `units`, `sinceMs` | الكتابة للسيرفر بس (`functions/stock_used.js`)، والقراية زي الحملة نفسها (TAG-266). الباقي الحقيقي = `remainingQuantity` في الحملة − `n`. بيشتغل بمفتاح `system_settings/claims.branchStockQueue` (مقفول افتراضيًا): وهو شغال كل صرف بيكتب مستند فرعه بس، فالفروع ما بتستناش بعض، والرقم على الشاشات بيتحدّث بعد ثواني. أي كود سيرفر بيكتب `allocatedPrizes` أو بيقرر بيها لازم ياخد المستنّي في حسابه (`readUsed` + `takeUsedOff` + `clearUsed` في نفس الـ transaction). **TAG-266:** الصفحات بتطرح المستنّي بنفسها (`PendingStock` في `core/services/pending_stock.dart`: صفحة المندوب، نافذة الرصيد، أرصدة الفروع، الفواتشر، مخزون الهدايا)، ومع المفتاح `claims.branchStockLive` (مقفول افتراضيًا) الصرف ما بيكتبش على مستند الحملة (حوالي 115KB بتتبعت لكل صفحة مفتوحة مع كل هدية)، والنقل بيبقى كل 10 دقايق (`sweepWaitingStock`)، أو مع حفظ الأرصدة والتسوية ومسح فاتورة، أو في ثواني لما صنف في فرع يوصل صفر (علشان الصفحات القديمة). أي شاشة جديدة بتعرض `remainingQuantity` أو بتقرر بيه تعدّي الحملة على `PendingStock.apply`، والناتج للعرض بس وعمره ما يتكتب تاني (الخصم هيتحسب مرتين). ولو مستند الحملة وصل قبل ما العدّادات تفضى، `apply` ما بيطرحش نفس العدد مرتين (`_markMoved`، 5 ثواني بحد أقصى)، علشان كده لازم كل نسخة جديدة من الحملة تعدّي على نفس الـ `PendingStock`. والشاشة اللي بتحفظ أرقامها في `Memo` لازم `PendingStock.revision` يبقى من مدخلاته، وإلا الرقم بيقف. الحالات المشتركة بين Dart وNode في `test/fixtures/pending_stock_parity.json`. ترتيب النشر: الـ rules والـ functions، بعدها الـ Hosting، بعدها `stock_used_status.js --live-on`؛ والرجوع `--live-off` |
| `events/{id}/rep_view/{base\|b_…\|general}` | TAG-277: نسخة صغيرة من الحملة لأبلكيشن المناديب: `base` = الحملة من غير صفوف الرصيد ومعاها `repView`، ومستند لكل فرع بصفوفه بس بعد طرح المستنّي (`stock_used`)، و`general` للمخزون المشترك | السيرفر بس (`functions/rep_view.js`)، والقراية زي الحملة. مقفول افتراضيًا: `system_settings/claims.repBranchView`، بـ `functions/scripts/rep_view.js` (`--on`/`--off`) |
| `receipt_scan_results` | نتيجة فحص فاتورة المندوب لمدة 15 دقيقة، مفتاحها sha256(uid + `scanId` + الطلب) (TAG-118) | السيرفر بس، والوصول من خلال `geminiGenerate`. TTL على `expiresAt` |
| `receipt_scans/{id}` | TAG-273: اللي السيرفر قراه في صورة الفاتورة: نص القراية، السطور النهائية، الإجمالي، المندوب والحملة ونسخة القواعد | السيرفر بس، ولا حتى الأدمن. الصرف بيحسب منها. TTL على `expiresAt` (30 يوم بعد آخر الحملة) |
| `receipt_inbox/{captureId}` | TAG-271: صورة فاتورة من الأبلكيشن وصلت والحملة شغالة: الحملة، الشركة، العميل، و`paid.{campaignId}` | المندوب بيعمله مرة واحدة وبيقرا بتاعه، والسيرفر بس بيعدّل. `cleanupReceiptInbox` بيمسحه بعد 7 أيام من آخر الحملة، ومعاه الصور اللي مفيش فاتورة بتستعملها |
| `privacy_cleanup/{_switch,_report,campaignId}` | TAG-366: مفتاح مسح بيانات العملاء وآخر عدّ، وحالة كل حملة. الفاتورة اللي بياناتها اتشالت عليها `customer_removed_at` و`customer_code` (رمز عشوائي علشان عدد العملاء المختلفين في التقارير ما يتغيرش، ومحدش يقدر يرجّعه لرقم)، واللي عليها شكوى `privacy_hold: true` | السيرفر بس. أي حقل جديد فيه اسم أو رقم أو صورة العميل لازم يتضاف في `PERSONAL_FIELDS` |
| `rep_app_config/android`, `rep_app_config/ios` | TAG-271: مفتاح الفواتير من غير نت (`offlineQueueEnabled`)، وTAG-245: `minVersion` و`latestVersion` | قراية للمندوب، والكتابة للأدمن |

### الحملة `EventModel` (أهم الحقول)

* هوية: `eventName`, `targetCompany`, `companySlug`, `companyLogoUrl`.
* شكل صفحة العجلة (TAG-169، اختياري، للحملة دي بس): `brandColor` (`#RRGGBB`، والفاضي = لون التطبيق) و`wheelLogoUrls` (لحد 8 روابط https). `CampaignBranding` في `features/admin/domain/campaign_branding.dart` بينضّف القيم، و`cleanFields` في `campaign_edit_save.js` بيرفض الغلط. و`agencyName` (TAG-323، اختياري، لحد 80 حرف): شركة الدعاية بتاعة الحملة، بيظهر للتسويق بس. **أي حقل جديد في المحرر لازم الـ functions تتنشر قبل الـ Hosting**، لأن السيرفر بيرفض الحقول اللي ما يعرفهاش.
* حالة: `isActive` (الحملة كلها)، و`isPromoterActive` / `isAgencyActive` / `isManagerActive` (كل بوابة لوحدها)، `startDate`/`endDate`. `autoCloseExpiredCampaigns` بيقفلها بعد يوم النهاية بتوقيت القاهرة. مفتاح الحالة بيكتب `pausedManually` و`statusUpdatedAt` و`statusUpdatedBy` (uid الأدمن نفسه بس، الـ rules بترفض غيره)، والسبب لو التطبيق هو اللي قفلها في `statusReason` (مثلًا `gift_deleted` لما آخر هدية في آخر قاعدة تتمسح، TAG-115)، والتفعيل بيمسحه.
* شروط: `minimumSpend`, `requiredProducts`, `customPrompt`, `promotionalIdea`.
* `promotionalRules: List<PromotionalRuleItem>`: `conditionType` (`by_quantity` | `by_spend` | `combo_spend`)، `minQuantity`/`minSpend`/`maxSpend`، `matchMode` (`OR`/`AND`)، `requiredBrands`، `selectedProductIds/Barcodes/Names`، `rewardType` (`voucher` | `free_product` | `game_spin`)، `allowMultipliers`، `linkedGifts` (كميات نهائية)، `gameType` خاص بالقاعدة، `rewardOptions` (العميل يختار واحدة).
* لعبة الحملة: `gameType` = `wheel` | `scratch` | `directGift` | `chooseGift` (القاعدة ممكن تغيّرها).
* هدايا: `allocatedPrizes` (لكل فرع×هدية: `allocatedQuantity`, `remainingQuantity`, `branchId`, `giftType`, `unitValue`). **TAG-152 (رصيد الفرع بتاعه بس):** لو الحملة فيها أي صف مربوط بفرع (`EventModel.strictBranchStock` / `strictBranchStock` في `security_functions.js`)، كل فرع بياخد من صفوفه هو بس: الصف العام (من غير `branchId`/`branchName`) عمره ما بيغطي فرع، ولا فرع بياخد من فرع تاني، ولا من مخزون حملة تانية لنفس الشركة فيها صفوف فروع. الفرع اللي مالوش صف = مفيش رصيد (`noBranchStock` على السيرفر، و`availablePrizesForBranch` فاضية والعجلة مفيهاش الهدية). حملة كل صفوفها عامة (`isAllBranches`) فضلت زي ما هي بمخزون مشترك، والحملة القديمة من غير `allocatedPrizes` ما اتغيرتش. المحرر بيرفض حفظ هدية من غير فرع لو الحملة مش «كل الفروع» (`CampaignEditSave.generalGiftProblem`). حد تنبيه الرصيد القليل: `lowBranchStockThreshold` (اختياري، بيغلب الإعداد العام). **TAG-156 (كل فرع مستقل):** الفرع بيتعرف بالـ `branchId`. لما الصف والفرع الاتنين ليهم id، الـ id بس هو اللي بيحكم مهما كان الاسم (`CompanyGiftsService.isSameBranch`، `EventModel.rowIsBranch`، `bucketIsRow` في `branch_allocations.js`). الأسماء بتتقارن بالاسم كله بعد شيل المدينة اللي بين قوسين و«فرع» (`matchesBranchName` / `branchToken`)، وعمرها ما بتتطابق بجزء من الاسم: «سموحة» مش «سموحة ميني»، «نيس» مش «نيس2». `resolveBranchName` بياخد اسم جزئي بس لو فرع واحد بس فيه الكلمات دي. `updateBranchAllocations` بيرفض صف اتغيّر واسمه فرع تاني في `branchNames`/`branchIds` الحملة، أو صفين لنفس الهدية في نفس الفرع (`assertBranchRowsDistinct`).
* فروع: `retailChainId`, `branchIds`, `branchNames`, `isAllBranches`.
* فرص: `allowMultipleChances`, `multiplierBasis`, `maxChancesPerReceipt`, `spendLadderMode` (`exclusive` افتراضي | `consuming`).
* إعدادات: `voucherSerialMode` (`required`|`optional`|`hidden`)، `allowComplementaryReceipts`، `enableWhatsAppWinnerNotification`، `hasCustomAgencyCredentials` و`customAgencyCredentialVersion` (اليوزر والباسورد في `portal_secrets`، ومحرر الحملة و`saveCampaignEdit` بيرفضوا الحقول دي، TAG-70)، `contentInfo` (المنتجات/البرومبت جوه المستند ولا في `content/`).

### مستند الفاتورة (`receipts_transactions`)

`receipt_number`, `receipt_date`, `status` (`accepted` | `rejected`)، `is_valid`, `rejection_reason`, `unfulfilled_conditions`, `total_value`, `target_company_total` (إجمالي منتجات الحملة بس)، `extracted_products` (سعر **الوحدة**)، `store_chain_detected`, `is_branch_matched`, `canonical_branch` (بيتحسب وقت التحميل)، علامات الغش (`is_handwritten`, `is_thermal_pos_receipt`, `is_tampered`, `is_screen_capture`, `fraud_risk_score`, `fraud_reasons`)، الصور (`image_url(s)`, `storage_path(s)`, `parts_count`)، العميل (`customerName`, `customerPhone`)، الربط (`campaignId`, `companySlug`, `targetCompany`, `submittedByUid`)، الـ AI (`analysis_duration_ms`, `ai_kpi_rating`, `aiMessage`, `matched_rule_id`)، الفرص (`chances_earned`, `remaining_chances`)، والصرف (`game_played`, `prize_won`, `claimed_gifts` — **السيرفر هو اللي بيكتبها**)، و`near_miss`, `price_check`, `branch_load`, `catalog_load` (حالة تحميل الكتالوج: ok/empty/timeout/error، TAG-99) للتشخيص.
