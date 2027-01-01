# 08 — الفروع، الـ CI/CD، والإصدارات

## الفروع

```
feature / fix branch  ──PR──►  dev  ──release PR──►  main  ──►  نشر الإنتاج
                         │              │
                 معاينة pr-<N>     معاينة قناة dev
```

* كل شغل جديد يبدأ من `dev` في فرع باسم واضح (`fix/tag-67-...`, `feat/tag18-...`) ورقم تيكت Linear في الاسم والـ commit.
* PR على `dev` ← بعد الدمج، PR «version X.Y.Z+N» يرفع الإصدار على `dev` ← PR «Release X.Y.Z+N (TAG-..)» من `dev` لـ `main`.
* الـ commits بتبدأ برقم التيكت: `TAG-67: stop other company products counting toward brand-scoped spend rules`.

## GitHub Actions (`.github/workflows/`)

| الحدث | الـ workflow | بيعمل إيه | بينشر |
|---|---|---|---|
| PR على `dev` | `dev-preview.yml` | `checks.yml` | Hosting preview `pr-<N>` (7 أيام) |
| قفل/دمج PR على `dev` | `dev-preview-cleanup.yml` | — | يمسح `pr-<N>` من `tashil-gift-dev` (الحد 50 channel، TAG-142) |
| PR أو push على `dev` فيه تغيير أندرويد | `android-build.yml` | — | TAG-246: بناء أبلكيشن dev وفحص الصلاحيات ومنع HTTP، من غير نشر |
| push على `dev` | `dev-preview.yml` | `checks.yml` | Hosting preview قناة `dev` |
| PR أو push على `dev` | `gate.yml` (TAG-82) | `tool/ci/run_gate.sh --ci`: الـ static guards و rules/functions على الـ emulator، و Patrol web (job `patrol`) لو الـ UI أو الـ rules أو `patrol_test/` اتغيروا، حسب الملفات اللي اتغيرت. عشان يوقف الدمج، `gate` و `patrol` الاتنين يتعملوا required checks على `dev` (`patrol` بيعدّي لوحده لما التغيير مش محتاجه) | ولا حاجة |
| push على `main` | `deploy-production.yml` | `checks.yml` ثم موافقة environment `production` | `hosting,functions,firestore:rules` على `tashil-gift` |
| يدوي (rollback) | `deploy-production.yml` بـ `ref` و`allow_older_version` | `checks.yml` على الـ ref | نفس اللي فوق |

`checks.yml`: فحص الإصدار، `flutter analyze` (أخطاء أو warnings زيادة عن الـ baseline بتوقّف)، اختبارات Flutter (blocking + known-failing non-blocking)، `npm ci && npm test` للـ functions، `flutter build web --release`، ورفع الـ build كـ artifact عشان النشر يشيل نفس اللي اتختبر.

**مهم:** المعاينات (`pr-N` و `dev`) بتستخدم Firestore و Auth و Storage و Functions بتوع **الإنتاج**. مش بتنشر functions ولا rules. الـ indexes مش بتتنشر أوتوماتيك أبدًا، ومفيش `--force`.

## رفع الإصدار

الإصدار لازم يبقى متطابق في 3 أماكن (و`tool/ci/check_version.py` بيتأكد):

1. `lib/core/constants/app_version_config.dart`: `patch`, `buildNumber`, `releaseDate`.
2. `pubspec.yaml`: `version: 2.0.<patch>+<build>`.
3. `web/version.json`: `version`, `build_number`, `build_date`.

مع كل نشر: `patch + 1` و `buildNumber + 1`. الإنتاج بيرفض إصدار مش أحدث من `https://tashil-gift.web.app/version.json` إلا في الـ rollback. الـ CI عمره ما بيرفع الإصدار بنفسه.

الحالي: **2.0.201+261** (2026-12-06).

## Rollback

GitHub → Actions → `deploy-production` → Run workflow → `ref` = SHA أو tag قديم، و`allow_older_version = true`. أو من Firebase console → Hosting → Release history (ده بيرجّع الـ hosting بس).

## صلاحيات IAM للنشر (TAG-103)

نشر الإنتاج 2.0.196+256 (run 46541995884) وقف 3 مرات لأن `onCompanyProductWritten` ([`functions/index.js:152`](../functions/index.js#L152)) أول function بـ Firestore trigger (Eventarc في `me-central1`)، والصلاحيات دي ما كانتش على `tashil-gift` (كانت موجودة على dev). أي مشروع جديد أو أول trigger جديد (Firestore/Pub/Sub/Storage) يتراجع على القايمة دي **قبل** النشر.

**حساب النشر** `github-deployer` (المفتاح في `FIREBASE_SERVICE_ACCOUNT_TASHIL_GIFT` / `_DEV`):

* Artifact Registry Writer، Cloud Build Editor، Cloud Functions Admin، Cloud Run Admin، Cloud Scheduler Admin، Firebase Extensions Viewer، Firebase Hosting Admin، Firebase Rules Admin، Secret Manager Viewer، Service Account User (TAG-16؛ + Cloud Datastore Index Admin على dev لأنه بينشر indexes).
* **`roles/datastore.viewer`**: الـ CLI بيقرا `databases/(default)` (مكان الداتابيز) للـ Firestore triggers وللـ rules. من غيرها: `403` على `firestore.googleapis.com/.../databases/(default)` ومفيش حاجة بتتنشر.

**حسابات Google اللي الـ trigger بيشتغل بيها** (`PROJECT_NUMBER` من `gcloud projects describe <project> --format='value(projectNumber)'`):

| الحساب | الـ role | ليه |
|---|---|---|
| Pub/Sub service agent `service-PROJECT_NUMBER@gcp-sa-pubsub.iam.gserviceaccount.com` | `roles/iam.serviceAccountTokenCreator` | يعمل tokens لتوصيل أحداث Eventarc |
| Compute default `PROJECT_NUMBER-compute@developer.gserviceaccount.com` | `roles/run.invoker` و`roles/eventarc.eventReceiver` | يستقبل الحدث ويشغّل الـ function (gen2 على Cloud Run) |

الأوامر (صاحب المشروع بيشغّلها من IAM أو gcloud؛ `--project tashil-gift` للإنتاج و`tashil-gift-dev` للـ dev بس، وما يتشغّلوش من الـ CI):

```bash
P=tashil-gift            # أو tashil-gift-dev
N=$(gcloud projects describe "$P" --format='value(projectNumber)')
gcloud projects add-iam-policy-binding "$P" --member="serviceAccount:github-deployer@$P.iam.gserviceaccount.com" --role=roles/datastore.viewer
gcloud projects add-iam-policy-binding "$P" --member="serviceAccount:service-$N@gcp-sa-pubsub.iam.gserviceaccount.com" --role=roles/iam.serviceAccountTokenCreator
gcloud projects add-iam-policy-binding "$P" --member="serviceAccount:$N-compute@developer.gserviceaccount.com" --role=roles/run.invoker
gcloud projects add-iam-policy-binding "$P" --member="serviceAccount:$N-compute@developer.gserviceaccount.com" --role=roles/eventarc.eventReceiver
```

**Eventarc محتاج وقت:** أول Firestore trigger بيعمل Eventarc service agent (`service-PROJECT_NUMBER@gcp-sa-eventarc.iam.gserviceaccount.com`)، وصلاحياته (ونفس الكلام لأي role لسه متضاف) بتاخد دقايق لحد ما تتنشر في IAM. في الفترة دي النشر بيفشل بـ "Permission denied while using the Eventarc Service Agent" (ده اللي حصل في المحاولة 3). الحل: استنى 5–10 دقايق وأعد تشغيل نفس الـ run (Re-run jobs)، من غير `--force` ولا تغيير `--only`.

**في الـ workflow** (`deploy-production.yml`):

* خطوة **Preflight** قبل `firebase deploy` (`tool/ci/firestore_deploy_preflight.py`): GET واحد بس على `databases/(default)` بنفس مفتاح النشر (من غير أي كتابة). لو الحساب مالوش `datastore.viewer` بتوقف قبل أي نشر، والرسالة فيها الأمر المطلوب. مش بتقدر تتأكد من صلاحيات Pub/Sub ولا compute SA (حساب النشر عمدًا مالوش قراية IAM)، فدول checklist يدوي فوق.
* الـ Hosting بيتعمله release في آخر `firebase deploy` بعد ما الـ functions والـ rules ينجحوا، فـ function فاشلة ما بتنزّلش واجهة جديدة. لكن ممكن الـ rules وجزء من الـ functions يكونوا اتنشروا والموقع لسه على الواجهة القديمة (backend جديد على UI قديم)؛ خطوة «Failure summary» بتكتب التحذير ده في الـ summary لما أي خطوة تفشل.

## بعد أي نشر

اذكر في الرد:

* الإصدار: مثلًا `v2.0.191 (Build #251)`
* Firebase console: https://console.firebase.google.com/project/tashil-gift/overview
* التطبيق: https://tashil-gift.web.app

## Monitoring (TAG-74)

`tool/monitoring/setup_alerts.sh <project> <email>` sets up three log-based metrics and sends an e-mail alert when one goes over its hourly threshold:

| Metric | What it counts | Alert |
|---|---|---|
| `tashil_claim_failures` | Claims `decrementCampaignPrize` refused or failed (`recordClaimFailure`) | > 20 in an hour |
| `tashil_receipt_save_failures` | Failed receipt saves reported by the rep app (`logReceiptSaveFailure`) | > 10 in an hour |
| `tashil_gemini_errors` | `geminiGenerate` or `scanReceipt` network or upstream errors | > 30 in an hour |

- Run it on dev first. Add `--dry-run` to print the commands without running them.
- Running it on production needs Mohamed's approval. It only adds metrics and alerts, and changes no data.
- `functions/test/tag74_monitoring_filters.test.js` fails when a log line changes shape without the script being updated.

## Linear

* الحالات المستخدمة: Backlog → Todo → In Progress → In Review (PR) → Done (on prod) / Canceled.
* تيكتات الإصدار بعنوان `2.0.xxx — ...` وبتتقفل «Done (on prod)» بعد النشر.
* labels: `area:campaigns`, `area:claims`, `area:rules`, `area:functions`, `area:admin`, `area:ci`, `area:hosting`, `area:dev-env`، و`risk:low/medium/high`، والنوع `Bug`/`Feature`/`Improvement`/`Tech debt`/`Security`/`Infra/CI`/`Wording`.

## الخطة الجاية (مشروع Dev Environment `P-TAG-16`)

* ~~المعاينات وقناة `dev` تتحوّل لمشروع `tashil-gift-dev`~~: اتعملت (TAG-23)، والمعاينة القديمة على `tashil-gift` اتشالت (TAG-27).
* required reviewer على environment `production` (TAG-20) و branch protection على `main` (TAG-21).

## ملاحظة IAM والـ preflight (من القسم 10)

* **صلاحيات IAM للنشر (TAG-103):** أول Firestore trigger (`onCompanyProductWritten`) احتاج `roles/datastore.viewer` لحساب النشر و roles لـ Pub/Sub service agent وcompute default SA، وEventarc محتاج دقايق بعد الإضافة. القايمة والأوامر في `docs/08-ci-cd-and-release.md` («صلاحيات IAM للنشر»)؛ راجعها قبل أي مشروع جديد أو trigger جديد. `deploy-production.yml` فيه preflight (`tool/ci/firestore_deploy_preflight.py`، قراية بس) بيوقف قبل النشر لو حساب النشر مش قادر يقرا `databases/(default)`، ولو النشر فشل الـ summary بيحذّر إن الـ rules والـ functions ممكن تكون اتنشرت جزئيًا.
