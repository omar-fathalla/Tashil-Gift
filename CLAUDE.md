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

* **يوزر الحملة الخاص (TAG-135):** شاشات `/ep/` بتعمل كل الـ queries بفلتر الحملة على السيرفر (`PortalScope` في `features/company_portal/domain/portal_scope.dart`: `events` بالـ `documentId` والباقي بـ `campaignId`)، لأن الـ rules بترفض أي query ممكن يرجّع حملة تانية لما المفتاح `rules_switches/ep_lock` يكون شغال. أي query جديد في البوابة لازم يعدّي من `PortalScope`. ولأن `/ep/<eventId>` مفيهوش slug في الرابط، الشاشة بتاخد الشركة من جلسة البوابة (`PortalScope.portalEvents`)، وجلسة بوابة من غير slug بتاخد خطأ بدل query من غير فلتر؛ الأدمن بس بيقرا `events` من غير فلتر (TAG-146). **TAG-260:** أي استعلام فواتير في شاشات البوابة لازم من `PortalScope.receipts` (الشركة ثم الحملة)، لأن Firestore بيشارك التحميل بين الاستعلامات المتطابقة بس، والترتيب جزء منها. وتبويبات البوابة ما بتتفتحش قبل ما حملات الشركة توصل (أو 10 ثواني من غير رد)، وإلا أول تبويب بيطلب كل فواتير الشركة ويرميها. وفي «الفواتير» اليوم بيدخل في مفتاح الاستعلام بس لو هو جزء من الاستعلام نفسه (السوبر أدمن).
* **حساب لكل شخص (TAG-319):** السوبر أدمن بيعمل لينك دعوة (`portalInvite`، بيظهر مرة واحدة، 7 أيام و20 طلب)، والشخص بيسجّل اسمه ورقمه وكلمة السر من صفحة `/join/<token>` (`portalJoin`، الرقم من دخول Firebase بالموبايل مش من الفورم)، والسوبر أدمن بيوافق (`portalApprovals`). بعدها بيدخل من `partnerPortalLogin` برقمه، بس لو النسخة بتبعت `personSessions: true`، لأن النسخة القديمة هتقفل جلسته مع أول reload. الصلاحية (شركة واحدة في كل token، و`personId`) في الـ custom token بس، وعمرها ما تتحط بـ `setCustomUserClaims`: دخول بالموبايل مباشرة على Firebase لازم يفضل من غير أي صلاحية. `partnerPortalInfo` بيرجّع `person` لصاحب الجلسة بس، وتغيير الباسورد المشترك ما بيأثرش على الأشخاص. App Check إجباري على `portalJoin` بس. **TAG-321:** شاشة دخول البوابة بتقبل رقم الموبايل أو اليوزر، وجلسة الشخص (`PartnerPortalSession.isPerson`) بتتفحص بـ `personId` مش بـ `credentialVersion` المشترك. الحملة الواحدة (`eventId` على الشركة، لشركة الدعاية بس، ومحتاجة `rules_switches/ep_lock`) بتيجي من الصلاحية المحفوظة مش من اللينك: أي شاشة في البوابة تاخد الحملة من `session.shownEventId(...)`. شركة المنتج عرض بس دايمًا. وأي تغيير جديد على شخص لازم يكتب سطر بـ `logPersonChange` في نفس الـ transaction، من غير رقم ولا لينك.
* **كتابة صاحب الحساب (TAG-322):** أي token فيه `personId` ما بيكتبش في Firestore مباشرة خالص (الـ rules، `sharedPartner()`)، وكتابته من السيرفر بس بعد `assertActivePerson` (`functions/portal_people.js`): الحساب `approved`، ونفس `credVersion`، والشركة لسه عنده بصلاحية `ops`؛ أي حاجة ناقصة = رفض (`person_inactive`). شغال في `updateBranchAllocations` و`replaceReceipt` و`decrementCampaignPrize`، وأي callable جديد بيكتب لشركة الدعاية لازم يناديه. واسمه في سجل الحركات والتسوية بييجي من حسابه مش من التطبيق، ومعاه `performedByUid`/`settledByUid`. وجهات التسويق ما بيكتبهاش غير `ops` المشترك والأدمن. اليوزر المشترك زي ما هو.
* **التسويق (TAG-323 السيرفر، TAG-325 شاشات الأبلكيشن):** تسويق الفرع بيشوف كل الحملات في فرعه هو بس، أيًا كانت الشركة أو شركة الدعاية، ومن غير أي كتابة. بيسجّل بنفسه من غير دعوة (`portalJoin`: `branches` ثم `submitMarketing`)، والسوبر أدمن بيوافق وممكن يغيّر الفرع (`branchIds`). الحساب `portal_people` بـ `kind: 'marketing'` و`branchIds` ومن غير شركات، والـ token من `marketingTokenSpec` بـ `role: 'marketing'` بس. **مالوش أي قراية من الـ rules:** كل حاجة من `marketingView` (`functions/marketing_view.js`)، واللي بيقرا الشخص من جديد مع كل طلب. الفرع بيتعرف بكل مستنداته (`branchGroups`) وبالاسم الكامل بس لو مفيش id، والفاتورة اللي فرعها مش معروف ما بتظهرش لحد. ممنوع في أي رد: صورة الفاتورة، اسم العميل، الرقم كامل. وأي callable جديد للمندوب أو الأدمن في `index.js` لازم يتلف بـ `notForPeople` (`caller_guard.js`)، و`test/tag323_marketing.test.js` بيفشل من غيره. **نوعين (TAG-367):** «موظف تسويق الفرع» فرع واحد بس، و«مدير تسويق الفرع» (`manager: true` على الشخص، `true` بالظبط) بيتنقل بين كل فروع سلسلة فرعه الأساسي، فرع في المرة وعرض بس، وده الفرق الوحيد. النوع بيحدده السوبر أدمن بس (`approve` و`updateBranches`)، وعمره ما بيتاخد من التسجيل. الفروع بتتحسب من السلسلة مع كل طلب، فالفرع الجديد بيظهر لوحده، وفرع أساسي من غير سلسلة = الفرع ده بس.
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
  * **«فرعك» (TAG-198، مساعدة بس):** سطر اختياري تحت كارت الحملة (`RepBranchLine`): المندوب يختار فرعه من نافذة سفلية (`rep_branch_sheet.dart`) ويشوف متبقي الهدايا فيه (`repBranchUnits`، من الحملة اللي في الذاكرة). **الاختيار ما بيدخلش في القبول ولا الرصيد ولا البرومبت ولا بيتبعت للسيرفر**؛ فرع الفاتورة هو الحكم. المصدر الوحيد `RepBranchStore` (`client_portal/domain/rep_branch_store.dart`، `{id, name}` لكل حملة وآخر اختيار عام بيكسب لو الفرع في الحملة)، ومشترك مع «الرصيد» و«الفواتير»، وبيقرا المفاتيح القديمة `pinned_branch_*` بالاسم الكامل بس. لو فرع الفاتورة مؤكد ومختلف بتظهر رسالة بعد الحفظ وقبل أي لعبة (`_noticeOtherBranch`، «كمّل» / «غيّر فرعي»، والاتنين بيكمّلوا)، وقبل `UnifiedMultiCampaignClaimScreen`. «كل العروض» من غير رقم، والرصيد العام «رصيد مشترك»، ولو قايمة الفروع ما اتحمّلتش السطر بيختفي. وحملة «كل الفروع» اللي ليها سلسلة ومكتوب فيها فروع كمان بتتحمّل فروع السلسلة كلها لاختيار المندوب بس (`CampaignBranchScope.allOf`، TAG-338)، والفحص زي ما هو. و«الرصيد» في الأبلكيشن و«سجل الفواتير» بياخدوا اسم فرع المندوب في الحملة دي من `repBranchName` مش من `nameIn` (TAG-385): فرع من السلسلة مش مكتوب في الحملة بيتقبل بس بعد ما قايمة السلسلة تتقري، وباسم صف رصيده لو ليه صف، لأن ده الاسم اللي الفحص بيحفظه على الفاتورة. في محاكاة البوابة مفيش سطر ولا تخزين.
  * أزرار «الدليل» و«الرصيد» و«الفواتير» (تحت كارت الحملة، كانت أيقونات في الهيدر قبل TAG-105) بتفتح الدايالوجات اللي تحت.
  * **التصميم (TAG-105):** جسم الصفحة كله من الـ M3 kit (`lib/core/design/`) في `widgets/rep_receipt_capture_view.dart`، والشاشة نفسها فيها المنطق بس. الـ kit مبني على `package:material_ui` (أنواع `Theme` و`TextField`... مختلفة عن `flutter/material`)، فالجسم ملفوف في `M3Scope` (`lib/core/design/m3_scope.dart`) اللي بيدّي الـ theme من نفس لون التطبيق وخط Cairo بتاع التطبيق (`GoogleFonts.cairo`، مش ملف الـ playground)، و`main.dart` فيه `WesternDigitsMaterialLocalizations.delegate` علشان الـ sheets. كارت الحملة قصير بطلب محمد (1 ديسمبر): «أهلاً بك» + اسم الحملة + «ارفع فواتير مشترياتك وادخل السحب» + الحد الأدنى، ونصوص الترحيب بتاعة الحملة (`welcomeTitle`/`welcomeMessage`) مابتظهرش في الصفحة دي. في وضع «كل عروض الشركة (تلقائي)» (أكتر من حملة) الكارت بيكتب «كل عروض الشركة» بدل اسم حملة ومن غير سطر الحد الأدنى، لأن كل حملة بتتقيّم بحدها وحدها ظاهر جنب اسمها في الاختيار (TAG-143، `repWelcomeCampaignLine`). سطر الواتساب تحت خانة الرقم بيتبع زرار الواتساب بتاع الحملة (`showsWhatsappHint`، TAG-259؛ في «كل العروض» بيظهر لو أي حملة مفتوح فيها)، ومش بيعرف حالة الـ gateway بتاع الشركة. الدليل والرصيد والفواتير لسه بيفتحوا على آخر حملة كانت مختارة. في التست دوّر على `kit.TextField` (import `material_ui` as kit) أو بالـ keys `E2eIds.promoterCustomerName`/`promoterCustomerPhone`.
  * متصفح جوه أبلكيشن (TAG-119)، متصفح قديم (TAG-122)، شاشة التحميل الأولانية وخط Cairo (TAG-129، TAG-132، TAG-133، TAG-176): `docs/13-web-boot-and-links.md`.
  * **سرعة الفحص (TAG-124):** تجهيز الصورة (1400×1600، JPEG 78، تباين 1.25، إضاءة 1.05) بيبدأ بالمتصفح وقت اختيار الصورة (`_receiptPrepFutures`)، والفحص بيستعمل نفس النتيجة (`ReceiptImageCalibrator.reusePreparedOrCalibrate`) بدل ما يجهّز تاني، ولو مش موجودة يرجع للـ calibrator زي الأول. الدالة `tashilResizeReceiptImage` بقت في `web/receipt_resizer.js` (من غير كاش)، و`index.html` وصفحة الـ fallback بتاع `sharePreview` بيحمّلوه، والـ Dart بيحمّله بنفسه لو مش موجود. التحميل بيظهر قبل أي شغل تقيل (`_waitForLoaderFrame`)، والتجهيز بيمشي بالتوازي مع الكتالوج والفروع ومحتوى الحملة بعد استعادة الـ session وفحص تواريخ الحملة. ترتيب dupCheck ← الرفع ← الحفظ ← العرض ما اتغيرش. **ممنوع تقلل المقاس أو الجودة** (شرط محمد).
  * **فروع الحملة في كاش (TAG-164، `CampaignBranchCache` في `core/services/campaign_branch_cache.dart`):** توقيعات الفروع اللي بتروح للبرومبت بتتحمّل مرة واحدة لكل نطاق (`CampaignBranchScope`: الـ `branchIds` والسلاسل مترتبين، و`eventId` لو الاتنين فاضيين). التحميل بيبدأ أول ما الحملة تتحمّل أو الاختيار يتغيّر (`_preloadCampaignBranches`)، والفحص اللي يلاقيه لسه شغال بيستناه هو نفسه، فالمحاولة التانية بعد مهلة الـ 8 ثواني بتكمّل على نفس التحميل بدل ما تبدأ من الأول. بيتحفظ بس لو نجح ورجّع فروع، ولمدة 30 دقيقة. `getCampaignBranches` بيعمل query واحدة بالسلسلة ويفلتر بالـ ids (والـ id اللي برة السلسلة بيتقري لوحده) بدل قراية لكل فرع. `branch_load.source` = `cache`/`inflight`/`fresh`.
* **`CampaignBriefDialog`** — فكرة الحملة وقواعد العرض بصياغة مفهومة والفروع المشاركة متجمعة حسب السلسلة (بالـ ID أولًا، والاسم fallback للحملات القديمة). **TAG-131:** سطر الشرط من `ruleConditionText` (قاعدة الإنفاق «بقيمة X أو أكثر من …»، ومن غير `triggerProduct` بيعرض عدد الأصناف `listedItemCount` حتى لقاعدة الـ product set)، والمكافأة من `PromotionalRuleItem.displayReward` (`rewardValue` ثم `linkedGiftsSummary`). نفس الـ helpers في ملخص القاعدة في المحرر و`conditionSummaryText`، فمفيش «[]». وأرقام لوحة الحملات `NumberFormat.decimalPattern('en')` في كل اللغات.
* **`CampaignGiftBalanceDialog`** — هدايا الحملة، سجل الصرف اليومي بتنقّل بالتاريخ، ورصيد الفرع. المندوب يقدر «يثبّت» فرعه بالزرار (نفس اختيار «فرعك»، TAG-198؛ الفرجة على فرع تاني مش بتغيّره). فرع مالوش صفوف في حملة strict بيعرض صفر. **TAG-222:** كل صف رصيد بيروح لفرعه بـ `rowIsBranch` بس (الـ id ثم الاسم الكامل)، وصفوف فرع اتشال من الحملة ما بتظهرش على أي فرع ولا في «كل الفروع». **TAG-220:** أرقام سجل الصرف من السيرفر (`branchGiftSpend` ← `BranchSpend` في `client_portal/domain/branch_spend.dart`)، لأن الـ rules بترفض للمندوب أي query على فواتير غيره؛ ما ترجعش لقراية `receipts_transactions` من الشاشة. اليوم بتوقيت القاهرة وبيتحسب بوقت الصرف (`claimedAt`، ولو مش موجود `timestamp`). لو السيرفر ما ردش بتظهر رسالة وزرار «حاول تاني»، وعمر الفشل ما بيتعرض صفر. الـ functions تتنشر قبل الـ Hosting. **TAG-237:** آخر أرقام اتحمّلت لنفس الحملة والفرع واليوم بتظهر على طول (`BranchSpendCache` في `branch_spend.dart`، في ذاكرة الصفحة بس) وتحتها سطر حالة: «بنحدّثها»، أو وقت آخر تحديث، أو إن التحديث فشل وزرار إعادة. طلب واحد بس شغال لنفس السؤال، وتغيّر الرصيد بيستنى 1.5 ثانية قبل ما يسأل، فما ترجعش لنداء مع كل snapshot. **TAG-236:** بتفتح على اختيار الفرع زي «الفواتير» (تحت)، وما بتسألش السيرفر قبل الاختيار. **TAG-257:** لو فيه فرع محفوظ وحملة واحدة مختارة، الصفحة بتطلب سجل النهارده للفرع ده أول ما تعرفه (`BranchSpendPrefetch`، مرة واحدة لكل حملة وفرع ويوم، والفشل ساكت)، والنافذة بتنضم لنفس الطلب، فلازم الـ query في الاتنين تفضل متساوية. وتوزيع صفوف الرصيد على الفروع من `EventModel.rowsByBranch` بس؛ `rowIsBranch` من غير الـ id جوه loop بيحسب كود الفرع مع كل صف وكان بيوقّف الصفحة ثواني.
* **`PromoterInvoicesDialog`** — سجل فواتير المندوب: فواتيره هو (`submittedByUid`)، وتاريخ الفرع كله عن طريق `listBranchReceipts` (المندوب الـ anonymous مش بيقدر يقرا فواتير غيره مباشرة). **TAG-219:** السيرفر بيرتّب بالأحدث قبل الحد، والشاشة (`BranchHistory` في `client_portal/domain/branch_history.dart`) بتجيب أحدث 100، والأقدم بزرار «فواتير أقدم» أو لوحده لما يتختار يوم أقدم، والتحديث كل دقيقة بيقرا آخر 30 دقيقة + الجديد بس. علامة «+» جنب العدد = فيه أقدم لسه ما اتحمّلش. الـ functions تتنشر قبل الـ Hosting. بحث وفلترة بالفرع والتاريخ. إعادة الفحص (قواعد سريعة أو AI كامل) **للأدمن بس**. **TAG-236 (الفرع الأول):** لو مفيش فرع مثبّت والحملة فيها أكتر من فرع، النافذة بتفتح على قايمة الفروع (`BranchPickView` في `branch_first.dart`) من غير أي قراية، وبعد الاختيار بتعرض تثبيته (`RepBranchStore`). الـ staff بيقروا الفرع والفترة المختارين بس (`StaffReceipts` في `client_portal/domain/staff_receipts.dart`): الأحدث الأول وبعدها الباقي، و«كل الفروع» لأكتر من يوم بالصفحات (100 + «فواتير أقدم»). «كل الفروع» بتفلتر بـ `status` (مفيش index حي لـ `campaignId + timestamp` لوحدهم على الإنتاج)، ففاتورة من غير `status` ما بتظهرش فيها. العدد = اللي في القايمة، و«…» لحد ما السيرفر يرد، و`pending_review` في «الكل» بس. المندوب ومحاكاة البوابة بيقروا زي الأول. **TAG-287:** «المبيعات» = المقبول من المعروض بس، ومش بتظهر على «المرفوضة».
* **`ReceiptIssueDialog`** — مكان واحد لكل أسباب الرفض والأخطاء التقنية، بعنوان وتلميح «تعمل إيه» بالعربي والإنجليزي، وكود الخطأ صغير للدعم. اختيار السبب في `kindForInvalidReceipt` (دالة pure، ترتيب ثابت)، والنص الحر بيتصنّف بـ `classifyConditionText`: «غير معتمد» لوحدها مش «مش بون كاشير» (TAG-125: رفض الفرع/السلسلة كان بيظهر «الصورة ليست بون كاشير»). **TAG-255:** أي رفض بعد القراية فيه سطرين «رقم الفاتورة» و«الفرع» (`scannedReceiptDetails`)، بنفس القيم المتسجلة على الفاتورة المرفوضة علشان البحث يلاقيها؛ أي `_showIssue` جديد بعد القراية لازم يبعت `scan`.
* **`UnifiedMultiCampaignClaimScreen`** — لما فاتورة واحدة تستحق من أكتر من حملة لنفس الشركة: خانات أرقام الفواتشر لكل حملة وصرف الكل. **TAG-130:** لكل حملة المندوب بيعمل مستند الفاتورة مرة واحدة (`create` بس) من غير حقول الصرف، وبعدين نداء صرف واحد بـ `receiptId` (`MultiCampaignClaimRunner` في `client_portal/domain/multi_campaign_claim_runner.dart`)، والسيرفر هو اللي بيكتب `game_played`/`claimed_gifts`/`claim_status`. فشل حملة ما بيوقفش الباقي، وزرار إعادة المحاولة بيعيد الخطوة اللي ما خلصتش بس (من غير `set` تاني)، و`already_claimed` بيتحسب اتصرفت، والواتساب للي اتصرف بس. **TAG-136:** لو الـ create رجع `permission-denied` (يعني غالبًا وصل قبل كده والرد ضاع) بيكمّل على الصرف على طول، ولو الصرف قال `not-found` بيعرض خطأ الـ create. أي create اتبعت (حتى لو فشل) بيمنع فحص التكرار في إعادة المحاولة. وبعد فشل جزئي أي خروج (الرجوع، «إلغاء»، «الرجوع وتصوير»، ورجوع النظام) بيطلب تأكيد و«ارجع وأعد المحاولة» هو الافتراضي.

### 7.3 الألعاب وصرف الهدايا (`features/games/presentation/`)

كل الألعاب ليها وضع `isDemo` (من غير خصم ولا WhatsApp) بيستخدمه «أنواع الألعاب» في لوحة الأدمن، وبيظهر فوقها `GameDemoBanner`.

* **`DirectGiftClaimScreen`** — هدية فورية من غير لعب. الصرف **تلقائي** أول ما الفوز يظهر (2.0.163)، وزرار المندوب بس بيأكد التسليم الفعلي (أو يعيد محاولة صرف فشلت). بيحترم سقف القطع للفاتورة (2.0.164، الأعلى قيمة أولًا). بيدعم `rewardOptions` (العميل يختار) وأرقام كروت الفواتشر حسب `voucherSerialMode`، وتنبيه رصيد قليل للمندوب.
* **`ChooseGiftScreen`** — شبكة هدايا يختار منها العميل (ومع `consuming` جولة لكل شريحة). بيقرا الـ ledger من السيرفر بس (مش الكاش) عشان الاستكمال بعد انقطاع (`claim_ledger_resume`).
* **`ScratchCardScreen`** — كارت كشط، والخصم بعد الكشف.
* **`SpinTheWheelScreen`** — عجلة. في أي حملة ليها `allocatedPrizes` بتعرض كل هدايا القاعدة اللي الفاتورة حققتها في كل الفروع، شكلها عادي، حتى لو رصيدها خلص أو متوزعة على فرع تاني أو مالهاش صف رصيد (TAG-182). فيه قايمتين منفصلتين: `_items` هي قايمة السحب اللي بتتبعت `candidates` (`EventModel.wheelGiftNamesForBranch`)، و`_extraItems` للعرض بس (`EventModel.extraWheelGiftNames`) وعمرها ما تتبعت للسيرفر، وبتتملي بس لما السيرفر هو اللي بيختار. الهدية المعروضة بس بتدخل السحب مع أول عجلة تتفتح بعد ما يتحط لها رصيد في الفرع. السيرفر هو اللي بيختار الهدية مع كل لفة (`CompanyGiftsService.claimWheelSpin` ← `decrementCampaignPrize` بـ `wheelPick`): اختيار عشوائي متساوي بين الأصناف اللي ليها رصيد في فرع الفاتورة بس، وخصم وتسجيل `prizes_won` في نفس الـ transaction، والعجلة بتقف على الخانة اللي رجعت. الجهاز ما بيحددش الهدية (TAG-154). **TAG-183 (هدية الشريحة):** لو الحملة فيها أكتر من قاعدة وواحدة منهم على الأقل مربوطة بهدايا (`giftsDependOnRule` / `ruleGiftBook`)، كل لفة بتاخد من هدايا قاعدتها بس. السيرفر بيحسب قاعدة كل فرصة من سطور الفاتورة (`metRules`، الأعلى الأول: 1200 على 1000/200 = لفة من كل شريحة)، وبياخد أول فرصة هداياها ليها رصيد في الفرع، وبيكتب `ruleId` في `claimed_gifts`. مفيش رصيد في شرائح الفاتورة = `no_branch_stock` (قرار محمد)، والفرص اللي هداياها خلصت بتتقفل. القاعدة اللي ما تتحسبش على السيرفر (`combo` أو من غير أصناف) بتتشال بس لو المبلغ أكيد أقل من حدها. الـ staff بيتجاوز بس لو الفاتورة مش محققة ولا قاعدة. ربط الصف بالقاعدة بالـ `giftId` ثم الاسم الكامل. **TAG-185:** الهدية المشتركة بين شريحتين بتتعد مرة واحدة في الفرص المتاحة (`playableChances` في `security_functions.js` و`features/admin/domain/playable_chances.dart`، نفس الحالات في التستين)، و`prizes_won` فيها اسم صف الرصيد مش الاسم اللي الجهاز بعته، والعجلة بتفتح على «نفدت هدايا العرض» لو قايمة هدايا الشريحة فاضية. **TAG-190:** كل لفة بتبعت `spinIndex` (عدد الهدايا اللي الشاشة عرضتها). لو `prizes_won` على الفاتورة أطول منه، يبقى رد اللفة ضاع، والسيرفر بيرجّع نفس الهدية المسجلة (`recordedSpin`، `replayed: true`) من غير خصم ولا كتابة، حتى لو دي آخر فرصة أو الحملة اتقفلت، وللـ staff كمان. من غير `spinIndex` (نسخة قديمة) كل حاجة زي الأول. الـ functions تتنشر قبل الـ Hosting. **TAG-305 (كل الألعاب):** نوع الهدية (فاوتشر أو لأ) وقيمتها في `claimed_gifts` بييجوا من صف الرصيد اللي اتخصم منه (`describedByRow`)، مش من تخمين الجهاز من الاسم؛ اللي الجهاز بعته بيتاخد بس لو الصف ما بيقولش. **TAG-217:** كل انتظار قبل اللفة ليه حد (الحملة 8 ثواني، الصرف 20، قراية الفاتورة 5)، وبعد 6 ثواني بيظهر «النت بطيء»، وبعد الحد رسالة «لف تاني» والزرار بيرجع. ما تعملش حد زي ده لأي لعبة نداها من غير `spinIndex`، لأن الإعادة فيها ممكن تصرف مرتين. حملة "كل الفروع": قايمة السحب فيها الأصناف اللي ليها رصيد بس، والاختيار برضه من السيرفر. الديمو والحملات القديمة من غير `allocatedPrizes` لسه بتختار على الجهاز. بيقفل اللعب لما الفرص تخلص. **الشكل (TAG-169):** العجلة (`widgets/prize_wheel.dart`) بتاخد كل المساحة الفاضية، وحجم أسماء الهدايا بيتحسب من حجمها (`WheelLabels`). الألوان درجات فاتحة من `brandColor` بتاع الحملة أو لون التطبيق (`WheelPalette`)، ولوجوهات الحملة تحت العجلة في مربعات متساوية ثابتة (`WheelLogoStrip`). على الموبايل بالعرض (ارتفاع أقل من 400) المسافات والمربعات بتصغر علشان الصفين يظهروا من غير scroll، والهيدر بيختفي وزرار الصوت بيبقى في ركن العجلة علشان أسماء الهدايا الطويلة ما تتقصش، ومكان التلميح محجوز فاللوجوهات مش بتتحرك مع اللف (TAG-174). العجلة ليها `GlobalKey` لازم يفضل: الـ stream بتاعها ليه مستمع واحد، ومن غيره لف الموبايل أثناء الدوران بيضيّع النتيجة. **TAG-175:** فاتورة حقيقية ما بتلفش غير لما مستند الحملة يتقري (`_campaignRead`)؛ لو القراية فشلت مرتين بتظهر رسالة وزرار «حاول تاني» من غير أي صرف. والسيرفر بيسجّل في اللوج (`legacy_wheel_claim`) أي صرف `gameType: 'wheel'` من غير `wheelPick` في حملة ليها رصيد، وبيرفضه (`legacy_wheel_rejected`) بس لو `system_settings/claims.rejectLegacyWheel` = `true` (مقفول افتراضيًا، وفتحه على الإنتاج بموافقة محمد بعد قراية اللوج، لأن الصفحة القديمة بتصرف بعد ما العجلة تقف). الأدمن مستثنى. **TAG-173:** `animateFirst: false` لازم تفضل (المكتبة بتلف لوحدها أول ما الصفحة تفتح)، والصرف بيحصل بس لنهاية لفة اتبعتت بضغطة (`_spinSent`، `_onWheelStopped`)، وحملة اختيارها من السيرفر عمرها ما تصرف من مسار الجهاز.
* **`MysteryBoxScreen`** — صناديق مفاجآت. **بيتفتح من الديمو بس**؛ مش من ضمن قيم `gameType` ومش بيتوصل من مسار الفاتورة.
* **`WinnerCelebrationDialog`** — احتفال الفوز (confetti) ومتابعة إرسال WhatsApp. **TAG-304 (الأبلكيشن بس):** الأزرار ثابتة تحت والباقي بيتحرك، ونوع الهدية وقيمتها من صف الرصيد في الحملة اللي في الذاكرة (`stockRows` ← `AllocatedPrize.rowOf`)، ولو مفيش صف بيرجع لتخمين الكلمات زي الويب. اسم الهدية بياخد اتجاه أول حرف فيه (`Bidi.directionOf`)، وقارئ الشاشة ما بيقولش هدية الكشط قبل ما تتكشط.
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
| 12 | «المستخدمين» (`super_admin` بس، بيظهر جنب السلاسل، TAG-321) | `UsersScreen` |

ترتيب القايمة من `_railTabs`، ورقم التبويب مش هو مكانه في القايمة.

**شكل لوحة الأدمن (TAG-331):** ناحية الأدمن كلها (اللوحة ودخول الأدمن) جوه `AdminTheme` (`core/theme/admin_theme.dart`): نفس بنفسجي أبلكيشن المناديب ولوجوه وأشكال الـ M3 kit، فاتح وغامق. البوابات ولينك المندوب بلونهم القديم. (1) صفحة جديدة من الأدمن تتفتح بـ `adminRoute(...)` مش `MaterialPageRoute`، لأن الصفحة العادية بتطلع فوق الـ theme وترجع زيتوني؛ المعاينات التلاتة بس (المندوب والبوابتين) عادية عن قصد، و`test/tag331_admin_theme_test.dart` بيفشل على أي واحدة زيادة. النوافذ والقوايم بتاخد الشكل لوحدها. (2) شاشة أو widget مشترك مع البوابات (`InvoicesLogScreen`، `CampaignReportsScreen`، `SwitchPointHeader`، `M3ConnectedButtonGroup`...) بيسأل `AdminScope.of(context)` قبل أي تغيير في الشكل، ومن غيره بيفضل زي ما هو. (3) الألوان والخطوط من الـ theme، من غير hex ولا `fontSize`. عنوان أي شاشة أدمن من `AdminPageHeader`. (4) **TAG-332:** في الشاشات المشتركة مع البوابات (الفواتير والتقارير ورسومها) الخط من `adminText`/`adminStyle` والألوان من `adminColors` (`core/theme/admin_look.dart`): في الأدمن شكل M3، وفي البوابات نفس القيم القديمة بالظبط، فما تغيّرش رقم قديم جواهم. كروت الأرقام في الأدمن من `AdminStatCard`، وارتفاع الصف من `AdminStatCard.heightOf` بس، مش `childAspectRatio`. (5) **TAG-333:** `test/tag333_campaign_look_test.dart` بيفتح لوحة الحملات وخطوات المحرر الخمسة ونوافذه على 360 و720 و1440 بخط Cairo الحقيقي، وبيفشل لو أي سطر اتقص؛ سطر فيه نص وزرار على الموبايل = `Wrap` أو `Expanded` مش `Spacer`. (6) **TAG-335:** تستات الشكل بتستعمل `test/support/admin_look.dart` (الخط الحقيقي، المقاسات، `layoutProblems`)؛ شاشة أدمن جديدة = تست زي `test/tag335_chains_look_test.dart`. وجدول الأسعار على الموبايل بيتحرك كله بالعرض من غير أعمدة ثابتة، لأن الأعمدة الثابتة أعرض من الشاشة. (7) **TAG-336:** `adminColors` كمان بيحوّل `onPrimaryFixedVariant`، ولون فئات معايير القراية من `resolveColor(adminColors(context))` مش `.color` (ده من الـ theme القديم ومش بيتقري في الغامق). ورمز الـ QR بس هو اللي وراه أبيض ثابت. (8) **TAG-334:** كل صفحات الأدمن عنوانها من `AdminPageHeader` من غير مربع أيقونة، وشرح وأزرار جواه. وصف فيه حقول وزرار (إضافة هدية أو كارت) بيبقى تحت بعضه على الموبايل بـ `LayoutBuilder`. وأي `DropdownButtonFormField` لازم `isExpanded: true`، لأن اسم شركة طويل كان بيطلع برّه الشاشة. (9) **TAG-359:** شاشة ليها شكلين (موبايل وواسع) كل شكل بياخد `ScrollController` لوحده، لأن الاتنين بيبقوا موجودين مع بعض لحظة ما مقاس الشاشة يتغيّر. ولون أي نص أو أيقونة من دور اللون اللي تحته (`onPrimary` على `primary`)، مش `Colors.white`. ومسح أي بيانات من الأدمن بيسأل الأول (TAG-362).

* **تبويب الحملات (0)** — كروت كل الحملات (فلترة بالحالة وعدّادات)، إنشاء حملة، المسودات (`CampaignDraftsSheet`). كل كارت: الفروع، الـ slug، الحد الأدنى، الفترة، عدد الأصناف، نسخ البرومبت، نسخ الروابط الثلاثة، معاينة حية لكل بوابة، `PortalCredentialsDialog` (يوزرات البوابات + كارت WhatsApp جاهز للإرسال)، تعديل (`CreateEventScreen(eventToEdit)`)، `VoucherSerialsManagementDialog` (سجل أرقام كروت الفواتشر وإعادة تعيينها)، وحذف الحملة (وبعدها مسح `content/` best effort).

* **`CreateEventScreen`** (إنشاء/تعديل حملة، ~10k سطر). الأقسام بالترتيب:
  1. البيانات الأساسية: الاسم، الشركة (من `companies`)، الـ slug، الحد الأدنى، اختيار المنتجات من الكتالوج (بحث وفلترة براند، مع aliases عربي زي Axe/Lux؛ البحث في `CatalogProductSearch`، والاسم الموحّد لكل صنف بيتحسب مرة واحدة، TAG-316)، الفرص المتعددة، وضع أرقام الفواتشر، الفواتير التكميلية، إشعار WhatsApp، يوزر الوكالة الخاص بالحملة.
  2. فترة السريان.
  3. نوع اللعبة (مع إعدادات `chooseGift` و`directGift`).
  4. السلسلة والفروع: اختيار سلسلة أو أكتر، إضافة سريعة لسلسلة/فرع، و`SmartBranchBatchImporterDialog` (استيراد فروع من Excel أو صورة فاتورة بالـ AI وتسجيل الجديد).
  5. توزيع الهدايا على الفروع (يدوي أو بالتساوي). **TAG-155:** ده في إنشاء حملة جديدة بس. في التعديل الخطوة للعرض بس (رصيد كل فرع وزرار «افتح شاشة الأرصدة»)، والحفظ مش بيكتب أي رصيد: `saveCampaignEdit` بيتجاهل `openedPrizes`/`draftPrizes` خالص، والأرصدة بتتعدّل من `BranchStockBalancesScreen` بس. **TAG-156:** سطر «الفروع المعتمدة حصراً» في البرومبت بيتظبط مع الفروع المحفوظة عند الحفظ (`CampaignAiAssistantService.syncBranchLine`): «كل الفروع» بيشيله، والفروع المختارة بتستبدله.
  6. استوديو الـ AI والقواعد: قواعد العرض (إضافة/تعديل، presets، كشف تعارض `RuleConflictIssue`)، «هيكلة الحملة بالـ AI» من وصف حر (`CampaignAiAssistantService`، بيقسّم الفاوتشر لفئات المخزون)، والبرومبت بيتولّد من القواعد (البرومبت المكتوب يدوي ما بيتلمسش).
  7. واجهة العميل: النصوص والشروط واللوجو، و«شكل صفحة عجلة الحظ» (`CampaignWheelBrandingEditor`، TAG-169): لون البراند ولحد 8 لوجوهات. اللوجو بيترفع أول ما يتختار (`company_logos/wheel_*`)، ومش بيغيّر لوجو الشركة، والحفظ مقفول لحد ما الرفع يخلص. ولون مكتوب ناقص بيمنع الحفظ، والسيرفر بيشيل اللوجو المتكرر (TAG-174). عنوان نافذة الروابط بعد الحفظ «تم تفعيل الحملة!» للحملة الجديدة أو اللي اتفعّلت فعلًا بس، والتعديل العادي «تم حفظ التعديل».
  * أزرار: حفظ مسودة (`event_drafts`)، «جرّب على فاتورة» (`CampaignTryReceiptDialog` ← `dryRunCampaignEligibility`)، حفظ (الخطوات في 6.1).
  * **TAG-62:** في التعديل، الحفظ مقفول لحد ما منتجات/برومبت الحملة يتحملوا من `content/`، وإلا هيتمسحوا.
  * **TAG-101:** لو قاعدة فيها 500 صنف أو أكتر، أو الحملة فيها قاعدة set-backed، كل قاعدة فيها قوايم بتتحفظ في `events/{id}/products` قبل كتابة الحملة (`CampaignProductSetEditor`)، والقاعدة اللي قوايمها ما اتغيرتش بتحتفظ بالـ version بتاعها. في التعديل القوايم بتتحمّل من الـ subcollection والحفظ مقفول لحد ما تخلص. الحملات الصغيرة بتتحفظ زي الأول. **TAG-309:** الـ 500 بتتعدّ أصناف (الباركود مرة مهما كان ليه كتابات)، ومعاها حارس حجم: 2000 اسم في قاعدة أو 300KB لقوايم كل القواعد. القرار (`needsSets`) مرة واحدة في كل حفظ.
  * **TAG-102:** اختيار أصناف للقاعدة ما بقاش بيوسّع العرض: مفيش عروض بالبراند: أي قاعدة بتتحفظ بأصناف متحددة بتطابق بالباركود ثم الاسم الكامل بس (`matchBrandWords: false`، و`requiredBrands` بيتمسح ماعدا الكومبو)، وشرائح البراند اتشالت من نافذة القاعدة. ونافذة الاختيار بتعلّم الأصناف المحفوظة بالباركود/الاسم (القاعدة اللي جاية من `events/{id}/products` مالهاش ids). ولما الصنف ينفع لعرض خاص ولقاعدة شركة عامة، الصفحة بتختار الأعلى قيمة (`docs/04`). ونفس الكلام لصنف برا قوايم القواعد خالص لو العرض الخاص مسكه بكلمة براند والقاعدة العامة بتقبله (TAG-127: الصفحة بتسعّر الفاتورة 3 مرات وبتاخد الأعلى، فعمرها ما تقل عن الأول).
  * **TAG-128 «كل منتجات الشركة ما عدا»:** قاعدة spend ممكن يبقى عليها `productScope: {type: all_company_except, excludeRuleIds, brandWords}` (اختيار في نافذة القاعدة لما الشرط «حسب الإنفاق»). لو موجود هو اللي بيحدد العضوية قبل أي قايمة أو `listOnlyMatching`: أي سطر للشركة باسم مقروء (والسيرفر كمان بيشيل اسم ماركة منافسة بـ `brandWords`)، ما عدا أصناف القواعد المستثناة (الباركود، فرق 12/13 رقم، كرتونة GTIN-14، أو الاسم الكامل؛ كلمات البراند مش بتستثني). القواعد اللي بتستثني نفس القواعد بتعمل سلم واحد. قاعدة مستثناة مش موجودة ← محدش بيتحسب (fail closed). باقي fields القاعدة بتفضل زي ما هي للنسخ القديمة. `saveCampaignEdit` (و`CampaignEditSave.productScopeProblem` في التطبيق) بيرفض إشارة غلط أو حملة consuming، وبيرفض محرر قديم شال الحقل إلا مع `productScopeCleared`. المنطق في `functions/product_scope.js` و`PromotionalRuleMatcher.productScopeMember`، والحالات المشتركة في `eligibility_parity.json`.
  * **TAG-159 «باركود ← اسم ← براند» (`brandFallback`):** قاعدة spend (مش consuming، ومش مع `productScope`) ممكن يبقى عليها `brandFallback: {brandWords}` جنب قايمتها (عادية أو set-backed)، من سويتش «احسب أي منتج للشركة بالبراند» في نافذة القاعدة. القايمة بتحكم الأول (الباركود ثم الاسم بالظبط)، والسطر اللي ما اتطابقش بيتحسب بالبراند بس لو `isTargetCompany` واسمه فيه كلمة من `brandWords` ككلمة كاملة بعد `norm` (مش جزء من كلمة)، ومفيهوش ماركة شركة تانية الحملة مش مغطياها (`namesBrandOutsideCampaign`). القايمة دي واحدة للتطبيق والسيرفر: `functions/known_brands.json` و`lib/core/constants/known_brands.dart` (بيتولّد بـ `dart run tool/gen_known_brands.dart`، وفيه تست بيقارن). النسخ القديمة بتتجاهل الحقل وتفضل على القايمة بس. `saveCampaignEdit` (`assertBrandFallbacks`) و`CampaignEditSave.brandFallbackProblem` بيرفضوا قاعدة مش by_spend أو من غير كلمات أو consuming، والمحرر القديم اللي شال الحقل إلا مع `brandFallbackCleared`. المنطق في `brandFallbackMember` (`functions/product_scope.js` و`PromotionalRuleMatcher`)، والحالات المشتركة في `eligibility_parity.json`.
  * لو الحفظ ما اتأكدش من السيرفر بيظهر `CampaignSavePendingBanner` وزرار «تحقق».

* **`CampaignReportsScreen`** (التحليلات) — تقارير حملة: KPIs، الأصناف الأكثر مبيعًا (أصناف الشركة بس أو الكل)، توزيع الفروع والسلاسل (رسوم `branch_chain_analytics_charts.dart`)، جدول الفواتير بالصفحات، فلترة بالتاريخ واليوم، تصدير Excel/CSV. بتقرا `events` و`receipts_transactions` و`branches`. نفس الشاشة هي تبويب «التحليلات» في بوابة البراند. **TAG-341:** توزيع الفروع في الأدمن من `PortalBranchIndex` بتبنيه الشاشة لنفسها (`_ownIndex`)، وفروع حملة «كل الفروع» من `PortalBranchIndex.chainBranchesFrom`، فالأرقام زي البوابة: الـ id، ثم كود المتجر في رقم الفاتورة، ثم الاسم كامل. الفاتورة اللي فرعها مش أكيد «فرع غير محدد»، ومنها اللي مكتوب فيها كود بس («فرع كود 418»). ما ترجعش لمطابقة اسم جوه اسم. **TAG-192 (أرقام محفوظة):** Firestore بيعرض النسخة المحفوظة على الجهاز الأول، فالأرقام «مؤكّدة» بس بعد snapshot فيه `isFromCache == false` (`LiveDataFreshness` في `core/services/live_data_freshness.dart`، ونفسه في `InvoicesLogScreen`). قبل كده بيظهر `SavedDataNotice` («أرقام محفوظة على الجهاز، بنحدّثها…»، وبعد 10 ثواني «لسه بتتحمّل من السيرفر» وزرار «حدّث» اللي بيسأل السيرفر بـ `Source.server`. **TAG-228:** «راجع النت» الأحمر بيظهر بس لو المتصفح أوفلاين (`browserOnline`) أو السيرفر `unavailable`؛ ومهلة «حدّث» والاستعلام الحي لسه شغال = بطيء مش فشل. وFirestore بتاع البوابة بس (`partner-portal`) بكاش مشترك بين التابات)، والتصدير مقفول في الزرار وجوه الدالة. الـ stream بيكتب الفواتير في الكاش الثابت بمفتاحه هو، فما تقراش `snapshot.data` في الـ builder (الـ StreamBuilder بيحتفظ بنتيجة الحملة القديمة). السيرفر بس هو اللي يقدر يستبدل المحفوظ بصفر فواتير. وسطر `ReportScopeLine` فوق الكروت بيقول الفترة («إجمالي الحملة» أو «يوم … بس» مع «اعرض الإجمالي»)، ومع فرع مختار (TAG-193) الفترة «كل الأيام» بتبقى في سطر الفرع نفسه، واليوم المختار بياخد سطر لوحده. **TAG-194 (باقي شاشات البوابة):** المبيعات اليومية وأرصدة الفروع والفواتشر ومخزون الهدايا والمقارنة بيقروا كل queries الشاشة من `LiveQueries` (`core/services/live_queries.dart`): الحالة المعروضة هي أسوأ حالة فيهم، والتنبيه والتصدير بيفتحوا بس لما السيرفر يأكّد كلهم، و«حدّث» بيسأل عن اللي مش مؤكد بس، والمحفوظ الفاضي ما بيستبدلش أرقام إلا لو من السيرفر. لو مفيش حاجة تتعرض بيظهر `LiveQueriesPlaceholder` (تحميل أو خطأ وزرار إعادة) بدل أصفار. والرد الفاضي من نسخة الجهاز معناه «مش معروف» مش «مفيش» لحد ما السيرفر يأكّده (ماعدا `mayBeEmpty` زي التسويات). في شاشة الأرصدة كتابة الخانات والتوزيع بالجملة والتصفير والحفظ والتسوية مقفولين طول ما فيه query مش مؤكدة (`_editLocked`، والدوال نفسها بتفحص تاني)، واللي اتكتب بيفضل. سجل حركات المخزون ليه تنبيه لوحده. أي شاشة جديدة في البوابة تستعمل `LiveQueries` ومفتاح كاش فيه الشركة والحملة المقفولة، مش `.snapshots()` مباشرة. وتدقيق الفواتير بيكتب الفترة فوق الكروت (بيفتح على النهارده) مع «اعرض كل الأيام». قراية `branches` و`events` في إطار البوابة نفسه وشاشة التسويق برّه ده.

* **`CompanyCatalogScreen`** (دليل الشركات) — تسجيل الشركات بكود (slug) فريد وتعديلها وحذفها، وكتالوج منتجات كل شركة: إدخال يدوي، استيراد Excel/CSV بأي ترتيب أعمدة (Gemini بيكتشف الأعمدة، `AiProductCatalogService`)، قائمة معاينة قبل الحفظ، منع تكرار الاسم/الباركود، تدقيق وإزالة المكرر، مسح كل منتجات شركة، «aliases» الكاشير لكل سلسلة، مراجعة المنتجات المكتشفة من الفواتير (`AiDiscoveredProductsDialog`)، والدخول على يوزرات البوابات. بتكتب `companies` و`company_products`. **TAG-316:** القايمة بتعرض 20 صنف كل مرة، بس البحث بيدوّر في كل أصناف الشركة (`CompanyCatalogSearch` عن طريق `CompanyCatalogCache` بمهلة 30 ثانية، ومفلتر على كود الشركة نفسه، فـ`512` و`unilever` منفصلين). أي كتابة على `company_products` من الشاشة لازم بعدها `_catalogSearch.changed(slug)` أو `removed`، لأن الـ version بيزيد من السيرفر بعدها. وحذف الصنف من `CompanyProductsService.deleteProduct` بس (transaction، علشان الحذف مرتين ما ينقّصش العدد مرتين).

* **`RetailChainsScreen`** (السلاسل والفروع) — CRUD للسلاسل والفروع، بحث، seed للسلاسل المعروفة، تنظيف التكرار، و«مسح فاتورة بالـ AI» لاستخراج بصمة الفرع (Store ID، POS، رقم ضريبي، سجل تجاري، خط ساخن، عنوان) ومقارنة الفرق قبل التحديث (`_showBranchUpdateDiffDialog`)، ودمج بيانات الفروع المرصودة من الفواتير. بتكتب `retail_chains` و`branches` عن طريق `RetailChainsService`. **TAG-343:** بيانات الفرع اللي الفاتورة بتقترحها بتتحدد في `RetailChainsService.branchForEnrichment` بس: الـ `branchId` من كود المتجر، ثم الاسم كامل لو فرع واحد بس طابق، ومفيش اقتراح لو كود المتجر المطبوع مش كود الفرع أو بتاع فرع تاني في السلسلة (`StoreCodeBranchResolver.mayBelongTo`، ونفس السؤال بيتسأل تاني وقت الدمج). والدمج بيملا الناقص بس، ولو الإجابة لأ بيمسح الاقتراح كله من غير ما ياخد منه حاجة.

* **`UsersScreen`** (المستخدمين، TAG-321، `super_admin` بس) — 5 أقسام: المندوب (`BranchCodesScreen`)، التسويق (فرع واحد ونوع مكان الشركات، `UserMarketingDialog`، وبيتعدّلوا بـ `updateBranches`، وقبل الموافقة كمان، TAG-339 وTAG-367؛ أي حفظ بيبعت اللي الصفحة عرضته في `seen`، والسيرفر بيرفض لو اتغيّر)، شركة المنتج، شركة الدعاية، والاعتمادات وعليها عدد الطلبات. لكل شخص: تعديل الشركات والحملة وعرض/تعديل، كلمة سر جديدة (مرة واحدة)، إيقاف، حذف. وصفحتين «الدعوات» و«السجل». نافذة الدعوة (`PortalInviteDialog`) بتفتح كمان من قايمة ⋮ على الشركة في دليل الشركات، واللينك بيظهر وقت عمله بس. كل حاجة من `PortalPeopleService` ← `portalApprovals` و`portalInvite`، ولو `accountUpdated: false` الرسالة فيها زرار بيبعت نفس الطلب تاني.

* **`BranchCodesScreen`** (أكواد الفروع، TAG-270، `super_admin` بس، قسم «المندوب» في `UsersScreen`) — اختيار الشركة (TAG-317، اللي ليها حملة شغالة الأول)، والسلاسل وفروعها وحالة كود الشركة دي في كل فرع (شغال، موقوف، من غير كود) والموبايلات اللي دخلت في آخر 30 يوم. كود جديد لفرع (الموبايلات تفضل أو تخرج كلها)، إيقاف (بيخرّج الكل)، أكواد الفروع الناقصة مرة واحدة (الفروع اللي حملة الشركة شغالة فيها بس)، السلسلة الافتراضية، والاسم الإنجليزي. كل حاجة من الـ callable `setRepBranchCode`. **TAG-380:** الصفحة عمرها ما تاخد شركة ما اختارهاش المستخدم (آخر اختيار محفوظ على الجهاز، والشركة اللي في رد السيرفر بتتجاهل)، لأن أكواد 37 فرع اتعملت لشركة غلط بسبب كده؛ وأي زرار بيعمل أو بيوقف أكواد بيسأل الأول من `_confirm` باسم الشركة وحملاتها. «إيقاف الكل» = `disableAll` لشركة واحدة في سلسلة واحدة. العدد بيتحدّث كل 60 ثانية ومع الرجوع للصفحة، ومش تحت نافذة مفتوحة. **TAG-379:** «إظهار» بيرجّع الكود الشغال (`show`)، وكل مرة بتتسجل في `rep_code_views` قبل ما الكود يخرج. الكود متخزن مشفّر بس (`codeSealed`)، وعمره ما يتكتب في لوج؛ واللي معمول قبل TAG-379 بيظهر بعد أول دخول صح بيه.

* **`ChainProductsIntelligenceScreen`** (ذكاء المنتجات والأسعار) — مقارنة أسعار نفس المنتج بين السلاسل (رادار شامل، مقارنة سلسلتين، الأرخص/الأغلى، كسر الأسعار، عروض المنافسين، «فرص توريد» لمنتجات مش موجودة عند فتح الله)، مصفوفة `ChainProductsMatrixTable`، تاريخ السعر (`ProductPriceHistoryDialog`)، «تدقيق جديد» (healing: إعادة فحص الفواتير بالـ AI)، تصدير. البيانات في `chain_products_catalog` (`ChainProductsIntelligenceService`). المقارنة دايمًا بين السلاسل الأم (`normalizeRetailChain`)، وسعر الوحدة مش إجمالي السطر (AGENTS.md #4).

* **`InvoicesLogScreen`** (تدقيق الفواتير، ~8.5k سطر) — نفس الشاشة للأدمن والبوابات (`isEmbedded`، `lockedCompanySlug`، `lockedEventId`). فلترة بالحالة (`accepted` الافتراضي / `rejected` / `all`)، الحملة، الفرع (المعتمد بس)، التاريخ، والبحث؛ KPIs بتتحسب للفرع المختار؛ صفحات (`_loadMore`)؛ تصدير CSV؛ بحث برقم الفاتورة. **للأدمن بس (مش embedded):** حذف فاتورة (**TAG-233:** بالـ callable `deleteReceipt` بس؛ المسح ورجوع الهدايا لرصيد الفرع في transaction واحدة، وعمر المتصفح ما يكتب `allocatedPrizes`. لو مفيش صف رصيد للهدية الفاتورة ما بتتمسحش غير بتأكيد تاني، ولو السيرفر رفض الصور بتفضل. الـ functions تتنشر قبل الـ Hosting)، إعادة فحص (قواعد سريعة أو AI كامل) وكتابة النتيجة على المستند، وفتح Copilot عقل الـ AI على الفاتورة. **TAG-206:** كل محاولة رفع ليها ملف صورة لوحدها (`ReceiptImageStorage.path`، `core/utils/receipt_image_storage.dart`؛ قبلها كل محاولات نفس الورقة كانت على `{receiptNumber}.jpg`)، والحذف بيمسح كل أجزاء الصورة بس لو السيرفر أكّد إن مفيش فاتورة تانية بتستعملها، ولو الفحص فشل الصورة بتفضل. تحميل الصورة من `downloadReceiptImage` بس: 403/404 = رسالة «صورة الفاتورة مش موجودة على السيرفر» من غير تاب جديد. والمحاولة المرفوضة لورقة اتقبلت (نفس الحملة والفرع والرقم الكامل) مش بتظهر في الشاشة (`withoutSupersededRefusals`)، والمستند نفسه ما بيتغيرش. شركة العمليات تقدر تعدّل فواتير شركتها حسب `partnerReceiptUpdate` في الـ rules. **TAG-235 (الأدمن بس):** الصفحة بتفتح على مراحل (`NewestFirstSource` في `core/services/newest_first_source.dart`): المحفوظ على الجهاز، ثم أحدث 25 فاتورة من السيرفر، ثم استعلام الفترة كلها بعدهم (مش معاهم، لأن كل الاستعلامات على اتصال واحد). لحد ما الفترة تكمل الإجماليات بتبقى «…» والرسم مخفي والتصدير مقفول (`newestOnly`). ومع فترة محددة الاستعلام بالتاريخ بس والحملة بتتفلتر على الجهاز. و«دوّر في كل الأيام» في البحث المفصل بيسأل السيرفر برقم الحركة والكاشير (`receiptNumberQueries`)، والفاتورة اللي تتفتح منه بتظهر مهما كان يومها أو حالتها. البوابات زي ما هي. **TAG-345:** لما حملة واحدة تكون مختارة، قوايم الحملات بتكتب عدد فواتيرها هي بس (`campaignMenuCount`)، لأن فواتير الباقي مش محمّلة أصلًا. **TAG-264 (البوابات):** أحدث 50 فاتورة بتظهر الأول باستعلام حي لوحده (`NewestWindow` في نفس الملف)، و«فواتير أقدم» بيزوّد الـ `limit` 50 (مش صفحات بـ cursor، علشان الفاتورة الجديدة ما توقّعش حاجة بين صفحتين). بعدها بيتفتح استعلام TAG-260 الكامل، ولحد ما السيرفر يأكده الإجماليات «…» والتصدير مقفول. النسخة اللي على الجهاز ما بتتحسبش «كل الفواتير» إلا لو السيرفر أكّد القايمة دي قبل كده على نفس الجهاز وعددها مش أقل (`WholeListSizes`)؛ والجهاز ده بيفتح الاستعلام الكامل على طول من غير الـ 50، لأن Firestore بيرجّع أي فواتير سابتها استعلامات تانية وإجماليها بيبان نهائي وهو ناقص. محتاج index `companySlug + campaignId + timestamp desc` (و`companySlug + timestamp desc` لكل الحملات)؛ من غيره بيرجع للاستعلام الكامل على طول. **الخطوة 2 (الملخص):** لحملة واحدة مختارة والملخص اليومي (TAG-263) جاهز ليها، الكروت ورسم الفروع بيتقروا من صفوف `dayType: 'upload'`، والاستعلام الكامل ما بيتفتحش غير لما حاجة تحتاجه (`_needsWholeList`): حالة غير المقبولة، أو فرع مختار (من الشاشة أو من البوابة)، أو بحث، أو التصدير (بيحمّل الكل وينزّل الملف لوحده)، ومعاهم «كل الحملات» وحملة من غير قايمة فروع (الفروع بتيجي من الفواتير نفسها) وملخص مش جاهز أو اترفض أو فشل أحدث 50. بعد ما يتفتح بيفضل مفتوح طول الزيارة. أي رقم أو فلتر جديد في الشاشة لازم يا يتحسب من الملخص يا يتضاف في `_needsWholeList`، وإلا هيتحسب من أحدث 50 بس. وأي نافذة فوق الصفحة بتقرا القايمة لازم تسمع `_listMoved`، وإلا مش هتتحدّث لما الباقي يوصل (TAG-376). وفي البوابة، الفاتورة اللي فرعها مش في قايمة الحملة بتتجمع في صف «فرع غير محدد» في رسم الفروع (`shownBranch`) من الملخص ومن الفواتير زي بعض. و`dailySummaryReadyProvider` لازم يتقري في `build` برّه `paced`، وإلا إخفاء التبويب بيقفله والرجوع بيعيد التحميل.

* **`CompanyGiftsScreen`** (هدايا الشركات) — كتالوج الهدايا لكل شركة: منتج مادي أو فاوتشر نقدي بقيمة الكارت الواحد (فئات سريعة)، صورة اختيارية (`company_gifts/` في Storage)، تعديل وحذف. بتكتب `company_gifts`. توزيع الكميات على الفروع بيحصل في الحملة مش هنا. **TAG-268:** التعديل والمسح من السيرفر بس (`updateCompanyGift` و`deleteCompanyGift`)، وعمر المتصفح ما يكتب `allocatedPrizes` لحملة موجودة: كان بيكتب أرصدة كل الفروع من نسخة قديمة فيرجّع هدية اتصرفت. **TAG-364:** هدية مستخدمة (صف رصيد أو قاعدة أو اختيار) في حملة بدأت، شغالة أو خلصت، مسحها بيترفض (`gift_in_started_campaign`) برسالة فيها أسماء الحملات، علشان أرقام اللي اتصرف منها ما تضيعش؛ واللي في حملات لسه ما بدأتش بس بتتمسح عادي. ونص أي رفض من السيرفر يتعرض من `serverSentence` (`core/utils/error_handler.dart`)، لأن الويب بيزوّد رقم زي `[400]` في آخره. ونفس الكلام للصرف: لو السيرفر ما ردش مفيش أي خصم ولا كتابة على الفاتورة من الجهاز، وفتح لعبة ما بيكتبش على الحملة. الـ functions تتنشر قبل الـ Hosting.

* **`AiSpeedBenchmarkScreen`** — قياس سرعة قراية فاتورة (fast tier أو deep audit) على صورة مرفوعة أو فاتورة مولّدة، وعرض JSON الخام وتقييم KPI، وتصدير السجل CSV.

* **`AiBrainRulesScreen`** (عقل الـ AI) — كتالوج الـ directives (`AIR-NN`) ببحث وتصنيف وتفاصيل (المنطق، الكود، مثال قبل/بعد)، إضافة/تعديل، مزامنة سحابية (`AiDirectivesService` ← `ai_brain_directives`)، تبديل الموديل (`AiModelSwitcherDialog` ← `system_settings`)، و`AiBrainCoPilotStudioWidget` (شات نصي/صوتي/صور مع الـ AI: نشر directive جديد، محاكاة dry-run، تحليل اتجاهات الرفض من `receipts_transactions`).

* **`AiProductDiscoveryScreen`** — صندوق المنتجات المكتشفة (`discovered_products_inbox`): اعتماد فردي أو جماعي للكتالوج، تعديل قبل الاعتماد، فحص الفواتير التاريخية، وتنظيف الصندوق بمعايير AIR-72 (باركود أقل من 8 أرقام، سطور خدمية زي أكياس/توصيل، براند مش تبع الشركة، ظهور مرة واحدة).

* **`CompanyCustomersMarketingScreen`** (تسويق WhatsApp، في لوحة الأدمن بس) — بيجمّع العملاء من الفواتير + `marketing_contacts` المستوردة + `company_supervisors` في ملفات موحدة؛ شرائح وبحث (debounce 600ms)؛ محرر رسالة بـ tags وقوالب ووسائط (`whatsapp_campaign_media/`)؛ إرسال متتابع بفواصل ضد السبام (`WhatsappCampaignDispatcherDialog`، auto أو يدوي)؛ فحص الأرقام النشطة؛ رسالة تجربة؛ إعدادات البوابة (`WhatsAppGatewaySettingsDialog`: اختبار الاتصال، QR pairing، restart، logout، محاكي الرد الآلي، تجربة رسالة فائز)؛ `WhatsAppLiveOutboxView` و`WhatsAppWebhookInboxView` (الوارد وربط الأرقام، للـ staff بس)؛ تصدير Excel وVCF.

### 7.5 بوابة الشركة (`CompanyManagerPortalScreen`)

لوحة M3 مقفولة على شركة واحدة (و`lockedEventId` لو `/ep/`). التبويبات بتتبني lazy (`_loadedTabs` + `Offstage` + `TickerMode`) عشان ما تفتحش كل الـ streams مرة واحدة (AGENTS.md #9). فيها إعدادات (اللغة، العملة، الثيم، روابط المشاركة) وتسجيل خروج من جلسة البوابة. لو كل حملات الشركة موقوفة للبوابة دي (`isManagerActive` للبراند، `isActive && isAgencyActive` للعمليات) بتظهر `CampaignSuspendedScreen`.

**وضع البراند (`/portal/`)**: 0 التحليلات (`CampaignReportsScreen`) · 1 مقارنة الحملات (`CampaignsComparisonAnalyticsScreen`) · 2 الفواتير (`InvoicesLogScreen`) · 3 المبيعات اليومية (`DailyBranchSalesScreen`) · 4 أرصدة الفروع (`BranchStockBalancesScreen`، read-only) · 5 الفواتشر (`CompanyVouchersReportScreen`) · 6 محاكاة المندوب (نسخة حية من شاشة الرفع) · 7 مخزون الهدايا (`CompanyPrizesStockReportScreen`، read-only، TAG-79). **TAG-340:** اسم اللي عمل حركة المخزون بيتعرض وبيتبحث بيه من `AppStrings.movementActor` بس، فالإيميل عمره ما يظهر.

**وضع العمليات (`/ops/`, `/ep/`)**: 0 الفواتير · 1 أرصدة الفروع (قابلة للتعديل) · 2 الفواتشر · 3 المبيعات اليومية · 4 مخزون الهدايا (read-only، TAG-79؛ في `/ep/` مقفول على الحملة ومن غير سجل الحركات).

**تحديد الفرع (TAG-193، `/portal/` بس):** اختيار فرع واحد محفوظ على الجهاز لكل شركة (`portal_branch_filter_<slug>_brand`)، من الهيدر (صف تحته على الموبايل) أو الإعدادات، وبيتطبّق على كل الأقسام والتصدير ومحاكاة المندوب. ده فلتر عرض مش صلاحية، وبيتمسح مع تسجيل الخروج. المنطق في `domain/portal_branch_filter.dart`: `PortalBranchIndex.branchOf` بيحدد فرع الفاتورة بالـ `branch_id`، ثم كود المتجر في رقم الفاتورة، ثم الاسم كامل (عمره ما بجزء من الاسم)، ولو مش مؤكد الفاتورة بتتعدّ «فرعها مش معروف» في سطر `PortalBranchLine` ومش بتدخل في أرقام أي فرع. `PortalBranchScope` بيوصّله للشاشات؛ في `/ops/` و`/ep/` والأدمن بيرجع null والشاشات زي ما هي. فرع مش في الحملة = رسالة `PortalBranchMissing` من غير أرقام. أي شاشة أو تصدير جديد في البوابة لازم يعدّي الحملات والفواتير على `PortalBranchFilter` (`narrow` و`split`) ويحط `cacheKey` في مفتاح أي كاش. المبيعات اليومية بتتجمّع بالـ id في كل البوابات حتى من غير فرع مختار، وفي `/ops/` و`/ep/` الشاشة بتبني الـ index لنفسها (TAG-348)، والفاتورة اللي فرعها مش مؤكد في صف «فرع غير محدد». **TAG-195 («كل الفروع» = مجموع الفروع):** مخزون الهدايا والفواتشر بيربطوا الفاتورة بصف الرصيد من `PortalBranchIndex` في كل البوابات (`isRowReceipt`؛ في `/ops/` و`/ep/` والأدمن الشاشة بتبني index لنفسها)، والفاتورة اللي فرعها مش مؤكد مش بتتحسب على أي صف. المنصرف عمره ما يزيد عن المخصص. الفاوتشر في الفاتورة بيتعدّ من أول خانة مليانة بس (`receiptVoucherCount`). **TAG-262:** شاشة مخزون الهدايا بتقرا الفواتير مرة واحدة في كل حساب (`GivenGifts` في `domain/given_gifts.dart`: مجموع الهدايا حسب الحملة ثم الفرع)، وكل صف بيقارن بنفس `matchesPrizeStrict` (الـ id أو الاسم أو فئة الفاوتشر أو إملاء البراند، مش مفتاح واحد)؛ ما ترجعش للف على الفواتير لكل صف. وكروت «حسب الفرع» جوه `SliverList.builder`، فاللي ظاهر بس هو اللي بيتبني. وفي المبيعات اليومية الهدية اللي `giftId` بتاعها فاضي مفتاحها اسمها، وفاوتشر وهدية بنفس الـ id بيفضلوا اتنين. **TAG-261:** الصفحات السبعة بتحسب أرقامها من `LivePace` (`core/services/live_pace.dart`): صفحة مخفية ما بتحسبش حاجة وبتحسب مرة واحدة لما تتفتح، والصفحة المفتوحة بتجمع الفواتير الجديدة كل 10 ثواني. اللي المستخدم بيعمله، وحالة البيانات (`liveStatus`: محفوظة/بطيئة/فشلت/مؤكدة)، وكتابة نفس الجهاز بتظهر في ساعتها. شاشات الأرصدة والمخزون اللي بتتعدّل، والتقارير والفواتير في لوحة الأدمن (مش `isEmbedded`)، `pacesUpdates` فيهم false وبتتبع كل تحديث. أي شاشة بوابة جديدة: `liveDataChanged` بدل `setState` في `onChanged`، و`paced` حوالين الـ build، و`PacedStreamBuilder` بدل `StreamBuilder`، والتصدير من `withLatest` علشان ياخد اللي لسه مستني. والحساب التقيل في `Memo.of` بكل المدخلات اللي بتغيّره. **TAG-199:** أي شاشة بتعدّ هدايا من `claimed_gifts`/`linkedGifts` بتقراها بـ `ReceiptGift.fromMap` بس (`domain/receipt_gift.dart`)، لأن فواتير قديمة متخزنة بـ `gift_id`/`gift_name`، وساعات الـ `gift_id` فيها رقم الحملة. وفروع شاشة الأرصدة من `BranchColumns`: كل id صف واحد حتى لو حملتين كاتبين اسمه بشكلين. وخد بالك إن `\w` في Dart مش بيشمل العربي. **TAG-197:** قيمة الفاوتشر من الاسم من `VoucherText.valueIn` بس (أرقام عربي وإنجليزي)، و«الفاتورة اتصرفت» من `ReceiptGift.wasGiven`، وفي الفواتشر والمخزون اسم الفرع بيبقى فريد لكل `branchId` قبل الحساب (`withUniqueBranchNames`: فرعين بنفس الاسم بيظهروا ومعاهم الكود). والـ index بيتبني من الحملات الأصلية قبلها. وفي المبيعات اليومية كل هدية في عمود واحد بس، والفاوتشر والهدية بنفس الاسم عمودين. **TAG-196:** تصدير CSV بـ `downloadFileBytes` ومعاه `mimeType: 'text/csv;charset=utf-8'` واسم الفرع في الملف (`filePart`)، زي الـ Excel. وتسجيل الخروج بيمسح الفرع المختار (`PortalBranchFilterStore.clear`) لـ slug الرابط وslug الشركة.

* **`BranchStockBalancesScreen`** — مصفوفة فرع × هدية بالمتبقي (`remainingQuantity`، ده اللي الصرف بيتحقق منه). العمليات تقدر تزوّد/تقلّل وتوزّع بالجملة وتحفظ (`updateBranchAllocations` على السيرفر؛ **TAG-155:** أي صف جديد أو صف اتغيّر رصيده، السيرفر بيقصّ باقيه على «الإجمالي − المصروف فعلًا» من `claimed_gifts` بعد آخر تسوية، فالصف الجديد ما بيبدأش مليان وفيه صرف قديم، والتسوية بتتقري بـ `campaignId`)، و«تسوية نهاية الأسبوع» (تأرشف الموجة، المتبقي يتحسب مرتجع، ورصيد جديد) في `campaign_stock_settlements`. **TAG-156:** كل خانة في الشاشة ليها `branchId` (من `branchIds` الحملة، وفي حملة «كل الفروع» من فروع السلسلة كلها `branches` بـ `retailChainId`)، والصفوف والفواتير (`branch_id`) بتتربط بالفرع بالـ id، والحفظ بيبعت `branchIdsByName`. **TAG-184:** الخانة بتتبع رصيد السيرفر طول ما المستخدم ما لمسهاش (`_savedCellValues`)، وأي رقم كتبه، حتى 0، بيفضل زي ما هو. **TAG-327:** الرقم اللي الشاشة دي لسه حفظاه (`_sentCellValues`) مش تعديل: لو حفظ بعده من الموبايل وصل معاه في نفس النسخة (تاب في الخلفية)، الخانة بتاخد رقم السيرفر، و`stockRev` الأعلى معناه إن حفظنا وصل. **TAG-187:** المنصرف في الدورة النشطة بيتحسب بعد آخر تسوية للحملة نفسها بس (`CampaignStockSettlementModel.cutoffsByCampaign`)، وقايمة التسويات بتعرض تسويات الحملة المختارة بس. **TAG-188:** «كافة الفعاليات» لشركة عندها أكتر من حملة إجمالي للعرض بس (`_isCombined`): التعديل والحفظ والتسوية لازم حملة مختارة، والجدول والكروت والـ Excel بياخدوا نفس الأرقام من `_cellNumbers`. **TAG-210:** حفظ الحملة ما بيمسحش صفوف رصيد الفرع اللي اتشال منها (TAG-155)، فالأرصدة ومخزون الهدايا والفواتشر بيخفوه بـ `withoutEmptyRemovedBranches` لو كله أصفار وما صرفش هدايا. و`updateBranchAllocations` ما بيكتبش `branchNames` لحملة ليها قايمة فروع، والتسوية ما بتديش صفوفه الفاضية رصيد (`nextWaveRows`). **TAG-215:** بعض الفواتير صورتها محفوظة جوه المستند (لحد 1 ميجا)، فأي دالة سيرفر بتقرا فواتير كتير لازم تحدد الحقول بـ `select(...)`؛ الحفظ كان بيقف والذاكرة بتخلص من غيرها. ورسالة فشل الحفظ والتسوية من `AppErrorHandler.stockSaveMessage`. **TAG-216 (الخانة اللي اتعدلت بس):** الحفظ بيبعت الخانات اللي المستخدم غيّرها بس (`edits` فيها `from` = الرقم اللي شافه و`to`)، والسيرفر بيحسب المتبقي من الرصيد المحفوظ لحظة الحفظ وبيكتب سجل الحركات بنفسه، فهدية اتصرفت وقت الحفظ ما بترجعش. لو حد تاني غيّر نفس الخانة الحفظ كله بيترفض (`balance_changed`) برسالة فيها الرقم الجديد، والحفظ اللي بعده بيبدأ منه. النسخة القديمة اللي بتبعت كل الصفوف لسه مقبولة، بس المتبقي اللي فيها ما بيتاخدش (`mergeSentRows`). أي كاتب جديد لأرصدة الفروع يبعت `edits`. الـ functions تتنشر قبل الـ Hosting. **TAG-303 وTAG-310:** كل تابات البوابة بتاخد حملة البوابة الافتراضية مرة واحدة، وبعدها المستخدم بس اللي بيغيّرها (`CampaignChoice` في `domain/campaign_choice.dart`)؛ الـ key والـ `tabKey` من غير `activeEventId` عن قصد، علشان حملة جديدة أو حملة اتقفلت ما تصفّرش الفلاتر ولا تمسح أرقام لسه ما اتحفظتش. محاكاة المندوب بس بتمشي مع الحملة الشغالة، والتحليلات في لوحة الأدمن بتتنقل مع الحملة اللي الأدمن فتحها. والحملة اللي اتمسحت بتظهر رسالة (`DeletedCampaignView`)، من غير نقل على حملة تانية. أي تاب جديد يعمل نفس الكلام. تصدير Excel. read-only للبراند.
* **`CampaignsComparisonAnalyticsScreen`** — مقارنة حملتين وجهًا لوجه (A ضد B بشارة القائد) وترتيب كل حملات الشركة، واكتشاف «موجات» نهاية الأسبوع جوه الحملة، وفترات مخصصة، وتصدير CSV. بيطابق الفواتير بالـ ID وبالاسم العربي المطبّع (أ/إ/آ، ة/ه، ى/ي).
* **`DailyBranchSalesScreen`** — مبيعات كل فرع لكل يوم وهدايا/فواتشر اتصرفت (مصفوفة + إجماليات + لوحة KPIs ومتصدرين)، اختيار التاريخ، تصدير Excel. بتطابق الهدية المصروفة مع الهدية الأم بالـ ID ثم الاسم المطبّع.
* **`CompanyVouchersReportScreen`** — الفواتشر حسب الفئة (25، 50، ...): المخصص والمصروف والمتبقي والقيمة، لكل حملة/فرع، ومصفوفة فرع × فئة، وتصدير Excel.

### 7.6 شاشات موجودة ومش متوصلة بالواجهة

`ValidationScreen` القديمة اتشالت (TAG-80)، و`CompanyPrizesStockReportScreen` بقت تبويب «مخزون الهدايا» في بوابة الشركة (TAG-79، شوف 7.5).

* **`MysteryBoxScreen`** — ديمو بس (شوف 7.3).

قبل ما تعدّل في أي واحدة من دول، اسأل الأول هل المطلوب نوصّلها ولا نشيلها.

---

## 8. Cloud Functions (`functions/`)

55 دالة منشورة. التفاصيل في `docs/05-cloud-functions.md`. كل الـ callables عليها `enforceAppCheck: true`، `us-central1`، 256MiB، واللي بتحسب باسورد 512MiB (TAG-354).

| الدالة | النوع | الدور |
|---|---|---|
| `geminiGenerate` | callable | بوابة Gemini الوحيدة (cache + rate limit 20/دقيقة و200/يوم لكل عميل + fallback موديلات) |
| `analyzeReceipt` | callable | تحليل فاتورة على السيرفر (WhatsApp/قديم) |
| `checkReceiptDuplicate` | callable | فحص التكرار عبر كل المستخدمين |
| `replaceReceipt` | callable | إعادة رفع فاتورة موجودة (المعتمدة مقفولة لغير الـ staff) |
| `recountReceipt` | callable | TAG-227: إعادة حساب فاتورة مقبولة اتقرت ناقصة لما نفس الجهاز يرفعها تاني. بمفتاح مقفول افتراضيًا |
| `logReceiptSaveFailure` | callable | تسجيل فشل الحفظ |
| `listBranchReceipts` | callable | فواتير الفرع للمندوب الـ anonymous، الأحدث الأول وبالصفحات (`before`/`since`/`limit`، TAG-219). ومع `receiptId` بيرجّع أصناف الحملة في فاتورة واحدة بس (TAG-382) |
| `branchGiftSpend` | callable | TAG-220: هدايا الفرع المصروفة في يوم أو من أول الحملة، أرقام بس من غير بيانات عملاء. قراية بس، وبيرجّع خطأ بدل رقم ناقص. TAG-237: رحلتين بس لـ Firestore (الحملة والعدادات مع بعض، وبعدها الفواتير مع كتابة العداد)، لأن Firestore الإنتاج في `me-central1` والدوال في `us-central1`؛ أي قراية جديدة ورا بعض بتزوّد رحلة كاملة |
| `decrementCampaignPrize` | callable | الصرف: أهلية (`campaign_eligibility.js`) + شرائح (`exclusive_/consuming_spend_ladder.js`) + خصم في transaction + ledger. بند `wheelPick: true` (لفة عجلة واحدة) بيخلّي السيرفر يختار الهدية من اللي ليها رصيد في الفرع ويرجّعها في `wheelPick` (TAG-154) |
| `dryRunCampaignEligibility` | callable | «جرّب على فاتورة» من غير كتابة |
| `deleteReceipt` | callable (أدمن بس) | TAG-233 (`receipt_delete.js`): يمسح الفاتورة ويرجّع هداياها لصف فرعها في نفس الـ transaction (بنفس اختيار الصف بتاع الصرف، وبحساب المستنّي في `stock_used`)، ويكتب حركة `receipt_delete_return`. المسح مرتين ما بيرجّعش مرتين |
| `updateCompanyGift` / `deleteCompanyGift` | callable (أدمن بس، 512MiB) | TAG-268 (`company_gift_edit.js`): تعديل هدية في الكتالوج أو مسحها ومعاها صفوفها وقواعدها في حملات الشركة، في transaction واحدة وبحساب المستنّي في `stock_used`. المطابقة بالـ id، وبالاسم المحفوظ (القديم) بس للصف اللي من غير id. قاعدة ضاعت منها آخر هدية بتتشال، وحملة ضاعت منها آخر قاعدة بتقف (TAG-115) |
| `findAcceptedCopy` | callable (staff) | TAG-207: السجل المقبول لنفس الورقة قبل إعادة الفحص. قراية بس |
| `updateBranchAllocations` | callable | حفظ أرصدة الفروع (الخانات اللي اتعدلت بس، TAG-216) والتسوية |
| `setUserRole` | callable | claims الأدوار (super_admin بس) |
| `partnerPortalInfo` / `partnerPortalLogin` | callable | بيانات البوابة العامة / الدخول (hash من `portal_secrets`) وإصدار custom token |
| `setPortalCredentials` | callable (أدمن بس، App Check monitored) | TAG-70: `status` / `set` (باسورد جديد يرجع مرة واحدة، تغيير اليوزر، تفعيل يوزر الحملة) / `disable`، مع `revokeRefreshTokens` |
| `portalInvite` / `portalApprovals` | callable (`super_admin` بس) | TAG-319: لينكات الدعوة (`create`/`stop`/`list`)، وطلبات الأشخاص وحساباتهم (`list`/`approve`/`reject`/`people`/`update`/`updateBranches`/`disable`/`enable`/`resetPassword`/`remove`/`log`) |
| `portalJoin` | callable عام (App Check إجباري) | TAG-319: صفحة الدعوة (`open`/`submit`/`status`). TAG-328: `resetPassword`/`deleteSelf` (`portal_self.js`) |
| `portalSession` | callable (App Check إجباري) | TAG-324: دخول الأبلكيشن لصاحب الحساب: `login` (الموبايل وكلمة السر)، `companies` (الصلاحية من جديد)، `open` (token لشركة واحدة، أو لتسويق الفرع) |
| `marketingView` | callable | TAG-323: كل اللي تسويق الفرع بيشوفه: `campaigns`، `receipts`، `receipt`، `spend` لفرعه بس. قراية بس |
| `sendWinnerWhatsApp` | callable | رسالة الفائز |
| `updateWhatsappWebhookConfig` / `manageWhatsappSenderLink` | callable | إعدادات الـ webhook وربط الأرقام |
| `sharePreview` | HTTP | صفحات OpenGraph |
| `logBootTime` | HTTP | TAG-249: سطر لوج `page_boot` لكل فتحة صفحة (زمن أول رسمة وزمن `main.dart.js`)، من غير Firestore ولا بيانات شخصية. السكريبت `tashil-boot-log` بنفس النص في `web/index.html` و`share_preview.js` (تست بيقارنهم)، ودومين جديد لازم يتضاف فيه |
| `wahaProxy` | HTTP | proxy لـ WAHA |
| `wahaWebhook` | HTTP عام (HMAC) | رسائل WhatsApp الواردة |
| `autoCloseExpiredCampaigns` | schedule `10 0 * * *` Africa/Cairo | قفل الحملات المنتهية |
| `onCompanyProductWritten` | Firestore trigger على `company_products/{id}` | بيزوّد `company_products_meta/{slug}.version` (مفتاح كاش الكتالوج في صفحة الرفع، TAG-99). TAG-393: الكتابات اللي بتيجي مع بعض بتتجمع في زيادة واحدة (`createCatalogBumper`، كتابة في الثانية بالكتير لكل نسخة من الدالة) |
| `onEventWrittenPublicSlugs` | Firestore trigger على `events/{id}` | TAG-71: بيكتب `public_company_slugs/{slug}` للشركات اللي ليها حملة شغالة (الـ rules بتفتح كتالوجها للمندوب الـ anonymous بس). بيخرج بدري لو الحالة والـ slug ما اتغيروش |
| `onEventWrittenBranchStockAlerts` | Firestore trigger على `events/{id}` | TAG-152 (`branch_stock_alerts.js`): لما رصيد فرع يتغير وهو تحت الحد، بيكتب `branch_stock_alerts/{eventId}__{branchKey}` بـ `status: open`، وبيقفله (`resolved`) لما الرصيد يرجع فوق الحد أو الحملة تقف أو الفرع يتشال. الحد: `events.lowBranchStockThreshold` ← `system_settings/stock_alerts.lowBranchStockThreshold` ← 10. لوحة الحملات بتعرض المفتوح (`BranchStockAlertsBanner`) وفيها زرار تغيير الحد العام؛ التغيير بيبان في كل فرع مع أول حركة رصيد فيه |
| `onReceiptPhotoPending` / `sweepPendingReceiptPhotos` | Firestore trigger على `receipts_transactions/{id}/pending_photos/{photoId}` / schedule كل 30 دقيقة | TAG-221 (`receipt_photo_store.js`): نقل صورة الفاتورة اللي رفعها فشل لـ Storage |
| `cleanupReceiptInbox` | schedule كل يوم 3:30 الفجر Africa/Cairo | TAG-271 (`receipt_inbox.js`): تنضيف `receipt_inbox` وصوره بعد الحملة |
| `cleanupCustomerData` | schedule كل يوم 3:50 الفجر Africa/Cairo | TAG-366 (`customer_data_cleanup.js`): بعد 12 شهر من آخر يوم في الحملة بيشيل اسم العميل ورقمه وصور الفاتورة (ونسخها القديمة ورسايل WhatsApp بتاعتها)، والأرقام والسطور والهدايا بتفضل. **مقفول** لحد ما `privacy_cleanup/_switch` يقول `count` (عدّ بس) أو `delete`، وفتح المسح على الإنتاج بموافقة محمد. حملة شغالة أو من غير تاريخ نهاية أو أحدث من 12 شهر عمرها ما بتتلمس، وده بيتسأل تاني جوه transaction كل فاتورة. `functions/scripts/customer_data_cleanup.js`: المفتاح، و`--hold` لفاتورة عليها شكوى، و`--customer` لطلب عميل واحد برقمه: من الحملات اللي وقفت وعدّى آخر يوم فيها بس، ومعاها `receipt_inbox`، والحملة الموقوفة مؤقتًا أو من غير تاريخ نهاية بتستنى (لازم رد في 6 أيام عمل) |
| `onStockUsedWritten` | Firestore trigger على `events/{id}/stock_used/{bucket}` | TAG-218: بيستنى 5 ثواني بعد الصرف وينقل خصم كل الفروع على `allocatedPrizes` في كتابة واحدة. المفتاح والمتابعة: `functions/scripts/stock_used_status.js` (`--on`/`--off`/`--fold`). قبل الرجوع لـ functions أقدم من TAG-218: `--off`، دقيقة، `--fold`، وتأكد إن مفيش حاجة مستنية |
| `sweepWaitingStock` | schedule كل 10 دقايق | TAG-266: ينقل المستنّي في `stock_used` لكل الحملات على `allocatedPrizes` |
| `onReceiptCreatedScanCompare` | Firestore trigger على `receipts_transactions/{id}` | TAG-273: مقارنة صامتة بين حساب الموبايل وحساب السيرفر لنفس الفاتورة، لوج بس (`functions/scripts/scan_server_switch.js`) |
| `scanReceipt` | callable (1GiB، 120s) | TAG-273: قراية الفاتورة والحكم عليها على السيرفر لأبلكيشن المناديب، بمفتاح لكل حملة مقفول افتراضيًا |
| `onReceiptWrittenDailySummary` / `onEventWrittenDailySummary` / `checkDailySummaries` | Firestore triggers على `receipts_transactions/{id}` و`events/{id}` / schedule 4:30 القاهرة | TAG-263: الملخص اليومي للبوابة: تحديث مع كل فاتورة، إعادة حساب لما فروع الحملة تتغيّر، وفحص يومي بيصلّح ويقارن. ما بيكتبوش على الفاتورة ولا الحملة. أي تغيير في تعريف المبيعات أو اليوم أو الفرع أو الهدايا يتعمل في `daily_summary.js` والـ Dart والـ fixture مع بعض |
| `listCampaignBranches` | callable | TAG-71: فروع حملة «كل الفروع» من غير سلسلة للمندوب الـ anonymous (بحقول الفحص بس) |
| `repSignInDirectory` / `repAccess` | callable | TAG-270: سلاسل وفروع ليها كود شغال / دخول الأبلكيشن بالكود (`activate` بحد محاولات، و`status`) |
| `setRepBranchCode` | callable (`super_admin` بس) | TAG-270: صفحة «أكواد الفروع»، وكل طلب لشركة واحدة (`companySlug`، TAG-317) |
| `saveCampaignProductSet` | callable (staff، 1GiB، 540s) | TAG-101: يكتب منتجات القواعد الكبيرة في `events/{id}/products` كـ version جديد (`write`)، أو يمسح الـ versions اللي الحملة مش بتقراها (`prune`) |
| `resolveReceiptProductSets` | callable | TAG-101: لصفحة المندوب: أعضاء كل قاعدة من سطور الفاتورة دي بس (نفس استعلامات الصرف، ≤80 سطر، أو 320 مع `wideSetLookup`) |
| `companySpellings` | callable (أدمن بس، 512MiB) | TAG-308: كتابات أسماء الصنف (`list` / `add` / `setActive`)؛ الإضافة بترجّع الأول أسماء الحملات اللي هتتأثر وبتكتب مع `confirm` بس |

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
