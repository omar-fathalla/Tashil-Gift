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
6. أي heuristic جديد للـ AI (قراية فواتير، POS quirk، معادلة سعر) لازم يتسجّل directive جديد `AIR-NN` في `lib/features/admin/domain/ai_directives_seed_data.dart` (آخر رقم حاليًا `AIR-110`).
7. أي PR بيغيّر سلوك موصوف هنا أو في `docs/` يحدّث الملف ده في نفس الـ PR.
8. المستخدم (محمد) بيكتب عامية مصرية. رد عليه بالعربي.

> **مفتاح Gemini (AGENTS.md #5، اتصحّحت في TAG-75):** مفيش أي مفتاح في العميل، وكل طلبات Gemini بتعدي على الـ callable `geminiGenerate` والمفتاح في Secret Manager. ما ترجعش مفتاح للعميل أبدًا.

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
| المنصة | Flutter **Web** (فيه `android/` و`ios/` لكن مش بيتبنوا في الـ CI) |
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

* **يوزر الحملة الخاص (TAG-135):** شاشات `/ep/` بتعمل كل الـ queries بفلتر الحملة على السيرفر (`PortalScope` في `features/company_portal/domain/portal_scope.dart`: `events` بالـ `documentId` والباقي بـ `campaignId`)، لأن الـ rules بترفض أي query ممكن يرجّع حملة تانية لما المفتاح `rules_switches/ep_lock` يكون شغال. أي query جديد في البوابة لازم يعدّي من `PortalScope`. ولأن `/ep/<eventId>` مفيهوش slug في الرابط، الشاشة بتاخد الشركة من جلسة البوابة (`PortalScope.portalEvents`)، وجلسة بوابة من غير slug بتاخد خطأ بدل query من غير فلتر؛ الأدمن بس بيقرا `events` من غير فلتر (TAG-146). **TAG-260:** أي استعلام فواتير في شاشات البوابة لازم من `PortalScope.receipts` (الشركة ثم الحملة)، لأن Firestore بيشارك التحميل بين الاستعلامات المتطابقة بس، والترتيب جزء منها. وتبويبات البوابة ما بتتفتحش قبل ما حملات الشركة توصل (أو 10 ثواني من غير رد)، وإلا أول تبويب بيطلب كل فواتير الشركة ويرميها. وفي «الفواتير» اليوم بيدخل في مفتاح الاستعلام بس لو هو جزء من الاستعلام نفسه (السوبر أدمن).
* الـ claims بتتحط بـ `setUserRole` (super_admin بس) لحسابات الإيميل، وبـ `partnerPortalLogin` لحسابات البوابة (uid شكله `portal_<hash>`، وفيه `credVersion`؛ تغيير الباسورد بيزوّد الـ version فيطرد الجلسات القديمة).
* البوابات بتشتغل على Firebase app منفصل اسمه `partner-portal` (`lib/core/services/firebase_scope.dart`)، عشان دخول البوابة في تاب ما يمسحش جلسة المندوب الـ anonymous في تاب تاني. في أي كود بيتنادى من البوابة استخدم `scopedFirestore()` / `scopedFunctions()` / الـ providers، مش `FirebaseFirestore.instance`.
* الجلسة الـ anonymous بتتعمل بس على الروابط العامة (`routeNeedsAnonymousSession`)، مش في زيارات الأدمن.
* **لينك المندوب بيفتح قبل ما الدخول يخلص (TAG-252):** على روابط المندوب بس (`routeOpensBeforeAnonymousSession`) `main()` بيبدأ الدخول الـ anonymous ويكمّل لـ `runApp` من غير ما يستناه (كان بيستنى لحد 8 ثواني)، والصفحة بتعرض التحميل وما بتقراش حاجة من Firestore قبل ما الجلسة تخلص (`_ensureSessionForLoad`). البوابات لسه بتستنى. أي دخول anonymous على روابط المندوب لازم يعدّي من `signInAnonymouslyOnce` (`rep_session_guard.dart`): اللي ييجي والدخول شغال بينضم ليه، لأن دخول تاني بيعمل uid جديد والفواتير بتبقى على القديم.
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
`create_event_screen.dart` ~10.2k سطر، `invoices_log_screen.dart` ~8.5k، `ai_receipt_service.dart` ~6.3k، `company_prizes_stock_report_screen.dart` ~5.8k، `campaigns_comparison_analytics_screen.dart` ~5.2k، `company_customers_marketing_screen.dart` ~5k، `client_receipt_upload_screen.dart` ~4.3k، `company_catalog_screen.dart` ~4.1k.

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
| `EmulatorFixtureGiftClaimScreen.route`, `EmulatorMissingLedgerProbeScreen.route` | شاشات اختبار للـ emulator بس |

**أبلكيشن المناديب (TAG-239، أندرويد على dev بس لحد دلوقتي):** نقطة تشغيل لوحدها `lib/main_rep.dart` فيها شاشات المندوب بس؛ ما تعملش import منها لشاشة أدمن أو بوابة (`test/tag239_rep_app_test.dart` بيفشل). `RepHomePage` بيفتح الدخول بكود الفرع (TAG-270، تحت). `RepStartScreen` (كود الشركة أو لينك المندوب) بقى في نسخة dev بس (`allowLink`)، والقراية كلها في `parseRepEntry` (`features/client_portal/domain/rep_entry.dart`، والمواقع المقبولة لكل بيئة في `kRepLinkHosts`). الاختيار بيتحفظ على الموبايل (`RepEntryStore`) بعد ما الحملة تفتح صح بس. شاشة المندوب نفسها مشتركة مع الويب، واللي بيزيد في الأبلكيشن بس (زرار «تغيير الشركة»، وفتحة من غير نت ما بتتحسبش «مفيش حملة») جاي من `RepAppHost` وقيمته null على الويب. الجلسة من `startRepAppSession`: نفس الـ uid طول ما الأبلكيشن متسطّب. لون الأبلكيشن بنفسجي Material 3 الافتراضي (`baselineSeed` من الـ kit، قرار محمد)، ولينك الويب بلونه زي ما هو.

**الدخول بكود الفرع (TAG-270، الأبلكيشن بس):** `RepSignInScreen`: السلسلة (الافتراضية من `rep_app_config/sign_in`، بالاسم الإنجليزي `nameEn`)، ثم الفرع، ثم كود 8 أرقام، مرة واحدة على الموبايل. السيرفر في `functions/rep_access.js` والعميل في `client_portal/domain/rep_access.dart`. الكود بيعرّف الموبايل ويخلّي السوبر أدمن يقدر يخرّجه بس: **عمره ما بيحدد فرع الفاتورة ولا قبولها ولا رصيدها، ولا بيغيّر الـ uid الـ anonymous** (الفواتير متربوطة بيه)، وبيملا «فرعك» بس (`RepBranchStore.remember`). الشركة ما بتتسألش: شركة واحدة ليها حملة في الفرع بتفتح على طول، وأكتر من واحدة أو ولا واحدة ← `RepCompaniesScreen`. الحالة بتتسأل مع كل فتحة ورجوع للأبلكيشن؛ من غير رد المندوب بيكمّل، ولو اتوقف بيخرج لما الصفحة تفضى بس (`RepPageProbe`، مش وسط فحص أو لعبة أو عميل مكتوب) والسلسلة والفرع بيفضلوا مختارين. `RepAppHost.onChangeCompany` بيفتح شركات الفرع لو فيه اختيار، وإلا صفحة الدخول والفرع مختار؛ الموبايل بيفضل داخل لحد ما كود تاني يشتغل.

**العنوان ما يتقلبش `/` (TAG-178):** Flutter بيكتب سجل زيادة في الـ history تحت الصفحة بعنوان فاضي، والـ `PathUrlStrategy` الأصلية بتحوّله لـ `/` (دخول الأدمن)، فـ«رجوع» ثم reload على `/c/<slug>` كان بيفتح دخول الأدمن. `url_strategy_web.dart` بيسيب نفس العنوان (`historyUrlFor` في `core/utils/app_url_paths.dart`)؛ ما ترجعش لـ `usePathUrlStrategy()`. وأول جزء من العنوان بيتقارن بحروف صغيرة (`/C/2027` = `/c/2027`)، والـ slug زي ما هو.

**لوحة الأدمن والبوابات برّه ملف المندوب (TAG-250):** `main.dart.js` فيه صفحة المندوب والألعاب ودخول الأدمن بس. لوحة الأدمن (`AdminDashboardPage`) وبوابة الشركة (`CompanyPortalPage`) بيتحمّلوا لوحدهم بـ `deferred as` في ملفات `main.dart.js_N.part.js`، وبيبدأوا مع أول `main()` على روابطهم بس (`entryPartFor` في `core/deferred/entry_preload.dart`). **ما تعملش import عادي** لـ `admin_dashboard_screen.dart` أو `company_manager_portal_screen.dart` (أو أي شاشة أدمن/بوابة) من كود المندوب بيوصله؛ import واحد بيرجّع كل الحجم، و`test/tag250_deferred_pages_test.dart` بيفشل ويقول مين. لو الجزء ما نزلش (نشر جديد وتاب قديم، أو نت): `DeferredPart` بيعمل reload مرة واحدة لو الموقع بيرد، وبعدها رسالة وزرار «حاول تاني» (`DeferredPage`).

**أصوات الألعاب برّه `main.dart.js` كمان (TAG-251):** `game_audio_data.dart` بيتعمله import `deferred` من `GameAudioService` بس، وبينزل أول ما أي لعبة تفتح (`GameSoundToggleButton` بيعمل الـ service). لحد ما يوصل أو لو فشل: اللعبة من غير صوت، ومن غير انتظار ولا رسالة ولا reload، وبيتجرّب تاني بعد 10 ثواني على الأقل. أي شاشة بتشغّل صوت من غير الزرار ده تقرا `gameAudioServiceProvider` في `initState`. الأصوات `data:audio/wav`، فلازم `media-src 'self' data:` تفضل في الـ CSP في `firebase.json`، ومن غيرها المتصفح بيمنع كل الأصوات (TAG-253).

**الملفات الكبيرة من Cloudflare (TAG-249):** `web/flutter_bootstrap.js` بينزّل `main.dart.js` وCanvasKit من نسخة على Cloudflare (`gift-files.sw-point.com` للإنتاج، `gift-dev.sw-point.com` لـ dev، الـ Worker في `tool/cdn/files_worker.js` وبيتنشر يدوي)، وبعد ما يكملوا بس بيسلّمهم لـ Flutter. أي خطأ أو 8 ثواني من غير بيانات = يرجع لـ Firebase وgstatic زي الأول، و10 دقايق من غير ما يجرّب Cloudflare تاني. الصفحة نفسها والدومين على Firebase. إيقاف الـ Worker = رجوع فوري من غير نشر. دومين ملفات جديد لازم يتضاف في الـ bootstrap والـ CSP (`firebase.json`) والـ Worker مع بعض. HTTP/3 لازم يفضل مقفول على `sw-point.com` (كان بيبطّأ النت المصري). مصدر الملفات في لوج `page_boot` في `files` (`cdn`/`fallback`/`skipped`/`site`).

**فحص الجهاز بدري (TAG-254):** على روابط المندوب بس، `flutter_bootstrap.js` بيطلب سكريبت reCAPTCHA (`enterprise.js?render=explicit`، نفس اللي Firebase بيطلبه لـ App Check) بعد ما الملفات الكبيرة تنزل من Cloudflare وقبل ما التطبيق يشتغل، وFirebase بيستعمل الموجود. من غير أي انتظار، ولو فشل Firebase بيحمّل بتاعه. في `fallback`/`skipped`/`site` مش بيتطلب بدري علشان ما ياخدش من سرعة تنزيل `main.dart.js`. `REP_ROOTS` لازم تفضل زي `kRepLinkRoots` (تست بيقارنهم).

Hosting rewrites (`firebase.json`): `/waha/**` ← `wahaProxy`، روابط المشاركة والبوابات ← `sharePreview` (OpenGraph)، والباقي ← `index.html`.

**`sharePreview` بيرجّع `index.html` نفسه (TAG-123):** روابط المندوب والبوابات (`/c/`، `/client/`، `/promoter/`، `/portal/`، `/ops/`، `/ep/`...) بتعدّي على `sharePreview`، وده بيقرا `index.html` المنشور من `PUBLIC_SITE_ORIGIN` (كاش 5 دقايق، مهلة 1.5s، بالتوازي مع قراية الحملة) ويبدّل البلوك اللي بين `<!-- share-meta:start` و`<!-- share-meta:end -->` بعنوان ووصف وOG/Twitter الحملة. يعني أي تعديل في `<head>` أو سكريبتات البداية في `web/index.html` بيوصل للروابط دي، بس الـ tags اللي بتتغير حسب الحملة لازم تفضل جوه البلوك ده. لو القراية فشلت بيرجع للـ template القديم في `share_preview.js` (الـ header `X-Share-Preview-Shell` بيقول `index` ولا `fallback`). جرّب أي تعديل في `index.html` على `/c/<slug>` مش `/` بس. الـ `<link rel="manifest">` جوه البلوك عن قصد (TAG-180): `start_url` بتاعه `/`، فلو اتحط على روابط المندوب والبوابات أيقونة الشاشة الرئيسية هتفتح دخول الأدمن. ولو `sharePreview` نفسه رمى خطأ، بيرجّع نفس الصفحة على نفس اللينك بعنوان عام و`Cache-Control: no-store`، من غير redirect على `/index.html` (كان بيضيّع الـ slug ويفتح دخول الأدمن، TAG-181).

---

## 5. نموذج البيانات المختصر

التفاصيل الكاملة والصلاحيات في `docs/03-data-model.md`. أهم المجموعات:

| المجموعة | المحتوى | ملاحظات |
|---|---|---|
| `companies/{slug}` | الشركة: الاسم، اللوجو، يوزرات البوابات (`brandManagerUsername`, `agencyOpsUsername`, `brand/agencyCredentialVersion`)، `whatsappGatewayConfig` | الباسوردات في `portal_secrets` (TAG-70)، والـ rules بترفض كتابة باسورد هنا. أدمن بس |
| `company_products_meta/{slug}` | `version` للكتالوج (TAG-99)، السيرفر بس بيكتبه | قراية زي `company_products`، مفيش كتابة من العميل |
| `public_company_slugs/{slug}` | الشركات اللي ليها حملة شغالة (TAG-71)، السيرفر بس بيكتبه | المندوب الـ anonymous بيقرا كتالوج الشركة دي بس. بعد تفعيل حملة لشركة جديدة الـ trigger بيكتبه في ثواني، والكتالوج بيعيد القراية مرة لو اترفض. **مفتاح التشغيل:** القيود دي بتشتغل بس لما مستند `public_company_slugs/_ready` يكون موجود (`reconcile_public_company_slugs.js --enable-rules` بعد الـ `--apply` وبعد ما الـ Hosting الجديد ينزل)؛ من غيره المندوب بيقرا زي قبل TAG-71، و`--disable-rules` هو الرجوع |
| `events/{id}/products/{docId}` | مجموعة منتجات القاعدة (TAG-99 المرحلة 2: مستند `barcode` ومستند `name`) | السيرفر بس، والأدمن يقرا. متوصلة بالصرف والتجربة وحفظ التعديل وصفحة المندوب والمحرر (TAG-101). القاعدة بتشيل ملخص (`productSetVersion`, `productSetCount`, `productSetHash`...) مش القوايم. مستند `_meta_{version}` بيتكتب آخر حاجة، ولو مش موجود الصرف بيترفض (`campaign_product_set_unavailable`) |
| `company_products` | كتالوج الشركة: اسم، باركود، براند، مجموعة، حجم، `chainAliases` (اسم الصنف في كاشير كل سلسلة) | منع تكرار الاسم/الباركود للشركة |
| `company_gifts/{giftId}` | مخزون الهدايا والفواتشر (`CompanyGiftModel`): منتج مادي أو فاوتشر بقيمة فئة، دفعات توريد | `syncCompanyGiftsAvailableQuantities` بعد حفظ الحملة |
| `gift_stock_movements` | سجل حركات المخزون | |
| `rep_branch_access/{branchId}`, `rep_device_links/{uid}`, `rep_app_config/sign_in` | TAG-270: كود دخول كل فرع (HMAC بس، الكود نفسه مش متخزن)، والموبايلات الداخلة (TTL على `expireAt`)، والسلسلة اللي الأبلكيشن بيفتح عليها | السيرفر بس، ولا حتى الأدمن. الفروع المكررة بتتعامل كمجموعة واحدة (`branchKey`) |
| `retail_chains` / `branches` | السلاسل (`nameEn` = الاسم في الأبلكيشن، TAG-270) والفروع (`BranchModel`: كود المتجر، POS، رقم ضريبي، سجل تجاري، خط ساخن، عنوان، «توقيع» الفاتورة) | تحديد الفرع من الفاتورة بيعتمد عليها |
| `events/{eventId}` | الحملة (`EventModel`، `features/admin/domain/event_model.dart`) | شوف تحت |
| `events/{id}/content/{products,products_N,prompt}` | منتجات وبرومبت الحملة لما يكبروا (TAG-62) | `CampaignContentRepository` (عميل) و`campaign_content.js` (سيرفر) |
| `event_drafts` | مسودات الحملات (C-05) | محدش بيقراها غير شاشة الإنشاء |
| `receipts_transactions/{id}` | كل فاتورة اترفعت (مقبولة أو مرفوضة) | ID ثابت `rcpt_{campaignId}_{receiptNo}` لمنع التكرار |
| `receipts_transactions/{id}/pending_photos/{uploadId}_p{part}_{chunk}` | صورة فاتورة رفعها على Storage فشل، مستنية السيرفر ينقلها (TAG-221) | المندوب صاحب الفاتورة بس بيكتبها، والسيرفر بيمسحها بعد النقل. القراية زي الفاتورة |
| `daily_campaign_branch_sales` | ملخص جاهز لكل حملة × فرع × يوم (TAG-263، `functions/daily_summary.js`، `schema: 2`) | السيرفر بس بيكتبه من triggers الفواتير، والـ rules بترفض أي كتابة من التطبيق حتى من الأدمن (TAG-267)، والشكل في `docs/03`. مقفول افتراضيًا (`system_settings/daily_summary.write`)، والشاشات تقراه بس لو `state_{campaignId}.ready` = true. «التحليلات» و«المبيعات اليومية» لحملة واحدة في بوابة شركة بيقروا منه بدل الفواتير (`dailySummaryReadyProvider` في `company_portal/domain/daily_summary.dart`)، ولو مش جاهز أو ما ردش في 6 ثواني أو رد بخطأ يرجعوا للفواتير، والتصدير بينزّل الفواتير وقتها. لوحة الأدمن والمقارنة من الفواتير دايمًا. أي رقم جديد في الشاشتين لازم يتحسب من الاتنين (`test/tag263_portal_summary_screens_test.dart`). التعريفات والتشغيل في `docs/05` |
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
| `rules_switches/ep_lock` | مفتاح قفل يوزر الحملة الخاص على حملته (TAG-135) | السيرفر بس. لما يكون موجود، الجلسة اللي فيها `lockedEventId` بتوصل لحملتها بس (الحملة ومحتواها، الفواتير، التسويات، المبيعات اليومية بـ `campaignId`)، ومرفوض عليها `marketing_contacts` و`gift_stock_movements` و`portal_access_logs`. بيتعمل بـ `functions/scripts/ep_lock_switch.js --on` بعد ما الـ Hosting الجديد ينزل، و`--off` هو الرجوع. الـ callables التلاتة (`decrementCampaignPrize`، `replaceReceipt`، `updateBranchAllocations`) مقفولة على الحملة من غير المفتاح |
| `rateLimits`, `loginThrottle` | حماية | السيرفر بس |
| `receipt_claim_locks/{campaignId}_{branch}_{yyyymmdd}_{trans}` | قفل صرف نفس البون برقمين (TAG-165): `receipts: {receiptId: {kind, pos}}` | السيرفر بس، بيتكتب جوه transaction الصرف |
| `events/{id}/stock_used/{bucket}` | هدايا اتصرفت ولسه ما اتخصمتش من `allocatedPrizes` (TAG-218)، مستند لكل فرع: `used: {rowKey: {n, ...}}`, `units`, `sinceMs` | السيرفر بس (`functions/stock_used.js`). الباقي الحقيقي = `remainingQuantity` في الحملة − `n`. بيشتغل بمفتاح `system_settings/claims.branchStockQueue` (مقفول افتراضيًا): وهو شغال كل صرف بيكتب مستند فرعه بس، فالفروع ما بتستناش بعض، والرقم على الشاشات بيتحدّث بعد ثواني. أي كود سيرفر بيكتب `allocatedPrizes` أو بيقرر بيها لازم ياخد المستنّي في حسابه (`readUsed` + `takeUsedOff` + `clearUsed` في نفس الـ transaction) |
| `receipt_scan_results` | نتيجة فحص فاتورة المندوب لمدة 15 دقيقة، مفتاحها sha256(uid + `scanId` + الطلب) (TAG-118) | السيرفر بس، والوصول من خلال `geminiGenerate`. TTL على `expiresAt` |

### الحملة `EventModel` (أهم الحقول)

* هوية: `eventName`, `targetCompany`, `companySlug`, `companyLogoUrl`.
* شكل صفحة العجلة (TAG-169، اختياري، للحملة دي بس): `brandColor` (`#RRGGBB`، والفاضي = لون التطبيق) و`wheelLogoUrls` (لحد 8 روابط https). `CampaignBranding` في `features/admin/domain/campaign_branding.dart` بينضّف القيم، و`cleanFields` في `campaign_edit_save.js` بيرفض الغلط. **أي حقل جديد في المحرر لازم الـ functions تتنشر قبل الـ Hosting**، لأن السيرفر بيرفض الحقول اللي ما يعرفهاش.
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
**الشاشة متقفلش والفحص يستكمل (TAG-118):** طول ما الفحص والحفظ شغالين الصفحة بتطلب Screen Wake Lock (`ScreenWakeLock.hold`، `core/utils/screen_wake_lock.dart`)، ويتفك في الآخر، ومن غير أي رسالة لو المتصفح مش بيدعمه. وكل run لـ `_submitAndValidateReceiptImpl` جوه `ReceiptScanScope` بـ `scanId` جديد بيتبعت مع `receipt_fast`/`receipt_deep` بس. لو الصفحة اتخبّت (الشاشة قفلت) والطلب فشل بخطأ شبكة، `CloudGenerativeModel` بيستنى الصفحة ترجع ويعيد نفس الطلب بنفس الـ `scanId` مرة واحدة، والسيرفر (`receipt_scan_resume.js`) بيرجّع النتيجة اللي خلصت أو يستنى الطلب الأول من غير ما يكلّم الموديل تاني. مهلات الفحص على العميل (40s للطلب، 60s للفحص الأول، 75s للمرحلة) بتتحسب على الوقت اللي الصفحة كانت ظاهرة فيه بس (`PageVisibility.visibleTimeout`)، فقفل الشاشة مش بيقطع الاستكمال لما المندوب يفتحها. لو الصفحة ما اتخبّتش، المهلات زي الأول بالظبط. كل ده fail-open. رفع جديد أو إعادة تصوير = `scanId` جديد، فالنتيجة القديمة ما بتتستخدمش.

**«تعذّر التحقق من الجهاز» (TAG-231، `core/services/app_check_guard.dart`):** الـ SDK عمره ما بيفشّل الـ callable لو مفيش App Check token: بيبعت الطلب من غيره والسيرفر بيرد `unauthenticated`. وبعد 403 من Google ما بيطلبش token تاني لمدة يوم، والمنع ده في ذاكرة الصفحة بس، فالتحديث بيمسحه. علشان كده الفحص بيطلب الـ token الأول (`AppCheckGuard.ensureToken`، 5 ثواني ومحاولة تانية واحدة)، والإعادة الصامتة بعد `unauthenticated` بتجدده مع جلسة الدخول. لو الـ SDK ممنوع لحد التحديث (`blockedUntilReload`) الرسالة بتظهر على طول من غير قراية؛ وأي مشكلة تانية بتكمّل والسيرفر هو اللي بيقرر. زرار `ReceiptIssueKind.appCheck` بقى «حدّث الصفحة» (`softReloadPage`، تحديث عادي مش `tashilHardReload`)، والاسم والرقم بيرجعوا من الـ draft والصورة بتتاخد تاني. والصفحة الفاضية الممنوعة بتتحدّث لوحدها مرة كل 10 دقايق (`DeviceCheckReload`، `sessionStorage`)، وعمرها ما بتتحدّث لو فيه صورة أو كاميرا مفتوحة أو فحص أو اسم مكتوب أو نافذة فوقها. الكود الحقيقي بيتسجّل في `code` بتاع `logReceiptSaveFailure` (`appcheck:throttled:403`).

**إثبات الجهاز بيتجدد بدري (TAG-258):** الـ SDK بيحفظ الـ App Check token على الموبايل وبيستعمله بعد التحديث لحد ما عمره يخلص (الـ TTL في Firebase Console، App Check، الـ web app). الـ plugin ما بيشغّلش التجديد التلقائي، فـ `startAppCheck` (`app_check_bootstrap.dart`) بينادي `setTokenAutoRefreshEnabled(true)` بعد `activate` على نفس الـ instance (البوابات ليها app لوحدها)، فالتجديد بيبدأ بعد حوالي نص العمر والقديم لسه صالح. محمد اختار عمر 7 أيام (2026-12-29)؛ تغييره على الإنتاج بموافقته. في لوج `receipt_save_failure`: `device_check:*` = رسالة ظهرت للمندوب، و`first_try:*` = المحاولة الأولى قبل الإعادة الصامتة.

**إجمالي الشركة من سطورها (TAG-177، AIR-99):** بره `consuming`، لو `targetCompanyTotal` المقروء أكبر من مجموع سطور الشركة، بينزل للمجموع لما كل سطورها ليها سعر وكمية والقايمة مش فاضية (`AiReceiptService.companyTotalFromLines`)، ولو أقل بيترفع زي الأول. أدكو ومونديليز وشومان والدرة إجماليهم دايمًا من السطور. السيرفر بيحسب من السطور أصلًا.

**شكوى «أقل من الحد» الغلط (TAG-208):** لو قاعدة اتحققت والإجمالي النهائي وصل الحد، `AiReceiptService.reasonsAfterRuleMatch` بيشيل سبب «أقل من الحد» اللي كتبته القراية، بأي صياغة («الحد الأدنى»، «للحد الأدنى»، «بالحد الأدنى»، «حد أدنى»؛ `isBelowMinimumComplaint`). الصياغات الجديدة بتتشال بس لو الجملة مفيهاش سبب تاني (صورة، شاشة، تاريخ، فرع، تلاعب، كمية). فاتورة أقل من الحد بتفضل مرفوضة.

**نص الرفض على الأرقام النهائية (TAG-179):** لو القراءة كانت قابلة الفاتورة والتطبيق رفضها لأن الإجمالي النهائي أقل من الحد، `AiReceiptService.withSpendShortfallReason` بيستبدل رسالة القبول بالأرقام النهائية في `message` و`unfulfilledConditions` (في حملة ليها قواعد: `message` بس، والشاشة بتبني الأسباب من القواعد). نصوص بس، `isValid` ما بيتغيرش. و`kindForInvalidReceipt` بتاخد `eligible`: لو فيه مبلغ مؤهل أقل من الحد، العنوان `belowMinimum` مش «لا توجد منتجات العرض»، بعد فحوصات الصورة والسلسلة والفرع والتاريخ.

**باركود اتقرا برقم زيادة (TAG-171، AIR-100):** `barcodesMatch`/`barcodePrefixVariant` بيقبلوا نفس الكود أو فرق 12/13 رقم بس، فقراية 14 رقم ما بتتحسبش كأنها الـ 13 رقم اللي في أولها، وإضافة اسم الكتالوج بتستعمل نفس الدالة (`catalogNameOfBarcode`) بدل `contains`. السطر بيمشي بالاسم زي سطر من غير باركود: الاسم الكامل بيتحسب، والاسم المقصوص بياخد باركود الكتالوج لو طابق صنف واحد بس، والمقروء 14 رقم ورقم التحقق بتاعه غلط، وبحذف رقم واحد بيطلع باركود الصنف (`oneExtraDigitOf`)؛ الأصلي في `barcodeRead` و`barcodeSource: catalog_digit_fix`. قواعد `extended` وكلمات البراند الزيادة مش شغالة هنا. 14 رقم سليم ما بيتغيرش. السيرفر بيرجّع الصنف ده في `receipt_catalog.js` (`oneDigitRemoved`).

**مقاس لازق في السعر اتقرا باركود (TAG-212، AIR-105):** الكاشير بيقص المقاس ويلزقه في السعر («كيت كات مينتشرز 9» + 160.00 = `9160.00`). لو آخر الرقم هو سعر السطر المطبوع (`originalPrice` أو `price`، `ExtractedProductItem.sizeGluedToPrice`) السطر بيتطابق بالاسم بنفس قواعد التكميل، والصنف بيتقبل بس لو في اسمه رقم بيبدأ بالأرقام اللي قبل السعر (`CatalogBarcodeFill.hasNumberStarting`)، والرقم الأصلي في `barcodeRead`. غير كده السطر زي ما هو. ممنوع نتجاهل المقاس: «بابلى شوكولاتة 12» (120 جم) كانت هتتحسب «بابلى 156جم».

**السعر اللازق في آخر الاسم (TAG-223، AIR-106):** لو السطر زي ما اتقرا ما طابقش ولا صنف، بيتجرّب تاني من غير السعر اللي القراية نقلته في آخر الاسم (`ExtractedProductItem.nameWithoutPrice`: «سنيكرز منتشيرز 15225» و«152»، «كيت كات مينتشرز 9160»، «بيستى بسكويت سادة 55.00»)، بنفس القواعد وبعدها التخمين. السعر بيحدد أنهي أرقام مش من الاسم بس، وعمره ما يختار الصنف. الكاشير بيقص الاسم عند 17 حرف (`kTruncatedLineMinLength`): اسم مالي العرض، الرقم بعده سعر؛ واسم أقصر لازم أرقام المقاس تبقى قبل السعر وتوافق الصنف، فـ«بابلى شوكولاتة 120» بتفضل زي ما هي. ولازم أول كلمة تبقى نفس أول كلمة في الصنف («كادبوري شوكولاته 148» مش «بسكويت كادبورى فينجرز»)، والرقم مايقلش عن المدفوع. والباركود من غير كسور (`15225`) سعر بس لو 4 لـ 7 أرقام ومش في الكتالوج. الاسم المحفوظ ما بيتغيرش، و`ServerReceiptCatalog.linesOf` بتبعت النسختين.

**اسم واحد لكل صنف في القراية (TAG-256، AIR-109):** القراية بتاخد أول اسم لكل باركود في القاعدة بس (`ReadingProductNames` في `core/services/reading_product_names.dart`)، والكتابات التانية لنفس الباركود للمطابقة بس. الحد 300 صنف (كان 120 اسم بالكتابات)، وفوقه أول 40 صنف والعدد. الصياغة بتتحدد بعدد كل الأسماء: لحد 120 «المنتجات المشمولة هي»، وفوق كده «يشمل N صنفاً (مثل: ...)» علشان القراية تفضل ترجّع السطور اللي مش في العرض (الصياغة الأولى سابت 32 من 45 سطر في التجربة). فأول اسم للباركود في القايمة لازم يبقى الاسم الصح، وأي كتابة جديدة بعده. `ReadingProductNames.all` (بكل الكتابات) هو اللي بيروح لـ `targetBrands` والـ sub brands، وما يتبعتش للقراية. العدد اللي راح للقراية في `catalog_load.reading_names` على الفاتورة، والقياس بعد أي نشر يتفصل بيه لأن الصفحات القديمة ما بتكتبهوش.

**مقاس ضاع من الاسم (TAG-214، AIR-108):** «بابلى شوكولاتة» (اللي فاضل من «بابلى شوكولاتة 12» + 110.00، كيس 120 جم) ما بتتحسبش «سي دي ام شوكولاتة اكياس بابلى 156جم» (`CatalogBarcodeFill.sizeLostAndBrandMissing`). السطر بيتساب من غير باركود بس لو كل ده مع بعض: مفيهوش رقم والصنف ليه مقاس، وكان فيه مكان للمقاس قبل الـ 17 حرف، وأول كلمة في الصنف مش مكتوبة، والكلمات مش بترتيب اسم الصنف. «سنيكرز منتشيرز» و«شوكولاتة سوبر» بيتحسبوا زي الأول، والسطر اللي جه من التخمين (TAG-204) مش بيتسأل لأنه بيبدأ بالبراند أصلًا («ماكفيتيز بسكويت»). القاعدة دي بتشيل تطابق بس، عمرها ما بتضيف.

**تكميل الباركود الناقص (TAG-126، AIR-91):** قبل مطابقة القواعد، السطر اللي اتقرا من غير باركود بياخد باركود منتجه من كتالوج شركة الحملة (`CatalogBarcodeFill` في `core/services/catalog_barcode_fill.dart`، و`PromotionalRuleMatcher.fillMissingBarcodes`): توحيد حروف بس، وكل كلمة تطابق بالظبط أو بداية كلمة مقطوعة أو بفرق حرف في كلمة واحدة، ومرشح واحد أو مرشحين كلهم في نفس القواعد (وكل واحد متليست في قاعدة). **TAG-149 (AIR-92)، قواعد عامة لكل الحملات:** الكلمة ممكن تختلف بحرف علة زيادة أو ناقص (ا/و/ي) أو و مكان ي (`vowelApart`، في كلمة 3 حروف أو أكتر ومش أول كلمة، وكمان قبل القطع زي «شوكو» لـ«شيكولاته»)، وأي حرف تاني لأ؛ والسطر اللي باركوده المطبوع رقم التحقق بتاعه غلط (`hasValidCheckDigit`) ومش في أي قاعدة، واسمه بيطابق صنف واحد بس في الاتجاهين باركوده سليم ومختلف في رقم واحد بنفس الطول، بياخد باركود الكتالوج والأصلي بيتحفظ في `barcodeRead` (`barcodeSource: catalog_digit_fix`)؛ الباركود السليم ما بيتغيّرش. **TAG-151 (AIR-93)، بعد ما القواعد اللي فوق ترفض بس:** آخر كلمة ممكن تكون حرف أو حرفين لو السطر 17 حرف أو أكتر (`kTruncatedLineMinLength`، عرض قص كاشير فتح الله)، و3 كلمات أو أكتر منهم كلمتين كاملين بحروف، وكل الباقي بالظبط («ام اند ام شوكو تر» ← «... شوكو تريت»)؛ وكلمتين جنب بعض واحدة منهم حرفين أو أقل بيتلزقوا لو الناتج كلمة كتالوج 4 حروف أو أكتر بالظبط («تود اى» ← «توداى»)، من غير أي فرق حرف تاني في السطر. **TAG-153 (AIR-94)، بعد ما كل القواعد اللي فوق ترفض بس:** حرفين متبدّلين أو فرق حرف في كلمة 5 حروف أو أكتر (`kTypoMinLength`) وفرق حرفين في كلمة 8+ (`kTwoTyposMinLength`)، من غير عدّ «ال» وكلمة واحدة بس في السطر («توفكيس» ← «توفيكس»)؛ الرقم من غير وحدة = نفس الرقم بوحدة (200 = 200جم)؛ ولحد كلمتين في أول السطر بيتشالوا لو كلمة عامة في الكتالوج أو براند (أول كلمة في اسم منتج، `CatalogVocabulary`) والباقي يبدأ بأول كلمة في اسم المنتج بالظبط («مكفتيز بسكويت جوي» ← «جوي فادج البندق 6ق»)؛ تصحيح رقم الباركود ما بيستخدمش قاعدة البراند. **TAG-158 (AIR-95):** (أ) صنف الكتالوج اللي مالوش باركود ممكن يبقى المطابق لو المنتجات اللي ليها باركود ما ادتش تكميل وبنفس ضوابط المرشحين (متليست في قاعدة، وكلهم في نفس القواعد)؛ السطر بياخد اسم الصنف في الكتالوج (مفتاحه الوحيد، فالسيرفر بيطابقه بالاسم بالظبط) والاسم المقروء بيتحفظ في `nameRead` (`barcodeSource: catalog_name_fill`)، ودي الحالة الوحيدة اللي الاسم بيتغيّر فيها؛ (ب) و(ج) بس للسطر اللي ما طابقش ولا صنف بالقواعد القديمة (فالسطر اللي كان ليه مرشحين بيفضل بنفس المرشحين بالظبط، `extended`): الرقم اللازق في حروف قبله بيتفصل على الجهتين (`splitGluedNumbers`: «1كجم2» = «1كجم 2»، «مبيض1050جم» = «مبيض 1050جم») والأرقام بالظبط، وطول السطر المقصوص بيتحسب على السطر المطبوع بالرموز (`printedLength`: «كوريل 1كجم 2*1 + م» = 18)، وكلمة واحدة بحروف تكفي لو قبل المقصوصة 3 كلمات+ بالظبط. **TAG-167 (AIR-97)، pass تالت على السطر كله بعد ما كل اللي فوق ما يرجّعش ولا مرشح (`gluedWordsMatch`):** كلمتين جنب بعض (4 حروف+ لكل واحدة، `kGluedWordMinLength`) ممكن يبقوا كلمة واحدة في السطر («فريروروشيه شيكولا») أو في الكتالوج («مكفتيزبسكويت مينى»)، بالظبط ومن غير أي فرق حرف، ولازم كلمة تانية 3 حروف+ من غير أرقام؛ على السيرفر `pairToIdx`. **TAG-170 (AIR-98)، pass رابع على السطر كله (`cutWithVowelSlip`):** آخر كلمة حرفين بالظبط مع كلمة واحدة بفرق حرف علة (5 حروف+، مش أول كلمة، من غير أرقام) وباقي الكلمات بالظبط («توينكز شوكولاتة سو» ← «توينكز شكولاتة سوبر 10ج»)، ولازم مرشح واحد بس في الكتالوج كله، غير كده مفيش تكميل. **TAG-202 (AIR-101)، pass خامس على السطر كله (`splitWordWithCut`):** كلمة مقسومة بمسافة (نفس شروط اللزق في TAG-151) مع آخر كلمة حرفين بالظبط، وباقي الكلمات بالظبط، والسطر بعد اللزق 17 حرف أو أكتر («هو هوز كينج غير مغ» ← «هوهوز كينج غير مغطى شوكولاته»)، ولازم مرشح واحد بس في الكتالوج كله. **TAG-203 (AIR-102)، pass سادس وأخير (`pieceCountMatches`):** «ق» بعد رقم = نفس الرقم + «قطعة»/«قطع» («اونيرو كوكيز 2 ق» ← «اونيرو كوكيز 2 قطعة - شوكولاتة»)، و«2ق+» (عرض) ما بيدخلش و«8+2 قطع» = «8+2ق» بس، وباقي الكلمات بالظبط ومنهم كلمتين بحروف، ولو أكتر من طعم لازم كلهم في نفس القواعد. **TAG-204 (AIR-103)، آخر خطوة خالص (`CatalogBarcodeFill.guesses`، `catalog_close_guess.dart` و`functions/catalog_close_guess.js`):** السطر اللي ما طابقش ولا صنف بكل اللي فوق بيتجمع له تكلفة كل الغلطات اللي فيه (حرف 1، حرف علة أو نقط مختلفة 0.5، بحد أقصى 2.25). كل كلمة في السطر لازم تتفسّر، والبراند الأول، والأرقام بالظبط (ماعدا رقم مقصوص في آخر سطر 16 حرف+)، وكل الأصناف القريبة لازم في نفس القواعد. السطر بيتعلّم `barcodeSource: catalog_guess`. الحالات المشتركة في `test/fixtures/close_guess_parity.json`، وأي تغيير لازم يتعمل في الاتنين. **TAG-209 (AIR-104):** رقم واحد زيادة بعد عدد القطع في آخر السطر بيتشال («2 ق 2» = «2 ق»، و«2ق*2» لأ)، والبراند اللي من 3 كلمات قصيرة وصح بيتحسب براند («سي دي ام شوكو لاته»)، والكلمة اللي عليها الدور في الاسم ممكن تبقى حرف واحد (لو الباقي فرق حروف علة بس) أو 3 حروف أولهم غلط في سطر 16 حرف+، وحرف واحد عمره ما يبقى «مينى». السيرفر (`receipt_catalog.js`) بيرجّع الأصناف اللي من غير باركود كمان وبيدوّر بالكلمات المفصولة. `listedItemMatch` (مطابقة الاسم في القاعدة نفسها) فضلت بالاسم بالظبط عشان تفضل زي السيرفر؛ السطر المقصوص بيتحسب بالباركود اللي التكميل بيديهوله. الاسم ما بيتغيرش، والسطر بيتعلّم `barcodeSource: catalog_fill`، والسيرفر بيشوف الباركود المكمّل. البرومبت بيقول للموديل ينسخ الباركود المطبوع وما يخترعش. وبعد مطابقة القواعد، السطر اللي باركوده في الكتالوج بيتلزق في آخر اسمه اسم الكتالوج، إلا لو الاسم فيه اسم الكتالوج بالفعل بتوحيد `norm` بتاع السيرفر بس (TAG-137، `PromotionalRuleMatcher.catalogEnrichedName`؛ قبلها الفاتورة المطبوعة باسم الكتالوج كان اسمها بيتخزن مرتين).

**أصناف شروط الحملة بس (TAG-149):** لو كل قواعد العرض قوايم عادية (`matchBrandWords: false`، من غير `productScope` ولا set-backed، والأسماء والباركودات بنفس الطول ومفيش عنصر فاضي)، وفي وضع «كل عروض الشركة» كل حملة لازم يبقى عليها قاعدة واحدة على الأقل (حملة من غير قواعد بتتحكم بإجمالي الشركة، فالكتالوج بيتحمّل، `rules_reason: campaign_without_rules`)، صفحة الرفع بتطابق الفاتورة (التكميل والتعليم) على أصناف القواعد من مستند الحملة بس (`CampaignRuleCatalog` في `core/services/campaign_rule_catalog.dart`) ومش بتقرا `company_products` خالص؛ مراجعة الأسعار بتاخد نسخة الكتالوج اللي في الذاكرة لو موجودة (`CompanyCatalogCache.peek`). غير كده الموبايل **ما بيقراش الكتالوج خالص (TAG-157)**: قبل القراية بيسأل السيرفر عن حجم الكتالوج (`resolveReceiptCatalog` mode `summary`، والأصناف نفسها لو 25 أو أقل علشان البرومبت)، وبعد قراية الـ AI بيبعت سطور الفاتورة (`mode: lines`) والسيرفر (`functions/receipt_catalog.js`) بيرجّع بس الأصناف اللي السطور ممكن تقصدها، بترتيب الكتالوج، ومعاها vocabulary الكتالوج كله (البراندات والكلمات العامة). القايمة دي superset لأي صنف قواعد `CatalogBarcodeFill` ممكن تختاره (كل قاعدة محتاجة كل كلمات السطر 3 حروف أو أكتر تطابق، إلا الكلمات اللي قاعدة البراند بتشيلها، والكلمة المتلزقة بتتطابق ملزوقة)، ومعاها الأصناف اللي ليها نفس الباركود أو الاسم، وباركود السطر، والباركود اللي جوه باركود تاني. التطبيق بيشغّل نفس كود التكميل والتعليم على القايمة دي (`AiReceiptService.analyzeReceiptImage(catalogForLines:)`، `fillMissingBarcodes(vocabulary:)`)، فالنتيجة زي الكتالوج كله (اتقارنت على كل فواتير الحملات الشغالة). السيرفر بيمسك الكتالوج في الذاكرة لكل نسخة (`company_products_meta`) 30 دقيقة، والشركة بتتاخد من الحملة النشطة مش من الطلب. لو السيرفر ما ردش بعد محاولتين (10 ث لكل واحدة)، الفحص بيكمل من غير كتالوج زي فشل التحميل الأول. `catalog_load.source` = `server_catalog` و`phase` (`summary`/`lines`) و`catalog_count`. مراجعة الأسعار (`ReceiptPriceSanity`) في المسار ده بتتعمل على السيرفر على الكتالوج كله (`mode: prices`، نسخة JS حرفية من نفس القواعد في `receipt_catalog.js`، `ServerReceiptCatalog.priceFlags`)، إلا لو فيه نسخة في الذاكرة (`peek`). لو السيرفر ما ردش، مفيش إعادة قراية للأسعار و`price_check.server_failed` = true. `catalog_load` بيسجّل `source` (`campaign_rules`/`company_catalog`) و`count`. لو الكتالوج كان مطلوب وفشل (`timeout`/`error`، مش `empty`)، وإجمالي الشركة عدّى الحد والناقص هو المبلغ المؤهل بس، المندوب بيشوف «حاول مرة أخرى» (`ReceiptIssueKind.catalogRetry`) بدل الرفض النهائي، لحد مرتين لنفس الصور (`CatalogRetryBudget`) وبعدها الرفض العادي، والمحاولة بتتسجّل rejected. ورسالة الشروط فيها خانة «المبلغ المؤهل» (`eligibleSpendAmount`) جنب «الحد الأدنى» (`spendCheckChips`)، لكل قواعد الإنفاق: القوايم العادية على طول، وset-backed و«كل منتجات الشركة ما عدا» بعد ما أعضاء سطور الفاتورة يرجعوا من السيرفر (`_lastScanRuleGroups`، قواعد كل حملة لوحدها، TAG-160)؛ ولو التحميل فشل الخانة ما بتظهرش. والأصناف اللي ما اتحسبتش بتظهر في الرسالة نفسها من غير فتح «التفاصيل» (TAG-168، `UncountedItems` في `core/utils/receipt_scan_checks.dart`): أغلى صنفين وسطر تجميع، ولحد 10 كمان تحت «التفاصيل»، في `promoNotMet`/`multiNoMatch`/`belowMinimum`/`noProducts` بس (`showsUncountedItems`). الصنف بيظهر بس لو مفيش ولا قاعدة في الحملة بتقبله (`PromotionalRuleMatcher.acceptedByAnyRule`، ومنها الكمية والـ combo)، ومش بيظهر حاجة لو الكتالوج فشل (`_lastCatalogFailed`) أو الحملة من غير قاعدة إنفاق. النص «مش لاقيينها ضمن أصناف الحملة» لأن التطبيق ما يقدرش يفرّق بين صنف مش في الحملة واسم ما اتطابقش. وعلم الشركة لوحده مش بيخبّي صنف عن قاعدة ليها أصناف أو براندات، فالبلوك زي «المبلغ المؤهل». أسباب الفرع والتاريخ لسه بتعرض السطور تحت «التفاصيل» بس (`unmatchedCompanyLines`، أول سطرين وبعدهم سطر تجميع)، ومفيش سطور خالص لو الكتالوج فشل (ومنها `catalogRetry`).

**رفع الصورة فشل (TAG-221):** الصورة عمرها ما تتكتب جوه مستند الفاتورة (كانت base64 في `image_url`، وده سبب TAG-215). `ReceiptPhotoUpload` (`core/utils/receipt_photo_upload.dart`) بيحفظ الجزء اللي فشل في `pending_photos` جنب الفاتورة (لحد 400KB في نفس الـ batch، والأكبر بعد الفاتورة في الخلفية علشان ما يعطّلش العميل)، والفاتورة بتاخد `photo_upload` بس (`id`، `pending`، أرقام الأجزاء، و`failures` بالمرحلة والكود والوقت للتشخيص). `onReceiptPhotoPending` بينقلها لـ Storage ويحط اللينك ويمسح النسخة المؤقتة، و`sweepPendingReceiptPhotos` بيلم اللي فاته كل 30 دقيقة. السيرفر ما بيصدّقش `storage_path` اللي جاي من الموبايل: لازم تحت مجلد الشركة، وما بيكتبش فوق ملف موجود. أي شاشة بتعرض أو بتحمّل أو بتعيد فحص صورة لازم تعدّي على `PendingReceiptPhotos.resolve`، ومش كفاية تفحص إن `image_url` مش فاضي. الـ rules والـ functions تتنشر **قبل** الـ Hosting، وإلا الفاتورة اللي رفع صورتها فشل مش هتتحفظ. الصور القديمة بتتنقل بـ `functions/scripts/move_embedded_receipt_photos.js` (dry-run افتراضي، وbackup وrestore؛ على الإنتاج لازم `--campaign` و`--approved-by`، ومحمد بيوافق على كل حملة لوحدها).

**الحفظ وصل والرد ضاع (TAG-163):** لو `set()` للفاتورة رجّع timeout (مهلة 30s) أو `deadline-exceeded`/`unavailable` أو `permission-denied`، التطبيق ما بيعرضش الخطأ على طول: بيسأل `checkReceiptDuplicate` (`exactDocId`) لحد 3 مرات في حوالي 20 ثانية (`_confirmOwnSavedReceipt`). لو لقى الفاتورة بتاعته بيكمّل للعبة كأن الحفظ نجح، ولو ما لقاهاش بيعرض نفس الرسالة القديمة. وفي الحالتين بيسجّل `logReceiptSaveFailure` بـ `step: save_confirm:found|missing`. و`checkReceiptDuplicate` بيرجّع `resumable: true` و`receiptId` و`resume` (`chancesEarned`، `branchId`، `branchName`، من غير أي بيانات شخصية) بس للمستند اللي بالـ ID الثابت في نفس الحملة، لما يكون `accepted` وبنفس `submittedByUid` بتاع اللي بيسأل، ومفيش أي صرف بدأ (`isTransactionClaimed`، `claimedAt`، `claim_status`)، و`chances_earned > 0`، وعمره أقل من 24 ساعة، وفي وضع الحملة الواحدة بس. `locked` بيفضل true علشان النسخ القديمة تفضل زي ما هي. في الحالة دي المندوب بيشوف «الفاتورة دي اتقبلت قبل كده والعميل لسه ما لعبش» وزرار «كمّل اللعب» (`ReceiptIssueKind.resumeClaim`)، والفورم ما بيتمسحش غير لو قفل الرسالة. الاستكمال من غير رفع صورة ولا حفظ، على نفس الـ `receiptId`، وبالفرص المحفوظة (متقصوصة على رصيد الفرع)، ومن نفس توجيه اللعبة. والسيرفر بيعيد الأهلية وبيمنع الصرف التاني زي الأول. ورسالة التكرار بتعرض «N فرصة» من `chances_earned` لو الفاتورة لسه ما اتلعبتش، بدل عنوان القاعدة.

**تكملة الفرصة الباقية (TAG-211):** فاتورة كسبت فرصتين واتلعبت واحدة بس ما بقتش تتقفل بـ «اترفعت قبل كده». `partialResumeInfo` في `receipt_duplicate_check.js` بيرجّع `partialResume` (`chancesLeft` = الأقل من `remaining_chances` و`chances_earned − المصروف`، و`giftsWon`، والفرع، وآخر 3 أرقام من التليفون) بس لنفس الجهاز (`submittedByUid`)، ونفس الحملة، وهي مقبولة، والحملة لسه شغالة (`isActive` و`isPromoterActive`، من غير حد 24 ساعة؛ الحد ده لسه للفاتورة اللي ما اتلعبتش خالص، TAG-163)، ومش في «كل العروض»، ولعبتها `wheel`/`scratch`/`chooseGift` (الهدية المباشرة بتتصرف كلها مرة واحدة). المفتاح منفصل عن `resumable` عن قصد: الصفحة القديمة كانت هتفتح العجلة من `spinIndex` 0 فالسيرفر يرجّع الهدية الأولى (TAG-190). الصفحة بتعرض `ReceiptIssueKind.resumePartial` وزرار «العب الفرصة الباقية»، وبتفتح اللعبة على نفس الـ `receiptId` من غير رفع ولا حفظ بـ `wonPrizes`، و`totalChances` = اللي اتكسب + اللي فاضل (مقصوص على رصيد الفرع). أي لعبة جديدة بأكتر من فرصة لازم تبدأ من `wonPrizes`. والخروج من اللعبة وفيه فرصة (زرار نافذة الفوز، ورجوع النظام في العجلة والكشط) بيطلب تأكيد (`confirmLeaveWithChances`). الـ functions تتنشر قبل الـ Hosting.

**رسالة «اترفعت قبل كده» بتقول المحسوب والهدايا (TAG-226):** `redeemedSummary` بيرجّع `countedTotal` (المبلغ اللي الهدايا اتحسبت عليه) و`giftsEarned` و`giftsGiven`، للعرض بس. `countedTotal` من `countedAmount` في `campaign_eligibility.js`، وبيتبعت بس لو فيه سلم واحد (`ladderPools`) وعدد الفرص منه = المحفوظ؛ consuming وset-backed وأكتر من سلم وأصناف اتغيرت = من غيره. `giftsGiven` مش بيتبعت لو مش مؤكد، فعمر الرسالة ما تقول «اتصرف 0» لفاتورة اتصرفت. لو الجهاز اللي رفعها لسه يقدر يكمّل بيرجع `otherDevice: {started}` لأي جهاز تاني، والرسالة بتقوله يرفعها من الموبايل الأول. أي خطأ في الأرقام دي ما بيوقفش فحص التكرار. السطور في `duplicate_receipt_details.dart`. الـ functions تتنشر قبل الـ Hosting.

**إعادة حساب فاتورة اتقرت أول مرة ناقصة (TAG-227):** فاتورة اتحفظت بفرصة واحدة لأن القراية الأولى فوّتت صنف أو قللت سعر، ونفس الجهاز رفعها تاني والقراية الجديدة ادت فرص أكتر: `checkReceiptDuplicate` بيرجّع `recount.chancesEarned` (مفتاح لوحده، والصفحات القديمة بتتجاهله)، والصفحة (`_recountMisread`) بترفع الصورة الجديدة وتنادي `recountReceipt`، والسيرفر (`functions/receipt_recount.js`) بيحسب بنفس دوال الصرف ويزوّد `chances_earned` و`remaining_chances` بالفرق بس، وبعدها اللعبة بتكمّل من مسار TAG-211 (أو TAG-163 لو ما اتلعبتش). الشروط: رقم كامل (`trans/pos/store/ddmmyy`)، ونفس اليوم والفرع، وتلتين السطور القديمة موجودين في القراية الجديدة، ومرة واحدة لكل فاتورة، وبحد أقصى `maxChancesPerReceipt`، و5 محاولات مرفوضة (`recount_refused`). السطور القديمة بتتحسب بقواعد دلوقتي كمان، فصنف اتضاف للحملة بعدين ما بيفتحش هدية على فاتورة قديمة، والفرص اللي اتلغت لعدم وجود رصيد ما بترجعش. الصرف بيعيد الحساب من `extracted_products`، فالسطور والإجمالي بيتبدلوا والقديم كله في `recount` مع مسارات الصورة الجديدة؛ ما تحطش الصورة دي في `image_urls` (إعادة الفحص هتقراها كجزء تاني من الفاتورة). مش متغطي: جهاز تاني، فاتورتين مع بعض، رقم مختصر، «كل العروض»، الهدية المباشرة، consuming. **المفتاح:** `system_settings/claims.recountMisreadReceipts` (مقفول افتراضيًا ولو ما اتقراش)، بـ `functions/scripts/recount_switch.js` (`--on`/`--off`، ومن غيرهم بيعرض آخر الفواتير اللي اتعاد حسابها)، وفتحه على الإنتاج بموافقة محمد. الـ functions تتنشر قبل الـ Hosting.

**نفس البون برقمين (TAG-165، AIR-96):** بون فتح الله فيه الرقم الكامل `trans/pos/store/ddmmyy` وجنبه `Trans` المختصر، والقراية ممكن تطلع بأي واحد (أو `trans/pos/store` من غير تاريخ). `functions/receipt_identity.js` بيربط الأشكال دي ببعض لنفس الحملة والفرع واليوم بس: `checkReceiptDuplicate` بيقرا المستندات التانية بالـ ID مباشرة (الصفحة بتبعت `branchId` و`receiptDate` و`companyTotal` و`lines` من `ReceiptDeduplicationHelper.paperHints`)، و`applyCampaignPrizeClaim` بيرفض بـ `duplicate_receipt` ويكتب قفل في `receipt_claim_locks` جوه نفس الـ transaction. رقمين كاملين بـ `pos` مختلف = فاتورتين. لو واحد منهم من غير `pos` والفاتورتين مختلفين بوضوح (إجمالي الشركة مختلف وأقل من نص السطور مشترك) ما بيتربطوش. فرع أو تاريخ مش مؤكد = مفيش ربط. تكلفة القراية: الرقم المختصر بيدوّر على الرقم الكامل للماكينات 1 لـ 60 (`MAX_POS`)، وأقصى حد 300 فاتورة للفحص أو الصرف (`MAX_SIBLING_READS`) و600 لكل حملات «كل العروض» مع بعض (`MAX_TWIN_READS`)، والحملة اللي فرع الفاتورة مش فيها بتتخطّى، والفحص التاني (`exactDocId`) مش بيعيد البحث. حدود البحث بالـ ID (ماكينة فوق 60، أصفار في الأول، تاريخ 8 أرقام، فاصل `-`، أو `branchId` مش منتهي بكود الفرع) مكتوبة في أول `receipt_identity.js`، وبتأثر بس على فاتورة مالهاش قفل لسه. الـ staff بيترفضوا زي المندوب (TAG-207). لو البون التاني مقبول وما اتلعبش وبتاع نفس المندوب، بيرجع `resumable` زي TAG-163. `duplicate_receipt` عمره ما يتحط في `claimStateMessages` (إعادة المحاولة بتعتبر اللي هناك صرف ناجح).

**نفس الورقة على فرع غلط (TAG-225):** نفس الـ `trans` واليوم على فرعين، ورقم واحد منهم بس من غير كود متجر (فرعه متخمّن)، بيبقوا نفس الورقة بس لو إجمالي الشركة وكل السطور (الكمية وسعر الوحدة، والباركود متساوي أو ناقص من واحدة) زي بعض وعددهم سطرين أو أكتر (`findMisreadTwin` و`mayBeMisread` في `receipt_identity.js`). رقمين مطبوع عليهم متجرين مختلفين، أو ماكينتين مختلفتين = ورقتين دايمًا حتى لو السطور زي بعض: من 19 زوج بماكينة مختلفة ونفس السطور اتقارنت صورهم، 16 كانوا ورقتين لعمليتين مختلفتين (الوقت المطبوع مختلف)، فما ترجعش الربط بالماكينة من غير وقت الطباعة. الفحص في `checkReceiptDuplicate` (من غير `resumable`) وفي `guardClaim` للمندوب والـ staff. وفي الصفحة، رقم المتجر المطبوع (`storeId`) بقى يحدد الفرع لما رقم الفاتورة من غير كود متجر، من غير ما نركّب رقم. **رقم مقروء بالعكس (TAG-230):** `90/2/212` بيترجع `212/2/90` بس لو الحملة ليها قايمة فروع وكود المتجر المقروء مش فيها، وأول رقم هو كود فرع الفاتورة نفسه لوحده (`asPrinted`). الـ functions تتنشر قبل الـ Hosting.

**نفس الرقم اتطبع مرتين في يوم واحد (TAG-234، AIR-110):** عداد الماكينة ممكن يرجع من الأول (337/7/268 الساعة 01:11 والساعة 21:58). القراية بتكتب وقت الطباعة في `receiptTime`، وبيتحفظ في `receipt_time` (`HH:MM`، ولو مش واضح مفيش حقل). `anotherPrint` في `receipt_identity.js` بيقول «فاتورتين» **بس** لنفس الرقم الكامل، مع `clearlyDifferent`، وفرق ساعتين أو أكتر بين الوقتين؛ ولو واحد منهم من غير وقت، لازم التاني يكون مطبوع بعد ما هو اتحفظ (توقيت القاهرة، وهامش 15 دقيقة). أي حاجة ناقصة = نفس الفاتورة زي الأول. التانية بتتحفظ على `<الـ id الثابت>_tHHMM`، والسيرفر بس بيحدده (`receiptDocId` في رد `checkReceiptDuplicate`)، و`resolvePaperDoc` هو اللي بيلاقيها في الفحص و`recountReceipt` و`replaceReceipt`؛ أي كود جديد بيدوّر على فاتورة بالـ id الثابت لازم يعدّي منه. القفل واحد للاتنين، وأول صرف بيحفظ فيه نسخة (`print`) من الوقت والإجمالي والسطور، فتعديل الفاتورة بعدها ما بيفتحش هدية. الأدمن بيشوف عليها «رقم متكرر» (من الـ id). مش متغطي: الرقم المختصر، وفاتورتين في صورة، و«كل العروض»، وWhatsApp. الـ functions تتنشر قبل الـ Hosting.

**إعادة الفحص على فاتورة ليها نسخة مقبولة (TAG-207):** قبل أي إعادة فحص (سريعة أو كاملة، في تدقيق الفواتير وسجل فواتير المندوب للأدمن) التطبيق بيسأل `findAcceptedCopy` (staff بس، قراية بس) عن سجل مقبول أو ملعوب لنفس الورقة في نفس الحملة: القفل والـ ids زي TAG-165، ومعاهم نفس الرقم بالظبط (`findPaperCopies` في `receipt_identity.js`؛ الرقم المختصر محتاج نفس اليوم والفرع معروفين في الاتنين). بعد القراية الكاملة بيسأل تاني بالرقم والتاريخ والفرع الجداد. لقى نسخة: مفيش قراية ولا قبول، والمرفوضة بيتكتب عليها `superseded_by`/`superseded_at` فتختفي من القوايم من غير مسح (ومسح السجل المقبول من الشاشة بيرجّعها)، ولو النسخة ما اتلعبتش خالص اللعبة بتتفتح عليها هي. لو السيرفر ما ردش، إعادة الفحص بتقف. وفاتورة اتلعبت ما بتتعدلش بإعادة الفحص. وقت الصرف `guardClaim` بيرفض (`duplicate_receipt`) أول صرف على مستند تاني لنفس الورقة، للأدمن كمان، والمستند اللي بدأ صرفه بيكمّل فرصه الباقية عادي (القاعدة: مفيش هدايا أكتر من اللي الفاتورة استحقته). إعادة الفحص ما بقتش تكتب `claimed_gifts` للهدية المباشرة؛ السيرفر بيكتبها وقت الصرف. **الـ functions تتنشر قبل الـ Hosting.**

**قراية تانية قبل الرفض (TAG-205، AIR-107):** لو المبلغ بس هو اللي ناقص، الصفحة بتقرا نفس الصورة مرة تانية واحدة (`SecondRead` في `core/utils/second_read.dart`، لحد 25 ثانية) قبل الحفظ وقبل رسالة الرفض، ومن غير أي تلميح للموديل عن العرض. بتتاخد كلها أو تتساب كلها: لازم تحقق العرض لوحدها، ونفس الرقم والتاريخ، وتلتين سطور الأولى، ومن غير أسعار بعيدة عن الكتالوج أو خصم ضايع، فعمرها ما بتقلل نتيجة. مفيش قراية تانية بعد مراجعة الأسعار (TAG-107) أو قراية أولى 25 ثانية+ أو كتالوج فاشل. التسجيل في `second_read` على الفاتورة. السيرفر بيعيد الأهلية زي الأول.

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

الصيغة: **الملف** — مين يفتحها — بتعمل إيه — بتقرا/تكتب — ملاحظات.

### 7.1 الدخول

* **`AuthScreen`** (`features/auth/presentation/auth_screen.dart`) — `/login` أو `/` لغير الأدمن. دخول الأدمن بإيميل وباسورد، مع «تذكرني». الصلاحية من الـ claim `role`؛ لو مسجّل ومفيش claim أدمن بيفضل على الشاشة دي.
* **`PortalAuthGuard` + `PartnerPortalLoginScreen`** (`partner_portal_login_screen.dart`) — بيلف بوابات البراند والعمليات. بيعدّي الأدمن مباشرة. بيتحقق من الجلسة المحفوظة مقابل `credentialVersion` الحالي (`partnerPortalInfo`)، ويفصل الأدوار (`brand_manager` ≠ `agency_ops`)، ويعدّي `lockedEventId` لبوابة الحملة الواحدة. الدخول عن طريق `partnerPortalLogin` (فيه throttle بعد محاولات كتير: HTTP 429 و`Retry-After`). المنطق في `core/services/partner_portal_auth_service.dart`.
* **الباسوردات hash على السيرفر بس (TAG-70):** الباسورد متخزن scrypt في `portal_secrets` (ومستند `portal_secrets_by_user/{sha256(slug|role|user)}` بيشاور عليه)، والمجموعتين مقفولين على أي عميل حتى الأدمن. التطبيق مابيعرفش الباسورد خالص: `PortalCredentialsDialog` وشاشة إنشاء الحملة بيعرضوا اليوزر وحالته بس، و«باسورد جديد» بينادي `setPortalCredentials` اللي بيرجّع الباسورد الجديد **مرة واحدة** وبيزوّد الـ version وبيعمل `revokeRefreshTokens` للجلسة القديمة. يوزر العمليات الخاص بالحملة (تفعيل وإلغاء) من الـ callable ده بس، ومستند الحملة مابقاش فيه اليوزر ولا الباسورد. الـ entity اللي مالهاش hash لسه بتدخل بالحقل القديم أو الافتراضي طول ما `PORTAL_PASSWORD_FALLBACK` مش `off` (لحد ما النقل يخلص على الإنتاج، `functions/scripts/migrate_portal_secrets.js`).

### 7.2 بوابة المندوب (عامة، Anonymous)

* **`ClientReceiptUploadScreen`** (`client_portal/presentation/client_receipt_upload_screen.dart`) — `/c/<slug>` أو `/e/<eventId>`.
  * بتجيب حملات الشركة اللي `isActive && isPromoterActive` (stream حي على `events`). لو أكتر من حملة فيه اختيار «كل الحملات» (`__AUTO_ALL__`) والفاتورة تتقيّم على الكل (`MultiCampaignReceiptEvaluator`). اختيار المندوب لحملة معيّنة بيفضل مع تحديثات الـ stream (أي صرف بيكتب `allocatedPrizes`)، والتلقائي بيرجع بس لو الحملة المختارة اتشالت (`autoModeAfterSnapshot`، TAG-140).
  * المندوب يصوّر (كاميرا/معرض، أكتر من جزء)، يدخل اسم ورقم العميل، ويبعت. الـ flow في 6.2.
  * لو الحملة موقوفة بتعرض شاشة الإيقاف. **تنبيه:** أي خطأ في تحميل الحملة (مثلًا Anonymous auth مقفول) بيظهر برضه «الحملة موقوفة»، وده مضلل وقت التشخيص.
  * بتسجّل الفواتير المرفوضة للمراجعة (`_recordRejectedReceipt`)، وفشل الحفظ (`logReceiptSaveFailure`).
  * **رصيد الفرع (TAG-152، `BranchStockGate` في `core/services/branch_stock_gate.dart`):** من الحملة اللي في الذاكرة (`_activeEvent`، من غير قراية زيادة). (1) قبل قراية الـ AI: لو كل الحملات المختارة متتبعة الرصيد ورصيدها صفر، الفحص بيقف برسالة «الفرع مفيهوش رصيد هدايا وبرجاء إدخال رصيد» (`ReceiptIssueKind.branchNoStock`) من غير AI. فرع الفاتورة مش معروف غير بعد القراية، فالفحص ده على مستوى الحملة. (2) بعد القراية ومعرفة الفرع وقبل رفع الصورة أو الحفظ أو اللعب: لو فرع الفاتورة رصيده صفر بيقف بنفس الرسالة باسم الفرع. (3) لو الرصيد أقل من الفرص، الفرص بتتقص على قد الرصيد (`capChances`)، والفاتورة بتتحفظ بـ `chances_cancelled_no_stock`، والمندوب بيشوف رسالة «اتلغت N لعدم وجود رصيد هدايا» قبل اللعبة (أو بعد لفة العجلة لو السيرفر قفل فرص)، واللعبة بتكمّل بعد ما يقفلها (`showChancesCancelledDialog`، مش `SnackBar` لأنها كانت بتغطي زرار العجلة، TAG-186). الحملة القديمة من غير `allocatedPrizes` ما بيتفحصش رصيدها. السيرفر هو الحكم الأخير (`NO_BRANCH_STOCK_MESSAGE`).
  * حصاد المنتجات/الأسعار/الفروع الجديدة في الخلفية بيشتغل **للـ staff بس** (المندوب الـ anonymous ممنوع يكتب في المجموعات دي، 2.0.155).
  * **اسم ورقم العميل بيفضلوا بعد reload (TAG-120):** بيتحفظوا على الموبايل (`RepCustomerDraftStore`، `core/utils/rep_customer_draft.dart`، localStorage) بمفتاح الـ slug أو الـ eventId لمدة 15 دقيقة، وبيتمسحوا مع تجهيز العميل اللي بعده (`_resetFormForNextCustomer`). مش بيتحفظوا في محاكاة المندوب في بوابة البراند. ولو فتح الكاميرا أو الصورة فشل، المندوب بيشوف رسالة مترجمة (`pickImageFailedAlert`) والتفاصيل في اللوج بس.
  * **«فرعك» (TAG-198، مساعدة بس):** سطر اختياري تحت كارت الحملة (`RepBranchLine`): المندوب يختار فرعه من نافذة سفلية (`rep_branch_sheet.dart`) ويشوف متبقي الهدايا فيه (`repBranchUnits`، من الحملة اللي في الذاكرة). **الاختيار ما بيدخلش في القبول ولا الرصيد ولا البرومبت ولا بيتبعت للسيرفر**؛ فرع الفاتورة هو الحكم. المصدر الوحيد `RepBranchStore` (`client_portal/domain/rep_branch_store.dart`، `{id, name}` لكل حملة وآخر اختيار عام بيكسب لو الفرع في الحملة)، ومشترك مع «الرصيد» و«الفواتير»، وبيقرا المفاتيح القديمة `pinned_branch_*` بالاسم الكامل بس. لو فرع الفاتورة مؤكد ومختلف بتظهر رسالة بعد الحفظ وقبل أي لعبة (`_noticeOtherBranch`، «كمّل» / «غيّر فرعي»، والاتنين بيكمّلوا)، وقبل `UnifiedMultiCampaignClaimScreen`. «كل العروض» من غير رقم، والرصيد العام «رصيد مشترك»، ولو قايمة الفروع ما اتحمّلتش السطر بيختفي. في محاكاة البوابة مفيش سطر ولا تخزين.
  * أزرار «الدليل» و«الرصيد» و«الفواتير» (تحت كارت الحملة، كانت أيقونات في الهيدر قبل TAG-105) بتفتح الدايالوجات اللي تحت.
  * **التصميم (TAG-105):** جسم الصفحة كله من الـ M3 kit (`lib/core/design/`) في `widgets/rep_receipt_capture_view.dart`، والشاشة نفسها فيها المنطق بس. الـ kit مبني على `package:material_ui` (أنواع `Theme` و`TextField`... مختلفة عن `flutter/material`)، فالجسم ملفوف في `M3Scope` (`lib/core/design/m3_scope.dart`) اللي بيدّي الـ theme من نفس لون التطبيق وخط Cairo بتاع التطبيق (`GoogleFonts.cairo`، مش ملف الـ playground)، و`main.dart` فيه `WesternDigitsMaterialLocalizations.delegate` علشان الـ sheets. كارت الحملة قصير بطلب محمد (1 ديسمبر): «أهلاً بك» + اسم الحملة + «ارفع فواتير مشترياتك وادخل السحب» + الحد الأدنى، ونصوص الترحيب بتاعة الحملة (`welcomeTitle`/`welcomeMessage`) مابتظهرش في الصفحة دي. في وضع «كل عروض الشركة (تلقائي)» (أكتر من حملة) الكارت بيكتب «كل عروض الشركة» بدل اسم حملة ومن غير سطر الحد الأدنى، لأن كل حملة بتتقيّم بحدها وحدها ظاهر جنب اسمها في الاختيار (TAG-143، `repWelcomeCampaignLine`). سطر الواتساب تحت خانة الرقم بيتبع زرار الواتساب بتاع الحملة (`showsWhatsappHint`، TAG-259؛ في «كل العروض» بيظهر لو أي حملة مفتوح فيها)، ومش بيعرف حالة الـ gateway بتاع الشركة. الدليل والرصيد والفواتير لسه بيفتحوا على آخر حملة كانت مختارة. في التست دوّر على `kit.TextField` (import `material_ui` as kit) أو بالـ keys `E2eIds.promoterCustomerName`/`promoterCustomerPhone`.
  * **متصفح جوه أبلكيشن (TAG-119):** لو الرابط مفتوح جوه Facebook/Messenger/Instagram/TikTok/Snapchat/LINE (`detectInAppBrowser`، `core/utils/in_app_browser_detect.dart`)، بيظهر كارت فوق كارت الحملة: على Android زرار «افتح في Chrome» (`intent://` مع fallback للصفحة نفسها)، وعلى iPhone نص «فتح في Safari»، و«نسخ الرابط» في الحالتين (ولو الـ clipboard ممنوع بيظهر الرابط نفسه للنسخ). الصفحة بتفضل شغالة عادي، وWhatsApp مش منهم. مش بيظهر في محاكاة المندوب. في التست: `ClientReceiptUploadScreen.debugUserAgent`.
  * **متصفح قديم (TAG-122):** `web/index.html` بيفحص قبل تحميل `flutter_bootstrap.js` (WebAssembly، Promise، fetch، `?.`/`??`). لو ناقص حاجة بيعرض رسالة «حدّث المتصفح» (عربي وإنجليزي، وعلى Android زرار «تحديث Chrome») ومش بيحمّل Flutter خالص، والـ watchdog (إعادة المحاولة بعد 20s والـ reload التلقائي) مش بيشتغل. على لينكات `/c/` بيشتغل من TAG-123 (قبلها كان على `/` بس).
  * **شاشة التحميل الأولانية (TAG-129):** HTML قبل Flutter في `web/index.html` (ونفس الـ CSS والـ markup في الـ fallback بتاع `share_preview.js`): كلمة **Tashil** بس (`#splash-wordmark`) وشريط تحميل M3 2024 (`primary` على `secondaryContainer`)، من غير لوجو ولا نص تاني بطلب محمد. الألوان CSS variables في `:root` من `ColorScheme.fromSeed(AppTheme.defaultSeedColor)` فاتح بس (التطبيق بيفتح فاتح دايمًا)، و`test/tag129_splash_colors_test.dart` بيتأكد إنها نفس الـ scheme، فلو غيّرت الـ seed حدّث الـ hex. `.splash-card` لازم يفضل في الـ markup لأن رسالة «حدّث المتصفح» والـ watchdog بيكتبوا فيه (وبيدّوه `has-notice`). **بتختفي على `flutter-first-frame` بس (TAG-132):** مفيش MutationObserver على `flutter-view` (كان بيقفلها قبل أول رسمة بـ 1.5-2 ثانية فتبان صفحة فاضية)، والـ listener بيتسجّل قبل تحميل `flutter_bootstrap.js`. الـ fallback بتاع `share_preview.js` فيه نفس الـ dismiss ونفس الـ watchdog بالنص (بين `tashil-watchdog:start/end`، والتست بيقارنهم): 20s زرار إعادة المحاولة، والـ reload التلقائي مرة واحدة في الجلسة ومش بيلغي تنزيل بطيء (TAG-176): 180s لو `main.dart.js` لسه ما وصلش، أو 75s بعد آخر ملف وصل، وبحد أقصى 300s. التأجيل جوه الـ watchdog بس، و`tashilHardReload` زي ما هي. **خط Cairo قبل أول frame (TAG-133):** `main()` بيبدأ تحميل أوزان Cairo (400/500/600/700) أول حاجة (`startCairoPreload`، `core/theme/cairo_font_preload.dart`) بالتوازي مع Firebase، وقبل `runApp` بيستنى `GoogleFonts.pendingFonts()` لحد 3 ثواني (fail-open)، فأول frame ما بيبقاش فيه مربعات بدل العربي في أي شاشة.
  * **سرعة الفحص (TAG-124):** تجهيز الصورة (1400×1600، JPEG 78، تباين 1.25، إضاءة 1.05) بيبدأ بالمتصفح وقت اختيار الصورة (`_receiptPrepFutures`)، والفحص بيستعمل نفس النتيجة (`ReceiptImageCalibrator.reusePreparedOrCalibrate`) بدل ما يجهّز تاني، ولو مش موجودة يرجع للـ calibrator زي الأول. الدالة `tashilResizeReceiptImage` بقت في `web/receipt_resizer.js` (من غير كاش)، و`index.html` وصفحة الـ fallback بتاع `sharePreview` بيحمّلوه، والـ Dart بيحمّله بنفسه لو مش موجود. التحميل بيظهر قبل أي شغل تقيل (`_waitForLoaderFrame`)، والتجهيز بيمشي بالتوازي مع الكتالوج والفروع ومحتوى الحملة بعد استعادة الـ session وفحص تواريخ الحملة. ترتيب dupCheck ← الرفع ← الحفظ ← العرض ما اتغيرش. **ممنوع تقلل المقاس أو الجودة** (شرط محمد).
  * **فروع الحملة في كاش (TAG-164، `CampaignBranchCache` في `core/services/campaign_branch_cache.dart`):** توقيعات الفروع اللي بتروح للبرومبت بتتحمّل مرة واحدة لكل نطاق (`CampaignBranchScope`: الـ `branchIds` والسلاسل مترتبين، و`eventId` لو الاتنين فاضيين). التحميل بيبدأ أول ما الحملة تتحمّل أو الاختيار يتغيّر (`_preloadCampaignBranches`)، والفحص اللي يلاقيه لسه شغال بيستناه هو نفسه، فالمحاولة التانية بعد مهلة الـ 8 ثواني بتكمّل على نفس التحميل بدل ما تبدأ من الأول. بيتحفظ بس لو نجح ورجّع فروع، ولمدة 30 دقيقة. `getCampaignBranches` بيعمل query واحدة بالسلسلة ويفلتر بالـ ids (والـ id اللي برة السلسلة بيتقري لوحده) بدل قراية لكل فرع. `branch_load.source` = `cache`/`inflight`/`fresh`.
* **`CampaignBriefDialog`** — فكرة الحملة وقواعد العرض بصياغة مفهومة والفروع المشاركة متجمعة حسب السلسلة (بالـ ID أولًا، والاسم fallback للحملات القديمة). **TAG-131:** سطر الشرط من `ruleConditionText` (قاعدة الإنفاق «بقيمة X أو أكثر من …»، ومن غير `triggerProduct` بيعرض عدد الأصناف `listedItemCount` حتى لقاعدة الـ product set)، والمكافأة من `PromotionalRuleItem.displayReward` (`rewardValue` ثم `linkedGiftsSummary`). نفس الـ helpers في ملخص القاعدة في المحرر و`conditionSummaryText`، فمفيش «[]». وأرقام لوحة الحملات `NumberFormat.decimalPattern('en')` في كل اللغات.
* **`CampaignGiftBalanceDialog`** — هدايا الحملة، سجل الصرف اليومي بتنقّل بالتاريخ، ورصيد الفرع. المندوب يقدر «يثبّت» فرعه بالزرار (نفس اختيار «فرعك»، TAG-198؛ الفرجة على فرع تاني مش بتغيّره). فرع مالوش صفوف في حملة strict بيعرض صفر. **TAG-222:** كل صف رصيد بيروح لفرعه بـ `rowIsBranch` بس (الـ id ثم الاسم الكامل)، وصفوف فرع اتشال من الحملة ما بتظهرش على أي فرع ولا في «كل الفروع». **TAG-220:** أرقام سجل الصرف من السيرفر (`branchGiftSpend` ← `BranchSpend` في `client_portal/domain/branch_spend.dart`)، لأن الـ rules بترفض للمندوب أي query على فواتير غيره؛ ما ترجعش لقراية `receipts_transactions` من الشاشة. اليوم بتوقيت القاهرة وبيتحسب بوقت الصرف (`claimedAt`، ولو مش موجود `timestamp`). لو السيرفر ما ردش بتظهر رسالة وزرار «حاول تاني»، وعمر الفشل ما بيتعرض صفر. الـ functions تتنشر قبل الـ Hosting. **TAG-237:** آخر أرقام اتحمّلت لنفس الحملة والفرع واليوم بتظهر على طول (`BranchSpendCache` في `branch_spend.dart`، في ذاكرة الصفحة بس) وتحتها سطر حالة: «بنحدّثها»، أو وقت آخر تحديث، أو إن التحديث فشل وزرار إعادة. طلب واحد بس شغال لنفس السؤال، وتغيّر الرصيد بيستنى 1.5 ثانية قبل ما يسأل، فما ترجعش لنداء مع كل snapshot. **TAG-236:** بتفتح على اختيار الفرع زي «الفواتير» (تحت)، وما بتسألش السيرفر قبل الاختيار. **TAG-257:** لو فيه فرع محفوظ وحملة واحدة مختارة، الصفحة بتطلب سجل النهارده للفرع ده أول ما تعرفه (`BranchSpendPrefetch`، مرة واحدة لكل حملة وفرع ويوم، والفشل ساكت)، والنافذة بتنضم لنفس الطلب، فلازم الـ query في الاتنين تفضل متساوية. وتوزيع صفوف الرصيد على الفروع من `EventModel.rowsByBranch` بس؛ `rowIsBranch` من غير الـ id جوه loop بيحسب كود الفرع مع كل صف وكان بيوقّف الصفحة ثواني.
* **`PromoterInvoicesDialog`** — سجل فواتير المندوب: فواتيره هو (`submittedByUid`)، وتاريخ الفرع كله عن طريق `listBranchReceipts` (المندوب الـ anonymous مش بيقدر يقرا فواتير غيره مباشرة). **TAG-219:** السيرفر بيرتّب بالأحدث قبل الحد، والشاشة (`BranchHistory` في `client_portal/domain/branch_history.dart`) بتجيب أحدث 100، والأقدم بزرار «فواتير أقدم» أو لوحده لما يتختار يوم أقدم، والتحديث كل دقيقة بيقرا آخر 30 دقيقة + الجديد بس. علامة «+» جنب العدد = فيه أقدم لسه ما اتحمّلش. الـ functions تتنشر قبل الـ Hosting. بحث وفلترة بالفرع والتاريخ. إعادة الفحص (قواعد سريعة أو AI كامل) **للأدمن بس**. **TAG-236 (الفرع الأول):** لو مفيش فرع مثبّت والحملة فيها أكتر من فرع، النافذة بتفتح على قايمة الفروع (`BranchPickView` في `branch_first.dart`) من غير أي قراية، وبعد الاختيار بتعرض تثبيته (`RepBranchStore`). الـ staff بيقروا الفرع والفترة المختارين بس (`StaffReceipts` في `client_portal/domain/staff_receipts.dart`): الأحدث الأول وبعدها الباقي، و«كل الفروع» لأكتر من يوم بالصفحات (100 + «فواتير أقدم»). «كل الفروع» بتفلتر بـ `status` (مفيش index حي لـ `campaignId + timestamp` لوحدهم على الإنتاج)، ففاتورة من غير `status` ما بتظهرش فيها. العدد = اللي في القايمة، و«…» لحد ما السيرفر يرد، و`pending_review` في «الكل» بس. المندوب ومحاكاة البوابة بيقروا زي الأول.
* **`ReceiptIssueDialog`** — مكان واحد لكل أسباب الرفض والأخطاء التقنية، بعنوان وتلميح «تعمل إيه» بالعربي والإنجليزي، وكود الخطأ صغير للدعم. اختيار السبب في `kindForInvalidReceipt` (دالة pure، ترتيب ثابت)، والنص الحر بيتصنّف بـ `classifyConditionText`: «غير معتمد» لوحدها مش «مش بون كاشير» (TAG-125: رفض الفرع/السلسلة كان بيظهر «الصورة ليست بون كاشير»). **TAG-255:** أي رفض بعد القراية فيه سطرين «رقم الفاتورة» و«الفرع» (`scannedReceiptDetails`)، بنفس القيم المتسجلة على الفاتورة المرفوضة علشان البحث يلاقيها؛ أي `_showIssue` جديد بعد القراية لازم يبعت `scan`.
* **`UnifiedMultiCampaignClaimScreen`** — لما فاتورة واحدة تستحق من أكتر من حملة لنفس الشركة: خانات أرقام الفواتشر لكل حملة وصرف الكل. **TAG-130:** لكل حملة المندوب بيعمل مستند الفاتورة مرة واحدة (`create` بس) من غير حقول الصرف، وبعدين نداء صرف واحد بـ `receiptId` (`MultiCampaignClaimRunner` في `client_portal/domain/multi_campaign_claim_runner.dart`)، والسيرفر هو اللي بيكتب `game_played`/`claimed_gifts`/`claim_status`. فشل حملة ما بيوقفش الباقي، وزرار إعادة المحاولة بيعيد الخطوة اللي ما خلصتش بس (من غير `set` تاني)، و`already_claimed` بيتحسب اتصرفت، والواتساب للي اتصرف بس. **TAG-136:** لو الـ create رجع `permission-denied` (يعني غالبًا وصل قبل كده والرد ضاع) بيكمّل على الصرف على طول، ولو الصرف قال `not-found` بيعرض خطأ الـ create. أي create اتبعت (حتى لو فشل) بيمنع فحص التكرار في إعادة المحاولة. وبعد فشل جزئي أي خروج (الرجوع، «إلغاء»، «الرجوع وتصوير»، ورجوع النظام) بيطلب تأكيد و«ارجع وأعد المحاولة» هو الافتراضي.

### 7.3 الألعاب وصرف الهدايا (`features/games/presentation/`)

كل الألعاب ليها وضع `isDemo` (من غير خصم ولا WhatsApp) بيستخدمه «أنواع الألعاب» في لوحة الأدمن، وبيظهر فوقها `GameDemoBanner`.

* **`DirectGiftClaimScreen`** — هدية فورية من غير لعب. الصرف **تلقائي** أول ما الفوز يظهر (2.0.163)، وزرار المندوب بس بيأكد التسليم الفعلي (أو يعيد محاولة صرف فشلت). بيحترم سقف القطع للفاتورة (2.0.164، الأعلى قيمة أولًا). بيدعم `rewardOptions` (العميل يختار) وأرقام كروت الفواتشر حسب `voucherSerialMode`، وتنبيه رصيد قليل للمندوب.
* **`ChooseGiftScreen`** — شبكة هدايا يختار منها العميل (ومع `consuming` جولة لكل شريحة). بيقرا الـ ledger من السيرفر بس (مش الكاش) عشان الاستكمال بعد انقطاع (`claim_ledger_resume`).
* **`ScratchCardScreen`** — كارت كشط، والخصم بعد الكشف.
* **`SpinTheWheelScreen`** — عجلة. في أي حملة ليها `allocatedPrizes` بتعرض كل هدايا القاعدة اللي الفاتورة حققتها في كل الفروع، شكلها عادي، حتى لو رصيدها خلص أو متوزعة على فرع تاني أو مالهاش صف رصيد (TAG-182). فيه قايمتين منفصلتين: `_items` هي قايمة السحب اللي بتتبعت `candidates` (`EventModel.wheelGiftNamesForBranch`)، و`_extraItems` للعرض بس (`EventModel.extraWheelGiftNames`) وعمرها ما تتبعت للسيرفر، وبتتملي بس لما السيرفر هو اللي بيختار. الهدية المعروضة بس بتدخل السحب مع أول عجلة تتفتح بعد ما يتحط لها رصيد في الفرع. السيرفر هو اللي بيختار الهدية مع كل لفة (`CompanyGiftsService.claimWheelSpin` ← `decrementCampaignPrize` بـ `wheelPick`): اختيار عشوائي متساوي بين الأصناف اللي ليها رصيد في فرع الفاتورة بس، وخصم وتسجيل `prizes_won` في نفس الـ transaction، والعجلة بتقف على الخانة اللي رجعت. الجهاز ما بيحددش الهدية (TAG-154). **TAG-183 (هدية الشريحة):** لو الحملة فيها أكتر من قاعدة وواحدة منهم على الأقل مربوطة بهدايا (`giftsDependOnRule` / `ruleGiftBook`)، كل لفة بتاخد من هدايا قاعدتها بس. السيرفر بيحسب قاعدة كل فرصة من سطور الفاتورة (`metRules`، الأعلى الأول: 1200 على 1000/200 = لفة من كل شريحة)، وبياخد أول فرصة هداياها ليها رصيد في الفرع، وبيكتب `ruleId` في `claimed_gifts`. مفيش رصيد في شرائح الفاتورة = `no_branch_stock` (قرار محمد)، والفرص اللي هداياها خلصت بتتقفل. القاعدة اللي ما تتحسبش على السيرفر (`combo` أو من غير أصناف) بتتشال بس لو المبلغ أكيد أقل من حدها. الـ staff بيتجاوز بس لو الفاتورة مش محققة ولا قاعدة. ربط الصف بالقاعدة بالـ `giftId` ثم الاسم الكامل. **TAG-185:** الهدية المشتركة بين شريحتين بتتعد مرة واحدة في الفرص المتاحة (`playableChances` في `security_functions.js` و`features/admin/domain/playable_chances.dart`، نفس الحالات في التستين)، و`prizes_won` فيها اسم صف الرصيد مش الاسم اللي الجهاز بعته، والعجلة بتفتح على «نفدت هدايا العرض» لو قايمة هدايا الشريحة فاضية. **TAG-190:** كل لفة بتبعت `spinIndex` (عدد الهدايا اللي الشاشة عرضتها). لو `prizes_won` على الفاتورة أطول منه، يبقى رد اللفة ضاع، والسيرفر بيرجّع نفس الهدية المسجلة (`recordedSpin`، `replayed: true`) من غير خصم ولا كتابة، حتى لو دي آخر فرصة أو الحملة اتقفلت، وللـ staff كمان. من غير `spinIndex` (نسخة قديمة) كل حاجة زي الأول. الـ functions تتنشر قبل الـ Hosting. **TAG-217:** كل انتظار قبل اللفة ليه حد (الحملة 8 ثواني، الصرف 20، قراية الفاتورة 5)، وبعد 6 ثواني بيظهر «النت بطيء»، وبعد الحد رسالة «لف تاني» والزرار بيرجع. ما تعملش حد زي ده لأي لعبة نداها من غير `spinIndex`، لأن الإعادة فيها ممكن تصرف مرتين. حملة "كل الفروع": قايمة السحب فيها الأصناف اللي ليها رصيد بس، والاختيار برضه من السيرفر. الديمو والحملات القديمة من غير `allocatedPrizes` لسه بتختار على الجهاز. بيقفل اللعب لما الفرص تخلص. **الشكل (TAG-169):** العجلة (`widgets/prize_wheel.dart`) بتاخد كل المساحة الفاضية، وحجم أسماء الهدايا بيتحسب من حجمها (`WheelLabels`). الألوان درجات فاتحة من `brandColor` بتاع الحملة أو لون التطبيق (`WheelPalette`)، ولوجوهات الحملة تحت العجلة في مربعات متساوية ثابتة (`WheelLogoStrip`). على الموبايل بالعرض (ارتفاع أقل من 400) المسافات والمربعات بتصغر علشان الصفين يظهروا من غير scroll، والهيدر بيختفي وزرار الصوت بيبقى في ركن العجلة علشان أسماء الهدايا الطويلة ما تتقصش، ومكان التلميح محجوز فاللوجوهات مش بتتحرك مع اللف (TAG-174). العجلة ليها `GlobalKey` لازم يفضل: الـ stream بتاعها ليه مستمع واحد، ومن غيره لف الموبايل أثناء الدوران بيضيّع النتيجة. **TAG-175:** فاتورة حقيقية ما بتلفش غير لما مستند الحملة يتقري (`_campaignRead`)؛ لو القراية فشلت مرتين بتظهر رسالة وزرار «حاول تاني» من غير أي صرف. والسيرفر بيسجّل في اللوج (`legacy_wheel_claim`) أي صرف `gameType: 'wheel'` من غير `wheelPick` في حملة ليها رصيد، وبيرفضه (`legacy_wheel_rejected`) بس لو `system_settings/claims.rejectLegacyWheel` = `true` (مقفول افتراضيًا، وفتحه على الإنتاج بموافقة محمد بعد قراية اللوج، لأن الصفحة القديمة بتصرف بعد ما العجلة تقف). الأدمن مستثنى. **TAG-173:** `animateFirst: false` لازم تفضل (المكتبة بتلف لوحدها أول ما الصفحة تفتح)، والصرف بيحصل بس لنهاية لفة اتبعتت بضغطة (`_spinSent`، `_onWheelStopped`)، وحملة اختيارها من السيرفر عمرها ما تصرف من مسار الجهاز.
* **`MysteryBoxScreen`** — صناديق مفاجآت. **بيتفتح من الديمو بس**؛ مش من ضمن قيم `gameType` ومش بيتوصل من مسار الفاتورة.
* **`WinnerCelebrationDialog`** — احتفال الفوز (confetti) ومتابعة إرسال WhatsApp.
* **`GameTypesScreen`** — تبويب في لوحة الأدمن: شرح كل لعبة وديمو حي وسيناريوهات (عرض مفرد، مضاعفة 2×، سلة مجمعة) وتجربة الأصوات.
* **`EmulatorFixtureGiftClaimScreen`, `EmulatorMissingLedgerProbeScreen`** — للاختبارات على الـ emulator بس.

الصرف في كل الألعاب: `CompanyGiftsService.decrementCampaignPrize` ← callable `decrementCampaignPrize` مع retry وfallback (`claim_retry.dart`, `claim_callable_fallback.dart`). السيرفر بيرفض صرف تاني لنفس الفاتورة.

### 7.4 لوحة الأدمن (`AdminDashboardScreen`)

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
| 12 | أكواد الفروع (`super_admin` بس، بيظهر جنب السلاسل) | `BranchCodesScreen` |

ترتيب القايمة من `_railTabs`، ورقم التبويب مش هو مكانه في القايمة.

* **تبويب الحملات (0)** — كروت كل الحملات (فلترة بالحالة وعدّادات)، إنشاء حملة، المسودات (`CampaignDraftsSheet`). كل كارت: الفروع، الـ slug، الحد الأدنى، الفترة، عدد الأصناف، نسخ البرومبت، نسخ الروابط الثلاثة، معاينة حية لكل بوابة، `PortalCredentialsDialog` (يوزرات البوابات + كارت WhatsApp جاهز للإرسال)، تعديل (`CreateEventScreen(eventToEdit)`)، `VoucherSerialsManagementDialog` (سجل أرقام كروت الفواتشر وإعادة تعيينها)، وحذف الحملة (وبعدها مسح `content/` best effort).

* **`CreateEventScreen`** (إنشاء/تعديل حملة، ~10k سطر). الأقسام بالترتيب:
  1. البيانات الأساسية: الاسم، الشركة (من `companies`)، الـ slug، الحد الأدنى، اختيار المنتجات من الكتالوج (بحث وفلترة براند، مع aliases عربي زي Axe/Lux)، الفرص المتعددة، وضع أرقام الفواتشر، الفواتير التكميلية، إشعار WhatsApp، يوزر الوكالة الخاص بالحملة.
  2. فترة السريان.
  3. نوع اللعبة (مع إعدادات `chooseGift` و`directGift`).
  4. السلسلة والفروع: اختيار سلسلة أو أكتر، إضافة سريعة لسلسلة/فرع، و`SmartBranchBatchImporterDialog` (استيراد فروع من Excel أو صورة فاتورة بالـ AI وتسجيل الجديد).
  5. توزيع الهدايا على الفروع (يدوي أو بالتساوي). **TAG-155:** ده في إنشاء حملة جديدة بس. في التعديل الخطوة للعرض بس (رصيد كل فرع وزرار «افتح شاشة الأرصدة»)، والحفظ مش بيكتب أي رصيد: `saveCampaignEdit` بيتجاهل `openedPrizes`/`draftPrizes` خالص، والأرصدة بتتعدّل من `BranchStockBalancesScreen` بس. **TAG-156:** سطر «الفروع المعتمدة حصراً» في البرومبت بيتظبط مع الفروع المحفوظة عند الحفظ (`CampaignAiAssistantService.syncBranchLine`): «كل الفروع» بيشيله، والفروع المختارة بتستبدله.
  6. استوديو الـ AI والقواعد: قواعد العرض (إضافة/تعديل، presets، كشف تعارض `RuleConflictIssue`)، «هيكلة الحملة بالـ AI» من وصف حر (`CampaignAiAssistantService`، بيقسّم الفاوتشر لفئات المخزون)، والبرومبت بيتولّد من القواعد (البرومبت المكتوب يدوي ما بيتلمسش).
  7. واجهة العميل: النصوص والشروط واللوجو، و«شكل صفحة عجلة الحظ» (`CampaignWheelBrandingEditor`، TAG-169): لون البراند ولحد 8 لوجوهات. اللوجو بيترفع أول ما يتختار (`company_logos/wheel_*`)، ومش بيغيّر لوجو الشركة، والحفظ مقفول لحد ما الرفع يخلص. ولون مكتوب ناقص بيمنع الحفظ، والسيرفر بيشيل اللوجو المتكرر (TAG-174). عنوان نافذة الروابط بعد الحفظ «تم تفعيل الحملة!» للحملة الجديدة أو اللي اتفعّلت فعلًا بس، والتعديل العادي «تم حفظ التعديل».
  * أزرار: حفظ مسودة (`event_drafts`)، «جرّب على فاتورة» (`CampaignTryReceiptDialog` ← `dryRunCampaignEligibility`)، حفظ (الخطوات في 6.1).
  * **TAG-62:** في التعديل، الحفظ مقفول لحد ما منتجات/برومبت الحملة يتحملوا من `content/`، وإلا هيتمسحوا.
  * **TAG-101:** لو قاعدة فيها 500 صنف (باركود + اسم) أو أكتر، أو الحملة فيها قاعدة set-backed، كل قاعدة فيها قوايم بتتحفظ في `events/{id}/products` قبل كتابة الحملة (`CampaignProductSetEditor`)، والقاعدة اللي قوايمها ما اتغيرتش بتحتفظ بالـ version بتاعها. في التعديل القوايم بتتحمّل من الـ subcollection والحفظ مقفول لحد ما تخلص. الحملات الصغيرة بتتحفظ زي الأول.
  * **TAG-102:** اختيار أصناف للقاعدة ما بقاش بيوسّع العرض: مفيش عروض بالبراند: أي قاعدة بتتحفظ بأصناف متحددة بتطابق بالباركود ثم الاسم الكامل بس (`matchBrandWords: false`، و`requiredBrands` بيتمسح ماعدا الكومبو)، وشرائح البراند اتشالت من نافذة القاعدة. ونافذة الاختيار بتعلّم الأصناف المحفوظة بالباركود/الاسم (القاعدة اللي جاية من `events/{id}/products` مالهاش ids). ولما الصنف ينفع لعرض خاص ولقاعدة شركة عامة، الصفحة بتختار الأعلى قيمة (`docs/04`). ونفس الكلام لصنف برا قوايم القواعد خالص لو العرض الخاص مسكه بكلمة براند والقاعدة العامة بتقبله (TAG-127: الصفحة بتسعّر الفاتورة 3 مرات وبتاخد الأعلى، فعمرها ما تقل عن الأول).
  * **TAG-128 «كل منتجات الشركة ما عدا»:** قاعدة spend ممكن يبقى عليها `productScope: {type: all_company_except, excludeRuleIds, brandWords}` (اختيار في نافذة القاعدة لما الشرط «حسب الإنفاق»). لو موجود هو اللي بيحدد العضوية قبل أي قايمة أو `listOnlyMatching`: أي سطر للشركة باسم مقروء (والسيرفر كمان بيشيل اسم ماركة منافسة بـ `brandWords`)، ما عدا أصناف القواعد المستثناة (الباركود، فرق 12/13 رقم، كرتونة GTIN-14، أو الاسم الكامل؛ كلمات البراند مش بتستثني). القواعد اللي بتستثني نفس القواعد بتعمل سلم واحد. قاعدة مستثناة مش موجودة ← محدش بيتحسب (fail closed). باقي fields القاعدة بتفضل زي ما هي للنسخ القديمة. `saveCampaignEdit` (و`CampaignEditSave.productScopeProblem` في التطبيق) بيرفض إشارة غلط أو حملة consuming، وبيرفض محرر قديم شال الحقل إلا مع `productScopeCleared`. المنطق في `functions/product_scope.js` و`PromotionalRuleMatcher.productScopeMember`، والحالات المشتركة في `eligibility_parity.json`.
  * **TAG-159 «باركود ← اسم ← براند» (`brandFallback`):** قاعدة spend (مش consuming، ومش مع `productScope`) ممكن يبقى عليها `brandFallback: {brandWords}` جنب قايمتها (عادية أو set-backed)، من سويتش «احسب أي منتج للشركة بالبراند» في نافذة القاعدة. القايمة بتحكم الأول (الباركود ثم الاسم بالظبط)، والسطر اللي ما اتطابقش بيتحسب بالبراند بس لو `isTargetCompany` واسمه فيه كلمة من `brandWords` ككلمة كاملة بعد `norm` (مش جزء من كلمة)، ومفيهوش ماركة شركة تانية الحملة مش مغطياها (`namesBrandOutsideCampaign`). القايمة دي واحدة للتطبيق والسيرفر: `functions/known_brands.json` و`lib/core/constants/known_brands.dart` (بيتولّد بـ `dart run tool/gen_known_brands.dart`، وفيه تست بيقارن). النسخ القديمة بتتجاهل الحقل وتفضل على القايمة بس. `saveCampaignEdit` (`assertBrandFallbacks`) و`CampaignEditSave.brandFallbackProblem` بيرفضوا قاعدة مش by_spend أو من غير كلمات أو consuming، والمحرر القديم اللي شال الحقل إلا مع `brandFallbackCleared`. المنطق في `brandFallbackMember` (`functions/product_scope.js` و`PromotionalRuleMatcher`)، والحالات المشتركة في `eligibility_parity.json`.
  * لو الحفظ ما اتأكدش من السيرفر بيظهر `CampaignSavePendingBanner` وزرار «تحقق».

* **`CampaignReportsScreen`** (التحليلات) — تقارير حملة: KPIs، الأصناف الأكثر مبيعًا (أصناف الشركة بس أو الكل)، توزيع الفروع والسلاسل (رسوم `branch_chain_analytics_charts.dart`)، جدول الفواتير بالصفحات، فلترة بالتاريخ واليوم، تصدير Excel/CSV. بتقرا `events` و`receipts_transactions` و`branches`. نفس الشاشة هي تبويب «التحليلات» في بوابة البراند. **TAG-192 (أرقام محفوظة):** Firestore بيعرض النسخة المحفوظة على الجهاز الأول، فالأرقام «مؤكّدة» بس بعد snapshot فيه `isFromCache == false` (`LiveDataFreshness` في `core/services/live_data_freshness.dart`، ونفسه في `InvoicesLogScreen`). قبل كده بيظهر `SavedDataNotice` («أرقام محفوظة على الجهاز، بنحدّثها…»، وبعد 10 ثواني «لسه بتتحمّل من السيرفر» وزرار «حدّث» اللي بيسأل السيرفر بـ `Source.server`. **TAG-228:** «راجع النت» الأحمر بيظهر بس لو المتصفح أوفلاين (`browserOnline`) أو السيرفر `unavailable`؛ ومهلة «حدّث» والاستعلام الحي لسه شغال = بطيء مش فشل. وFirestore بتاع البوابة بس (`partner-portal`) بكاش مشترك بين التابات)، والتصدير مقفول في الزرار وجوه الدالة. الـ stream بيكتب الفواتير في الكاش الثابت بمفتاحه هو، فما تقراش `snapshot.data` في الـ builder (الـ StreamBuilder بيحتفظ بنتيجة الحملة القديمة). السيرفر بس هو اللي يقدر يستبدل المحفوظ بصفر فواتير. وسطر `ReportScopeLine` فوق الكروت بيقول الفترة («إجمالي الحملة» أو «يوم … بس» مع «اعرض الإجمالي»)، ومع فرع مختار (TAG-193) الفترة «كل الأيام» بتبقى في سطر الفرع نفسه، واليوم المختار بياخد سطر لوحده. **TAG-194 (باقي شاشات البوابة):** المبيعات اليومية وأرصدة الفروع والفواتشر ومخزون الهدايا والمقارنة بيقروا كل queries الشاشة من `LiveQueries` (`core/services/live_queries.dart`): الحالة المعروضة هي أسوأ حالة فيهم، والتنبيه والتصدير بيفتحوا بس لما السيرفر يأكّد كلهم، و«حدّث» بيسأل عن اللي مش مؤكد بس، والمحفوظ الفاضي ما بيستبدلش أرقام إلا لو من السيرفر. لو مفيش حاجة تتعرض بيظهر `LiveQueriesPlaceholder` (تحميل أو خطأ وزرار إعادة) بدل أصفار. والرد الفاضي من نسخة الجهاز معناه «مش معروف» مش «مفيش» لحد ما السيرفر يأكّده (ماعدا `mayBeEmpty` زي التسويات). في شاشة الأرصدة كتابة الخانات والتوزيع بالجملة والتصفير والحفظ والتسوية مقفولين طول ما فيه query مش مؤكدة (`_editLocked`، والدوال نفسها بتفحص تاني)، واللي اتكتب بيفضل. سجل حركات المخزون ليه تنبيه لوحده. أي شاشة جديدة في البوابة تستعمل `LiveQueries` ومفتاح كاش فيه الشركة والحملة المقفولة، مش `.snapshots()` مباشرة. وتدقيق الفواتير بيكتب الفترة فوق الكروت (بيفتح على النهارده) مع «اعرض كل الأيام». قراية `branches` و`events` في إطار البوابة نفسه وشاشة التسويق برّه ده.

* **`CompanyCatalogScreen`** (دليل الشركات) — تسجيل الشركات بكود (slug) فريد وتعديلها وحذفها، وكتالوج منتجات كل شركة: إدخال يدوي، استيراد Excel/CSV بأي ترتيب أعمدة (Gemini بيكتشف الأعمدة، `AiProductCatalogService`)، قائمة معاينة قبل الحفظ، منع تكرار الاسم/الباركود، تدقيق وإزالة المكرر، مسح كل منتجات شركة، «aliases» الكاشير لكل سلسلة، مراجعة المنتجات المكتشفة من الفواتير (`AiDiscoveredProductsDialog`)، والدخول على يوزرات البوابات. بتكتب `companies` و`company_products`.

* **`RetailChainsScreen`** (السلاسل والفروع) — CRUD للسلاسل والفروع، بحث، seed للسلاسل المعروفة، تنظيف التكرار، و«مسح فاتورة بالـ AI» لاستخراج بصمة الفرع (Store ID، POS، رقم ضريبي، سجل تجاري، خط ساخن، عنوان) ومقارنة الفرق قبل التحديث (`_showBranchUpdateDiffDialog`)، ودمج بيانات الفروع المرصودة من الفواتير. بتكتب `retail_chains` و`branches` عن طريق `RetailChainsService`.

* **`BranchCodesScreen`** (أكواد الفروع، TAG-270، `super_admin` بس) — السلاسل وفروعها وحالة كود كل فرع (شغال، موقوف، من غير كود) والموبايلات اللي دخلت في آخر 30 يوم. كود جديد لفرع (الموبايلات تفضل أو تخرج كلها)، إيقاف (بيخرّج الكل)، أكواد الفروع الناقصة مرة واحدة، السلسلة الافتراضية، والاسم الإنجليزي. الكود بيظهر مرة واحدة بس. كل حاجة من الـ callable `setRepBranchCode`.

* **`ChainProductsIntelligenceScreen`** (ذكاء المنتجات والأسعار) — مقارنة أسعار نفس المنتج بين السلاسل (رادار شامل، مقارنة سلسلتين، الأرخص/الأغلى، كسر الأسعار، عروض المنافسين، «فرص توريد» لمنتجات مش موجودة عند فتح الله)، مصفوفة `ChainProductsMatrixTable`، تاريخ السعر (`ProductPriceHistoryDialog`)، «تدقيق جديد» (healing: إعادة فحص الفواتير بالـ AI)، تصدير. البيانات في `chain_products_catalog` (`ChainProductsIntelligenceService`). المقارنة دايمًا بين السلاسل الأم (`normalizeRetailChain`)، وسعر الوحدة مش إجمالي السطر (AGENTS.md #4).

* **`InvoicesLogScreen`** (تدقيق الفواتير، ~8.5k سطر) — نفس الشاشة للأدمن والبوابات (`isEmbedded`، `lockedCompanySlug`، `lockedEventId`). فلترة بالحالة (`accepted` الافتراضي / `rejected` / `all`)، الحملة، الفرع (المعتمد بس)، التاريخ، والبحث؛ KPIs بتتحسب للفرع المختار؛ صفحات (`_loadMore`)؛ تصدير CSV؛ بحث برقم الفاتورة. **للأدمن بس (مش embedded):** حذف فاتورة (**TAG-233:** بالـ callable `deleteReceipt` بس؛ المسح ورجوع الهدايا لرصيد الفرع في transaction واحدة، وعمر المتصفح ما يكتب `allocatedPrizes`. لو مفيش صف رصيد للهدية الفاتورة ما بتتمسحش غير بتأكيد تاني، ولو السيرفر رفض الصور بتفضل. الـ functions تتنشر قبل الـ Hosting)، إعادة فحص (قواعد سريعة أو AI كامل) وكتابة النتيجة على المستند، وفتح Copilot عقل الـ AI على الفاتورة. **TAG-206:** كل محاولة رفع ليها ملف صورة لوحدها (`ReceiptImageStorage.path`، `core/utils/receipt_image_storage.dart`؛ قبلها كل محاولات نفس الورقة كانت على `{receiptNumber}.jpg`)، والحذف بيمسح كل أجزاء الصورة بس لو السيرفر أكّد إن مفيش فاتورة تانية بتستعملها، ولو الفحص فشل الصورة بتفضل. تحميل الصورة من `downloadReceiptImage` بس: 403/404 = رسالة «صورة الفاتورة مش موجودة على السيرفر» من غير تاب جديد. والمحاولة المرفوضة لورقة اتقبلت (نفس الحملة والفرع والرقم الكامل) مش بتظهر في الشاشة (`withoutSupersededRefusals`)، والمستند نفسه ما بيتغيرش. شركة العمليات تقدر تعدّل فواتير شركتها حسب `partnerReceiptUpdate` في الـ rules. **TAG-235 (الأدمن بس):** الصفحة بتفتح على مراحل (`NewestFirstSource` في `core/services/newest_first_source.dart`): المحفوظ على الجهاز، ثم أحدث 25 فاتورة من السيرفر، ثم استعلام الفترة كلها بعدهم (مش معاهم، لأن كل الاستعلامات على اتصال واحد). لحد ما الفترة تكمل الإجماليات بتبقى «…» والرسم مخفي والتصدير مقفول (`newestOnly`). ومع فترة محددة الاستعلام بالتاريخ بس والحملة بتتفلتر على الجهاز. و«دوّر في كل الأيام» في البحث المفصل بيسأل السيرفر برقم الحركة والكاشير (`receiptNumberQueries`)، والفاتورة اللي تتفتح منه بتظهر مهما كان يومها أو حالتها. البوابات زي ما هي. **TAG-264 (البوابات):** أحدث 50 فاتورة بتظهر الأول باستعلام حي لوحده (`NewestWindow` في نفس الملف)، و«فواتير أقدم» بيزوّد الـ `limit` 50 (مش صفحات بـ cursor، علشان الفاتورة الجديدة ما توقّعش حاجة بين صفحتين). بعدها بيتفتح استعلام TAG-260 الكامل، ولحد ما السيرفر يأكده الإجماليات «…» والتصدير مقفول. النسخة اللي على الجهاز ما بتتحسبش «كل الفواتير» إلا لو السيرفر أكّد القايمة دي قبل كده على نفس الجهاز وعددها مش أقل (`WholeListSizes`)؛ والجهاز ده بيفتح الاستعلام الكامل على طول من غير الـ 50، لأن Firestore بيرجّع أي فواتير سابتها استعلامات تانية وإجماليها بيبان نهائي وهو ناقص. محتاج index `companySlug + campaignId + timestamp desc` (و`companySlug + timestamp desc` لكل الحملات)؛ من غيره بيرجع للاستعلام الكامل على طول. لما الملخص اليومي (TAG-263) يشتغل، الكروت تتقرا منه والاستعلام الكامل يتشال.

* **`CompanyGiftsScreen`** (هدايا الشركات) — كتالوج الهدايا لكل شركة: منتج مادي أو فاوتشر نقدي بقيمة الكارت الواحد (فئات سريعة)، صورة اختيارية (`company_gifts/` في Storage)، تعديل وحذف. بتكتب `company_gifts`. توزيع الكميات على الفروع بيحصل في الحملة مش هنا.

* **`AiSpeedBenchmarkScreen`** — قياس سرعة قراية فاتورة (fast tier أو deep audit) على صورة مرفوعة أو فاتورة مولّدة، وعرض JSON الخام وتقييم KPI، وتصدير السجل CSV.

* **`AiBrainRulesScreen`** (عقل الـ AI) — كتالوج الـ directives (`AIR-NN`) ببحث وتصنيف وتفاصيل (المنطق، الكود، مثال قبل/بعد)، إضافة/تعديل، مزامنة سحابية (`AiDirectivesService` ← `ai_brain_directives`)، تبديل الموديل (`AiModelSwitcherDialog` ← `system_settings`)، و`AiBrainCoPilotStudioWidget` (شات نصي/صوتي/صور مع الـ AI: نشر directive جديد، محاكاة dry-run، تحليل اتجاهات الرفض من `receipts_transactions`).

* **`AiProductDiscoveryScreen`** — صندوق المنتجات المكتشفة (`discovered_products_inbox`): اعتماد فردي أو جماعي للكتالوج، تعديل قبل الاعتماد، فحص الفواتير التاريخية، وتنظيف الصندوق بمعايير AIR-72 (باركود أقل من 8 أرقام، سطور خدمية زي أكياس/توصيل، براند مش تبع الشركة، ظهور مرة واحدة).

* **`CompanyCustomersMarketingScreen`** (تسويق WhatsApp، في لوحة الأدمن بس) — بيجمّع العملاء من الفواتير + `marketing_contacts` المستوردة + `company_supervisors` في ملفات موحدة؛ شرائح وبحث (debounce 600ms)؛ محرر رسالة بـ tags وقوالب ووسائط (`whatsapp_campaign_media/`)؛ إرسال متتابع بفواصل ضد السبام (`WhatsappCampaignDispatcherDialog`، auto أو يدوي)؛ فحص الأرقام النشطة؛ رسالة تجربة؛ إعدادات البوابة (`WhatsAppGatewaySettingsDialog`: اختبار الاتصال، QR pairing، restart، logout، محاكي الرد الآلي، تجربة رسالة فائز)؛ `WhatsAppLiveOutboxView` و`WhatsAppWebhookInboxView` (الوارد وربط الأرقام، للـ staff بس)؛ تصدير Excel وVCF.

### 7.5 بوابة الشركة (`CompanyManagerPortalScreen`)

لوحة M3 مقفولة على شركة واحدة (و`lockedEventId` لو `/ep/`). التبويبات بتتبني lazy (`_loadedTabs` + `Offstage` + `TickerMode`) عشان ما تفتحش كل الـ streams مرة واحدة (AGENTS.md #9). فيها إعدادات (اللغة، العملة، الثيم، روابط المشاركة) وتسجيل خروج من جلسة البوابة. لو كل حملات الشركة موقوفة للبوابة دي (`isManagerActive` للبراند، `isActive && isAgencyActive` للعمليات) بتظهر `CampaignSuspendedScreen`.

**وضع البراند (`/portal/`)**: 0 التحليلات (`CampaignReportsScreen`) · 1 مقارنة الحملات (`CampaignsComparisonAnalyticsScreen`) · 2 الفواتير (`InvoicesLogScreen`) · 3 المبيعات اليومية (`DailyBranchSalesScreen`) · 4 أرصدة الفروع (`BranchStockBalancesScreen`، read-only) · 5 الفواتشر (`CompanyVouchersReportScreen`) · 6 محاكاة المندوب (نسخة حية من شاشة الرفع) · 7 مخزون الهدايا (`CompanyPrizesStockReportScreen`، read-only، TAG-79).

**وضع العمليات (`/ops/`, `/ep/`)**: 0 الفواتير · 1 أرصدة الفروع (قابلة للتعديل) · 2 الفواتشر · 3 المبيعات اليومية · 4 مخزون الهدايا (read-only، TAG-79؛ في `/ep/` مقفول على الحملة ومن غير سجل الحركات).

**تحديد الفرع (TAG-193، `/portal/` بس):** اختيار فرع واحد محفوظ على الجهاز لكل شركة (`portal_branch_filter_<slug>_brand`)، من الهيدر (صف تحته على الموبايل) أو الإعدادات، وبيتطبّق على كل الأقسام والتصدير ومحاكاة المندوب. ده فلتر عرض مش صلاحية، وبيتمسح مع تسجيل الخروج. المنطق في `domain/portal_branch_filter.dart`: `PortalBranchIndex.branchOf` بيحدد فرع الفاتورة بالـ `branch_id`، ثم كود المتجر في رقم الفاتورة، ثم الاسم كامل (عمره ما بجزء من الاسم)، ولو مش مؤكد الفاتورة بتتعدّ «فرعها مش معروف» في سطر `PortalBranchLine` ومش بتدخل في أرقام أي فرع. `PortalBranchScope` بيوصّله للشاشات؛ في `/ops/` و`/ep/` والأدمن بيرجع null والشاشات زي ما هي. فرع مش في الحملة = رسالة `PortalBranchMissing` من غير أرقام. أي شاشة أو تصدير جديد في البوابة لازم يعدّي الحملات والفواتير على `PortalBranchFilter` (`narrow` و`split`) ويحط `cacheKey` في مفتاح أي كاش. المبيعات اليومية في `/portal/` بتتجمّع بالـ id حتى من غير فرع مختار. **TAG-195 («كل الفروع» = مجموع الفروع):** مخزون الهدايا والفواتشر بيربطوا الفاتورة بصف الرصيد من `PortalBranchIndex` في كل البوابات (`isRowReceipt`؛ في `/ops/` و`/ep/` والأدمن الشاشة بتبني index لنفسها)، والفاتورة اللي فرعها مش مؤكد مش بتتحسب على أي صف. المنصرف عمره ما يزيد عن المخصص. الفاوتشر في الفاتورة بيتعدّ من أول خانة مليانة بس (`receiptVoucherCount`). **TAG-262:** شاشة مخزون الهدايا بتقرا الفواتير مرة واحدة في كل حساب (`GivenGifts` في `domain/given_gifts.dart`: مجموع الهدايا حسب الحملة ثم الفرع)، وكل صف بيقارن بنفس `matchesPrizeStrict` (الـ id أو الاسم أو فئة الفاوتشر أو إملاء البراند، مش مفتاح واحد)؛ ما ترجعش للف على الفواتير لكل صف. وكروت «حسب الفرع» جوه `SliverList.builder`، فاللي ظاهر بس هو اللي بيتبني. وفي المبيعات اليومية الهدية اللي `giftId` بتاعها فاضي مفتاحها اسمها، وفاوتشر وهدية بنفس الـ id بيفضلوا اتنين. **TAG-261:** الصفحات السبعة بتحسب أرقامها من `LivePace` (`core/services/live_pace.dart`): صفحة مخفية ما بتحسبش حاجة وبتحسب مرة واحدة لما تتفتح، والصفحة المفتوحة بتجمع الفواتير الجديدة كل 10 ثواني. اللي المستخدم بيعمله، وحالة البيانات (`liveStatus`: محفوظة/بطيئة/فشلت/مؤكدة)، وكتابة نفس الجهاز بتظهر في ساعتها. شاشات الأرصدة والمخزون اللي بتتعدّل، والتقارير والفواتير في لوحة الأدمن (مش `isEmbedded`)، `pacesUpdates` فيهم false وبتتبع كل تحديث. أي شاشة بوابة جديدة: `liveDataChanged` بدل `setState` في `onChanged`، و`paced` حوالين الـ build، و`PacedStreamBuilder` بدل `StreamBuilder`، والتصدير من `withLatest` علشان ياخد اللي لسه مستني. والحساب التقيل في `Memo.of` بكل المدخلات اللي بتغيّره. **TAG-199:** أي شاشة بتعدّ هدايا من `claimed_gifts`/`linkedGifts` بتقراها بـ `ReceiptGift.fromMap` بس (`domain/receipt_gift.dart`)، لأن فواتير قديمة متخزنة بـ `gift_id`/`gift_name`، وساعات الـ `gift_id` فيها رقم الحملة. وفروع شاشة الأرصدة من `BranchColumns`: كل id صف واحد حتى لو حملتين كاتبين اسمه بشكلين. وخد بالك إن `\w` في Dart مش بيشمل العربي. **TAG-197:** قيمة الفاوتشر من الاسم من `VoucherText.valueIn` بس (أرقام عربي وإنجليزي)، و«الفاتورة اتصرفت» من `ReceiptGift.wasGiven`، وفي الفواتشر والمخزون اسم الفرع بيبقى فريد لكل `branchId` قبل الحساب (`withUniqueBranchNames`: فرعين بنفس الاسم بيظهروا ومعاهم الكود). والـ index بيتبني من الحملات الأصلية قبلها. وفي المبيعات اليومية كل هدية في عمود واحد بس، والفاوتشر والهدية بنفس الاسم عمودين. **TAG-196:** تصدير CSV بـ `downloadFileBytes` ومعاه `mimeType: 'text/csv;charset=utf-8'` واسم الفرع في الملف (`filePart`)، زي الـ Excel. وتسجيل الخروج بيمسح الفرع المختار (`PortalBranchFilterStore.clear`) لـ slug الرابط وslug الشركة.

* **`BranchStockBalancesScreen`** — مصفوفة فرع × هدية بالمتبقي (`remainingQuantity`، ده اللي الصرف بيتحقق منه). العمليات تقدر تزوّد/تقلّل وتوزّع بالجملة وتحفظ (`updateBranchAllocations` على السيرفر؛ **TAG-155:** أي صف جديد أو صف اتغيّر رصيده، السيرفر بيقصّ باقيه على «الإجمالي − المصروف فعلًا» من `claimed_gifts` بعد آخر تسوية، فالصف الجديد ما بيبدأش مليان وفيه صرف قديم، والتسوية بتتقري بـ `campaignId`)، و«تسوية نهاية الأسبوع» (تأرشف الموجة، المتبقي يتحسب مرتجع، ورصيد جديد) في `campaign_stock_settlements`. **TAG-156:** كل خانة في الشاشة ليها `branchId` (من `branchIds` الحملة، وفي حملة «كل الفروع» من فروع السلسلة كلها `branches` بـ `retailChainId`)، والصفوف والفواتير (`branch_id`) بتتربط بالفرع بالـ id، والحفظ بيبعت `branchIdsByName`. **TAG-184:** الخانة بتتبع رصيد السيرفر طول ما المستخدم ما لمسهاش (`_savedCellValues`)، وأي رقم كتبه، حتى 0، بيفضل زي ما هو. **TAG-187:** المنصرف في الدورة النشطة بيتحسب بعد آخر تسوية للحملة نفسها بس (`CampaignStockSettlementModel.cutoffsByCampaign`)، وقايمة التسويات بتعرض تسويات الحملة المختارة بس. **TAG-188:** «كافة الفعاليات» لشركة عندها أكتر من حملة إجمالي للعرض بس (`_isCombined`): التعديل والحفظ والتسوية لازم حملة مختارة، والجدول والكروت والـ Excel بياخدوا نفس الأرقام من `_cellNumbers`. **TAG-210:** حفظ الحملة ما بيمسحش صفوف رصيد الفرع اللي اتشال منها (TAG-155)، فالأرصدة ومخزون الهدايا والفواتشر بيخفوه بـ `withoutEmptyRemovedBranches` لو كله أصفار وما صرفش هدايا. و`updateBranchAllocations` ما بيكتبش `branchNames` لحملة ليها قايمة فروع، والتسوية ما بتديش صفوفه الفاضية رصيد (`nextWaveRows`). **TAG-215:** بعض الفواتير صورتها محفوظة جوه المستند (لحد 1 ميجا)، فأي دالة سيرفر بتقرا فواتير كتير لازم تحدد الحقول بـ `select(...)`؛ الحفظ كان بيقف والذاكرة بتخلص من غيرها. ورسالة فشل الحفظ والتسوية من `AppErrorHandler.stockSaveMessage`. **TAG-216 (الخانة اللي اتعدلت بس):** الحفظ بيبعت الخانات اللي المستخدم غيّرها بس (`edits` فيها `from` = الرقم اللي شافه و`to`)، والسيرفر بيحسب المتبقي من الرصيد المحفوظ لحظة الحفظ وبيكتب سجل الحركات بنفسه، فهدية اتصرفت وقت الحفظ ما بترجعش. لو حد تاني غيّر نفس الخانة الحفظ كله بيترفض (`balance_changed`) برسالة فيها الرقم الجديد، والحفظ اللي بعده بيبدأ منه. النسخة القديمة اللي بتبعت كل الصفوف لسه مقبولة، بس المتبقي اللي فيها ما بيتاخدش (`mergeSentRows`). أي كاتب جديد لأرصدة الفروع يبعت `edits`. الـ functions تتنشر قبل الـ Hosting. تصدير Excel. read-only للبراند.
* **`CampaignsComparisonAnalyticsScreen`** — مقارنة حملتين وجهًا لوجه (A ضد B بشارة القائد) وترتيب كل حملات الشركة، واكتشاف «موجات» نهاية الأسبوع جوه الحملة، وفترات مخصصة، وتصدير CSV. بيطابق الفواتير بالـ ID وبالاسم العربي المطبّع (أ/إ/آ، ة/ه، ى/ي).
* **`DailyBranchSalesScreen`** — مبيعات كل فرع لكل يوم وهدايا/فواتشر اتصرفت (مصفوفة + إجماليات + لوحة KPIs ومتصدرين)، اختيار التاريخ، تصدير Excel. بتطابق الهدية المصروفة مع الهدية الأم بالـ ID ثم الاسم المطبّع.
* **`CompanyVouchersReportScreen`** — الفواتشر حسب الفئة (25، 50، ...): المخصص والمصروف والمتبقي والقيمة، لكل حملة/فرع، ومصفوفة فرع × فئة، وتصدير Excel.

### 7.6 شاشات موجودة ومش متوصلة بالواجهة

`ValidationScreen` القديمة اتشالت (TAG-80)، و`CompanyPrizesStockReportScreen` بقت تبويب «مخزون الهدايا» في بوابة الشركة (TAG-79، شوف 7.5).

* **`MysteryBoxScreen`** — ديمو بس (شوف 7.3).

قبل ما تعدّل في أي واحدة من دول، اسأل الأول هل المطلوب نوصّلها ولا نشيلها.

---

## 8. Cloud Functions (`functions/`)

37 دالة منشورة. التفاصيل في `docs/05-cloud-functions.md`. كل الـ callables عليها `enforceAppCheck: true`، `us-central1`، 256MiB.

| الدالة | النوع | الدور |
|---|---|---|
| `geminiGenerate` | callable | بوابة Gemini الوحيدة (cache + rate limit 20/دقيقة و200/يوم لكل عميل + fallback موديلات) |
| `analyzeReceipt` | callable | تحليل فاتورة على السيرفر (WhatsApp/قديم) |
| `checkReceiptDuplicate` | callable | فحص التكرار عبر كل المستخدمين |
| `replaceReceipt` | callable | إعادة رفع فاتورة موجودة (المعتمدة مقفولة لغير الـ staff) |
| `recountReceipt` | callable | TAG-227: إعادة حساب فاتورة مقبولة اتقرت ناقصة لما نفس الجهاز يرفعها تاني. بمفتاح مقفول افتراضيًا |
| `logReceiptSaveFailure` | callable | تسجيل فشل الحفظ |
| `listBranchReceipts` | callable | فواتير الفرع للمندوب الـ anonymous، الأحدث الأول وبالصفحات (`before`/`since`/`limit`، TAG-219) |
| `branchGiftSpend` | callable | TAG-220: هدايا الفرع المصروفة في يوم أو من أول الحملة، أرقام بس من غير بيانات عملاء. قراية بس، وبيرجّع خطأ بدل رقم ناقص. TAG-237: رحلتين بس لـ Firestore (الحملة والعدادات مع بعض، وبعدها الفواتير مع كتابة العداد)، لأن Firestore الإنتاج في `me-central1` والدوال في `us-central1`؛ أي قراية جديدة ورا بعض بتزوّد رحلة كاملة |
| `decrementCampaignPrize` | callable | الصرف: أهلية (`campaign_eligibility.js`) + شرائح (`exclusive_/consuming_spend_ladder.js`) + خصم في transaction + ledger. بند `wheelPick: true` (لفة عجلة واحدة) بيخلّي السيرفر يختار الهدية من اللي ليها رصيد في الفرع ويرجّعها في `wheelPick` (TAG-154) |
| `dryRunCampaignEligibility` | callable | «جرّب على فاتورة» من غير كتابة |
| `deleteReceipt` | callable (أدمن بس) | TAG-233 (`receipt_delete.js`): يمسح الفاتورة ويرجّع هداياها لصف فرعها في نفس الـ transaction (بنفس اختيار الصف بتاع الصرف، وبحساب المستنّي في `stock_used`)، ويكتب حركة `receipt_delete_return`. المسح مرتين ما بيرجّعش مرتين |
| `findAcceptedCopy` | callable (staff) | TAG-207: السجل المقبول لنفس الورقة قبل إعادة الفحص. قراية بس |
| `updateBranchAllocations` | callable | حفظ أرصدة الفروع (الخانات اللي اتعدلت بس، TAG-216) والتسوية |
| `setUserRole` | callable | claims الأدوار (super_admin بس) |
| `partnerPortalInfo` / `partnerPortalLogin` | callable | بيانات البوابة العامة / الدخول (hash من `portal_secrets`) وإصدار custom token |
| `setPortalCredentials` | callable (أدمن بس، App Check monitored) | TAG-70: `status` / `set` (باسورد جديد يرجع مرة واحدة، تغيير اليوزر، تفعيل يوزر الحملة) / `disable`، مع `revokeRefreshTokens` |
| `sendWinnerWhatsApp` | callable | رسالة الفائز |
| `updateWhatsappWebhookConfig` / `manageWhatsappSenderLink` | callable | إعدادات الـ webhook وربط الأرقام |
| `sharePreview` | HTTP | صفحات OpenGraph |
| `logBootTime` | HTTP | TAG-249: سطر لوج `page_boot` لكل فتحة صفحة (زمن أول رسمة وزمن `main.dart.js`)، من غير Firestore ولا بيانات شخصية. السكريبت `tashil-boot-log` بنفس النص في `web/index.html` و`share_preview.js` (تست بيقارنهم)، ودومين جديد لازم يتضاف فيه |
| `wahaProxy` | HTTP | proxy لـ WAHA |
| `wahaWebhook` | HTTP عام (HMAC) | رسائل WhatsApp الواردة |
| `autoCloseExpiredCampaigns` | schedule `10 0 * * *` Africa/Cairo | قفل الحملات المنتهية |
| `onCompanyProductWritten` | Firestore trigger على `company_products/{id}` | بيزوّد `company_products_meta/{slug}.version` (مفتاح كاش الكتالوج في صفحة الرفع، TAG-99) |
| `onEventWrittenPublicSlugs` | Firestore trigger على `events/{id}` | TAG-71: بيكتب `public_company_slugs/{slug}` للشركات اللي ليها حملة شغالة (الـ rules بتفتح كتالوجها للمندوب الـ anonymous بس). بيخرج بدري لو الحالة والـ slug ما اتغيروش |
| `onEventWrittenBranchStockAlerts` | Firestore trigger على `events/{id}` | TAG-152 (`branch_stock_alerts.js`): لما رصيد فرع يتغير وهو تحت الحد، بيكتب `branch_stock_alerts/{eventId}__{branchKey}` بـ `status: open`، وبيقفله (`resolved`) لما الرصيد يرجع فوق الحد أو الحملة تقف أو الفرع يتشال. الحد: `events.lowBranchStockThreshold` ← `system_settings/stock_alerts.lowBranchStockThreshold` ← 10. لوحة الحملات بتعرض المفتوح (`BranchStockAlertsBanner`) وفيها زرار تغيير الحد العام؛ التغيير بيبان في كل فرع مع أول حركة رصيد فيه |
| `onReceiptPhotoPending` / `sweepPendingReceiptPhotos` | Firestore trigger على `receipts_transactions/{id}/pending_photos/{photoId}` / schedule كل 30 دقيقة | TAG-221 (`receipt_photo_store.js`): نقل صورة الفاتورة اللي رفعها فشل لـ Storage |
| `onStockUsedWritten` | Firestore trigger على `events/{id}/stock_used/{bucket}` | TAG-218: بيستنى 5 ثواني بعد الصرف وينقل خصم كل الفروع على `allocatedPrizes` في كتابة واحدة. المفتاح والمتابعة: `functions/scripts/stock_used_status.js` (`--on`/`--off`/`--fold`). قبل الرجوع لـ functions أقدم من TAG-218: `--off`، دقيقة، `--fold`، وتأكد إن مفيش حاجة مستنية |
| `onReceiptWrittenDailySummary` / `onEventWrittenDailySummary` / `checkDailySummaries` | Firestore triggers على `receipts_transactions/{id}` و`events/{id}` / schedule 4:30 القاهرة | TAG-263: الملخص اليومي للبوابة: تحديث مع كل فاتورة، إعادة حساب لما فروع الحملة تتغيّر، وفحص يومي بيصلّح ويقارن. ما بيكتبوش على الفاتورة ولا الحملة. أي تغيير في تعريف المبيعات أو اليوم أو الفرع أو الهدايا يتعمل في `daily_summary.js` والـ Dart والـ fixture مع بعض |
| `listCampaignBranches` | callable | TAG-71: فروع حملة «كل الفروع» من غير سلسلة للمندوب الـ anonymous (بحقول الفحص بس) |
| `repSignInDirectory` / `repAccess` | callable | TAG-270: سلاسل وفروع ليها كود شغال / دخول الأبلكيشن بالكود (`activate` بحد محاولات، و`status`) |
| `setRepBranchCode` | callable (`super_admin` بس) | TAG-270: صفحة «أكواد الفروع» |
| `saveCampaignProductSet` | callable (staff، 1GiB، 540s) | TAG-101: يكتب منتجات القواعد الكبيرة في `events/{id}/products` كـ version جديد (`write`)، أو يمسح الـ versions اللي الحملة مش بتقراها (`prune`) |
| `resolveReceiptProductSets` | callable | TAG-101: لصفحة المندوب: أعضاء كل قاعدة من سطور الفاتورة دي بس (نفس استعلامات الصرف، ≤80 سطر) |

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
| `dev-deploy.yml` | يدوي | نشر ref معيّن على `tashil-gift-dev` |
| `deploy-dev-backend.yml` | يدوي | functions وrules وindexes على dev |
| `deploy-production.yml` | push على `main` أو يدوي (rollback بـ `ref` و`allow_older_version`) | hosting + functions + firestore:rules على `tashil-gift` |
| `deploy-prod-indexes.yml` | يدوي بس | مقارنة indexes الإنتاج بالملف، ونشرها بعد موافقة `production` (TAG-76) |

* الـ indexes ما بتتنشرش أوتوماتيك على الإنتاج. بتتنشر يدوي بـ `deploy-prod-indexes.yml` (TAG-76): الـ jobs الاتنين ورا موافقة environment `production`؛ `mode=diff` بيقارن بس، و`mode=deploy` بينشر من commit موجود على `main` بس، ومن غير `--force` (عمره ما بيمسح index).
* **صلاحيات IAM للنشر (TAG-103):** أول Firestore trigger (`onCompanyProductWritten`) احتاج `roles/datastore.viewer` لحساب النشر و roles لـ Pub/Sub service agent وcompute default SA، وEventarc محتاج دقايق بعد الإضافة. القايمة والأوامر في `docs/08-ci-cd-and-release.md` («صلاحيات IAM للنشر»)؛ راجعها قبل أي مشروع جديد أو trigger جديد. `deploy-production.yml` فيه preflight (`tool/ci/firestore_deploy_preflight.py`، قراية بس) بيوقف قبل النشر لو حساب النشر مش قادر يقرا `databases/(default)`، ولو النشر فشل الـ summary بيحذّر إن الـ rules والـ functions ممكن تكون اتنشرت جزئيًا.
* بيانات dev الوهمية: `tool/seed_dev.js` (أو push على `dev` فيه `[seed]` في **عنوان** الـ commit؛ ما بيغيّرش أي باسورد موجود). باسورد `dev-admin@example.com` ثابت = GitHub secret `DEV_ADMIN_PASSWORD` (كل نشر على `dev` بيرجّعه ليه، `tool/dev/pin_dev_admin_password.js`). ما تغيّرش باسوردات dev من غير ما تسأل محمد. التفاصيل في `docs/DEV_ENVIRONMENT.md`.
* بعد أي نشر مصرّح بيه اذكر: الإصدار (`v2.0.X (Build #N)`)، و https://console.firebase.google.com/project/tashil-gift/overview ، و https://tashil-gift.web.app (AGENTS.md #3).

---

## 11. الأسرار والإعدادات (أسماء بس، ما تكتبش قيم أبدًا)

| الاسم | فين | لإيه |
|---|---|---|
| `GEMINI_API_KEY` | Secret Manager (لكل مشروع) | Gemini |
| `WAHA_API_KEY` | Secret Manager | WAHA (dummy في dev) |
| `WAHA_WEBHOOK_SECRET` | Secret Manager | HMAC للـ webhook |
| `REP_CODE_SECRET` | Secret Manager | HMAC لأكواد الفروع (TAG-270). لازم يكون موجود على المشروع **قبل** نشر الـ functions، وإلا النشر بيفشل. تغييره بيوقف كل الأكواد |
| `WAHA_BACKEND_URL` | env (افتراضي `https://waha.sw-point.com`) | عنوان WAHA |
| `TASHIL_ENV`, `PUBLIC_SITE_ORIGIN` | `functions/.env.tashil-gift-dev` | قيم dev غير سرية |
| `FIREBASE_SERVICE_ACCOUNT_TASHIL_GIFT` | GitHub secret | نشر الإنتاج |
| `FIREBASE_SERVICE_ACCOUNT_TASHIL_GIFT_DEV` | GitHub secret | نشر dev |
| `DEV_AUTO_DEPLOY_BACKEND` | GitHub variable | سلوك dev (`DISABLE_PROD_PREVIEW_FALLBACK` مابقاش مستخدم من TAG-27 وينفع يتمسح) |
| `--dart-define=APP_ENV=dev` | build flag | يبني على `tashil-gift-dev` (أي قيمة غلط بترمي error) |
| `--dart-define=FIREBASE_EMULATOR=true` (+ `FIREBASE_EMULATOR_HOST`) | build flag | الـ emulators |

`lib/firebase_options*.dart` فيها web config عام (مش سر).

---

## 12. ملاحظات من المراجعة (2026-11-26)

الحاجات دي اتلاحظت أثناء المراجعة؛ اللي ليه تيكت مذكور رقمه. القائمة الكاملة في `docs/10-tech-debt-and-gaps.md`.

* **شاشات يتيمة:** `MysteryBoxScreen` ديمو بس (7.6). محتاج قرار: نوصّل ولا نشيل. (`ValidationScreen` اتشالت في TAG-80، و`CompanyPrizesStockReportScreen` اتوصلت في TAG-79.)
* ~~**رسالة «الحملة موقوفة» مضللة**~~: اتصلحت في TAG-81 (`CampaignLoadState`)؛ شاشة الإيقاف بتظهر بس للحملة الموقوفة فعلًا.
* **منطق الأهلية متكرر** في Dart وNode؛ عليه اختبار تطابق مشترك (TAG-72).
* ~~**باسوردات البوابات نص صريح**~~: TAG-70 نقلها لـ `portal_secrets` (hash). لسه على الإنتاج: النقل، مسح النص الصريح، وتغيير الباسوردات الافتراضية والمكشوفة (كل خطوة بموافقة محمد).
* ~~**قراية anonymous واسعة**~~: اتقفلت في TAG-71 (الكتالوج لشركة ليها حملة شغالة بس، والفروع بالـ id أو بالسلسلة، والسلاسل بالـ id).
* **ملفات ضخمة** صعب تتراجع (TAG-36 لصفحة الحملة).
* **`docs/07` و`docs/08`** لسه بيقولوا إن بيئة dev «لسه ما اتدمجتش»؛ هي اتدمجت وشغالة (Hosting + 19 function + rules + seed). الأوامر في القسم 10 هنا هي الحالية.
* فيه index لمجموعة `validation_transactions` مش مستخدمة في الكود (يتشال بعد التأكد إن المجموعة فاضية على الإنتاج). `get_it` اتشال (TAG-75).

---

## 13. فين تلاقي إيه بسرعة

| عايز تعدّل | ابدأ من |
|---|---|
| قراية الفاتورة / البرومبت | `lib/core/services/ai_receipt_service.dart` (+ directive جديد) |
| قواعد العرض والفرص (عميل) | `PromotionalRuleMatcher` في نفس الملف |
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
