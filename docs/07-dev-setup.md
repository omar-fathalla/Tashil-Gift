# 07 — تجهيز بيئة التطوير والتشغيل

## المتطلبات

| الأداة | الإصدار | منين |
|---|---|---|
| Flutter | **3.44.5** (stable) | `.fvmrc`. يا [FVM](https://fvm.app) (`fvm install && fvm use`)، يا Flutter 3.44.5 أول حاجة في الـ PATH (الماك: شوف «تشغيل محلي على الماك» تحت). الأوامر هنا مكتوبة `flutter` عادي |
| Dart SDK | `^3.11.0` | مع Flutter |
| Python | **3.10+** (أداة 3 في البوابة) | `tool/ci/test_gate_tools.py` فيه `str \| None` |
| Node.js | **22** | `functions/package.json` (`engines`) |
| Firebase CLI | `firebase-tools` 15.x (الـ CI بيستخدم 15.37.0) | `npx -y firebase-tools@15.37.0` |
| Java | 21+ | للـ Firestore emulator |
| Chrome | أي إصدار حديث | التشغيل على الويب |

## أول مرة

```bash
git clone https://github.com/omar-fathalla/Tashil-Gift.git
cd Tashil-Gift
git checkout dev                 # الشغل كله بيبدأ من dev
flutter pub get                  # أو fvm flutter pub get
(cd functions && npm ci)
(cd rules-tests && npm ci)       # لو هتشغّل اختبارات الـ rules
```

## التشغيل

> **تحذير:** التشغيل العادي (`flutter run`) بيتوصّل بمشروع الإنتاج `tashil-gift` مباشرة (Firestore و Functions و Storage حقيقيين). اشتغل على الـ emulators أو على بيئة `tashil-gift-dev` (`--dart-define=APP_ENV=dev`، شوف [DEV_ENVIRONMENT.md](DEV_ENVIRONMENT.md))، وما تعملش حملات تجربة على الإنتاج. خطوات التيست لكل إصدار: [templates/test-steps.md](templates/test-steps.md) (TAG-26).

### على الـ emulators (الأأمن)

```bash
# 1) شغّل الـ emulators بمشروع demo (الإنتاج بيرفض أي project id يبدأ بـ demo-)
npx -y firebase-tools@15.37.0 emulators:start --project demo-tashil-branch --only auth,firestore

# 2) بيانات تجربة (fixture فروع ومخزون)
node tool/seed_branch_identity_emulator.mjs

# 3) التطبيق موجّه للـ emulators
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357 \
  --dart-define=FIREBASE_EMULATOR=true
```

التفاصيل والحسابات في `tool/BRANCH_IDENTITY_FIXTURE.md`. الـ emulator host ممكن يتغيّر بـ `--dart-define=FIREBASE_EMULATOR_HOST=...`.

### على الإنتاج (قراية/معاينة بس)

```bash
flutter run -d chrome --web-port 8080
```

فيه launch configs جاهزة في `.vscode/launch.json` (Chrome، web-server على 8080، auto device).

### بعد ما بيئة dev تتدمج (فرع `feat/dev-environment`)

الفرع ده بيضيف `APP_ENV` (`lib/core/config/app_env.dart`)، `firebase_options_dev.dart`، `functions/.env.tashil-gift-dev`، alias `dev` في `.firebaserc`، `tool/seed_dev.js` ببيانات وهمية، وفواتير نموذجية في `tool/dev_fixtures/receipts/`. الخطوات الكاملة هتبقى في `docs/DEV_ENVIRONMENT.md`. لما يتدمج، حدّث القسم ده.

## الاختبارات

### البوابة (TAG-82)

`bash tool/ci/run_gate.sh` بيشوف الملفات اللي اتغيرت عن `origin/dev` ويشغّل الأدوات اللي ليها علاقة بيها بس (الجدول في `tool/ci/gate_buckets.py` و `.claude/skills/test/SKILL.md`). `--all` للفول تيست، `--only <tool>` لأداة واحدة، `--dry-run` للخطة. النتيجة في `build/gate/SUMMARY.md`. أداة 4 محتاجة Java 21، وكل الـ emulators على `demo-*` (شوف ملاحظة ملف الـ ADC تحت في تشغيل الماك).

| الأمر | بيختبر إيه | الحالة المعروفة |
|---|---|---|
| `flutter analyze` | الـ lints | baseline: 14 info، 1 warning، 0 error (`tool/ci/analyze_baseline.txt`) |
| `bash tool/ci/flutter_test.sh blocking` | 196 ملف اختبار Flutter ماعدا القائمة المعروفة | 1061 نجح |
| `bash tool/ci/flutter_test.sh known` | 7 ملفات فاشلة معروفة (`tool/ci/known_failing_tests.txt`) | 14 فشل، مش بيوقّف الـ CI |
| `flutter test test/<file>_test.dart` | ملف واحد | — |
| `(cd functions && npm test)` | 29 ملف unit للـ functions | 300 نجح، 0 فشل (2026-11-26) |
| `(cd functions && npm run test:emulator)` | functions على الـ emulators | — |
| `(cd rules-tests && npm test)` | firestore.rules و storage.rules | — |
| `python3 tool/ci/check_version.py` | تطابق الإصدار في الـ 3 ملفات | — |
| `python3 tool/ci/static_guards.py` | `--project` في أوامر firebase، اسم prod في السكربتات، الأسرار | 0 finding (الاستثناءات في `tool/ci/guards_allowlist.txt`) |
| `python3 -m unittest discover -s tool/ci -p 'test_*.py'` | اختبارات البوابة نفسها | 21 نجح |

القاعدة: لو اختبار فشل، أعِد تشغيل الملف ده بس لحد ما يتصلّح، مش الـ suite كلها.

### تشغيل محلي على الماك (TAG-114)

الماك مفيهوش `fvm`، والنسخ الافتراضية في الـ PATH غير اللي الـ CI بيستخدمها (Flutter 3.41.2 من brew، و`python3` = 3.9 بتاع Xcode، وnode 26). الحل سطر PATH واحد في أول كل terminal، من غير ما نثبّت أو نغيّر أي أداة:

```bash
export PATH="$HOME/toolchains/flutter-3.44.5/bin:/opt/homebrew/opt/node@22/bin:/opt/homebrew/opt/python@3.12/libexec/bin:$HOME/.pub-cache/bin:$HOME/.maestro/bin:$HOME/.maestro/chromedriver:$PATH"
```

* `python@3.12/libexec/bin` فيه `python3` من غير رقم (فولدر `python@3.12/bin` فيه `python3.12` بس، و`run_gate.sh` بينادي `python3` بالاسم، فلو حطيته هيفضل 3.9 والطبقة 3 تفشل).
* `~/.pub-cache/bin` فيه `patrol` (4.10.0)، و`~/.maestro/bin` فيه `maestro` (2.13.0)، و`~/.maestro/chromedriver` فيه `chromedriver` (لازم يبقى نفس نسخة Chrome).
* Java 21 من `JAVA_HOME` في `~/.zshrc` (JBR 21 بتاع Android Studio).

**اتأكد قبل ما تشغّل:**

```bash
python3 --version   # Python 3.12.x
flutter --version   # Flutter 3.44.5
node -v             # v22.x
```

| الطبقة | الأمر | بيحتاج إيه |
|---|---|---|
| 1 analyze | `bash tool/ci/run_gate.sh --only analyze` | Flutter 3.44.5 |
| 2 flutter test | `bash tool/ci/run_gate.sh --only flutter_test` | Flutter 3.44.5 |
| 3 static guards | `bash tool/ci/run_gate.sh --only guards` | Python 3.10+ باسم `python3` |
| 4 rules + functions | `bash tool/ci/run_gate.sh --only rules,functions` | Node 22، Java 21، الـ Firestore emulator على port 8080. محليًا (من غير `--ci`) بيشغّل `npm test` بتاع الـ functions الأول وبعده الـ emulator |
| 5 Maestro web | `bash tool/ci/run_gate.sh --only maestro` | Maestro 2.13.0 + ChromeDriver بنفس نسخة Chrome، Java 21 (الـ emulators)، port 7360، وبيعمل `flutter build web` في كل تشغيل (بياخد وقت) |
| 6 Patrol web | `bash tool/ci/run_gate.sh --only patrol` | patrol_cli 4.10.0 + Chrome، Java 21 (الـ emulators)، port 7358، وبيعمل build في كل تشغيل |
| الفول | `bash tool/ci/run_gate.sh --all` | كل اللي فوق |

* الخطة من غير تشغيل: `bash tool/ci/run_gate.sh --all --dry-run`. النتيجة في `build/gate/SUMMARY.md`.
* الطبقات 5 و6 بيرفضوا يشتغلوا لو `functions/.secret.local` أو `functions/.env.local` موجودين (`tool/ci/e2e_safety.sh`). ده مقصود، مش فشل في الكود.
* كل الـ emulators على `demo-*`، ومفيش طبقة بتكتب على `tashil-gift-dev` أو الإنتاج. **على الماك (ملف الـ ADC):** السكربتات بتعمل unset لمتغيرات الـ credentials بس (`GOOGLE_APPLICATION_CREDENTIALS` و`GOOGLE_CLOUD_PROJECT` و`GCLOUD_PROJECT` و`FIREBASE_TOKEN`، `tool/ci/run_gate.sh:77`)، مش لملف الـ ADC. الـ functions (`firebase-admin` ← `google-auth-library`) بتقرا `~/.config/gcloud/application_default_credentials.json` مباشرة من `$HOME`، و`CLOUDSDK_CONFIG` مش بيأثر عليها. علشان الملف مايبقاش متاح أثناء الطبقات 4 و5 و6: انقله مؤقتًا قبلها `mv ~/.config/gcloud/application_default_credentials.json{,.bak}` ورجّعه بعدها `mv ~/.config/gcloud/application_default_credentials.json{.bak,}`. التأكيد: `ls ~/.config/gcloud/application_default_credentials.json` يفشل أثناء التشغيل. اختفاء رسالة «Application Default Credentials detected» من اللوج لوحده مش دليل. شيل الملف نهائيًا (`gcloud auth application-default revoke`) قرار محمد.
* **الـ sandbox (اتجرّب 7/12):** `run_gate.sh` بيكتب اللوج بـ `> >(tee ...)`، والـ sandbox بيمنع `/dev/fd`، فكل الطبقات بتفشل فورًا (0s، `FAIL (1)`) جواه. وكمان الطبقات 4 و5 و6 محتاجة ports محلية (`127.0.0.1`: 8080 و9099 و7358 و7360). شغّل البوابة برّه الـ sandbox لحد ما محمد يقرر غير كده، وما تعتبرش «not set up here» أو فشل الـ sandbox نجاح.
* لو الطبقة 5 أو 6 قالت «port taken» على 8080، فيه Firestore emulator قديم لسه شغال: `lsof -nP -iTCP:8080 -sTCP:LISTEN` وبعدين `kill <PID>` لو طلع `cloud-firestore-emulator`.

## Build

```bash
flutter build web --release          # الناتج في build/web (ده اللي Hosting بينشره)
```

## ممنوعات (من AGENTS.md و Linear)

* ممنوع `git push` أو `firebase deploy` من غير طلب صريح من محمد.
* ممنوع `firebase deploy` من جهاز محلي ومن غير `--force`؛ النشر عن طريق GitHub Actions بس.
* ممنوع نسخ بيانات عملاء حقيقية لأي بيئة تجربة.
* ممنوع الكتابة على Firestore الإنتاج من غير موافقة.

## أسرار وإعدادات

* العميل: `lib/firebase_options.dart` (web config عام، مش سر).
* السيرفر: `GEMINI_API_KEY`, `WAHA_API_KEY`, `WAHA_WEBHOOK_SECRET`, `REP_CODE_SECRET` في Secret Manager (`firebase functions:secrets:set NAME`).
* `WAHA_BACKEND_URL` (افتراضي `https://waha.sw-point.com`).
* GitHub secret: `FIREBASE_SERVICE_ACCOUNT_TASHIL_GIFT` (النشر).
