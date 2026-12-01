# المرحلة 3 (اختيارية): بحث الكتالوج بالصفحات، وملف مضغوط للمعاينة

> تيكت فرعية مقترحة تحت TAG-99. **مش مطلوبة للـ 50 ألف صنف** لو المرحلة 2 اتعملت. بتبدأ بس لو القياس بعد المرحلة 2 بيّن إنها لازمة. **خطة بس.**

## السبب

* شاشة إنشاء الحملة بتحمّل كتالوج الشركة كله في الذاكرة ([create_event_screen.dart#L775](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/create_event_screen.dart#L775)، و`getProductsForCompany` في [company_products_service.dart#L480](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_products_service.dart#L480))، وكمان شاشة الكتالوج ([company_catalog_screen.dart#L109](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/company_catalog_screen.dart#L109)). مع 50 ألف صنف ده تقيل على الأدمن (قراية وذاكرة)، بس مش بيأثر على الصرف.
* بحث لوحة الأدمن بعد 1أ بقى على الصفحات اللي اتحملت بس.

## الطريقة

* **بحث بالصفحات:** prefix على `normName` (`>= q` و`< q + '\uf8ff'`) + فلتر براند/مجموعة + `limit(50)`، و«اختار الكل حسب الفلتر» بيتنفذ على السيرفر (مش بيحمّل القايمة على العميل). وده محتاج `normName` على `company_products` بنفس `norm()` بتاعة Node (المرحلة 2).
* **index مركّب** في `firestore.indexes.json`: `company_products` (`companySlug` ASC، `brand` ASC، `normName` ASC). ونشر الـ indexes على الإنتاج بالخطوة المحكومة (TAG-76) بموافقة، مش من الـ PR ده.
* **ملف مضغوط بالـ version** في Cloud Storage (`campaign_products_v{N}.json.gz`، تقدير TAG-99: 50 ألف ≈ 300 إلى 400 KiB مضغوط) **بس لو** احتجنا معاينة فورية على العميل قبل السيرفر. والقرار على العميل يفضل للعرض بس، والسيرفر هو اللي بيصرف. وصلاحيات الملف: الأدمن والشريك لنفس الشركة، **ومش للمجهول** (نفس قفل TAG-71).
* **بحث عربي مرن** (أخطاء إملائية، كلمة من نص الاسم): Typesense أو Algolia. مش مطلوب دلوقتي، ومحتاج قرار تكلفة من Mohamed.

## الكود على GitHub

* [create_event_screen.dart#L775](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/create_event_screen.dart#L775)
* [company_products_service.dart#L480](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/core/services/company_products_service.dart#L480)
* [company_catalog_screen.dart#L109](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/lib/features/admin/presentation/company_catalog_screen.dart#L109)
* [firestore.indexes.json](https://github.com/omar-fathalla/Tashil-Gift/blob/1633e90481ad431b9d7278d4fdae1c07c06b2625/firestore.indexes.json)

### الحقول

| الحقل | بيكتبه | بيقراه |
|---|---|---|
| `company_products.normName` (جديد) | السيرفر (trigger أو import)، بـ `norm()` بتاعة Node | البحث في إنشاء الحملة، وcandidates المرحلة 2 لو اتعملت على الكتالوج |
| `campaign_products_v{N}.json.gz` (اختياري) | السيرفر وقت حفظ الحملة | معاينة الأدمن بس |

## الاختبارات (بوابات التنفيذ)

* unit: `normName` في Dart = Node لنفس الأسماء (نفس fixtures المرحلة 2).
* emulator: البحث بالـ prefix مع البراند و`limit(50)`، و«اختار الكل» على السيرفر بيطلع نفس العدد اللي الفلتر بيقوله.
* dev: شاشة إنشاء الحملة على 50 ألف صنف، وقياس أول تحميل وعدد القرايات قبل وبعد.
* `flutter analyze`، `flutter test`.
