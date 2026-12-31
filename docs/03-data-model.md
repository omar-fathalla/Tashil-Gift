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
