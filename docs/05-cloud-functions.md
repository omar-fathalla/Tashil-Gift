# 05 — Cloud Functions (`functions/`)

* Node 22، CommonJS، `firebase-functions` v7 (gen2)، `firebase-admin` v14.
* كلها في `us-central1` بـ 256MiB، ماعدا اللي بتحسب باسورد (`partnerPortalLogin`، `portalSession`، `portalJoin`، `portalApprovals`، `portalInvite`، `setPortalCredentials`) بـ 512MiB (TAG-354). الـ callables عليها `enforceAppCheck: true`.
* الأسرار (Secret Manager): `GEMINI_API_KEY`, `WAHA_API_KEY`, `WAHA_WEBHOOK_SECRET`, `REP_CODE_SECRET` (TAG-270، لازم يتعمل قبل النشر).
* نقطة الدخول: `functions/index.js`، و`security_functions.js` بيتدمج فيه بـ `Object.assign`.

## الدوال المنشورة

| الدالة | النوع | الملف | بتعمل إيه |
|---|---|---|---|
| `geminiGenerate` | callable | `gemini_generate.js`, `gemini_gateway.js` | بوابة كل طلبات Gemini من العميل (cache + rate limit + fallback) |
| `analyzeReceipt` | callable | `receipt_verification.js` | تحليل فاتورة على السيرفر (WhatsApp / قديم، مش في مسار الويب) |
| `checkReceiptDuplicate` | callable | `receipt_duplicate_check.js` | فحص التكرار عبر كل المستخدمين، ومعاه نفس البون برقمه التاني أو على فرع متخمّن غلط (`receipt_identity.js`، TAG-165/TAG-225)، بيرجّع `{duplicate, existingStatus}` بس |
| `replaceReceipt` | callable | `receipt_replace.js` | إعادة رفع فاتورة موجودة (الفاتورة المعتمدة مقفولة لغير الـ staff) |
| `logReceiptSaveFailure` | callable | `receipt_save_failure_log.js` | تسجيل فشل حفظ الفاتورة للتشخيص |
| `listBranchReceipts` | callable | `list_branch_receipts.js` | فواتير الفرع للمندوب، الأحدث الأول. `limit` (لحد 300) و`before` (صفحة أقدم) و`since` (الجديد بس)، وبيرجّع `hasMore`. الاستعلام بالاسم بيفلتر بـ `status` علشان يستعمل index `campaignId + branch_detected + status + timestamp`، ولو الـ index ناقص بيرجع للقراية القديمة من غير ترتيب ويسجّل خطأ في اللوج (TAG-219). ومع `receiptId` (TAG-382) بيرجّع `{items: [{name, barcode, quantity, price, total}]}` لفاتورة واحدة بس: سطور الحملة اللي الصرف بيحسبها، من غير أي بيانات عميل، بنفس فحوصات القايمة ولازم الفاتورة تبقى من نفس الحملة والفرع. `items: null` = الأصناف مش محفوظة، و`price: null` = من غير سعر. ليه حد طلبات لوحده (`branchReceiptItems`) |
| `recountReceipt` | callable (rate limit `receiptCheck`) | `receipt_recount.js` | TAG-227: `{campaignId, receiptNumber, branchId, receiptDate, companyTotal, chances, lines, photoPaths}` ← `{raised, receiptId, partialResume أو resume}` أو `{raised: false, reason}`. لنفس الجهاز اللي حفظ الفاتورة بس، والصورة الجديدة لازم تكون على Storage ومرفوعة منه. بيزوّد الفرص بالفرق بس، مرة واحدة، والقديم محفوظ في `recount`. الحملة بتتقري برة الـ transaction علشان اللفات ما تستناش. مفتاح `system_settings/claims.recountMisreadReceipts`، مقفول افتراضيًا |
| `branchGiftSpend` | callable (rate limit `branchSpend`) | `branch_gift_spend.js` | TAG-220: سجل الصرف في نافذة «الرصيد»: `{campaignId, branchName?, day?}` (من غير فرع = كل الفروع، من غير يوم = من أول الحملة) ← `{invoices, gifts}`. المندوب للحملة الشغالة بس، والبوابة لشركتها وحملتها المقفولة، والأدمن لأي حملة. اليوم بتوقيت القاهرة وبيتحسب بـ `claimedAt` ولو مش موجود `timestamp`. فاتورة فرعها مش مؤكد مش بتتحسب على أي فرع. أكتر من 20,000 فاتورة = خطأ مش رقم ناقص. حدود معروفة: لفة تانية في يوم تاني بتتحسب على يوم الصرف الأول، وفاتورة اتصرفت بعد أكتر من 3 أيام من رفعها مش بتظهر في عرض اليوم (بتظهر في «من أول الحملة») **TAG-237:** رحلتين لـ Firestore بدل السلسلة القديمة: `getAll` للحملة (بحقول محددة) وعدادات الـ rate limit، وبعد فحص الصلاحية استعلامات الفواتير مع كتابة العداد بـ `increment` من غير transaction (`softRateLimit` في `rate_limit.js`؛ الحد تقريبي وقت النداءات المتوازية). نفس السؤال من نفس المستخدم وهو شغال بيشارك نفس القراية. اللوج: `branch_gift_spend_timing` و`branch_gift_spend_failed`. |
| `decrementCampaignPrize` | callable | `security_functions.js` | صرف الهدية: أهلية + شرائح + خصم مخزون في transaction |
| `setUserRole` | callable | `security_functions.js` | تعيين custom claims للأدوار |
| `dryRunCampaignEligibility` | callable | `campaign_dry_run.js` | «جرّب على فاتورة» للـ staff، من غير كتابة |
| `deleteReceipt` | callable | `receipt_delete.js` | TAG-233: للأدمن بس: يمسح الفاتورة ويرجّع هداياها لرصيد فرعها في transaction واحدة. من غير صف رصيد بيرفض (`stock_row_missing`) إلا مع `withoutReturn: true`. الفاتورة اللي اتمسحت قبل كده بترجع `deleted: false` من غير أي رجوع |
| `updateCompanyGift` | callable | `company_gift_edit.js` | TAG-268: للأدمن بس: `{giftId, giftName?, unitValue?, imageUrl?, removeImage?}`. بيغيّر الهدية في الكتالوج، واسمها وصورتها في صفوف وقواعد حملات الشركة في نفس الـ transaction. الأرصدة ما بتتغيرش غير بنقل المستنّي في `stock_used` |
| `deleteCompanyGift` | callable | `company_gift_edit.js` | TAG-268: للأدمن بس: `{giftId}`. بيرفض (`gift_in_started_campaign`) لو الهدية في حملة بدأت أو من غير تاريخ بداية (TAG-364). غير كده بيمسح الهدية وصفوفها وروابطها في transaction واحدة، وبيوقف الحملة اللي ضاعت منها آخر قاعدة (`statusReason: gift_deleted`)، والصفوف اللي اتشالت محفوظة في حركة `gift_deleted` (`removedRows`) |
| `findAcceptedCopy` | callable | `receipt_accepted_copy.js` | TAG-207: للـ staff، قبل إعادة الفحص: السجل المقبول أو الملعوب لنفس الورقة (`copy`) وحالة الفاتورة نفسها (`own`)، بعدد الفرص الباقية. من غير كتابة |
| `updateBranchAllocations` | callable | `branch_allocations.js` | حفظ أرصدة الفروع وتسوية نهاية الأسبوع. TAG-322: صاحب الحساب الشخصي بيتفحص مع كل نداء، والاسم من حسابه. `bulk` بياخد `edits` (الخانات اللي اتعدلت بس، `from`/`to`) والمتبقي بيتحسب من المحفوظ لحظة الحفظ (TAG-216) |
| `sendWinnerWhatsApp` | callable | `winner_whatsapp.js` | رسالة WhatsApp للفائز |
| `partnerPortalInfo` | callable | `partner_portal.js` | اسم ولوجو الشركة وإصدارات بيانات الدخول |
| `partnerPortalLogin` | callable | `partner_portal.js` | التحقق من يوزر/باسورد البوابة (hash من `portal_secrets`، والرجوع للحقل/الافتراضي بس للـ entity اللي مالهاش hash وطول ما `PORTAL_PASSWORD_FALLBACK` مش `off`) وإصدار custom token (مع `login_throttle.js`) |
| `setPortalCredentials` | callable | `portal_credentials_admin.js` | TAG-70، أدمن بس: `status`، `set` (brand/agency/campaign: باسورد جديد بيرجع مرة واحدة، اليوزر، تفعيل يوزر الحملة)، `disable`. بيزوّد الـ version وبيعمل `revokeRefreshTokens` للـ uid القديم |
| `portalInvite` | callable (rate limit `portalPeopleAdmin`) | `portal_join.js` | TAG-319، `super_admin` بس: `create` (`companySlug`, `role`, `replaceId?` بيوقف القديم؛ اللينك بيرجع مرة واحدة)، `stop`، `list` (ومين استعمل كل دعوة) |
| `portalJoin` | callable (App Check إجباري، rate limit `portalJoin` و`portalJoinSubmit`) | `portal_join.js` | TAG-319، صفحة الدعوة: `open` (اسم الشركة واللوجو والنوع، وأي لينك مش شغال بيرجع `invite_inactive` بس)، `submit` (دخول بالموبايل عمره 10 دقايق بالكتير؛ الحساب بيتقفل لحد الموافقة)، `status` بكود متابعة |
| `portalJoin` (الحساب نفسه) | (rate limit `portalSelf`) | `portal_self.js` | TAG-328: `resetPassword` (`password`، بدخول بالموبايل عمره 10 دقايق؛ مرفوض لأي حد معاه `ops`: `ask_admin`) و`deleteCheck` (TAG-346: قراية بس قبل شاشة التأكيد) و`deleteSelf` (جلسة الشخص + `password`، أو دخول بالموبايل). الحذف بيرجّع `finished`؛ `false` = الحساب اتقفل والباقي عند السوبر أدمن. أسباب تانية: `no_account`, `person_pending`, `account_stopped`, `bad_login`, `weak_password` |
| `portalSession` | callable (App Check إجباري، نفس حد المحاولات بتاع دخول البوابة) | `portal_session.js` | TAG-324، دخول أبلكيشن المناديب لصاحب الحساب. `login` (`phone`, `password`) بيرجّع `name`, `kind` (`company`/`marketing`), `companies[]` (`slug`, `name`, `logoUrl`, `role`, `access`، و`eventId` لو الشخص واخد حملة واحدة بس، وساعتها الـ token بيبقى مقفول عليها بـ `lockedEventId`) و`customToken`، أو `{ok: false, reason}`: `bad_phone`، `bad_login`، `person_pending`، `person_stopped`. `companies` بيرجّع الصلاحية من جديد. `open` (`companySlug`) بيرجّع token لشركة واحدة، أو `company_not_allowed`/`person_stopped`/`session_ended`. للتسويق `open` بيرجّع token التسويق |
| `marketingView` | callable (rate limit `marketingView`: 60 في الدقيقة) | `marketing_view.js` | TAG-323، `role: 'marketing'` بس. كل طلب فيه `action` و`branchId` (واحد من `branchIds` الشخص، وللمدير أي فرع في سلسلة فرعه الأساسي، TAG-367). `campaigns` بيرجّع كمان `branches` (الفروع اللي يقدر يفتحها: `id`, `name`, `chainId`, `chainName`، وللمدير فرعه الأساسي الأول) و`manager`، ومن غير `branchId` بياخد أول فرع (TAG-325). `campaigns`: الحملات الشغالة واللي خلصت في آخر 30 يوم أو وقفت، ومعاها `state` (`running`/`stopped`/`ended`)، الشركة، `agencyName`، ورصيد الفرع بعد طرح المستنّي (`shared` = مخزون مشترك، `null` = من غير تتبع). `receipts` (`campaignId?`, `limit` من 10 لـ 100، `before`): الأحدث الأول؛ `nextBefore` هو `before` بتاع الصفحة اللي بعدها، وفاتورة الحد بترجع مرتين فقارن بالـ id. `receipt` (`receiptId`): الأصناف والسبب والهدايا. `spend` (`campaignId`, `period` = `today`/`all`): زي `branchGiftSpend`. الرفض `permission-denied` بسبب `not_marketing`، `session_ended`، `not_your_branch`، أو `not_in_branch`. محتاج index `events (isActive, endDate)` |
| `portalJoin` (التسويق) | | | TAG-323: `branches` (السلاسل والفروع بالاسم، من غير دخول) و`submitMarketing` (`name`, `password`, `branchId`، ومن غير دعوة). أسباب الرفض زي `submit` ومعاهم `bad_branch`. و`approve` في `portalApprovals` بياخد `branchIds` (فرع واحد) و`manager` (اختياري) بدل `companySlugs` |
| `portalApprovals` | callable (rate limit `portalPeopleAdmin`) | `portal_approvals.js` | TAG-319، `super_admin` بس: `list`، `approve` (ممكن `companySlugs`)، `reject` (بيمسح حساب اللي مالوش شركة)، `disable`، `enable`، `resetPassword` (مرة واحدة). TAG-321: `people` (بالنوع، 200 في الصفحة)، `update` (قايمة الشركات كلها من جديد)، `remove`، وTAG-339: `people` بـ `role: 'marketing'` (بـ `kind`، ومعاه `branches` بالاسم) و`updateBranches` (فرع واحد و`manager` اختياري، ومن غيره النوع بيفضل زي ما هو، والجلسات بتخلص، TAG-367)، `log`. `accountUpdated: false` = ابعت نفس الطلب تاني |
| `updateWhatsappWebhookConfig` | callable | `whatsapp_webhook_admin.js` | إعدادات webhook الـ WhatsApp |
| `manageWhatsappSenderLink` | callable | `whatsapp_webhook_admin.js` | ربط رقم مرسل بحملة |
| `sharePreview` | HTTP | `share_preview.js` | صفحات OpenGraph لروابط المشاركة (بتيجي من rewrites الـ hosting). من TAG-123 بيرجّع `index.html` المنشور وبيبدّل بلوك `share-meta` بس، ولو ماقدرش يقراه بيرجع للـ template القديم |
| `logBootTime` | HTTP (public، لوج بس) | `boot_log.js` | TAG-249: زمن فتح الصفحة، سطر `page_boot` في اللوج لكل فتحة (`done=false` لو اتقفلت أو اتخبّت قبل أول رسمة). من غير Firestore ومن غير slug، وأول نص الـ IP بس لمعرفة الشبكة. النداء من `web/index.html` ونفس النص في `share_preview.js` |
| `wahaProxy` | HTTP | `index.js` | proxy لـ WAHA (`/waha/**`) بـ ID token + origin allowlist |
| `wahaWebhook` | HTTP (public) | `waha_webhook.js` | استقبال رسائل WhatsApp (HMAC)، تحليل الفاتورة والصرف |
| `autoCloseExpiredCampaigns` | schedule `10 0 * * *` Africa/Cairo | `auto_close_campaigns.js` | قفل الحملات اللي عدّى يوم نهايتها |
| `onCompanyProductWritten` | Firestore `onDocumentWritten` على `company_products/{id}` (إعادة محاولة جوه الدالة، من غير retry policy عشان النشر ما يحتاجش `--force`) | `catalog_meta.js` | TAG-99: بيزوّد `company_products_meta/{slug}.version` للـ slug القديم والجديد. العميل بيقارن الـ version بالمساواة بس، فزيادة مكررة من retry بتكلف قراية كتالوج زيادة بس |
| `onEventWrittenPublicSlugs` | Firestore `onDocumentWritten` على `events/{id}` (إعادة محاولة جوه الدالة) | `public_company_slugs.js` | TAG-71: بيعيد حساب `public_company_slugs` للشركة القديمة والجديدة من كل الحملات (من غير query بالـ slug). بيخرج بدري لو `isActive` و`isPromoterActive` و`companySlug` ما اتغيروش (الصرف بيكتب `allocatedPrizes` مع كل فاتورة). backfill/reconcile: `functions/scripts/reconcile_public_company_slugs.js` (dry-run افتراضي، `--apply`، و`--enable-rules`/`--disable-rules` لمفتاح `_ready`). بعد الكتابة بيقرا تاني ويصحّح لو trigger تاني سبقه (من غير transaction علشان ما يقفلش مستندات الحملات) |
| `onEventWrittenBranchStockAlerts` | Firestore `onDocumentWritten` على `events/{id}` | `branch_stock_alerts.js` | TAG-152: بيحسب رصيد كل فرع (من غير الصفوف العامة لو الحملة فيها صفوف فروع) ويكتب/يقفل `branch_stock_alerts/{eventId}__{branchKey}`. بيكتب بس لو رصيد الفرع اتغير وهو تحت الحد، أو اترجع فوقه، أو الحملة وقفت، أو الفرع اتشال؛ الفرع اللي متخصصلوش حاجة (`allocated` = 0) ما بيتنبهش. الحد: `events.lowBranchStockThreshold` ← `system_settings/stock_alerts.lowBranchStockThreshold` (كاش 60 ثانية) ← 10. أي خطأ بيتسجّل في اللوج بس وما بيأثرش على الصرف |
| `onReceiptPhotoPending` | Firestore `onDocumentCreated` على `receipts_transactions/{receiptId}/pending_photos/{photoId}` (512MiB، إعادة محاولة جوه الدالة) | `receipt_photo_store.js` | TAG-221: يجمّع أجزاء الصورة، يرفعها (`ifGenerationMatch: 0`)، يحط اللينك في الفاتورة في transaction، وبعدين يمسح الأجزاء |
| `sweepPendingReceiptPhotos` | schedule `every 30 minutes` (512MiB) | `receipt_photo_store.js` | TAG-221: الفواتير اللي لسه `photo_upload.pending` بعد ما الـ trigger فشل |
| `cleanupReceiptInbox` | schedule كل يوم 3:30 الفجر Africa/Cairo (512MiB) | `receipt_inbox.js` | TAG-271: مسح `receipt_inbox` بعد 7 أيام من آخر الحملة، ومعاه الصور اللي مفيش فاتورة بتستعملها |
| `cleanupCustomerData` | schedule `50 3 * * *` Africa/Cairo (512MiB، 900s) | `customer_data_cleanup.js` | TAG-366: مسح بيانات العملاء بعد 12 شهر من نهاية الحملة، مقفول افتراضيًا. التشغيل: `customer_data_cleanup.js --count`، وتاني يوم قراية `privacy_cleanup/_report`، وبعد موافقة محمد ونسخة احتياطية `--delete-on --backup "..."`. الرجوع `--off` بيوقف الباقي بس؛ اللي اتمسح ما بيرجعش. لحد 4000 فاتورة في الليلة، ويكمّل الليلة اللي بعدها |
| `onStockUsedWritten` | Firestore `onDocumentWritten` على `events/{id}/stock_used/{bucket}` | `stock_used.js` | TAG-218: بيستنى 5 ثواني بعد الصرف وينقل خصم كل الفروع على `allocatedPrizes` في كتابة واحدة. شغال مع مفتاح `system_settings/claims.branchStockQueue`. **TAG-266:** مع `claims.branchStockLive` ما بينقلش غير لما صنف في الفرع يوصل صفر، وبيحسب تنبيه الرصيد القليل هنا (`handleStockUsedWritten` في `branch_stock_alerts.js`) |
| (جوه `onEventWrittenBranchStockAlerts` و`onStockUsedWritten` و`sweepWaitingStock`) | نفس الـ triggers | `rep_view.js` | TAG-277: بيحدّث `events/{id}/rep_view` مع كل تغيير في الحملة أو صرف، وبيكتب المستند اللي اتغيّر بس، وكل 10 دقايق بيراجع الكل. مقفول افتراضيًا (`system_settings/claims.repBranchView`). `node scripts/rep_view.js --project <id>` بيعرض الحالة، و`--on` / `--off` (الإنتاج محتاج `--approved-by`). `--off` بيمسح النسخ والأبلكيشن بيرجع لقراية الحملة كلها |
| `sweepWaitingStock` | schedule `every 10 minutes` | `stock_used.js` | TAG-266: ينقل المستنّي في `stock_used` لكل الحملات على `allocatedPrizes`، مهما كانت المفاتيح |
| `onReceiptCreatedScanCompare` | Firestore `onDocumentCreated` على `receipts_transactions/{id}` (512MiB) | `scan_compare.js` | TAG-273 خطوة 2: مقارنة صامتة. بيرجّع سطور الفاتورة زي ما اتقرت (قبل التكميل)، ويحكم عليها بنفس قواعد التطبيق (`functions/scan`)، ويكتب الفرق في اللوج بس (`fn: "scanCompare"`، بأرقام وباركودات من غير بيانات عميل ولا أسماء أصناف). ما بيكتبش أي حاجة والفحص ما بيستناهوش. مقفول لحد ما `system_settings/scan_server.compare` يبقى `true` (`functions/scripts/scan_server_switch.js`). `server_more` مع `status: rejected` مش معناها غلط: الموبايل بيرفض كمان للفرع والتاريخ والصورة. سطر الاسم اتبدّل من غير باركود = الفاتورة ما بتتقارنش (`lines_not_known`) |
| `onReceiptWrittenDailySummary` | Firestore `onDocumentWritten` على `receipts_transactions/{id}` | `daily_summary.js` | TAG-263: بيحدّث ملخص «حملة × فرع × يوم» في `daily_campaign_branch_sales`. بيطرح اللي الفاتورة ضافته قبل كده (`daily_summary_receipts/{receiptId}`) ويضيف الحالي في transaction، والترتيب بـ `updateTime`. الفاتورة بتتقري برّه الـ transaction علشان الصرف ما يستناش. مقفول لحد ما `system_settings/daily_summary.write` يبقى `true` |
| `onEventWrittenDailySummary` | Firestore `onDocumentWritten` على `events/{id}` | `daily_summary.js` | TAG-263: لما قايمة فروع الحملة تتغيّر بس، بيعيد حساب الفواتير اللي فرعها اتغيّر |
| `checkDailySummaries` | schedule `30 4 * * *` Africa/Cairo | `daily_summary.js` | TAG-263: بيعدّ أي فاتورة حدثها ضاع، وبعدها يقارن الملخص بالفواتير. لو فضل فرق: لوج ERROR، والشاشات ترجع للفواتير (`state_{campaignId}.ready = false`) |
| `listCampaignBranches` | callable (rate limit `campaignBranches`) | `public_company_slugs.js` | TAG-71: فروع حملة شغالة مالهاش `branchIds` ولا سلسلة (نفس نتيجة `getBranchesForEvent`) بالحقول اللي الفحص بيستعملها بس (من غير السجل التجاري)، للمندوب الـ anonymous |
| `saveCampaignProductSet` | callable (staff، 1GiB، 540s) | `campaign_product_set.js`, `product_set.js` | TAG-101: `write` يكتب version جديد لمنتجات القواعد (BulkWriter، مستند `_meta_` آخر حاجة، ويرفض لو التساويين ما اتحققوش) ويرجّع الملخصات. `prune` يمسح الـ versions اللي الحملة مش بتقراها |
| `resolveReceiptProductSets` | callable | `campaign_product_set.js` | TAG-101: صفحة المندوب تبعت سطور الفاتورة (≤80، أو 320 لما المفتاح `system_settings/scan_server.wideSetLookup` يبقى شغال، TAG-315؛ والرد فيه `lines` = اللي اتسأل عنه فعلًا) وترجع أعضاء كل قاعدة set-backed اللي السطور دي لمستهم بس (2 إلى 6 استعلامات). الحملة لازم تكون نشطة لغير الـ staff |
| `repSignInDirectory` | callable (rate limit `repDirectory`) | `rep_access.js` | TAG-270: السلاسل والفروع اللي ليها كود شغال، والسلسلة الافتراضية |
| `repAccess` | callable | `rep_access.js` | TAG-270: `activate` (كود الفرع، بحد محاولات لكل موبايل وشبكة) بيربط الـ uid بالفرع وشركة الكود (TAG-317) ويرجّع `company` وحملاتها الشغالة فيه بس، و`status` بيقول لسه داخل ولا اتخرّج. ما بيأثرش على قبول الفواتير ولا الرصيد |
| `setRepBranchCode` | callable (`super_admin` بس) | `rep_access.js` | TAG-270: `status` / `create` / `createMissing` / `show` (TAG-379: الكود الشغال تاني، وكل مرة بتتسجل في `rep_code_views`) / `disable` / `disableAll` (TAG-380: كل أكواد شركة في سلسلة) / `setDefaultChain`. الأكواد لشركة واحدة (`companySlug`، TAG-317) |

على فرع `feat/tag18-auto-activate` (TAG-18، In Review): `auto_activate_campaigns.js` للتفعيل التلقائي يوم البداية.

## موديولات مساعدة

* `campaign_eligibility.js`: نفس منطق صفحة الرفع لكن على السيرفر (المرجع).
* `exclusive_spend_ladder.js`, `consuming_spend_ladder.js`: الشرائح.
* `known_brands.js`: براندات معروفة عشان سطر يذكر براند برّه الحملة ما يتحسبش.
* `campaign_content.js`: قراية `events/{id}/content` (TAG-62).
* `rate_limit.js`, `login_throttle.js`, `waha_rate_scope.js`: حماية.
* `ai_models.js`: أسماء الموديلات على السيرفر.

## سكربتات (`functions/scripts/`)

* `migrate_campaign_content.js`: نقل المنتجات/البرومبت لـ `content/` (dry-run افتراضي؛ TAG-63). بيقبل `tashil-gift-dev` و`tashil-gift` و`demo-*` بس. كل حملة بتتكتب بشرط `lastUpdateTime`، فلو اتعدّلت أو اتصرف منها بعد القراية بتطلع `error` ومفيش حاجة بتتكتب، وبنعيد التشغيل لحد ما كله يبقى `skip`. التقرير بيتطبع دايمًا ومعاه `summary`، والـ exit code بيبقى 1 لو فيه أي `error`.
* `audit_claim_eligibility.js`: تقارير.
* `bootstrap-super-admin.js` و `shared_pool_report.js` اتشالوا في TAG-83 لأنهم كانوا بيكلموا `tashil-gift` (الإنتاج) افتراضيًا. إزاي تدي super admin من غيرهم: الجزء اللي جاي.
* `check_hosting_cache_emulator.js`, `run_hosting_cache_emulator.sh`: اختبار headers الـ cache.

## إزاي تدي super admin

الصلاحية محتاجة حاجتين مع بعض: claim `role: super_admin` على مستخدم Firebase Auth (الـ rules بتقرا الـ claim ده في `isSuperAdmin()`)، ومستند `admins/{email}`.

**(أ) الطريق العادي (فيه super_admin أصلًا):** super_admin يندَه الـ callable `setUserRole` بـ `{ email, role: "super_admin" }`. الـ callable بيرفض أي حد مش super_admin، وبيلاقي المستخدم بالإيميل (لازم يكون متعمل في Auth قبلها؛ مابيعملش مستخدم ولا باسورد)، وبيحط `role: super_admin` ويشيل `companySlug` و `partnerAccess` من الـ claims، وبيكتب `admins/{email}` (`uid` و `email` و `role` و `updatedAt` و `updatedBy`). super_admin مايقدرش يشيل الصلاحية من نفسه.

**(ب) break-glass (مشروع جديد، أو مفيش ولا super_admin):** مرة واحدة بـ Admin SDK من جهاز موثوق، على مشروع مكتوب صريح في الكود (`initializeApp({ projectId: "<المشروع>" })`)، من غير default ومن غير الاعتماد على `GCLOUD_PROJECT`. بنفس الخطوتين:
1. `getUserByEmail(email)`، وبعدين `setCustomUserClaims(uid, claims)`، والـ `claims` هي الـ claims الحالية + `role: "super_admin"`، ومن غير `companySlug` و `partnerAccess`.
2. `admins/{email}` بـ `set({ uid, email, role: "super_admin", ... }, { merge: true })`. الـ doc id هو الإيميل بعد `trim().toLowerCase()` (lowercase ومن غير مسافات)، زي `setUserRole` بالظبط، وإلا المستند هيتكتب باسم غير اللي الكود بيدوّر عليه.

بعدها المستخدم يعمل sign out و sign in عشان الـ ID token يجيب الـ claim الجديد. أي super admin تاني بعد كده يتدي من (أ).

## الاختبارات

* `npm test`: 29 ملف unit (`node --test`) + `gemini_gateway_test.js`. آخر تشغيل (2026-11-26): **300 نجح، 0 فشل** + 5 اختبارات gateway.
* `npm run test:emulator`: اختبارات على Firestore/Auth/Functions emulators (`*.emulator.test.js`) بمشروع `demo-tashil`.

## الملخص اليومي (TAG-263)

كود واحد بيحسب: `functions/daily_summary.js`، ونفس الحالات للسيرفر والتطبيق في `test/fixtures/daily_summary_cases.json`.

* **مقبولة:** قاعدة الشاشات (`isValidInvoice`).
* **المبيعات:** `target_company_total`، ولو مش موجود `total_value`، والصفر بيفضل صفر.
* **اليوم:** `dayType: receipt` = التاريخ المطبوع، ولو مش مقروء يوم الرفع. `dayType: upload` = يوم الرفع (صفحة «الفواتير»)، ومن غير قوايم هدايا وأصناف. الاتنين بتوقيت القاهرة، ومن غير تاريخ خالص = `nodate`، وعمره ما بيبقى «النهارده».
* **الفرع:** زي `PortalBranchIndex.branchOf`. مش مؤكد = `branchKey: unknown`.
* **الشاشات بتقرا منه** بس لو `daily_campaign_branch_sales/state_{campaignId}.ready == true`، وغير كده من الفواتير: «التحليلات» و«المبيعات اليومية» و«مخزون الهدايا» لما حملة واحدة تكون مختارة في بوابة شركة، و«المقارنة» لكل حملة لوحدها (TAG-377، ولازم `rev >= 2`). تصدير «التحليلات» بينزّل الفواتير وقت الضغط بس.

التشغيل بـ `functions/scripts/daily_summary.js` (من غير اختيار = مقارنة، قراية بس): `--write on`، ثم `--backfill`، ثم مقارنة لحد ما `different` يبقى 0، ثم `--show on` (بيرفض لو فيه فرق). الرجوع: `--show off` للحملة أو `--write off` للكل. الكتابة على الإنتاج لازم `--approved-by`. لو `contribution` اتغيّرت، زوّد `REV`: فحص 4:30 الفجر بيعيد حساب كل الفواتير لوحده (الأرقام بتفضل صح وهو شغال)، ولما المقارنة تطلع 0 فرق بيكتب `rev` الجديد في مستند الحالة. ولو عايزها قبل كده: `--backfill` ثم `--show on`.

**الرجوع لـ functions أقدم من TAG-377 (`REV` أقل من 2):** الكود القديم ما يعرفش مستندات العملاء (`v2s_`)، فبيسيبها زي ما هي، وفحصه اليومي بيشوفها فرق ويقفل الملخص (الأرقام صح بس الشاشات أبطأ)، والرجوع للكود الجديد بعدها ممكن يعدّ عميل مرتين. علشان كده، قبل نشر الـ functions القديمة **وكمان** قبل نشر الجديدة تاني بعدها: `--write off`، دقيقة، ثم `--campaign <id> --reset` (بيمسح الملخص بس، عمره ما بيمسح فاتورة)، والنشر، وبعده `--write on`، دقيقة، `--backfill`، `--show on`. رجوع الـ Hosting بس مش محتاج أي خطوة: الصفحات القديمة بتقرا `receipt` و`upload` بس.
