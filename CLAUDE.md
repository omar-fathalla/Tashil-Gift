# CLAUDE.md — دليل الـ agent لمنظومة Tashil Gift (تسهيل جفت)

الملف ده أول حاجة أي session (Claude أو غيره) تقراها قبل ما تلمس الكود. فيه منطق المنظومة كلها، وخريطة كل صفحة: بتعمل إيه، مين يفتحها، بتقرا وتكتب فين، وإيه اللي لازم تاخد بالك منه.

* اتكتب بعد مراجعة كاملة للكود على فرع `dev` يوم **2026-11-26** عند الإصدار **2.0.192+252**.
* التفاصيل الأعمق في `docs/` (فهرسها `docs/README.md`). الملف ده هو الخريطة، و`docs/` هي المراجع.
* القواعد الإلزامية الكاملة في `AGENTS.md` (و`GEMINI.md` بقى مجرد إشارة ليه، TAG-75). لو فيه تعارض، `AGENTS.md` والطلب الصريح من محمد هما المرجع.

---

## 0. قبل ما تبدأ أي شغل (إلزامي)

1. **ممنوع `git push` أو `firebase deploy`** من غير طلب صريح من محمد في نفس المحادثة (AGENTS.md #1). النشر بيحصل من GitHub Actions بس، ومن غير `--force`.
2. **ابدأ من `dev`**: `git checkout dev` ثم فرع جديد (`fix/tag-NN-...` أو `feat/tag-NN-...`). الـ commit يبدأ برقم تيكت Linear: `TAG-67: ...`.
3. **الـ PR يروح على `dev`** مش `main`. `main` = إنتاج، وأي push عليه بينشر.
4. **ما تكتبش على Firestore الإنتاج** (`tashil-gift`) ولا تنسخ بيانات عملاء حقيقية لأي بيئة. للتجربة استخدم `tashil-gift-dev` أو الـ emulators.
5. لو هترفع إصدار (بعد طلب صريح): `patch + 1` و`buildNumber + 1` في 3 أماكن متطابقة: `lib/core/constants/app_version_config.dart`, `pubspec.yaml`, `web/version.json` (`python3 tool/ci/check_version.py` بيتأكد).
6. أي heuristic جديد للـ AI (قراية فواتير، POS quirk، معادلة سعر) لازم يتسجّل directive جديد `AIR-NN` في `lib/features/admin/domain/ai_directives_seed_data.dart` (آخر رقم حاليًا `AIR-114`).
7. أي PR بيغيّر سلوك موصوف هنا أو في `docs/` يحدّث ملف الـ docs بتاعه في نفس الـ PR، و`CLAUDE.md` لو الملخص اتغيّر.
8. المستخدم (محمد) بيكتب عامية مصرية. رد عليه بالعربي.

> **مفتاح Gemini (AGENTS.md #5، اتصحّحت في TAG-75):** مفيش أي مفتاح في العميل، وكل طلبات Gemini بتعدي على الـ callable `geminiGenerate` والمفتاح في Secret Manager. ما ترجعش مفتاح للعميل أبدًا.

---

## 0.1 قواعد محمد للنسخ والنشر والموديلات (إلزامي لكل الجلسات، TAG-403)

1. أي تعديل كود في نسخة منفصلة `wt/رقم-التاسك` من أحدث `origin/dev` بعد `git fetch` (الـ clone السحابي نسخة منفصلة أصلًا).
2. قبل أي أمر ادخل فولدر النسخة، مش الفولدر الكبير.
3. ملفات `repo` متأخرة؛ اقرا من `origin/dev`.
4. ممنوع Firebase MCP في أي deploy.
5. أي deploy على التجربة من جوه نسخة المهمة ومع `--project tashil-gift-dev` صريحة.
6. أي حاجة على الإنتاج `tashil-gift` بموافقة محمد الأول.
7. جلستين ما يعدّلوش في نفس النسخة في نفس الوقت.
8. بعد الدمج قول لمحمد إن النسخة جاهزة للمسح، وما تمسحهاش من غير موافقته.
9. بعد كل نسخة حدّث فولدر `repo` بـ `git pull --ff-only`. لو رفض، ما تعملش reset وقول لمحمد السبب.

**الموديل والـ effort (محمد موافق على الاختيار ده):** Opus/high: الكود المهم، الـ rules، الفلوس والأرصدة والفواتير، الإنتاج، والمشاكل اللي سببها مش واضح. Sonnet/medium: التعديلات الواضحة، الشاشات، التقارير. Haiku/low: التدوير على ملفات، التلخيص، الأسئلة السريعة. حدد الموديل لكل subagent أو جلسة صغيرة حسب المهمة، ولو مش متأكد خد الأقوى. اللي يخلص في خطوة أو اتنين اعمله بنفسك. راجع نتيجة Sonnet وHaiku قبل ما تعتمد عليها. لو موديل الجلسة أضعف من المهمة نبّه محمد قبل ما تبدأ. وفي آخر كل مهمة قول له استخدمت أنهي موديل في إيه.

---

## 1. المنظومة في سطور

منصة عروض ترويجية للشركات (Unilever، Knorr، Cadbury، Edita، Almarai، Clorox...) جوه فروع سلاسل السوبرماركت (فتح الله، جملة ماركت، بيت الجملة، كارفور، خير زمان، سبينس...).

```
العميل يشتري منتجات الشركة ← المندوب في الفرع يصوّر الفاتورة
  ← Gemini يقرا الفاتورة (رقم، تاريخ، فرع، سطور بسعر الوحدة)
  ← قواعد العرض (promotional rules) تحدد يستحق إيه
  ← لعبة (عجلة / كشط / اختار هديتك / هدية مباشرة)
  ← السيرفر يعيد التحقق ويخصم من رصيد الفرع (decrementCampaignPrize)
  ← (اختياري) WhatsApp للفائز
  ← البراند وشركة الدعاية يتابعوا التقارير والمخزون من بواباتهم
```

| | |
|---|---|
| المنصة | Flutter **Web** (وأبلكيشن المناديب من `android/` و`ios/`، بيتبنوا في الـ CI للفحص بس) |
| اسم الـ package | `al_mraay` (اسم قديم، كل الـ imports `package:al_mraay/...`) |
| اللغات | عربي RTL (الافتراضي)، إنجليزي، هندي. النصوص في `lib/core/localization/app_strings.dart` |
| الـ backend | Firebase: Auth، Firestore، Storage، Functions (Node 22, gen2, `us-central1`)، Hosting، App Check (reCAPTCHA) |
| الإنتاج | مشروع `tashil-gift` ← https://tashil-gift.web.app (و`gift.sw-point.com`) |
| التطوير | مشروع `tashil-gift-dev` ← https://tashil-gift-dev.web.app |
| State | Riverpod 2.x (`ProviderScope` في `main.dart`)، والـ providers الأساسية في `lib/core/services/firebase_service.dart` |

---

## 2. الأدوار والدخول

| الدور | الرابط | طريقة الدخول | الصلاحية |
|---|---|---|---|
| `super_admin` | `/` أو `/admin` | إيميل وباسورد، claim `role` | كل حاجة + الأدمنز (`admins`) وبيانات دخول البوابات (`portal_credentials`) + `setUserRole` |
| `admin` | `/` أو `/admin` | إيميل وباسورد | إدارة الشركات، الحملات، الهدايا، السلاسل، الفروع، الـ AI، كل الفواتير |
| مدير البراند (`brand_manager`) | `/portal/<slug>` (`/p`, `/brand`, `/company`) | يوزر/باسورد البوابة ← `partnerPortalLogin` ← custom token بـ `role=partner`, `partnerAccess=read` | قراية تقارير شركته بس، المخزون read-only |
| شركة الدعاية (`agency_ops`) | `/ops/<slug>` (`/agency`, `/operations`) أو `/ep/<eventId>` (`/event-portal`) | نفس الفكرة بـ `partnerAccess=ops`. `/ep/` ممكن يبقى ليه يوزر خاص بالحملة (`lockedEventId` في الـ claims) | الفواتير والأرصدة والفواتشر والمبيعات لشركته، وتعديل الأرصدة والفواتير |
| المندوب / العميل | `/c/<slug>` (`/client`, `/promoter`, `/submit`) أو `/e/<eventId>` (`/event`) | جلسة Anonymous تلقائية | رفع فواتير لحملات نشطة للشركة دي، ورؤية فواتيره هو |

* **اقرا `docs/18-portal.md` الأول** قبل أي تعديل في دخول البوابات أو حسابات الأشخاص أو التسويق. أي query في البوابة من `PortalScope`، والفواتير من `PortalScope.receipts` (TAG-135، TAG-260).
* صلاحية الشخص (TAG-319) في الـ custom token بس، وعمرها ما تتحط بـ `setCustomUserClaims`. أي token فيه `personId` ما بيكتبش في Firestore مباشرة، وأي callable بيكتب لشركة الدعاية ينادي `assertActivePerson` (TAG-322).
* التسويق (TAG-323) عرض بس ومن `marketingView` بس: ممنوع صورة الفاتورة أو اسم العميل أو رقمه كامل. وأي callable جديد للمندوب أو الأدمن يتلف بـ `notForPeople`.
* أي دخول anonymous على روابط المندوب من `signInAnonymouslyOnce` بس (TAG-252، `docs/13-web-boot-and-links.md`).
* الـ claims بتتحط بـ `setUserRole` (super_admin بس) لحسابات الإيميل، وبـ `partnerPortalLogin` لحسابات البوابة (uid شكله `portal_<hash>`، وفيه `credVersion`؛ تغيير الباسورد بيزوّد الـ version فيطرد الجلسات القديمة).
* البوابات بتشتغل على Firebase app منفصل اسمه `partner-portal` (`lib/core/services/firebase_scope.dart`)، عشان دخول البوابة في تاب ما يمسحش جلسة المندوب الـ anonymous في تاب تاني. في أي كود بيتنادى من البوابة استخدم `scopedFirestore()` / `scopedFunctions()` / الـ providers، مش `FirebaseFirestore.instance`.
* الجلسة الـ anonymous بتتعمل بس على الروابط العامة (`routeNeedsAnonymousSession`)، مش في زيارات الأدمن.
* الأدمن اللي داخل بالفعل بيعدي من `PortalAuthGuard` من غير يوزر البوابة.

---

## 3. خريطة الكود

```
lib/
├── main.dart                     # تهيئة Firebase + App Check + anonymous + كل الـ routing (_buildRouteForUri)
├── firebase_options*.dart        # prod و dev (يتحدد بـ --dart-define=APP_ENV=dev)
├── core/
│   ├── config/                   # app_env (prod/dev)، ai_config، firebase_env_options
│   ├── constants/                # ai_models، app_version_config (الإصدار)، country_currency_config
│   ├── scan/                     # قواعد فحص الفاتورة من غير Flutter ولا Firebase (TAG-273)، بتتبني للسيرفر كمان
│   ├── services/                 # منطق الأعمال الحقيقي (AI، الهدايا، السلاسل، البوابات...)
│   ├── utils/                    # حل الفروع، نافذة التاريخ، أرقام عربي، slugs، ضغط الصور
│   ├── widgets/                  # مكونات M3 مشتركة + CampaignSuspendedScreen + EnvBadge
│   ├── localization/ theme/ animations/ update/(فحص إصدار جديد وإعادة تحميل)
└── features/
    ├── admin/        (data/ domain/ presentation/)   لوحة الأدمن وكل شاشات الإعداد
    ├── auth/                                         دخول الأدمن ودخول البوابات
    ├── client_portal/                                شاشة المندوب ودايالوجاتها
    ├── company_portal/ (domain/ presentation/)       بوابة البراند/العمليات + WhatsApp + التسويق
    ├── games/                                        الألعاب وصرف الهدايا
    └── validation/                                   سجل الفواتير
functions/            # Cloud Functions (CommonJS). index.js + security_functions.js
rules-tests/          # اختبارات firestore.rules و storage.rules (Jest على الـ emulator)
test/                 # ~199 ملف اختبار Flutter
tool/                 # ci/، seed_dev.js، fixtures، benchmark
docs/                 # التوثيق المرجعي (عربي)
.agents/skills/       # تفاصيل كل معيار من AGENTS.md
```

**تنبيه حجم:** الشاشات ضخمة جدًا. اقرا الجزء اللي محتاجه بـ grep/offset، ما تقراش الملف كله:
`create_event_screen.dart` ~10.2k سطر، `invoices_log_screen.dart` ~8.5k، `ai_receipt_service.dart` ~1k، `company_prizes_stock_report_screen.dart` ~5.8k، `campaigns_comparison_analytics_screen.dart` ~5.2k، `company_customers_marketing_screen.dart` ~5k، `client_receipt_upload_screen.dart` ~4.3k، `company_catalog_screen.dart` ~4.1k.

---

## 4. الـ Routing (`lib/main.dart`)

`MyApp._buildRouteForUri` بيحوّل أي URI (نظيف أو `#` قديم) لشاشة واحدة (`onGenerateInitialRoutes` بيرجّع route واحد عشان الـ deep link ما يتفكّكش).

| الرابط | الشاشة |
|---|---|
| `/`, `/admin`, أي حاجة مش معروفة | `AdminAuthGuard` ← `AdminDashboardScreen` لو أدمن، وإلا `AuthScreen` |
| `/login`, `/auth` | `AuthScreen` |
| `/c/<slug>`, `/client/<slug>`, `/promoter/<slug>`, `/submit` | `ClientReceiptUploadScreen(companySlug)` |
| `/e/<eventId>`, `/event/<eventId>` | `ClientReceiptUploadScreen(initialEventId)` |
| `/portal/<slug>`, `/p/`, `/brand/`, `/company/` | `CompanyManagerPortalScreen` (وضع البراند) داخل `PortalAuthGuard` |
| `/ops/<slug>`, `/agency/`, `/operations/` | `CompanyManagerPortalScreen(isAgencyOpsMode: true)` |
| `/ep/<eventId>`, `/event-portal/` | بوابة عمليات مقفولة على حملة واحدة |
| مسار فاضي بعد البادئة | `CampaignSuspendedScreen` |
| `/join/<token>` | مش Flutter: صفحة `web/join.html` لوحدها (TAG-320، `docs/13`) |
| `/account/password`, `/account/delete` | نفس صفحة `web/join.html` (TAG-328، `docs/13`) |
| `EmulatorFixtureGiftClaimScreen.route`, `EmulatorMissingLedgerProbeScreen.route` | شاشات اختبار للـ emulator بس |

Hosting rewrites (`firebase.json`): `/waha/**` ← `wahaProxy`، روابط المشاركة والبوابات ← `sharePreview` (OpenGraph)، والباقي ← `index.html`.

### 4.1 أبلكيشن المناديب: اقرا `docs/12-rep-app.md` الأول

نقطة تشغيل لوحدها `lib/main_rep.dart` (أندرويد وiPhone، flavors `dev` و`prod`)، وشاشة المندوب مشتركة مع الويب. اللي في الأبلكيشن بس شرطه `RepAppScope` أو `RepAppHost`، والويب بيفضل زي ما هو. الدخول بكود الفرع (TAG-270)، وفيه فواتير من غير نت (TAG-271) وشاشات عرض لشركة المنتج وشركة الدعاية والتسويق. أهم الممنوعات:

* ممنوع import من `main_rep.dart` لشاشة أدمن أو بوابة، و`offline/` بيتعملها import من `main_rep.dart` بس.
* كود الفرع عمره ما بيحدد فرع الفاتورة ولا قبولها ولا رصيدها، ولا بيغيّر الـ uid الـ anonymous.
* ممنوع `scopedFirestore()`/`scopedFunctions()`/`.instance` في شاشات الحسابات (الـ providers بس)، وممنوع قراية جديدة لـ `collection('events')` في شاشات المندوب أو الألعاب (`readCampaignData`).
* تعديل الأرصدة من `updateBranchAllocations` بـ `edits` بس.
* أي طريق خروج جديد ينادي `_forgetLogs`، وأي دالة بتكتب أو بتمسح فواتير الموبايل تعدّي من `RepQueueStore._inTurn`.
* ما تفتحش `kPeopleAccountsEnabled` قبل ما الـ functions والـ rules بتاعتها تبقى على الإنتاج، ولا `kAgencyAccountsEnabled` قبل الإصدار اللي فيه شاشاتها. وما ترفعش `minVersion` غير بعد ما النسخة تنزل على المتجر.
* ممنوع أي رفع على Apple أو إرسال للمراجعة من غير موافقة محمد، وما تشغّلش `flutterfire configure`.
* ممنوع `HttpsError('unknown')` في الـ functions. والـ rules والـ functions تتنشر قبل الأبلكيشن.

### 4.2 فتح الموقع واللينكات: اقرا `docs/13-web-boot-and-links.md` الأول

لوحة الأدمن والبوابات وأصوات الألعاب بيتحمّلوا لوحدهم (`deferred`)، والملفات الكبيرة من Cloudflare ولو فشلت من Firebase، وروابط المندوب والبوابات بتعدّي على `sharePreview`. أهم الممنوعات:

* ممنوع import عادي لأي شاشة أدمن أو بوابة من كود المندوب بيوصله (TAG-250).
* ما ترجعش لـ `usePathUrlStrategy()` (TAG-178).
* `media-src 'self' data:` لازم تفضل في الـ CSP، ودومين ملفات جديد يتضاف في الـ bootstrap والـ CSP والـ Worker مع بعض، وHTTP/3 يفضل مقفول على `sw-point.com`.
* جرّب أي تعديل في `web/index.html` على `/c/<slug>` مش `/` بس، والـ tags اللي بتتغير حسب الحملة والـ manifest يفضلوا جوه بلوك `share-meta`.
* `/join` و`/account` من غير Flutter: لازم `initializeAuth` مش `getAuth`، والـ functions تتنشر قبل الـ Hosting.

---

## 5. نموذج البيانات المختصر

**اقرا `docs/03-data-model.md` الأول** قبل أي تعديل في مجموعة أو في الـ rules: فيه كل مجموعة ومين بيكتبها وحقول الحملة والفاتورة.

* **الشركة والكتالوج:** `companies`، `company_products` (ومعاه `company_products_meta`، `company_catalog_packed`، `company_product_spellings`)، `company_gifts`، `gift_stock_movements`، `public_company_slugs`.
* **الفروع:** `retail_chains`، `branches`.
* **الحملة:** `events/{id}` وتحتها `content/`، `products/`، `stock_used/`، `rep_view/`؛ و`event_drafts`، و`campaign_stock_settlements`.
* **الفاتورة:** `receipts_transactions/{id}` (ID ثابت `rcpt_{campaignId}_{receiptNo}`) وتحتها `pending_photos/`؛ و`receipt_claim_locks`، `receipt_scan_results`، `receipt_scans`، `receipt_inbox`، والملخص `daily_campaign_branch_sales`.
* **الأبلكيشن:** `rep_app_config`، `rep_branch_access`، `rep_device_links`.
* **الدخول:** `admins`، `portal_credentials`، `portal_secrets`، `portal_people`، `rules_switches/ep_lock`.
* **الإعدادات والـ AI:** `system_settings` (كل المفاتيح)، `ai_brain_directives`، `discovered_products_inbox`، `chain_products_catalog`، `privacy_cleanup`.
* **WhatsApp:** `whatsapp_*`، `marketing_contacts`، `company_supervisors`.

**الحملة `EventModel`:** `isActive` والـ 3 مفاتيح (`isPromoterActive`، `isAgencyActive`، `isManagerActive`)، `promotionalRules`، `gameType` (`wheel` | `scratch` | `directGift` | `chooseGift`)، `allocatedPrizes`، `branchIds`/`branchNames`/`isAllBranches`، `spendLadderMode` (`exclusive` | `consuming`). **الفاتورة:** `status` (`accepted` | `rejected`)، `target_company_total` (منتجات الحملة بس)، `extracted_products` (سعر الوحدة)، وحقول الصرف (`game_played`، `prize_won`، `claimed_gifts`) السيرفر بس بيكتبها.

* رصيد الفرع بتاعه بس (TAG-152): في حملة فيها صفوف فروع، الفرع اللي مالوش صف = مفيش رصيد، والصف العام ما بيغطيهوش. والفرع بيتعرف بالـ `branchId` (TAG-156)، وعمر الاسم ما يتطابق بجزء منه.
* الباقي الحقيقي = `remainingQuantity` − المستنّي في `stock_used` (TAG-218، TAG-266): السيرفر بـ `readUsed`/`takeUsedOff`/`clearUsed` في نفس الـ transaction، والشاشات بـ `PendingStock.apply` للعرض بس.
* أي حقل جديد في محرر الحملة: الـ functions تتنشر قبل الـ Hosting. وأي حقل جديد فيه اسم أو رقم أو صورة العميل يتضاف في `PERSONAL_FIELDS` (TAG-366).

---

## 6. الـ flows الأساسية

### 6.1 دورة حياة الحملة

1. الأدمن يسجّل الشركة ومنتجاتها (الكتالوج) وهداياها (كتالوج الهدايا) والسلسلة وفروعها.
2. «إنشاء حملة» (`CreateEventScreen`): البيانات، الفترة، اللعبة، السلسلة والفروع، توزيع الهدايا على الفروع، قواعد العرض والبرومبت، واجهة العميل. ممكن يحفظ مسودة أو «جرّب على فاتورة» (`dryRunCampaignEligibility`، من غير كتابة).
3. الحفظ: ملخص مراجعة (`CampaignActivationSummaryDialog`) ← رفع اللوجو ← حفظ `events/{id}` + `content/` ← **تأكيد من السيرفر** (N-01: «تحقق» بيقرا من السيرفر مش الكاش) ← حفظ يوزر الوكالة الخاص ← مسح المسودة ← مزامنة أرصدة الهدايا ← دايالوج الروابط والـ QR.
4. التشغيل: الروابط الثلاثة (المندوب `/c/<slug>`، العمليات `/ops/<slug>`، البراند `/portal/<slug>`) من كارت الحملة في اللوحة.
5. الإيقاف: يدوي (`isActive` أو بوابة معيّنة)، أو تلقائي بعد يوم النهاية.

### 6.2 الفاتورة: من التصوير للصرف

التفاصيل خطوة بخطوة في `docs/04-receipt-and-claim-flow.md`. الملخص:

`ClientReceiptUploadScreen._submitAndValidateReceiptImpl` ← (session) استعادة جلسة المندوب ونافذة التاريخ ← تجهيز الصور (معايرة الحراري + تصغير، ممكن أكتر من جزء) ← (lookup) كتالوج الباركود وتوقيعات الفروع ومحتوى الحملة ← (ai) `AiReceiptService.analyzeReceiptImage` ← `GeminiCloudModel` ← `geminiGenerate` ← `PromotionalRuleMatcher.matchAllWithMultipliers` ← (dupCheck) `checkReceiptDuplicate` ← (storage) رفع الصورة ← (save) حفظ المستند ← تحديد الفرع ← اللعبة ← `decrementCampaignPrize` (السيرفر يعيد الأهلية ويخصم في transaction).

**أسباب الرفض** (بتظهر للمندوب في `ReceiptIssueDialog` بصياغة مفهومة مش نص تقني): صورة مش واضحة، خط يد، تلاعب، سكرين شوت، مش فاتورة POS حرارية، فرع أو سلسلة مش في الحملة، تاريخ برّه الفترة، قواعد العرض ما اتحققتش، مكررة، أو مصروفة قبل كده.

**اقرا الأول حسب اللي هتلمسه:** خطوات الفحص والحفظ وصورة الفاتورة وإثبات الجهاز والفحص على السيرفر: `docs/04-receipt-and-claim-flow.md`. الباركود واسم الصنف وقواعد `AIR-91` وطالع: `docs/14-item-matching.md`. التكرار ونفس الورقة برقمين والاستكمال وإعادة الحساب: `docs/15-duplicate-and-resume.md`. أهم الممنوعات:

* بعد أي تعديل في `lib/core/scan/` أو القواعد أو التكميل أو نص القراية أو `known_brands`: شغّل `tool/scan_server/build.sh` وسجّل الناتج، وإلا الـ CI بيقف. وجرّب القاعدة على فواتير قديمة بـ `tool/scan_server/replay.js`.
* الصنف ما بيتحسبش غير لو أكيد: المقاس المطبوع ما بيتتجاهلش، والتكميل بيقف لو المرشحين في قواعد مختلفة، والباركود المطبوع السليم ما بيتغيّرش. أي تغيير في `CatalogBarcodeFill` أو التخمين يتعمل في Dart وNode مع بعض.
* أول اسم للباركود في قايمة القاعدة هو الاسم الصح، وأي كتابة تانية بعده.
* أي كود بيقرا قواعد الحملة وبيحسب يعدّي من `hydrateEventProductSets` أو `withCompanySpellings`.
* أي كود بيدوّر على فاتورة بالـ id الثابت يعدّي من `resolvePaperDoc`، و`duplicate_receipt` عمره ما يتحط في `claimStateMessages`، وما ترجعش ربط ورقتين بالماكينة من غير وقت الطباعة.
* أي لعبة بأكتر من فرصة تبدأ من `wonPrizes`. وكود بيكتب `extracted_products` على فاتورة موجودة يمسح `server_scan_id` أو يكتب `rechecked_at`.
* صورة الفاتورة عمرها ما تتكتب جوه المستند، وأي عرض أو تحميل ليها من `PendingReceiptPhotos.resolve`.
* شغل جديد في صفحة المندوب بيضيع مع التحديث يدخل في `_hasNoReceiptWork` أو جوه `UpdatePromptGuard`.
* الـ rules والـ functions تتنشر قبل الـ Hosting.

**Near miss (2.0.171):** لو السبب الوحيد هو الإنفاق والفرق أقل من 10% من أقرب حد، بيطلب إعادة تصوير بدل الرفض النهائي (ولسه بيتسجّل rejected مع `near_miss`).

**اختيار اللعبة:** `directGift` ← `DirectGiftClaimScreen`؛ `chooseGift` أو حملة `consuming` ← `ChooseGiftScreen`؛ `scratch` (أو إجمالي ≥ 500 لو مفيش نوع) ← `ScratchCardScreen`؛ غير كده ← `SpinTheWheelScreen`. لو الفاتورة تنفع لأكتر من حملة للشركة ← `UnifiedMultiCampaignClaimScreen`.
### 6.3 تحديد الفرع

`SmartBranchMatcherService` + `canonical_branch_resolver` + `store_code_branch_resolver` (كود الفرع من رقم الفاتورة) + `BranchSignatureAiService`. ممنوع تخمين «أول فرع». في الفلاتر والتقارير: فروع الحملة المعتمدة بس (`event.branchNames`)، ومقارنة بالمساواة على `canonical_branch` (AGENTS.md #8).

### 6.4 WhatsApp (WAHA)

* الإعدادات لكل شركة في `companies/{slug}.whatsappGatewayConfig`. العميل بيكلّم `<origin>/waha/**` ← `wahaProxy` (ID token + App Check + origin allowlist). مفتاح WAHA عمره ما بيوصل للعميل.
* إشعار الفائز: `sendWinnerWhatsApp` لو `enableWhatsAppWinnerNotification`.
* الوارد: `wahaWebhook` (HMAC بـ `WAHA_WEBHOOK_SECRET`) بيستقبل صورة فاتورة ويحللها بنفس `verifyReceiptImage` ويصرف. ربط الأرقام بالحملات في `whatsapp_sender_links` (`manageWhatsappSenderLink`). **TAG-166:** الفاتورة الواردة بتتحفظ بـ `receipt_date` و`branch_id` لما يكونوا أكيدين (`receiptBranchId`، عمره ما بيخمّن أول فرع)، فتاريخ برّه الحملة والتكرار بيترفضوا برد للعميل (قوالب `dateOutside` و`duplicate`) من غير خصم، والتكرار اللي مش أكيد بيستنى مراجعة.
* في dev: `WAHA_API_KEY` لازم يفضل dummy، وما تستخدمش جلسة WhatsApp الإنتاج أبدًا (هتبعت لعملاء حقيقيين).

---

## 7. مراجعة صفحة صفحة

صفحة صفحة في سطر، والتفاصيل في الملف المكتوب جنب كل قسم. اقراه قبل ما تلمس الشاشة.

### 7.1 الدخول: `docs/18-portal.md`

* `AuthScreen`: دخول الأدمن بإيميل وباسورد، والصلاحية من الـ claim `role`.
* `PortalAuthGuard` + `PartnerPortalLoginScreen`: دخول البوابات. الباسورد hash على السيرفر بس (`portal_secrets`، TAG-70)، والباسورد الجديد بيظهر مرة واحدة.

### 7.2 بوابة المندوب (عامة، Anonymous): `docs/16-rep-page-and-games.md`

* `ClientReceiptUploadScreen`: `/c/<slug>` أو `/e/<eventId>`، التصوير والفحص والبعت.
* `CampaignBriefDialog` (الدليل)، `CampaignGiftBalanceDialog` (الرصيد والمنصرف)، `PromoterInvoicesDialog` (سجل الفواتير).
* `ReceiptIssueDialog`: مكان واحد لكل أسباب الرفض والأخطاء.
* `UnifiedMultiCampaignClaimScreen`: فاتورة واحدة تستحق من أكتر من حملة.

ممنوع تقلل مقاس أو جودة صورة الفاتورة (شرط محمد، TAG-124)، وممنوع قراية `receipts_transactions` من شاشة الرصيد (`branchGiftSpend` بس، TAG-220)، وعمر الفشل ما يتعرض صفر.

### 7.3 الألعاب وصرف الهدايا: `docs/16-rep-page-and-games.md`

* `DirectGiftClaimScreen` (هدية فورية)، `ChooseGiftScreen` (يختار)، `ScratchCardScreen` (كشط)، `SpinTheWheelScreen` (عجلة)، `WinnerCelebrationDialog` (الفوز)، `GameTypesScreen` (ديمو في لوحة الأدمن).

الصرف كله من `CompanyGiftsService.decrementCampaignPrize`. هدية العجلة السيرفر بس بيختارها، من هدايا شريحة الفاتورة اللي ليها رصيد في الفرع (TAG-154، TAG-183)، وكل لفة بتبعت `spinIndex`. ما تعملش مهلة وإعادة لأي لعبة نداها من غير `spinIndex`، لأنها ممكن تصرف مرتين (TAG-217). و`animateFirst: false` والـ `GlobalKey` بتاع العجلة يفضلوا.

### 7.4 لوحة الأدمن (`AdminDashboardScreen`): `docs/17-admin-screens.md`

قائمة جانبية (موبايل: 4 أزرار + «المزيد»). التبويبات بالترتيب (`_buildMainViewForIndex`):

| # | التبويب | الشاشة |
|---|---|---|
| 0 | إدارة الحملات | كروت الحملات (مدمج في اللوحة) |
| 1 | التحليلات | `CampaignReportsScreen` |
| 2 | دليل الشركات | `CompanyCatalogScreen` |
| 3 | السلاسل والفروع | `RetailChainsScreen` |
| 4 | ذكاء المنتجات | `ChainProductsIntelligenceScreen` |
| 5 | تدقيق الفواتير | `InvoicesLogScreen` |
| 6 | هدايا الشركات | `CompanyGiftsScreen` |
| 7 | أنواع الألعاب | `GameTypesScreen` |
| 8 | سرعة الـ AI | `AiSpeedBenchmarkScreen` |
| 9 | عقل الـ AI | `AiBrainRulesScreen` |
| 10 | اكتشاف المنتجات | `AiProductDiscoveryScreen` (عليه عداد المنتظر) |
| 11 | تسويق WhatsApp | `CompanyCustomersMarketingScreen(isEmbedded: true)` |
| 12 | «المستخدمين» (`super_admin` بس، بيظهر جنب السلاسل، TAG-321) | `UsersScreen` |

ترتيب القايمة من `_railTabs`، ورقم التبويب مش هو مكانه في القايمة.

إنشاء وتعديل الحملة في `CreateEventScreen`، والحفظ من `saveCampaignEdit`. أهم الممنوعات:

* تعديل الحملة ما بيكتبش أي رصيد (TAG-155)؛ الأرصدة من `BranchStockBalancesScreen` بس.
* الحفظ مقفول لحد ما منتجات وبرومبت الحملة يتحملوا، وإلا هيتمسحوا (TAG-62، TAG-101).
* مسح الفاتورة من `deleteReceipt` بس (TAG-233)، ومسح أو تعديل هدية من `deleteCompanyGift` و`updateCompanyGift` بس (TAG-268).
* رقم أو فلتر جديد في تدقيق الفواتير يتحسب من الملخص اليومي أو يتضاف في `_needsWholeList` (TAG-264).
* ناحية الأدمن كلها جوه `AdminTheme` (TAG-331).

### 7.5 بوابة الشركة (`CompanyManagerPortalScreen`): `docs/18-portal.md`

**وضع البراند (`/portal/`)**: 0 التحليلات (`CampaignReportsScreen`) · 1 مقارنة الحملات (`CampaignsComparisonAnalyticsScreen`) · 2 الفواتير (`InvoicesLogScreen`) · 3 المبيعات اليومية (`DailyBranchSalesScreen`) · 4 أرصدة الفروع (`BranchStockBalancesScreen`، read-only) · 5 الفواتشر (`CompanyVouchersReportScreen`) · 6 محاكاة المندوب (نسخة حية من شاشة الرفع) · 7 مخزون الهدايا (`CompanyPrizesStockReportScreen`، read-only، TAG-79). **TAG-340:** اسم اللي عمل حركة المخزون بيتعرض وبيتبحث بيه من `AppStrings.movementActor` بس، فالإيميل عمره ما يظهر.

**وضع العمليات (`/ops/`, `/ep/`)**: 0 الفواتير · 1 أرصدة الفروع (قابلة للتعديل) · 2 الفواتشر · 3 المبيعات اليومية · 4 مخزون الهدايا (read-only، TAG-79؛ في `/ep/` مقفول على الحملة ومن غير سجل الحركات).

* أي شاشة جديدة في البوابة: `LiveQueries` مش `.snapshots()` مباشرة (TAG-194)، و`PortalBranchFilter` على الحملات والفواتير والتصدير (TAG-193)، و`LivePace` (TAG-261)، والهدايا من `ReceiptGift.fromMap` بس (TAG-199).
* حفظ الأرصدة بيبعت الخانات اللي اتغيرت بس (`edits`، TAG-216)، ومقفول طول ما الأرقام مش مؤكدة من السيرفر.
* أي دالة سيرفر بتقرا فواتير كتير تحدد الحقول بـ `select(...)` (TAG-215).

### 7.6 شاشات موجودة ومش متوصلة بالواجهة

`ValidationScreen` القديمة اتشالت (TAG-80)، و`CompanyPrizesStockReportScreen` بقت تبويب «مخزون الهدايا» في بوابة الشركة (TAG-79، شوف 7.5).

* **`MysteryBoxScreen`** — ديمو بس (شوف 7.3).

قبل ما تعدّل في أي واحدة من دول، اسأل الأول هل المطلوب نوصّلها ولا نشيلها.

---

## 8. Cloud Functions (`functions/`)

55 دالة منشورة. التفاصيل في `docs/05-cloud-functions.md`. كل الـ callables عليها `enforceAppCheck: true`، `us-central1`، 256MiB، واللي بتحسب باسورد 512MiB (TAG-354). **اقرا `docs/05-cloud-functions.md` الأول** قبل أي تعديل في دالة.

* **الفاتورة والصرف:** `geminiGenerate`، `analyzeReceipt`، `scanReceipt`، `checkReceiptDuplicate`، `replaceReceipt`، `recountReceipt`، `logReceiptSaveFailure`، `decrementCampaignPrize`، `dryRunCampaignEligibility`، `deleteReceipt`، `findAcceptedCopy`، `resolveReceiptProductSets`، `resolveReceiptCatalog`.
* **الفرع والأرصدة والهدايا:** `listBranchReceipts`، `branchGiftSpend`، `updateBranchAllocations`، `updateCompanyGift`، `deleteCompanyGift`، `listCampaignBranches`.
* **الحملة والكتالوج:** `saveCampaignEdit`، `saveCampaignProductSet`، `companySpellings`.
* **الدخول والأشخاص:** `setUserRole`، `partnerPortalInfo`، `partnerPortalLogin`، `setPortalCredentials`، `portalInvite`، `portalApprovals`، `portalJoin`، `portalSession`، `marketingView`، `repSignInDirectory`، `repAccess`، `setRepBranchCode`.
* **WhatsApp:** `sendWinnerWhatsApp`، `updateWhatsappWebhookConfig`، `manageWhatsappSenderLink`، `wahaProxy`، `wahaWebhook`.
* **صفحات ولوج (HTTP):** `sharePreview`، `logBootTime`.
* **Triggers:** `onCompanyProductWritten`، `onEventWrittenPublicSlugs`، `onEventWrittenBranchStockAlerts`، `onReceiptPhotoPending`، `onStockUsedWritten`، `onReceiptCreatedScanCompare`، `onReceiptWrittenDailySummary`، `onEventWrittenDailySummary`.
* **مواعيد:** `autoCloseExpiredCampaigns`، `sweepPendingReceiptPhotos`، `cleanupReceiptInbox`، `cleanupCustomerData`، `sweepWaitingStock`، `checkDailySummaries`.
* `security_functions.js` بيتدمج في `index.js` بـ `Object.assign` (وفيه كمان export عادي `applyCampaignPrizeClaim` للاختبارات، مش trigger).
* `env_config.js`: بيفرّق prod/dev من project id أو `TASHIL_ENV`. `functions/.env.tashil-gift-dev` فيه قيم dev غير السرية (`TASHIL_ENV`, `PUBLIC_SITE_ORIGIN`). الإنتاج مالوش ملف env عمدًا.

---

## 9. قواعد الأعمال اللي لازم تفضل صح (invariants)

1. **السيرفر هو المرجع** في الأهلية والمخزون. حسابات العميل للعرض بس. منطق الأهلية متكرر في `PromotionalRuleMatcher` (Dart) و`campaign_eligibility.js` (Node)؛ أي تغيير لازم يتعمل في الاتنين، وإلا العميل يشوف «كسبت» والسيرفر يرفض (TAG-67، TAG-69). الاتنين بيتختبروا على نفس الحالات في `test/fixtures/eligibility_parity.json` (TAG-72)؛ أي حالة جديدة تتضاف هناك.
2. **لا هدية بديلة:** لو الحملة ليها قواعد ومفيش قاعدة اتحققت، الفاتورة بتترفض بسبب واضح (AGENTS.md #10).
3. **`linkedGifts` نهائية:** ممنوع تتضرب تاني في عدد الفرص (AGENTS.md #6).
4. **سعر الوحدة** = صافي السطر ÷ الكمية، و`originalPrice` = الإجمالي ÷ الكمية (AGENTS.md #4).
5. **الحد الأدنى للإنفاق** بيتحسب على منتجات الحملة بس، مش إجمالي الفاتورة ولا براندات تانية لنفس الشركة (TAG-67).
6. **الـ AI** بـ `temperature: 0`، وفاتورة مش واضحة ← `isValid=false` بدل التخمين.
7. **الفروع:** فروع الحملة المعتمدة بس، مساواة على `canonical_branch`، شيل المحافظة بين القوسين قبل المقارنة، وممنوع فرعين في نفس المدينة يتجمّعوا (AGENTS.md #8).
8. **صرف واحد لكل فاتورة** (claim ledger على السيرفر). الـ ID الثابت `rcpt_{campaignId}_{receiptNo}` بيمنع التكرار.
9. **التواريخ** أيام كاملة بتوقيت القاهرة (`receipt_date_window.dart`).
10. **الأداء:** streams برّه `build()`، فلترة على السيرفر (`where('companySlug', ...)`)، كاش للمقاييس، وأي query مركّب ليه index في `firestore.indexes.json` (AGENTS.md #9).
11. **التصميم:** M3، اتجاه RTL/LTR طبيعي (القائمة يمين في العربي)، spacing مضاعفات 8، `M3ActionMenu` بدل `PopupMenuButton` (AGENTS.md #7، #12–#14). نظام الديزاين M3 الكامل (m3-kit، TAG-104) موجود في `lib/core/design/` جنب الثيم الحالي `lib/core/theme/` ومش بدله لسه، وقواعده في `docs/design-system.md` والفهرس المرقّم في `docs/m3-catalog.md`، والـ playground entrypoint لوحده: `fvm flutter run -t lib/main_playground.dart`. نسخة الـ kit هنا متظبطة على Flutter 3.44.5 (الـ loading indicator بيستعمل `StarBorder` بدل `MaterialShapes` لحد ما نطلع Flutter ≥ 3.47).
12. **حجم مستند الحملة:** المنتجات والبرومبت الكبار في `events/{id}/content/` (حد 1MB للمستند). الـ rules بتاعة الفاتورة الـ anonymous صغيرة عمدًا عشان حد الـ 1000 expression.

---

## 10. التشغيل والاختبار والنشر

```bash
git checkout dev
fvm flutter pub get                   # Flutter 3.44.5 من .fvmrc
(cd functions && npm ci)              # Node 22

# تشغيل على dev (الأأمن مع بيانات وهمية)
fvm flutter run -d chrome --dart-define=APP_ENV=dev

# أو على الـ emulators
npx -y firebase-tools@15.37.0 emulators:start --project demo-tashil-branch --only auth,firestore
node tool/seed_branch_identity_emulator.mjs
fvm flutter run -d web-server --web-port 7357 --dart-define=FIREBASE_EMULATOR=true

# الاختبارات
fvm flutter analyze                               # baseline في tool/ci/analyze_baseline.txt
bash tool/ci/flutter_test.sh blocking             # كل الاختبارات ماعدا المعروف فشلها
bash tool/ci/flutter_test.sh known                # tool/ci/known_failing_tests.txt (مش بيوقّف الـ CI)
(cd functions && npm test)                        # unit tests للـ functions
(cd functions && npm run test:emulator)
(cd rules-tests && npm test)
python3 tool/ci/check_version.py
```

**تحذير:** `flutter run` من غير `APP_ENV=dev` بيشتغل على **الإنتاج** (`tashil-gift`).

**الفروع والنشر:**

```
feature branch ──PR──► dev ──(version PR)──► release PR ──► main ──► deploy-production (موافقة environment)
```

| Workflow | الحدث | النتيجة |
|---|---|---|
| `checks.yml` | بيتنادى من الباقي | فحص الإصدار، analyze، اختبارات Flutter وfunctions، build web |
| `dev-preview.yml` | PR أو push على `dev` | معاينة Hosting (`pr-N`، أو الموقع على `tashil-gift-dev`) |
| `dev-preview-cleanup.yml` | قفل أو دمج PR على `dev` | يمسح channel الـ `pr-N` من `tashil-gift-dev` بس (حد الـ site 50 preview channel، TAG-142) |
| `android-build.yml` | PR أو push على `dev` فيه تغيير في ملفات أندرويد أو المكتبات | TAG-246: بيبني أبلكيشن dev ويفحصه بـ `tool/ci/check_android_apk.py`: أي صلاحية جديدة أو HTTP = فشل. وبيشغّل تصغير كود الـ release (R8، TAG-399؛ شوف `docs/DEV_ENVIRONMENT.md`). من غير رفع ولا نشر ولا مفتاح توقيع |
| `ios-build.yml` | PR أو push على `dev` فيه تغيير في ملفات iOS أو المكتبات | TAG-349: نفس الفكرة لنسخة iPhone dev على macOS، من غير توقيع ولا رفع: bundle id وأقل نسخة والصلاحيات ومفيش كود ميكروفون ولا موقع ولا Patrol |
| `dev-deploy.yml` | يدوي | نشر ref معيّن على `tashil-gift-dev` |
| `deploy-dev-backend.yml` | يدوي | functions وrules وindexes على dev |
| `deploy-production.yml` | push على `main` أو يدوي (rollback بـ `ref` و`allow_older_version`) | hosting + functions + firestore:rules على `tashil-gift` |
| `deploy-prod-indexes.yml` | يدوي بس | مقارنة indexes الإنتاج بالملف، ونشرها بعد موافقة `production` (TAG-76) |

* الـ indexes ما بتتنشرش أوتوماتيك على الإنتاج. بتتنشر يدوي بـ `deploy-prod-indexes.yml` (TAG-76): الـ jobs الاتنين ورا موافقة environment `production`؛ `mode=diff` بيقارن بس، و`mode=deploy` بينشر من commit موجود على `main` بس، ومن غير `--force` (عمره ما بيمسح index).
* **صلاحيات IAM للنشر (TAG-103):** راجع `docs/08-ci-cd-and-release.md` قبل أي مشروع جديد أو trigger جديد.
* بيانات dev الوهمية: `tool/seed_dev.js` (أو push على `dev` فيه `[seed]` في **عنوان** الـ commit؛ ما بيغيّرش أي باسورد موجود). باسورد `dev-admin@example.com` ثابت = GitHub secret `DEV_ADMIN_PASSWORD` (كل نشر على `dev` بيرجّعه ليه، `tool/dev/pin_dev_admin_password.js`). ما تغيّرش باسوردات dev من غير ما تسأل محمد. التفاصيل في `docs/DEV_ENVIRONMENT.md`.
* بعد أي نشر مصرّح بيه اذكر: الإصدار (`v2.0.X (Build #N)`)، و https://console.firebase.google.com/project/tashil-gift/overview ، و https://tashil-gift.web.app (AGENTS.md #3).

---

## 11. الأسرار والإعدادات (أسماء بس، ما تكتبش قيم أبدًا)

| الاسم | فين | لإيه |
|---|---|---|
| `GEMINI_API_KEY` | Secret Manager (لكل مشروع) | Gemini |
| `WAHA_API_KEY` | Secret Manager | WAHA (dummy في dev) |
| `WAHA_WEBHOOK_SECRET` | Secret Manager | HMAC للـ webhook |
| `REP_CODE_SECRET` | Secret Manager | HMAC لأكواد الفروع (TAG-270) وتشفيرها (TAG-379). لازم يكون موجود على المشروع **قبل** نشر الـ functions، وإلا النشر بيفشل. تغييره بيوقف كل الأكواد |
| `WAHA_BACKEND_URL` | env (افتراضي `https://waha.sw-point.com`) | عنوان WAHA |
| `TASHIL_ENV`, `PUBLIC_SITE_ORIGIN` | `functions/.env.tashil-gift-dev` | قيم dev غير سرية |
| `PORTAL_INVITE_ORIGIN` | `functions/.env.<project>` (اختياري) | دومين لينكات الدعوة (TAG-319)، ومن غيره `PUBLIC_SITE_ORIGIN` |
| `FIREBASE_SERVICE_ACCOUNT_TASHIL_GIFT` | GitHub secret | نشر الإنتاج |
| `FIREBASE_SERVICE_ACCOUNT_TASHIL_GIFT_DEV` | GitHub secret | نشر dev |
| `DEV_AUTO_DEPLOY_BACKEND` | GitHub variable | سلوك dev (`DISABLE_PROD_PREVIEW_FALLBACK` مابقاش مستخدم من TAG-27 وينفع يتمسح) |
| `--dart-define=APP_ENV=dev` | build flag | يبني على `tashil-gift-dev` (أي قيمة غلط بترمي error) |
| `--dart-define=FIREBASE_EMULATOR=true` (+ `FIREBASE_EMULATOR_HOST`) | build flag | الـ emulators |

`lib/firebase_options*.dart` فيها web config عام (مش سر).

---

## 12. النواقص المعروفة

في `docs/10-tech-debt-and-gaps.md`، ومنها ملاحظات مراجعة 2026-11-26.

---

## 13. فين تلاقي إيه بسرعة

| عايز تعدّل | ابدأ من |
|---|---|
| قراية الفاتورة / البرومبت | `lib/core/scan/receipt_instructions.dart` (النص) و`receipt_reading.dart` (تنضيف الرد)، والنداء نفسه في `lib/core/services/ai_receipt_service.dart` (+ directive جديد، وبعدها `tool/scan_server/build.sh`) |
| قواعد العرض والفرص (عميل) | `PromotionalRuleMatcher` في `lib/core/scan/promotional_rule_matcher.dart` (بعد أي تعديل: `tool/scan_server/build.sh`) |
| الأهلية والصرف (سيرفر) | `functions/campaign_eligibility.js`, `functions/security_functions.js`, `*_spend_ladder.js` |
| مسار رفع الفاتورة | `client_receipt_upload_screen.dart` (`_submitAndValidateReceiptImpl`) |
| تحديد الفرع | `core/services/smart_branch_matcher_service.dart`, `core/utils/*branch*_resolver.dart` |
| موديل الحملة | `features/admin/domain/event_model.dart` |
| حفظ الحملة | `create_event_screen.dart` (`_saveEvent`), `features/admin/domain/campaign_edit_save.dart` |
| المخزون والصرف (عميل) | `core/services/company_gifts_service.dart` |
| دخول البوابات | `core/services/partner_portal_auth_service.dart`, `functions/partner_portal.js` |
| WhatsApp | `features/company_portal/domain/whatsapp_*`, `functions/waha_webhook.js`, `functions/winner_whatsapp.js` |
| الصلاحيات | `firestore.rules`, `storage.rules` (+ `rules-tests/`) |
| الـ routing | `lib/main.dart` (`_buildRouteForUri`) |
| النصوص | `lib/core/localization/app_strings.dart` |
| الموديلات | `lib/core/constants/ai_models.dart`, `functions/ai_models.js` |

### هتلمس كذا؟ اقرا الملف ده الأول (إلزامي)

| هتلمس | اقرا الأول |
|---|---|
| مجموعة Firestore، حقل في الحملة أو الفاتورة، الـ rules | `docs/03-data-model.md` |
| الفحص، الحفظ، صورة الفاتورة، إثبات الجهاز، الفحص على السيرفر | `docs/04-receipt-and-claim-flow.md` |
| أي Cloud Function، أو الملخص اليومي | `docs/05-cloud-functions.md` |
| الـ CI، النشر، الـ rollback، صلاحيات IAM | `docs/08-ci-cd-and-release.md` و`docs/DEV_ENVIRONMENT.md` |
| أبلكيشن المناديب (أندرويد أو iPhone) | `docs/12-rep-app.md` |
| فتح الموقع، `index.html`، `firebase.json`، `sharePreview`، `/join`، `/account` | `docs/13-web-boot-and-links.md` |
| مطابقة الأصناف، الباركود، الكتالوج، قواعد `AIR` | `docs/14-item-matching.md` |
| التكرار، رقم الفاتورة، الاستكمال، إعادة الحساب | `docs/15-duplicate-and-resume.md` |
| صفحة المندوب، الألعاب | `docs/16-rep-page-and-games.md` |
| شاشات الأدمن، محرر الحملة، تدقيق الفواتير، التقارير | `docs/17-admin-screens.md` |
| بوابات الشركات، الدخول، حسابات الأشخاص، التسويق، الأرصدة | `docs/18-portal.md` |
| التصميم | `docs/design-system.md` و`docs/m3-catalog.md` |
