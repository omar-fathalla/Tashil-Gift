# المرحلة 1ب: رصيد الحملة في `events/{id}/stock/current` (مسار الفلوس)

> تيكت فرعية مقترحة تحت TAG-99. مرتبطة بـ TAG-38 (`stockRev`). **خطة بس:** مفيش كود ولا rules ولا هجرة في الـ PR ده.
>
> **شرط قبل التنفيذ:** TAG-100 (PR #121، لسه مفتوح) تتدمج في `dev` الأول. هي بتعدّل `deleteGiftCascade` و`cleanupOrphanedPrizesForCompany` نفسهم (C5 وC6 تحت). الجرد والأسطر هنا على `1633e90`، فلازم يتعادوا على `dev` بعد دمج TAG-100 قبل ما 1ب تبدأ.

## السبب

* كل صرف بيكتب `allocatedPrizes` على مستند الحملة نفسه ([security_functions.js#L1079](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L1079)). فأي شاشة فاتحة stream على `events` بتنزّل المستند كله تاني مع كل هدية (يونيليفر قريب من 1 ميجا حسب قياس TAG-99). وكمان المستند بقى hot document.
* الصرف من الـ shared pool بيعمل query على كل الحملات الفعالة لنفس الشركة، وبيقرا مستنداتها كاملة ([#L998](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L998)–[#L1016](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L1016))، وبيكتب `allocatedPrizes` بتاعتهم ([#L1082](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L1082)).
* اقتراح TAG-99 الأصلي (مستند لكل فرع) كان هيغيّر منطق اختيار الصف: `branchIdFromStoreCode` ([#L1020](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L1020)) و`trimDecrementsToLimit` ([#L983](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L983)) و`resolvePrizeIndexForDecrement`/`resolveLadderStockRow` و`findSharedPoolRow`. كلهم بيشتغلوا على **كل** الصفوف مرة واحدة، ومنهم صفوف عامة من غير فرع. فالتقسيم ده اتأجل لحد ما الـ contention يتقاس.
* الجرد تحت لقى 5 كتّاب على السيرفر و9 في العميل، مش بس الصرف و`updateBranchAllocations`. **7 من كتّاب العميل بيعملوا read-modify-write من غير transaction**، فممكن يكتبوا نسخة قديمة فوق صرف حصل في النص. مثلًا `resolvePrizeImagesForEvent` بيتنادى من شاشات الألعاب ([company_gifts_service.dart#L1153](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1153)). المجهول بيترفض في الـ rules، لكن لو أدمن فتح اللعبة بيكتب الـ array القديمة. ده خطر موجود النهارده، والمرحلة دي بتقفله لأن الكتابة كلها هتبقى على السيرفر.

## الطريقة

### شكل البيانات

* **`events/{eventId}/stock/current`** (مستند واحد):
  * `allocatedPrizes`: **نفس الـ array بالظبط** (نفس الصفوف بنفس الترتيب ونفس الحقول، ومعاها الصفوف العامة من غير `branchId`).
  * `stockRev`: الرقم الوحيد المعتمد بعد التحويل.
  * `eventId`، `companySlug` (للـ rules والقراية)، `schemaVersion: 1`، `migratedAt`، `migratedFromStockRev`.
* **على مستند الحملة:** `stockStore: "current"`. **ده الحقل الوحيد اللي بيحدد مكان الرصيد.** السيرفر بس (Admin SDK) اللي بيكتبه، في نفس الـ transaction اللي بتعمل `stock/current`.
* بعد التحويل `allocatedPrizes` و`stockRev` على مستند الحملة بيتجمّدوا (snapshot وقت التحويل) لحد ما النسخ القديمة تتحدث. **محدش بيكتب فيهم**، ومحدش في الكود الجديد بيقراهم لو `stockStore == "current"`.

### مين المرجع (مفيش مكانين)

| `stockStore` على الحملة | `stock/current` | المرجع | التصرف |
|---|---|---|---|
| مش موجود | مش موجود | `events/{id}.allocatedPrizes` + `events/{id}.stockRev` | زي النهارده |
| مش موجود | موجود | `events/{id}` (القديم) | `stock/current` بيتجاهل، وسكربت التحقق بيبلّغ عنه (تحويل ناقص) |
| `"current"` | موجود | `stock/current` | القراية والكتابة منه بس |
| `"current"` | مش موجود | — | **fail closed:** الصرف بيترفض بـ `failed-precondition` و`reason: "campaign_stock_unavailable"`، زي `CampaignContentUnavailable` ([security_functions.js#L912](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L912)). عمره ما بيرجع للحقل القديم |

ده **عكس** قاعدة المحتوى في `campaign_content.js` («لو المفتاح موجود على مستند الحملة هو اللي بيكسب»، [campaign_content.js#L6](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_content.js#L6)). هناك ده كان آمن لأن المحتوى مش بيتغير مع كل صرف. هنا لو الحقل القديم كسب، نسخة قديمة ممكن ترجّع رصيد اتصرف. فاللي بناخده من TAG-62: **القراية من المكانين على السيرفر الأول** و**fail closed** لو المحتوى ناقص. أما الأولوية فبيحددها الفلاج.

### الصرف (`applyCampaignPrizeClaim`)

* نفس الـ transaction ونفس الترتيب: يقرا الحملة ([#L854](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L854)) والفاتورة، وبعدين `tx.get(stock/current)` لو `stockStore == "current"`، وكل القرايات قبل أي كتابة.
* `prizes` بتيجي من المرجع بتاع الجدول اللي فوق. والباقي كله زي ما هو: `trimDecrementsToLimit(decrements, allowed, prizes)` و`branchIdFromStoreCode(prizes, …)` و`resolvePrizeIndexForDecrement`/`resolveLadderStockRow` على **كل** الصفوف. والصفوف العامة بتتعامل زي النهارده.
* الكتابة: `tx.update(stockRef, { allocatedPrizes: prizes })`. **الصرف ما بيزوّدش `stockRev`**، زي النهارده ([campaign_edit_save.js#L11](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_edit_save.js#L11): «claims do not»)، عشان حفظ التعديل يدمج الصرف من غير ما يترفض.
* **الـ shared pool:** نفس الـ query (`companySlug` + `isActive == true`)، لكن مع `.select("balanceMode", "stockStore", "allocatedPrizes")` (Admin SDK بيدعم الـ projection في الـ transaction، **لازم يتأكد على الـ emulator**) عشان القواعد والمحتوى ما يتنزلوش. بعدها:
  * الحملة اللي متحوّلة: `tx.getAll(...stockRefs)` وتتكتب في `stock/current` بتاعها.
  * الحملة اللي لسه ما اتحولتش: الصفوف من `allocatedPrizes` اللي في الـ projection، وتتكتب على مستندها زي النهارده.
  * **حملة في الـ pool `stockStore: "current"` ومفيش `stock/current` بتاعها:** نفس الـ fail closed. الصرف كله بيترفض بـ `campaign_stock_unavailable` (ومعاه `eventId` الحملة الناقصة في التفاصيل)، و**عمره ما بيقرا `allocatedPrizes` المتجمّدة على مستندها**. اخترنا الرفض بدل إننا نشيل الحملة من الـ pool بصمت، لأن شيلها بيغيّر الصف اللي `findSharedPoolRow` بيختاره من غير ما حد يعرف.
  * `findSharedPoolRow` و`sharedPoolEnabled` ([#L417](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L417)) من غير تغيير. ومستند واحد بس بيتكتب لكل حملة.
* **الصرف من الواتساب** بيعدّي على نفس `applyCampaignPrizeClaim` ([waha_webhook.js#L589](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/waha_webhook.js#L589))، فبيتنقل معاه تلقائي. والاختبار لازم يغطيه.

### الكتابة بالجملة والتسوية (`updateBranchAllocations`)

**السلوك النهارده بالظبط (من الكود، مش من الوصف القديم):**

| | `bulk` ([branch_allocations.js#L254](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L254)) | `settlement` ([branch_allocations.js#L296](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L296)) |
|---|---|---|
| بيكتب | الـ array اللي العميل حسبها كلها (`cleanPrizes`) | الـ array اللي العميل حسبها كلها، على طول ([branch_allocations.js#L328](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L328)) |
| `assertConsumedKept` | أيوه ([branch_allocations.js#L282](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L282))، على الصفوف اللي اتغيّرت بس، و`loadHandedOut` قبل الـ transaction | **لأ.** مفيش أي فحص على الصفوف |
| مقارنة `stockRev` | لأ (بيزوّده بس) | لأ (بيزوّده بس) |
| صرف حصل بين قراية الشاشة والإرسال | الصف بيتقارن بنسخة الـ transaction، فالصرف بيخلّيه «اتغيّر» ويتفحص. بيترفض لو `allocated - remaining` الجديدة أقل من `min(stored, real)` ([#L170](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L170)). `real` جاي من `loadHandedOut` **قبل** الـ transaction، فصرف فاتورته لسه ما اتحسبتش في `loadHandedOut` ممكن يتمسح | **بيتمسح دايمًا**: `remainingQuantity` بترجع للرقم اللي الشاشة حسبته، والقطعة المصروفة بترجع للرصيد |
| الصفوف العامة (من غير `branchName`) | **مش محمية**: `assertConsumedKept` بتسيبها في القديم ([branch_allocations.js#L150](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L150)) والجديد ([branch_allocations.js#L155](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L155))، فالعميل يقدر يرجّع رصيدها | مش محمية (مفيش فحص أصلًا) |

**القرار في 1ب: الاختيار (أ) من المراجعة.** 1ب بتنقل `bulk` و`settlement` لـ `stock/current` **بنفس السلوك ده بالظبط**، من غير ما تضيف أو تشيل أي فحص:

* `bulk`: نفس الـ payload، و`assertConsumedKept` على صفوف المرجع (`stock/current` لو متحوّلة) بنفس الشروط، والكتابة في المرجع + `stockRev: increment(1)`. و`branchNames` يفضل على مستند الحملة.
* `settlement`: نفس الكتابة المباشرة للـ array في المرجع + `increment(1)`، من غير `assertConsumedKept` ومن غير مقارنة `stockRev`. و`lastSettlementId`/`lastSettledAt` يفضلوا على مستند الحملة (مش رصيد)، في نفس الـ transaction.
* `syncAvailable` ([branch_allocations.js#L228](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L228)): يقرا الصفوف من المرجع لكل حملة.
* **ممنوع على المنفّذ** يضيف `assertConsumedKept` على `settlement` أو يحمي الصفوف العامة جوه 1ب. ده تغيير في مسار الفلوس، وتست 4 تحت بيثبّت السلوك الحالي عشان أي تغيير يبان.

### مخاطر موجودة النهارده، بتتنقل زي ما هي (scope لوحده)

دول **مش** بيتصلحوا في 1ب. محتاجين تيكت لوحدها وموافقة Mohamed (ما اتعملتش تيكت في الشغل ده):

1. **التسوية بتكتب فوق صرف حصل في النص:** `recordWeekendSettlement` بيقرا المستند ([company_gifts_service.dart#L1956](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1956)–[company_gifts_service.dart#L1962](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1962))، وبيحسب الرصيد الجديد على العميل، وبعدين السيرفر بيكتبه من غير فحص. أي صرف في الفترة دي بيتمسح، والقطعة المصروفة بترجع للرصيد.
2. **الصفوف العامة مش محمية** في `bulk` ولا `settlement`.
3. **`bulk` من غير مقارنة `stockRev`:** الحماية بعدد المصروف من الفواتير بس (`min(stored, real)`)، و`real` بيتقري قبل الـ transaction. فصرف فاتورته لسه ما اتحسبتش ممكن يتمسح.

الاقتراح للتيكت دي (مش قرار): `settlement` تبعت `openedStockRev` وتاخد `STOCK_MOVED` زي حفظ التعديل، و`assertConsumedKept` تغطي الصفوف العامة بمفتاح `giftId` من غير فرع، وتست لكل حالة.

### حفظ التعديل (`saveCampaignEdit`، TAG-38)

* [campaign_edit_save.js#L319](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_edit_save.js#L319): `currentRaw` من المرجع، والمقارنة `openedStockRev` مع `stockRev` بتاع المرجع.
* الكتابة ([#L332](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_edit_save.js#L332)): الحقول التانية على مستند الحملة، والرصيد في `stock/current` + `increment(1)`، في **نفس الـ transaction**.
* **وقت التحويل:** `stock/current.stockRev = events.stockRev + 1`. أي صفحة تعديل اتفتحت قبل التحويل وغيّرت الرصيد بتاخد `STOCK_MOVED` ولازم تفتح تاني. ولو التعديل في حقول تانية بس، بيعدّي (`prizes == null` ومفيش مقارنة)، زي النهارده.

### نسخة أدمن قديمة بتبعت `allocatedPrizes` (القرار)

| الطريق | القرار | ليه |
|---|---|---|
| callable (`saveCampaignEdit`، `updateBranchAllocations`) | **adapter على السيرفر**: نفس الـ payload بيتكتب في المرجع بس (`stock/current` لو متحوّلة) | الـ callable جوه السيرفر، وبيعمل الدمج و`stockRev` في transaction واحدة |
| كتابة مباشرة على `events/{id}` من العميل (الأدمن مسموحله النهارده: [firestore.rules#L117](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/firestore.rules#L117)) | **رفض في الـ rules**: لو `resource.data.get('stockStore','') == 'current'` و`affectedKeys().hasAny(['allocatedPrizes','stockRev','stockStore'])` يبقى ممنوع | مفيش طريقة نحوّلها بأمان (كتابة كاملة من غير transaction). الرفض بيبان للأدمن كخطأ صلاحية بدل ما يكتب رصيد قديم |

* `stockStore` نفسه ممنوع من أي عميل، في الإنشاء والتعديل.
* **مفيش كتابة في المكانين أبدًا:** مفيش كود بيكتب الحقل القديم «للتوافق» بعد التحويل.

### كتّاب العميل اللي لازم يتنقلوا

الحملات المتحوّلة مفيش عميل يكتب رصيدها (`stock/current` بالـ Admin SDK بس). فكل كاتب من دول يا إما يتحول لـ action جديد في `updateBranchAllocations` (اقتراح: `rows_patch` بيعدّل صفوف محددة جوه transaction مع `assertConsumedKept`)، يا إما يتشال.

**`rows_patch` ذرّي:** C3 وC4 وC5 النهارده بيكتبوا الصفوف و`promotionalRules` في update واحد. بعد 1ب الـ rules بترفض أي update فيه `allocatedPrizes` على حملة متحوّلة، فلو الكاتب فضل يبعت القواعد مباشرة والصفوف في `rows_patch`، هيبقى فيه كتابتين ممكن واحدة تنجح والتانية لأ. القرار: **`rows_patch` بيستقبل تعديل الصفوف وتعديل `linkedGifts` في القواعد مع بعض**، والسيرفر بيكتب `stock/current` و`promotionalRules` على مستند الحملة في transaction واحدة. والعميل ما بيكتبش القواعد لوحده للحملات المتحوّلة في المسارات دي. وللحملات اللي لسه ما اتحولتش، نفس الـ action بيكتب المستند زي النهارده (update واحد).

| الكاتب | النهارده | بعد 1ب |
|---|---|---|
| `updateBranchPrizeAllocation` | batch مباشر + `stockRev` | `rows_patch` |
| `updateGiftDetails` (cascade، [company_gifts_service.dart#L1009](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1009)) | RMW على كل حملات الشركة، و**update واحد** فيه `allocatedPrizes` و`promotionalRules` (الـ `linkedGifts`) و`stockRev` | `rows_patch` لكل حملة، و**`rows_patch` نفسه بيعدّل `linkedGifts` في القواعد** في نفس الـ transaction (الاسم والصورة بس). مفيش كتابتين منفصلتين من العميل |
| `resolvePrizeImagesForEvent` ([company_gifts_service.dart#L1153](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1153)–[company_gifts_service.dart#L1157](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1157)) | RMW من شاشات الألعاب، بيكتب `allocatedPrizes` و`promotionalRules` و`stockRev` عشان صورة | **الـ backfill يتشال خالص** (مش بس من الرصيد): الصورة تتحل وقت العرض في الذاكرة، ومفيش أي كتابة على `events` من الدالة دي، لا الصفوف ولا القواعد |
| `deleteGiftCascade` ([company_gifts_service.dart#L1283](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1283)) | RMW بيشيل صفوف وبيعدّل `promotionalRules` في نفس الـ update | `rows_patch` (حذف) مع `assertConsumedKept`، **وتعديل القواعد في نفس الـ transaction**. المنطق هو اللي TAG-100 هتسيبه (بعد الدمج) |
| `cleanupOrphanedPrizesForCompany` | RMW | `rows_patch` |
| `_decrementCampaignPrizeLocal` (fallback للموظفين لو الـ callable مش متاح) | RMW من غير `stockRev` | **ممنوع** للحملات المتحوّلة (الخطأ يبان) |
| `replenishCampaignPrize` (إرجاع من سجل الفواتير) | RMW من غير `stockRev` | action `replenish` على السيرفر |
| `CampaignContentRepository.createWithContent` (إنشاء) | batch بالـ array على المستند | **قرار مطلوب من Mohamed:** (أ) الإنشاء يفضل بالشكل القديم، والسيرفر يحوّل الحملة بنفس روتين الهجرة، أو (ب) callable للإنشاء. الاقتراح (أ) في 1ب و(ب) بعدين |
| `CampaignEditSave.saveInClientTransaction` | مرجع للاختبارات بس | يفضل للاختبارات، ويتشال من أي مسار إنتاج |

### حذف الحملة

`create_event_screen.dart` بيمسح مستند الحملة بس ([#L4910](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/create_event_screen.dart#L4910))، فـ `stock/current` هيفضل لوحده (زي `content/` النهارده). المقترح: الحذف يبقى على السيرفر، أو تنظيف بتشغيل يدوي. وده مش مانع للتحويل لأن مفيش حد بيقرا `stock/current` من غير الحملة.

### القراية في العميل

* `CampaignStockRepository.hydrate(event)` (زي `CampaignContentRepository.hydrate`): لو `stockStore == "current"` يقرا `stock/current` ويحط `allocatedPrizes` و`stockRev` في `EventModel`. ولو لأ ما يقراش حاجة زيادة.
* الشاشات اللي بتعرض الرصيد مباشر: stream على `stock/current` لكل حملة مفتوحة، مش على `events`.
* لو مستند الحملة بيقول `"current"` و`stock/current` مش موجود: **الرسالة تبان** (`PortalDataErrorView`)، وما نعرضش رصيد صفر.

### نسخة عميل قديمة بتقرا حملة متحوّلة (شرط قبل التحويل على الإنتاج)

النسخة القديمة من صفحة الرفع والمندوب ما بتعرفش `stock/current`، فبتقرا `allocatedPrizes` المتجمّدة على مستند الحملة. وبتختار منها الهدية اللي بتعرضها: `prizeNames` من الصفوف اللي `remainingQuantity > 0`، و`designatedPrizeObj` من `availablePrizes`، ولو مفيش رصيد بترجع لأول صف في `allocatedPrizes` حتى لو صفر ([multi_campaign_receipt_evaluator.dart#L261](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/multi_campaign_receipt_evaluator.dart#L261)–[multi_campaign_receipt_evaluator.dart#L277](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/multi_campaign_receipt_evaluator.dart#L277)، و`availablePrizesForBranch` في [event_model.dart#L884](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/event_model.dart#L884)–[event_model.dart#L1023](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/event_model.dart#L1023)).

* لو الرصيد **اتزوّد** بعد التحويل: النسخة القديمة تشوف صفر وما تعرضش هدية موجودة.
* لو الرصيد **خلص** بعد التحويل: النسخة القديمة تعرض هدية، والسيرفر يرفض الصرف.
* السيرفر بيفضل المرجع، فمفيش صرف زيادة. لكن العميل ممكن يخسر هدية من غير ما يعرف. والـ reload التلقائي best effort ([app_update_checker.dart#L117](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/update/app_update_checker.dart#L117)).

**البوابة (قبل أي تحويل على `tashil-gift`):**

1. النسخة اللي فيها `CampaignStockRepository.hydrate` (وكل الشاشات اللي فوق بتقرا من المرجع) **اتنشرت على الإنتاج**.
2. القياس: `app_version` موجود النهارده على الفاتورة ([client_receipt_upload_screen.dart#L1987](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/client_portal/presentation/client_receipt_upload_screen.dart#L1987))، و`clientBuild` جديد في طلبات `decrementCampaignPrize` و`updateBranchAllocations` و`saveCampaignEdit` (بيتسجل بس، ما بيرفضش).
3. **صفر استخدام للنسخ الأقدم** من نسخة الـ hydrate، في `receipts_transactions` وفي طلبات الصرف، **لمدة يتفق عليها Mohamed صراحةً**. المدة دي **مش متحددة** في الخطة دي، ولازم تتكتب في تيكت 1ب قبل التحويل.
4. لو فيه استخدام قديم، التحويل يستنى. مفيش تحويل «على أمل» إن الـ reload هيحصل.

### التقسيم لكل فرع

مش في المرحلة دي. يتعمل بس لو قياس على dev (أو على الإنتاج بموافقة) بيّن contention على `stock/current`: `ABORTED` أو retries أو زمن الصرف فوق حد متفق عليه وقت الزحمة. وساعتها `trimDecrementsToLimit` والصفوف العامة والـ pool محتاجين تصميم لوحدهم.

## الكود على GitHub

كل الروابط على `1633e90481ad431b9d7278d4fdae1c07c06b2625`.

### اللي بيكتب `allocatedPrizes` / `stockRev`

**السيرفر (Admin SDK):**

| # | المكان | بيكتب | `stockRev` |
|---|---|---|---|
| S1 | صرف الحملة نفسها، `decrementCampaignPrize` والواتساب: [security_functions.js#L1079](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L1079) | الـ array | لأ |
| S2 | صرف من الـ pool: [security_functions.js#L1082](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L1082) | الـ array بتاع الحملة التانية | لأ |
| S3 | `bulk`: [branch_allocations.js#L286](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L286) | الـ array + `branchNames` | +1 |
| S4 | `settlement`: [branch_allocations.js#L328](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L328) | الـ array | +1 |
| S5 | حفظ التعديل: [campaign_edit_save.js#L332](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_edit_save.js#L332) | الـ array | +1 |

**العميل (مباشر على `events/{id}`، الأدمن بس حسب الـ rules):**

| # | المكان | transaction؟ | `stockRev` |
|---|---|---|---|
| C1 | `createWithContent`: [campaign_content_repository.dart#L316](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/data/campaign_content_repository.dart#L316) (الـ payload من [create_event_screen.dart#L4201](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/create_event_screen.dart#L4201)) | batch (إنشاء) | — |
| C2 | `updateBranchPrizeAllocation`: [company_gifts_service.dart#L470](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L470) | لأ (قرا في [#L389](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L389)) | +1 |
| C3 | `updateGiftDetails`: [#L1009](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1009) | لأ | +1 |
| C4 | `resolvePrizeImagesForEvent`: [#L1153](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1153) (من `spin_the_wheel_screen.dart` و`scratch_card_screen.dart` و`choose_gift_screen.dart` و`mystery_box_screen.dart`) | لأ | +1 |
| C5 | `deleteGiftCascade`: [#L1283](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1283) | لأ | +1 |
| C6 | `cleanupOrphanedPrizesForCompany`: [#L1364](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1364) | لأ | +1 |
| C7 | `_decrementCampaignPrizeLocal`: [#L1770](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1770) | لأ | **لأ** |
| C8 | `replenishCampaignPrize`: [#L1932](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1932) (من `invoices_log_screen.dart#L835`) | لأ | **لأ** |
| C9 | `saveInClientTransaction` (اختبارات): [campaign_edit_save.dart#L313](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/campaign_edit_save.dart#L313) | أيوه | +1 |

**بينادوا الـ callables (مش بيكتبوا مباشر):** `bulkUpdateBranchPrizeAllocations` ([#L586](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L586) → `bulk`)، و`recordWeekendSettlement` ([#L1943](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1943) → `settlement`)، و`CampaignEditSave.buildRequest` ([campaign_edit_save.dart#L253](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/campaign_edit_save.dart#L253) → `saveCampaignEdit`)، و`_claimViaCallable` ([#L1602](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1602) → `decrementCampaignPrize`).

**الاختبارات والـ seeds (لازم يكتبوا الشكلين):** `tool/seed_dev_lib.js`، `tool/seed_branch_identity_emulator.mjs`، `tool/consuming_callable_e2e.mjs`، `maestro/support/seed_*.mjs`، `patrol_test/support/{delegate,emulator,company_portal_seed}.dart`، `rules-tests/firestore-storage.test.js`، و`functions/test/*` (`shared_prize_pool`، `claim_decrement_once`، `tag38_campaign_edit_save`، `receipt_unit_cap`، `ladder_stock_row`، `claim_eligibility`).

### اللي بيقرا `allocatedPrizes` / `stockRev`

**السيرفر:** [security_functions.js#L983](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L983)، [#L989](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L989)، [#L1010](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/security_functions.js#L1010) (الـ pool)؛ [branch_allocations.js#L236](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L236) (`syncAvailable`)، [#L282](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/branch_allocations.js#L282) (`assertConsumedKept`)؛ [campaign_edit_save.js#L319](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_edit_save.js#L319)–[#L321](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/functions/campaign_edit_save.js#L321).

**العميل (الحقل الخام):** `company_gifts_service.dart` [#L75](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L75) و[#L147](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L147) و[#L612](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L612) و[#L1044](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1044) و[#L1962](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_gifts_service.dart#L1962) (وكمان الكتّاب C2–C8 لما بيقروا)؛ [direct_gift_claim_screen.dart#L393](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/games/presentation/direct_gift_claim_screen.dart#L393)؛ [daily_sales_aggregation_service.dart#L577](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/daily_sales_aggregation_service.dart#L577).

**العميل (عن طريق `EventModel`):** القراية في [event_model.dart#L1096](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/event_model.dart#L1096) و[#L1117](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/event_model.dart#L1117)، والـ getters [#L852](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/event_model.dart#L852)–[#L970](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/domain/event_model.dart#L970). وبيستخدموها:
`create_event_screen.dart` (#L348، #L1637، #L4215)، `client_receipt_upload_screen.dart` (#L2170، #L2385، #L2394)، `company_prizes_stock_report_screen.dart` (#L979 وما بعده)، `branch_stock_balances_screen.dart` (#L1040 وما بعده)، `company_vouchers_report_screen.dart` (#L330، #L633)، `campaign_activation_review.dart` (#L24–#L53)، `receipt_branch_resolver.dart` (#L41)، `multi_campaign_receipt_evaluator.dart` (#L261، #L277)، `spin_the_wheel_screen.dart` (#L122)، `campaign_gift_balance_dialog.dart` (#L530)، و`campaign_draft.dart` (المسودة بتشيل `event`/`base` بالصفوف).

### الـ rules

* `events/{id}` الأدمن بيكتبه كله: [firestore.rules#L105](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/firestore.rules#L105)–[#L118](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/firestore.rules#L118).
* نموذج الـ subcollection اللي بيتقري زي الحملة (`content`): [#L133](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/firestore.rules#L133).
* الـ reload التلقائي (مش إجبار): [app_update_checker.dart#L117](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/update/app_update_checker.dart#L117)–[#L143](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/update/app_update_checker.dart#L143).

## الصلاحيات: `events/{id}/stock/current`

| الدور | قراية | كتابة |
|---|---|---|
| مجهول (العميل والمندوب على `/c` و`/e` و`/submit`) | لو الحملة `isActive == true` (زي `content`)، لأن صفحة الرفع بتعرض الرصيد وبتحل الفرع منه | ممنوع |
| `rep_uploader` | الدور ده **مش موجود في الـ rules على الـ SHA ده** (PR #4 لسه مفتوح). لما يتدمج: ممنوع إلا لو اتضاف صراحة | ممنوع |
| شريك `partner` (بوابة الشركة / مشرف الشركة، `read` أو `ops`) | لنفس الشركة (`sameCompany`) | ممنوع (الـ `ops` بيعدّل عن طريق `updateBranchAllocations`) |
| أدمن / super_admin | أيوه | **ممنوع من العميل**. الـ callables بس |
| Admin SDK (functions، وسكربت الهجرة على dev) | أيوه | أيوه |

وكمان على `events/{id}`: ممنوع أي عميل يكتب `stockStore`، وممنوع `allocatedPrizes`/`stockRev` لما `stockStore == "current"`.

## الاختبارات (بوابات التنفيذ، ما اتشغلتش في الـ PR ده)

كلها على emulator `demo-` (functions + firestore):

1. **صرف عادي:** حملة متحوّلة، `stock/current` بيقل، ومستند الحملة ما اتكتبش (`updateTime` زي ما هو).
2. **shared pool:** حملتين لنفس الشركة: (أ) الاتنين متحوّلين، (ب) المصدر متحوّل والتانية لأ، (ج) العكس. الصرف بيكتب في مرجع كل حملة بس، والـ projection ما بينزّلش `promotionalRules`.
3. **صفوف عامة من غير فرع**، وكود الفرع من رقم الفاتورة (`branchIdFromStoreCode`)، والـ trim لما الفاتورة تعدّي الحد. والنتيجة **بالظبط** زي نفس الحالة بالشكل القديم (نفس الـ fixtures في `shared_prize_pool.test.js` و`receipt_unit_cap.test.js`).
4. **bulk وsettlement، characterization للسلوك الحالي (القرار أ):** نفس الحالات على حملة متحوّلة وحملة لأ في نفس الطلب، والنتيجة لازم تبقى **زي الشكل القديم بالظبط**:
   * (أ) `bulk` بيرجّع رصيد مصروف لصف ليه `branchName` والفاتورة متحسبة في `loadHandedOut` ← `failed-precondition`.
   * (ب) `bulk` على صف عام (من غير `branchName`) بيرجّع رصيد مصروف ← **بيعدّي** (مش محمي النهارده)، والتست بيوثّق ده.
   * (ج) `settlement` بعد صرف حصل بين قراية الشاشة والإرسال ← **بيعدّي، والصرف اللي في النص بيتمسح** (`remainingQuantity` = اللي الشاشة بعتته). التست بيوثّق الخطر ده، **مش** بيتوقع رفض.
   * (د) `settlement` على صف عام ← بيعدّي من غير فحص.
   * لو التيكت المنفصلة اتوافق عليها بعدين، (ب) و(ج) و(د) هم اللي يتغيّروا فيها، مش في 1ب.
5. **حفظ تعديل وصرف في نفس الوقت:** (أ) تعديل رصيد + صرف ← التعديل يحتفظ بالصرف و`stockRev` يزيد 1. (ب) bulk في النص ← `STOCK_MOVED`. (ج) صفحة اتفتحت قبل التحويل ← `STOCK_MOVED`.
6. **نسخة أدمن قديمة:** (أ) callable بالـ payload القديم ← يتكتب في `stock/current` بس. (ب) كتابة مباشرة لـ `allocatedPrizes` على حملة متحوّلة ← `PERMISSION_DENIED`، والحقل القديم ما اتغيّرش.
7. **`stockStore: "current"` من غير `stock/current`** ← رفض بـ `campaign_stock_unavailable`، ومفيش أي رصيد اتصرف.
   * (ب) نفس الحالة لحملة **في الـ pool** (مش الحملة نفسها): الصرف بيترفض بـ `campaign_stock_unavailable`، ومفيش كتابة على أي حملة، و`allocatedPrizes` المتجمّدة على مستندها ما اتقرتش ولا اتكتبت.
   * (ج) الـ projection جوه الـ transaction: `.select("balanceMode","stockStore","allocatedPrizes")` بيرجّع الحقول دي بس، والصرف من الـ pool بيطلع زي الـ query الكاملة.
8. **الواتساب:** `applyCampaignPrizeClaim` بـ `actor.system` و`allowCreateReceipt` على حملة متحوّلة.
9. **نسخة عميل قديمة بتقرا حملة متحوّلة:** `EventModel` من مستند الحملة بس (من غير `hydrate`)، والرصيد الحقيقي في `stock/current` اتغيّر في الاتجاهين. التست بيوثّق إن العرض بيغلط (صفر أو هدية خلصانة)، وإن السيرفر بيرفض أي صرف مش موجود في `stock/current`. ده سبب البوابة قبل التحويل، مش حاجة بتتصلح بالكود القديم.
10. **`rows_patch` الذرّي:** تعديل اسم/صورة هدية وحذفها على حملة متحوّلة ← الصفوف في `stock/current` و`linkedGifts` في القواعد اتكتبوا مع بعض، ولو واحد فشل التاني ما اتكتبش. و`resolvePrizeImagesForEvent` ما بيكتبش أي حاجة على `events`.
11. **الـ rules:** مصفوفة الصلاحيات اللي فوق، وكل كتابة من العميل على `stock/current` ممنوعة.
12. **الهجرة (dev بس):** `--dry-run` بيطلع نفس الصفوف ونفس مجموع `remainingQuantity` لكل (هدية، فرع)، والتشغيل الحقيقي idempotent (التشغيل التاني ما بيغيرش حاجة).
13. `flutter analyze`، `flutter test`، static guards، وMaestro/Patrol لرحلة المندوب والصرف.

**ممنوع ندّعي** إن البطء اتحل قبل ما يتقاس على dev: زمن الصرف وحجم اللي بيتنزّل لكل صرف في شاشة بتسمع على الحملة، قبل التحويل وبعده.
