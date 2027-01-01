# توثيق Tashil Gift (منظومة تسهيل جفت الذكية)

الملفات دي مرجع سريع لأي حد (إنسان أو agent) هيشتغل على المشروع. اقرا الملف اللي يخص الجزء اللي هتلمسه قبل ما تبدأ.

| الملف | فيه إيه |
|---|---|
| [01-overview.md](01-overview.md) | المنتج، المستخدمين، البوابات والروابط |
| [02-architecture.md](02-architecture.md) | هيكل الكود، الـ routing، Firebase scope، الـ state |
| [03-data-model.md](03-data-model.md) | مجموعات Firestore، موديل الحملة، الصلاحيات (rules)، Storage |
| [04-receipt-and-claim-flow.md](04-receipt-and-claim-flow.md) | رحلة الفاتورة من التصوير لحد صرف الهدية |
| [05-cloud-functions.md](05-cloud-functions.md) | كل الـ Cloud Functions ووظيفة كل واحدة |
| [06-ai-engine.md](06-ai-engine.md) | Gemini، الموديلات، عقل الـ AI (directives) |
| [07-dev-setup.md](07-dev-setup.md) | تجهيز الجهاز، التشغيل، الاختبارات، الـ emulators |
| [08-ci-cd-and-release.md](08-ci-cd-and-release.md) | الفروع، GitHub Actions، رفع الإصدار، الـ rollback |
| [09-conventions.md](09-conventions.md) | قواعد الكود والتصميم المختصرة (من AGENTS.md) |
| [10-tech-debt-and-gaps.md](10-tech-debt-and-gaps.md) | النواقص والمخاطر المعروفة |
| [11-roadmap.md](11-roadmap.md) | خطة التطوير مربوطة بتيكتات Linear |
| [12-rep-app.md](12-rep-app.md) | أبلكيشن المناديب: الدخول، شاشات الشركات، الفواتير من غير نت، نسخة iPhone |
| [13-web-boot-and-links.md](13-web-boot-and-links.md) | فتح الموقع، تقسيم الملفات، Cloudflare، `sharePreview`، صفحات الدعوة والحساب |
| [14-item-matching.md](14-item-matching.md) | مطابقة أصناف الفاتورة: الباركود، الأسماء المقصوصة، الكتالوج، قواعد `AIR-91` وطالع |
| [15-duplicate-and-resume.md](15-duplicate-and-resume.md) | الفاتورة المكررة، نفس الورقة برقمين، استكمال اللعب، إعادة الحساب |
| [16-rep-page-and-games.md](16-rep-page-and-games.md) | صفحة المندوب ونوافذها والألعاب وصرف الهدايا |
| [17-admin-screens.md](17-admin-screens.md) | شاشات لوحة الأدمن، محرر الحملة، تدقيق الفواتير، التقارير |
| [18-portal.md](18-portal.md) | بوابات الشركات، الدخول، حسابات الأشخاص، التسويق، الأرصدة |

## مصادر تانية في الريبو

* `CLAUDE.md` (في جذر الريبو): ملخص المنظومة وأهم الممنوعات وجدول «اقرا الملف ده الأول». أول ملف يتقري في أي session، والتفاصيل هنا في `docs/`.
* `AGENTS.md` (ونسخته `GEMINI.md`): القواعد الإلزامية الكاملة للـ agents.
* `design-system.md` و`m3-catalog.md`: نظام الديزاين M3 (m3-kit، TAG-104): القواعد والفهرس المرقّم للمكونات اللي في `lib/core/design/`.
* `.agents/skills/*/SKILL.md`: تفاصيل كل معيار (فروع الحملات، قواعد العروض، الأداء، M3...).
* `tool/ci/README.md`: ملخص الـ CI.
* `docs/plans/TAG-99/`: خطة منتجات الحملة الكبيرة ورصيد الحملة (خطة بس، مستنية موافقة).
* `docs/DEV_ENVIRONMENT.md`: بيئة `tashil-gift-dev` (اتدمجت وشغالة).
* Linear: فريق **Tashil Gift** (مفتاح `TAG`)، ومشروع **Tashil Gift — Dev Environment** (`P-TAG-16`).

## إزاي تحدّث التوثيق

* أي PR يغيّر سلوك موجود في ملف من دول يحدّث الملف في نفس الـ PR.
* الأرقام (عدد الملفات، الاختبارات، الإصدار) اتقاست يوم 2026-11-26 على `dev` عند الإصدار `2.0.191+251`.
