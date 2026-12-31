import '../../features/client_portal/domain/rep_gift_pick.dart';
import '../../features/client_portal/domain/rep_scan_step.dart';
import 'package:al_mraay/core/config/ai_config.dart';
import 'package:al_mraay/core/constants/ai_models.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'locale_provider.dart';

/// Centralized Trilingual Dictionary (Arabic, English, Hindi) for Switch Point / Tashil Gift
class AppStrings {
  final String languageCode;

  AppStrings(this.languageCode);

  bool get isAr => languageCode == 'ar';
  bool get isEn => languageCode == 'en';
  bool get isHi => languageCode == 'hi';

  factory AppStrings.of(WidgetRef ref) {
    return AppStrings(ref.watch(localeProvider).languageCode);
  }

  factory AppStrings.fromLocale(String languageCode) {
    return AppStrings(languageCode);
  }

  /// Helper to return appropriate string based on current language
  String _t({required String ar, required String en, required String hi}) {
    if (isAr) return ar;
    if (isHi) return hi;
    return en;
  }

  // ---------------------------------------------------------------------------
  // 1. Common / Shared Actions
  // ---------------------------------------------------------------------------
  String get appTitle => _t(ar: 'Tashil Gift', en: 'Tashil Gift', hi: 'Tashil Gift');
  String get brandSubtitle => _t(
    ar: 'حلول الترويج والتحقق الذكي متعدد الشركات',
    en: 'Smart Multi-Company Promotion & AI Verification',
    hi: 'स्मार्ट मल्टी-कंपनी प्रचार और एआई सत्यापन',
  );
  String get save => _t(ar: 'حفظ', en: 'Save', hi: 'सहेजें');
  String get cancel => _t(ar: 'إلغاء', en: 'Cancel', hi: 'रद्द करें');
  String get delete => _t(ar: 'حذف', en: 'Delete', hi: 'हटाएं');
  String get edit => _t(ar: 'تعديل', en: 'Edit', hi: 'संपादित करें');
  String get add => _t(ar: 'إضافة', en: 'Add', hi: 'जोड़ें');
  String get search => _t(ar: 'بحث', en: 'Search', hi: 'खोजें');
  String get filter => _t(ar: 'تصفية', en: 'Filter', hi: 'फ़िल्टर');
  String get all => _t(ar: 'الكل', en: 'All', hi: 'सभी');
  String get close => _t(ar: 'إغلاق', en: 'Close', hi: 'बंद करें');
  String get back => _t(ar: 'رجوع', en: 'Back', hi: 'पीछे जाएं');
  String get cancelBtn => cancel;
  String get backBtn => back;
  String get copyCodeBtn => copy;
  String get closeBtn => close;
  String get loading => _t(ar: 'جاري التحميل...', en: 'Loading...', hi: 'लोड हो रहा है...');
  String get error => _t(ar: 'حدث خطأ', en: 'An error occurred', hi: 'एक त्रुटि हुई');
  String get success => _t(ar: 'تم بنجاح', en: 'Success', hi: 'सफलतापूर्वक संपन्न');
  String get confirm => _t(ar: 'تأكيد', en: 'Confirm', hi: 'पुष्टि करें');
  String get actions => _t(ar: 'الإجراءات', en: 'Actions', hi: 'कार्रवाई');
  String get copy => _t(ar: 'نسخ', en: 'Copy', hi: 'कॉपी करें');
  String get copyLink => _t(ar: 'نسخ الرابط', en: 'Copy Link', hi: 'लिंक कॉपी करें');
  String get linkCopied => _t(ar: 'تم نسخ الرابط بنجاح', en: 'Link copied successfully', hi: 'लिंक सफलतापूर्वक कॉपी किया गया');
  String get noData => _t(ar: 'لا توجد بيانات متاحة', en: 'No data available', hi: 'कोई डेटा उपलब्ध नहीं है');
  String get requiredField => _t(ar: 'هذا الحقل مطلوب', en: 'This field is required', hi: 'यह फ़ील्ड आवश्यक है');
  String get exportExcelCsv => _t(ar: 'تصدير تقرير Excel', en: 'Export Excel Report', hi: 'Excel रिपोर्ट निर्यात करें');
  String get exportExcelBtn => _t(ar: 'تصدير إلى Excel', en: 'Export to Excel', hi: 'Excel में निर्यात करें');
  String get excelBtn => _t(ar: 'Excel', en: 'Excel', hi: 'Excel');
  String get csvBtn => _t(ar: 'CSV', en: 'CSV', hi: 'CSV');
  String get selectDay => _t(ar: 'اختر اليوم', en: 'Select Day', hi: 'दिन चुनें');
  String get totalLabel => _t(ar: 'الإجمالي', en: 'Total', hi: 'कुल');
  String get daysLabel => _t(ar: 'أيام', en: 'Days', hi: 'दिन');
  String get filterByDay => _t(ar: 'فلترة باليوم', en: 'Filter by Day', hi: 'दिन अनुसार फ़िल्टर');
  String get allDays => _t(ar: 'كافة الأيام', en: 'All Days', hi: 'सभी दिन');
  String get allDaysTotal => _t(ar: 'كافة الأيام (إجمالي الحملة)', en: 'All Days (Campaign Total)', hi: 'सभी दिन (कुल अभियान)');
  String get previousDay => _t(ar: 'اليوم السابق', en: 'Previous Day', hi: 'पिछला दिन');
  String get nextDay => _t(ar: 'اليوم التالي', en: 'Next Day', hi: 'अगला दिन');
  String get pickCustomDate => _t(ar: 'تحديد يوم مخصص', en: 'Pick Specific Date', hi: 'विशिष्ट तिथि चुनें');
  String operationFailed(String details) => _t(
    ar: 'فشلت العملية: $details',
    en: 'Operation failed: $details',
    hi: 'ऑपरेशन विफल रहा: $details',
  );

  // ---------------------------------------------------------------------------
  // 2. Navigation & Sidebar (M3 Concise Standard)
  // ---------------------------------------------------------------------------
  String get navEventsManagement => _t(ar: 'الحملات', en: 'Campaigns', hi: 'अभियान');
  String get navAnalytics => _t(ar: 'التقارير', en: 'Reports', hi: 'रिपोर्ट');
  String get navCompanyCatalog => _t(ar: 'التكويد', en: 'Catalog', hi: 'सूची');
  String get navRetailChains => _t(ar: 'السلاسل', en: 'Chains', hi: 'चेन');
  String get navProductsIntelligence => _t(ar: 'المنتجات', en: 'Products', hi: 'उत्पाद');
  String get navInvoicesAudit => _t(ar: 'الفواتير', en: 'Invoices', hi: 'रसीदें');
  String get navCreateCampaign => _t(ar: 'إنشاء حملة جديدة', en: 'Create New Campaign', hi: 'नया अभियान बनाएं');
  String get createCampaignTitle => _t(ar: 'إنشاء حملة ترويجية جديدة', en: 'Create New Promotional Campaign', hi: 'नया प्रचार अभियान बनाएं');
  String get navCompanyGifts => _t(ar: 'الهدايا', en: 'Gifts', hi: 'उपहार');
  String get navGameTypes => _t(ar: 'الألعاب', en: 'Games', hi: 'खेल');
  String get navAiSpeedBenchmark => _t(ar: 'AI KPI', en: 'AI KPI', hi: 'एआई केपीआई');
  String get navAiBrainRules => _t(ar: 'AI', en: 'AI', hi: 'एआई');
  String get navAiProductDiscovery => _t(ar: 'الأصناف', en: 'Products', hi: 'उत्पाद');
  String get navWhatsAppMarketing => _t(ar: 'واتساب', en: 'WhatsApp', hi: 'व्हाट्सएप');
  String get previewClientApp => _t(ar: 'معاينة تطبيق العميل / المندوب', en: 'Preview Client / Promoter App', hi: 'ग्राहक ऐप का पूर्वावलोकन');
  String get collapseMenu => _t(ar: 'إخفاء العناوين', en: 'Hide Labels', hi: 'लेबल छुपाएं');
  String get expandMenu => _t(ar: 'إظهار العناوين', en: 'Show Labels', hi: 'लेबल दिखाएं');

  // Partner / Company Portal Navigation (M3 Concise Standard)
  String get partnerNavAnalytics => _t(ar: 'المؤشرات والتحاليل', en: 'Analytics', hi: 'एनालिटिक्स');
  String get partnerNavComparison => _t(ar: 'مقارنة التحاليل', en: 'Comparisons', hi: 'تुलना');
  String get partnerNavInvoices => _t(ar: 'الفواتير', en: 'Invoices', hi: 'रसीदें');
  String get partnerNavSales => _t(ar: 'المبيعات', en: 'Sales', hi: 'बिक्री');
  String get partnerNavBalances => _t(ar: 'الأرصدة', en: 'Balances', hi: 'बैलेंस');
  String get partnerNavVouchers => _t(ar: 'Voucher', en: 'Voucher', hi: 'Voucher');
  String get partnerNavPromoter => _t(ar: 'Promoter', en: 'Promoter', hi: 'Promoter');

  // ---------------------------------------------------------------------------
  // 3. Header & Theme & Country
  // ---------------------------------------------------------------------------
  String get switchToLightMode => _t(ar: 'التحويل للوضع الفاتح (Light Mode)', en: 'Switch to Light Mode', hi: 'लाइट मोड में बदलें');
  String get switchToDarkMode => _t(ar: 'التحويل للوضع الداكن (Dark Mode)', en: 'Switch to Dark Mode', hi: 'डार्क मोड में बदलें');
  String get languageToggleTooltip => _t(ar: 'تغيير لغة النظام', en: 'Change System Language', hi: 'सिस्टम की भाषा बदलें');
  String get activeCountryTooltip => _t(ar: 'الدولة والعملة النشطة', en: 'Active Country & Currency', hi: 'सक्रिय देश और मुद्रा');

  // ---------------------------------------------------------------------------
  // 4. Agent 1: Events Management (الحملات والإدارة)
  // ---------------------------------------------------------------------------
  String get eventsTitle => _t(ar: 'إدارة الحملات والفعاليات النشطة', en: 'Campaigns & Active Events Management', hi: 'सक्रिय अभियानों का प्रबंधन');
  String get eventsSubtitle => _t(
    ar: 'متابعة وإدارة كافة الحملات الترويجية والتحقق الذكي',
    en: 'Monitor and manage all promotional campaigns and smart verification',
    hi: 'सभी प्रचार अभियानों और स्मार्ट सत्यापन की निगरानी करें',
  );
  String get totalActiveEvents => _t(ar: 'إجمالي الحملات النشطة', en: 'Total Active Campaigns', hi: 'कुल सक्रिय अभियान');
  String get totalVerifiedReceipts => _t(ar: 'إجمالي الفواتير المفحوصة', en: 'Total Verified Receipts', hi: 'कुल सत्यापित रसीदें');
  String get totalCompaniesRegistered => _t(ar: 'الشركات المسجلة', en: 'Registered Companies', hi: 'पंजीकृत कंपनियां');
  String get eventNameHeader => _t(ar: 'اسم الحملة', en: 'Campaign Name', hi: 'अभियान का नाम');
  String get targetCompanyHeader => _t(ar: 'الشركة المستهدفة', en: 'Target Company', hi: 'लक्षित कंपनी');
  String get retailChainHeader => _t(ar: 'السلسلة / الفرع', en: 'Retail Chain / Branch', hi: 'रिटेल चेन / शाखा');
  String get gameTypeHeader => _t(ar: 'نوع اللعبة', en: 'Game Type', hi: 'खेल का प्रकार');
  String get minSpendHeader => _t(ar: 'الحد الأدنى', en: 'Min Spend', hi: 'न्यूनतम खर्च');
  String get statusHeader => _t(ar: 'الحالة', en: 'Status', hi: 'स्थिति');
  String get activeStatus => _t(ar: 'نشطة', en: 'Active', hi: 'सक्रिय');
  String get expiredStatus => _t(ar: 'منتهية', en: 'Expired', hi: 'समाप्त');
  String get openClientLink => _t(ar: 'فتح رابط العميل', en: 'Open Client Link', hi: 'ग्राहक लिंक खोलें');
  String get viewReports => _t(ar: 'عرض التقارير والتحليلات', en: 'View Reports & Analytics', hi: 'रिपोर्ट और विश्लेषण देखें');
  String get deleteEventConfirmTitle => _t(ar: 'تأكيد حذف الحملة', en: 'Confirm Campaign Deletion', hi: 'अभियान हटाने की पुष्टि करें');
  String get deleteEventConfirmMsg => _t(
    ar: 'هل أنت متأكد من رغبتك في حذف هذه الحملة نهائياً؟',
    en: 'Are you sure you want to permanently delete this campaign?',
    hi: 'क्या आप वाकई इस अभियान को हमेशा के लिए हटाना चाहते हैं?',
  );
  String get deleteCampaignBtn => _t(ar: 'حذف الحملة', en: 'Delete Campaign', hi: 'अभियान हटाएं');
  String get deleteCampaignTooltip => _t(
    ar: 'حذف هذه الحملة نهائياً من النظام واسترجاع جوائزها للمخزن',
    en: 'Permanently delete this campaign and release gifts to master stock',
    hi: 'इस अभियान को हटाएं और स्टॉक वापस करें',
  );
  String get deleteCampaignConfirmTitle => _t(ar: 'حذف الحملة نهائياً', en: 'Permanently Delete Campaign', hi: 'अभियान हमेशा के लिए हटाएं');
  String get deleteCampaignConfirmBody => _t(
    ar: 'هل أنت متأكد من رغبتك في حذف هذه الحملة نهائياً؟\nسيتم إزالة الحملة وتعطيل روابطها واسترجاع أرصدة الهدايا غير المستلمة لمخزن الشركة.',
    en: 'Are you sure you want to permanently delete this campaign?\nThis will remove the campaign, deactivate links, and restore unallocated gifts to company stock.',
    hi: 'क्या आप वाकई इस अभियान को हटाना चाहते हैं?\nअभियान हटा दिया जाएगा और शेष उपहार वापस स्टॉक में आ जाएंगे।',
  );
  String get campaignDeletedSuccess => _t(
    ar: 'تم حذف الحملة بنجاح واسترجاع الأرصدة.',
    en: 'Campaign deleted successfully and stock restored.',
    hi: 'अभियान सफलतापूर्वक हटा दिया गया।',
  );
  String get noEventsFound => _t(
    ar: 'لا توجد حملات مسجلة حالياً. يمكنك إنشاء أول حملة ترويجية الآن.',
    en: 'No campaigns registered yet. You can create the first promotional campaign now.',
    hi: 'अभी तक कोई अभियान पंजीकृत नहीं है। आप नया अभियान बना सकते हैं।',
  );

  // ---------------------------------------------------------------------------
  // 5. Agent 2: Reports & Analytics (التقارير والتحليلات)
  // ---------------------------------------------------------------------------
  String get analyticsTitle => _t(ar: 'منظومة التقارير والتحليلات', en: 'Reports & Analytics', hi: 'रिपोर्ट और विश्लेषण प्रणाली');
  String get tabOverviewMetrics => _t(ar: 'نظرة عامة والمؤشرات', en: 'Overview & Key Metrics', hi: 'अवलोकन और मुख्य मेट्रिक्स');
  String get tabInvoicesBreakdown => _t(ar: 'تفاصيل الفواتير والعمليات', en: 'Invoices & Transactions Log', hi: 'रसीदें और लेनदेन विवरण');
  String get metricTotalScans => _t(ar: 'إجمالي عمليات المسح', en: 'Total Scans', hi: 'कुल स्कैन');
  String get metricAcceptedInvoices => _t(ar: 'الفواتير المقبولة', en: 'Accepted Invoices', hi: 'स्वीकृत रसीदें');
  String get metricRejectedInvoices => _t(ar: 'الفواتير المرفوضة', en: 'Rejected Invoices', hi: 'अस्वीकृत रसीदें');
  String get metricTotalPromotionalSales => _t(ar: 'إجمالي مبيعات الحملة', en: 'Total Campaign Sales', hi: 'कुल अभियान बिक्री');
  String get metricTotalSalesVolume => _t(ar: 'إجمالي قيمة المبيعات', en: 'Total Sales Volume', hi: 'कुल बिक्री राशि');
  String get topSellingProductsTitle => _t(ar: 'المنتجات الأكثر مبيعاً في الحملة', en: 'Top Selling Campaign Products', hi: 'सबसे अधिक बिकने वाले उत्पाद');
  String get retailChainsBreakdownTitle => _t(ar: 'توزيع المبيعات حسب السلاسل والفروع', en: 'Sales Breakdown by Retail Chains & Branches', hi: 'रिटेल चेन और स्टोर अनुसार बिक्री');
  String get filterByCompany => _t(ar: 'تصفية حسب الشركة:', en: 'Filter by Company:', hi: 'कंपनी द्वारा फ़िल्टर करें:');
  String get filterByChain => _t(ar: 'تصفية حسب السلسلة:', en: 'Filter by Retail Chain:', hi: 'रिटेल चेन द्वारा फ़िल्टर करें:');
  String get searchReceiptHint => _t(ar: 'البحث برقم الفاتورة أو الفرع أو التاريخ...', en: 'Search by receipt #, branch, or date...', hi: 'रसीद संख्या, शाखा या तिथि द्वारा खोजें...');
  String get receiptNumberCol => _t(ar: 'رقم الفاتورة', en: 'Receipt #', hi: 'रसीद सं.');
  String get receiptDateCol => _t(ar: 'التاريخ والوقت', en: 'Date & Time', hi: 'दिनांक और समय');
  String get receiptAmountCol => _t(ar: 'قيمة المشتريات', en: 'Amount', hi: 'राशि');
  String get receiptStatusCol => _t(ar: 'النتيجة / الحالة', en: 'Status', hi: 'स्थिति');
  String get receiptStoreCol => _t(ar: 'الفرع / المتجر', en: 'Branch / Store', hi: 'शाखा / स्टोर');

  // ---------------------------------------------------------------------------
  // 6. Agent 3: Company & Products Catalog (تكويد الشركات والمنتجات)
  // ---------------------------------------------------------------------------
  String get catalogTitle => _t(ar: 'تكويد الشركات والمنتجات بالباركود (M3 Catalog)', en: 'Company & Product Barcode Catalog (M3)', hi: 'कंपनी और उत्पाद बारकोड सूची (M3)');
  String get catalogSubtitle => _t(
    ar: 'إدارة كتالوج الشركات والمنتجات السحابية الموحدة وتعيين الأكواد والباركودات',
    en: 'Manage cloud product catalogs, assign unique company codes & barcodes',
    hi: 'क्लाउड उत्पाद सूची प्रबंधित करें, कंपनी कोड और बारकोड असाइन करें',
  );
  String get card1CompanyRegTitle => _t(ar: '١. تسجيل وتكويد شركة جديدة', en: '1. Register New Company', hi: '1. नई कंपनी पंजीकृत करें');
  String get card2AddProductsTitle => _t(ar: '٢. إضافة وتكويد منتجات الشركات', en: '2. Add & Manage Products', hi: '2. उत्पाद जोड़ें और प्रबंधित करें');
  String get card3CatalogBrowserTitle => _t(ar: '٣. دليل الشركات والمنتجات المعتمدة', en: '3. Approved Companies & Products Directory', hi: '3. स्वीकृत कंपनियों और उत्पादों की सूची');
  String get tabManualAdd => _t(ar: 'إضافة يدوية', en: 'Manual Add', hi: 'मैन्युअल जोड़ें');
  String get tabSmartAiUpload => _t(ar: 'استيراد ذكي (Excel/CSV بالذكاء الاصطناعي)', en: 'Smart Import (AI Excel/CSV)', hi: 'स्मार्ट आयात (AI Excel/CSV)');
  String get tabLiveCatalog => _t(ar: 'الكتالوج المعتمد', en: 'Active Catalog', hi: 'सक्रिय सूची');
  String get companyNameField => _t(ar: 'اسم الشركة', en: 'Company Name', hi: 'कंपनी का नाम');
  String get companySlugField => _t(ar: 'كود الشركة الرقمي (Slug)', en: 'Company Numeric Code (Slug)', hi: 'कंपनी कोड (Slug)');
  String get productNameField => _t(ar: 'اسم المنتج', en: 'Product Name', hi: 'उत्पाद का नाम');
  String get barcodeField => _t(ar: 'الباركود (Barcode)', en: 'Barcode', hi: 'बारकोड');
  String get categoryField => _t(ar: 'التصنيف / الفئة', en: 'Category', hi: 'श्रेणी');
  String get priceField => _t(ar: 'السعر التقديري', en: 'Estimated Price', hi: 'अनुमानित मूल्य');
  String get saveCompanyBtn => _t(ar: 'تسجيل الشركة', en: 'Register Company', hi: 'कंपनी पंजीकृत करें');
  String get saveProductBtn => _t(ar: 'إضافة المنتج', en: 'Add Product', hi: 'उत्पाद जोड़ें');
  String get aiUploadHeading => _t(ar: 'التحليل والاستيراد الذكي لملفات الإكسيل', en: 'AI Smart Excel & CSV Ingestion', hi: 'एआई स्मार्ट एक्सेल/CSV विश्लेषण');
  String get aiUploadDesc => _t(
    ar: 'يقوم الذكاء الاصطناعي بالتعرف التلقائي على أعمدة اسم الصنف، الباركود، الفئة، والمجموعة الفرعية دون التقيد بترتيب محدد.',
    en: 'AI automatically detects columns for item names, barcodes, categories, and subcategories regardless of column order.',
    hi: 'एआई स्वचालित रूप से कॉलम के क्रम की परवाह किए बिना उत्पाद के नाम, बारकोड और श्रेणी का पता लगाता है।',
  );
  String get selectExcelFileBtn => _t(ar: 'اختيار ملف Excel أو CSV', en: 'Select Excel or CSV File', hi: 'Excel या CSV फ़ाइल चुनें');
  String get saveStagedProductsBtn => _t(ar: 'حفظ المنتجات في قاعدة البيانات', en: 'Save Products to Database', hi: 'उत्पादों को डेटाबेस में सहेजें');

  // ---------------------------------------------------------------------------
  // 7. Agent 4: Retail Chains & Branches (السلاسل والمنافذ)
  // ---------------------------------------------------------------------------
  String get retailChainsTitle => _t(ar: 'إدارة السلاسل والمنافذ (Retailers & Branches)', en: 'Retail Chains & Branches Management', hi: 'रिटेल चेन और स्टोर प्रबंधन');
  String get retailChainsSubtitle => _t(
    ar: 'تكويد سلاسل الهايبر ماركت (فتح الله، كارفور، سبينس...) وفروعها لربطها بالحملات والتقارير بدقة',
    en: 'Register hypermarket chains and branches to link them accurately to campaigns and AI verification',
    hi: 'हाइपरमार्केट चेन और शाखाओं को पंजीकृत करें ताकि उन्हें अभियानों और एआई सत्यापन से जोड़ा जा सके',
  );
  String get cardChainRegTitle => _t(ar: '١. تكويد سلسلة تجارية جديدة', en: '1. Register Retail Chain', hi: '1. नई रिटेल चेन पंजीकृत करें');
  String get cardBranchRegTitle => _t(ar: '٢. إضافة فرع للسلسلة', en: '2. Add Branch to Chain', hi: '2. चेन में नई शाखा जोड़ें');
  String get cardDirectoryTitle => _t(ar: 'دليل السلاسل والفروع المسجلة', en: 'Registered Chains & Branches Directory', hi: 'पंजीकृत चेन और शाखाओं की सूची');
  String get chainNameField => _t(ar: 'اسم السلسلة (مثال: كارفور مصر)', en: 'Chain Name (e.g. Carrefour)', hi: 'चेन का नाम (उदा. कैरेफोर)');
  String get chainSlugField => _t(ar: 'كود السلسلة (Slug)', en: 'Chain Code (Slug)', hi: 'चेन कोड (Slug)');
  String get branchNameField => _t(ar: 'اسم الفرع (مثال: فرع سيتي سنتر)', en: 'Branch Name (e.g. City Centre)', hi: 'शाखा का नाम (उदा. सिटी सेंटर)');
  String get branchCodeField => _t(ar: 'كود الفرع', en: 'Branch Code', hi: 'शाखा कोड');
  String get branchCityField => _t(ar: 'المدينة / المنطقة', en: 'City / Region', hi: 'शहर / क्षेत्र');
  String get branchAddressField => _t(ar: 'العنوان التفصيلي', en: 'Detailed Address', hi: 'विस्तृत पता');
  String get totalChainsCount => _t(ar: 'إجمالي السلاسل:', en: 'Total Chains:', hi: 'कुल चेन:');
  String get totalBranchesCount => _t(ar: 'إجمالي الفروع:', en: 'Total Branches:', hi: 'कुल शाखाएं:');

  // ---------------------------------------------------------------------------
  // 8. Agent 5: Invoices Log & Audit (سجل الفواتير والتدقيق)
  // ---------------------------------------------------------------------------
  String get invoicesAuditTitle => _t(ar: 'سجل الفواتير والتدقيق (Invoices Log)', en: 'Invoices Audit & Real-time Logs', hi: 'रसीद ऑडिट और रीयल-टाइम लॉग');
  String get invoicesAuditSubtitle => _t(
    ar: 'مراقبة وتدقيق كافة عمليات فحص الفواتير التي تمت عبر الذكاء الاصطناعي',
    en: 'Real-time monitoring and auditing of all AI-verified customer receipts',
    hi: 'एआई-सत्यापित ग्राहक रसीदों की रीयल-टाइम निगरानी और ऑडिटिंग',
  );
  String get ocrDetectedTextTitle => _t(ar: 'النص المقروء من الفاتورة (OCR Text)', en: 'Extracted OCR Receipt Text', hi: 'रसीद से निकाला गया OCR टेक्स्ट');
  String get approveInvoiceBtn => _t(ar: 'قبول يدوي واعتماد الفوز', en: 'Manual Approve & Grant Prize', hi: 'मैन्युअल स्वीकृति और पुरस्कार दें');
  String get rejectInvoiceBtn => _t(ar: 'رفض الفاتورة', en: 'Reject Invoice', hi: 'रसीद अस्वीकार करें');
  String get filterAccepted => _t(ar: 'المقبولة', en: 'Accepted', hi: 'स्वीकृत');
  String get filterRejected => _t(ar: 'المرفوضة', en: 'Rejected', hi: 'अस्वीकृत');
  String get filterPending => _t(ar: 'قيد المراجعة', en: 'Pending Review', hi: 'समीक्षाधीन');
  String get deleteInvoiceBtn => _t(ar: 'حذف الفاتورة', en: 'Delete Invoice', hi: 'रसीद हटाएं');
  String get deleteInvoiceTooltip => _t(ar: 'حذف الفاتورة نهائياً وإلغاء قفل البون', en: 'Permanently delete invoice & unlock receipt', hi: 'रसीद हमेशा के लिए हटाएं और अनलॉक करें');
  String get confirmDeleteInvoiceTitle => _t(ar: 'حذف الفاتورة نهائياً', en: 'Permanently Delete Invoice', hi: 'रसीद हमेशा के लिए हटाएं');
  String get confirmDeleteInvoiceMsg => _t(
    ar: 'هل أنت متأكد من حذف هذه الفاتورة نهائياً من النظام؟\nسيتم مسح سجل الفاتورة وبياناتها من السحابة بالكامل، مما يتيح إمكانية فحص وإعادة استخدام هذا البون مرة أخرى.',
    en: 'Are you sure you want to permanently delete this invoice from the system?\nAll receipt transaction data and cloud images will be purged, allowing this receipt to be scanned and used again.',
    hi: 'क्या आप वाकई इस रसीद को सिस्टम से हमेशा के लिए हटाना चाहते हैं?\nसभी रसीद डेटा और क्लाउड इमेज हटा दिए जाएंगे, जिससे इस रसीद का दोबारा उपयोग किया जा सकेगा।',
  );
  String get invoiceDeletedSuccess => _t(
    ar: 'تم حذف الفاتورة بنجاح وإلغاء قفل البون من قاعدة البيانات.',
    en: 'Invoice deleted successfully and receipt unlocked.',
    hi: 'रसीद सफलतापूर्वक हटा दी गई और अनलॉक हो गई।',
  );
  String get invoiceDeletedError => _t(
    ar: 'حدث خطأ أثناء حذف الفاتورة، يرجى المحاولة مرة أخرى.',
    en: 'Failed to delete invoice. Please try again.',
    hi: 'रसीद हटाने में त्रुटि हुई। कृपया पुनः प्रयास करें।',
  );
  String get deleteInvoiceNoStockRowTitle => _t(
    ar: 'الهدية مش هترجع للرصيد',
    en: 'The gift cannot go back to stock',
    hi: 'उपहार स्टॉक में वापस नहीं जा सकता',
  );
  String deleteInvoiceNoStockRowMsg(String gifts) => _t(
    ar: 'الفاتورة لسه ما اتمسحتش. مفيش رصيد لـ ($gifts) في فرع الفاتورة نرجّع عليه.\nتمسح الفاتورة من غير ما الهدية ترجع للرصيد؟',
    en: 'The invoice is not deleted yet. Its branch has no stock row for ($gifts) to return to.\nDelete it without returning the gift?',
    hi: 'रसीद अभी हटाई नहीं गई है। इसकी शाखा में ($gifts) के लिए कोई स्टॉक पंक्ति नहीं है।\nक्या उपहार लौटाए बिना इसे हटाएं?',
  );
  String get deletingInvoiceProgress => _t(
    ar: 'جاري حذف الفاتورة وتفريغ بيانات البون...',
    en: 'Deleting invoice and clearing receipt data...',
    hi: 'रसीद हटाई जा रही है और डेटा खाली किया जा रहा है...',
  );
  String get stepAiSettings => _t(ar: '5. إعدادات الذكاء الاصطناعي (AI Prompt & OCR)', en: '5. AI Prompt & Verification Settings', hi: '5. एआई प्रॉम्ट और सत्यापन सेटिंग्स');
  String get campaignNameField => _t(ar: 'اسم الحملة (مثال: مهرجان المراعي)', en: 'Campaign Name (e.g. Almarai Fest)', hi: 'अभियान का नाम (उदा. अलमराई फेस्ट)');
  String get targetCompanyField => _t(ar: 'الشركة الراعية المستهدفة', en: 'Target Sponsor Company', hi: 'लक्षित प्रायोजक कंपनी');
  String get minSpendField => _t(ar: 'الحد الأدنى للشراء المؤهل', en: 'Minimum Spend Requirement', hi: 'न्यूनतम खरीदारी राशि');
  String get selectGameTypeField => _t(ar: 'نوع اللعبة التفاعلية', en: 'Interactive Game Type', hi: 'गेम का प्रकार');
  String get submitCreateCampaignBtn => _t(ar: 'حفظ وتفعيل الحملة فوراً', en: 'Save & Launch Campaign', hi: 'अभियाن सहेजें और शुरू करें');

  // ---------------------------------------------------------------------------
  // 10. Agent 7: Company Gifts & Stock (هدايا الشركات)
  // ---------------------------------------------------------------------------
  String get giftsTitle => _t(ar: 'كتالوج هدايا وجوائز الشركات', en: 'Company Master Gifts Catalog', hi: 'कंपनी मास्टर उपहार कैटलॉग');
  String get giftsSubtitle => _t(
    ar: 'تعريف وتوحيد مسميات الهدايا والجوائز وقسائم المشتريات المعتمدة لكل شركة',
    en: 'Define and standardize official company gifts, physical products, and vouchers',
    hi: 'कंपनी उपहारों, उत्पादों और वाउचर को परिभाषित और मानकीकृत करें',
  );
  String get addGiftCardTitle => _t(ar: 'إضافة هدية أو فواتشر للكتالوج المعتمد', en: 'Add Gift or Voucher to Master Catalog', hi: 'मास्टर कैटलॉग में उपहार या वाउचर जोड़ें');
  String get registeredGiftsTableTitle => _t(ar: 'كتالوج الهدايا والجوائز المعتمدة للشركة', en: 'Approved Gifts Catalog for Company', hi: 'कंपनी के लिए स्वीकृत उपहार सूची');
  String get giftNameField => _t(ar: 'اسم الهدية / المنتج', en: 'Gift / Product Name', hi: 'उपहार / उत्पाद का नाम');
  String get giftQuantityField => _t(ar: 'الكمية المتاحة (المخزون)', en: 'Available Quantity (Stock)', hi: 'उपलब्ध मात्रा (स्टॉक)');
  String get giftWinProbabilityField => _t(ar: 'وزن / نسبة الفوز (Probability Weight)', en: 'Winning Probability Weight', hi: 'जीतने की संभावना (वेट)');
  String get giftDescriptionField => _t(ar: 'وصف الهدية وكيفية الاستلام', en: 'Reward Description & Redemption Terms', hi: 'उपहार का विवरण');

  // ---------------------------------------------------------------------------
  // 11. Agent 8: Game Types & Mechanics (أنواع الألعاب)
  // ---------------------------------------------------------------------------
  String get gameTypesTitle => _t(ar: 'أنواع الألعاب والمسابقات التفاعلية', en: 'Interactive Game Types & Mechanics', hi: 'इंटरैक्टिव खेल और प्रतियोगिताएं');
  String get gameTypesSubtitle => _t(
    ar: 'استعراض أنواع الألعاب المتاحة في المنظومة وطريقة عمل كل منها وتجربة العميل',
    en: 'Explore available gamification mechanics, prize animations, and customer flow',
    hi: 'उपलब्ध खेलों, पुरस्कार एनिमेशन और ग्राहक अनुभव का अन्वेषण करें',
  );
  String get gameWheelTitle => _t(ar: 'عجلة الحظ الدائرية', en: 'Spin the Wheel', hi: 'भाग्य का पहिया (Spin the Wheel)');
  String get gameWheelDesc => _t(
    ar: 'يقوم العميل بتدوير عجلة تحتوي على الهدايا المخصصة للحملة. تتوقف العجلة عشوائياً على إحدى الهدايا المتاحة ويفوز بها فوراً.',
    en: 'Customer spins an interactive wheel loaded with campaign gifts, landing on a winning reward.',
    hi: 'ग्राहक अभियान उपहारों से भरा एक पहिया घुमाता है और जीतने वाले पुरस्कार पर रुकता है।',
  );
  String get gameScratchTitle => _t(ar: 'امسح واربح الرقمية', en: 'Scratch & Win', hi: 'स्क्रैच करें और जीतें (Scratch & Win)');
  String get gameScratchDesc => _t(
    ar: 'يقوم العميل بخدش بطاقة رقمية تفاعلية لكشف الهدية المخفية تحتها بحركات السحب السلسة.',
    en: 'Customer rubs a digital scratch card with touch gestures to reveal the hidden reward.',
    hi: 'ग्राहक छिपे हुए पुरस्कार को उजागर करने के लिए डिजिटल कार्ड को स्क्रैच करता है।',
  );
  String get gameBoxTitle => _t(ar: 'الصندوق الغامض', en: 'Mystery Box', hi: 'रहस्यमयी बॉक्स (Mystery Box)');
  String get gameBoxDesc => _t(
    ar: 'يختار العميل أحد الصناديق الثلاثة المغلقة ليفتح الصندوق مع تأثيرات بصرية وصوتية مبهجة.',
    en: 'Customer picks one of three mystery gift boxes to unveil the surprise gift.',
    hi: 'ग्राहक सरप्राइज गिफ्ट पाने के लिए तीन रहस्यमयी बॉक्सों में से एक चुनता है।',
  );
  String get gameDirectGiftTitle => _t(ar: 'الهدية الفورية المباشرة', en: 'Direct Instant Gift', hi: 'प्रत्यक्ष तत्काल उपहार (Direct Instant Gift)');
  String get gameDirectGiftSubtitle => _t(
    ar: 'هدية ترويجية ثابتة ومضمونة لكل متسوق مستوفٍ للشروط',
    en: 'Guaranteed designated promotional gift for every qualified shopper',
    hi: 'प्रत्येक योग्य खरीदार के लिए गारंटीकृत प्रचार उपहार',
  );
  String get gameDirectGiftDesc => _t(
    ar: 'يحصل العميل على هدية ترويجية محددة فور التحقق من استيفاء الفاتورة للشروط دون الحاجة للدخول في قرعة أو سحب عشوائي.',
    en: 'Customer instantly receives a designated promotional gift upon receipt verification without any random draw or chance game.',
    hi: 'रसीद सत्यापन के बाद ग्राहक को बिना किसी यादृच्छिक ड्रॉ के तुरंत एक निर्दिष्ट उपहार मिलता है।',
  );
  String get gameChooseGiftTitle => _t(ar: 'اختر هديتك (شبكة الاختيارات)', en: 'Choose Your Gift (Choice Grid)', hi: 'अपना उपहार चुनें (Choose Your Gift)');
  String get gameChooseGiftSubtitle => _t(
    ar: 'حرية اختيار الهدية المفضلة من بين مجموعة هدايا تفاعلية معتمدة',
    en: 'Freedom to pick the preferred gift from a curated interactive gift grid',
    hi: 'सत्यापित उपहारों के ग्रिड से अपना पसंदीदा उपहार चुनने की स्वतंत्रता',
  );
  String get gameChooseGiftDesc => _t(
    ar: 'تظهر للعميل بطاقات ومربعات تفاعلية بكافة الهدايا المتوفرة في الحملة والفرع، ليختار بنفسه الهدية التي تناسبه بلمسة واحدة وتأكيد فوري دون اعتماد على الحظ.',
    en: 'Customer is presented with a responsive grid of available campaign gifts to freely pick and confirm their favorite reward with a single tap.',
    hi: 'ग्राहक को उपलब्ध अभियान उपहारों का एक इंटरैक्टिव ग्रिड दिखाया जाता है ताकि वह बिना किसी भाग्य पर निर्भर हुए एक स्पर्श में अपना पसंदीदा उपहार चुन सके।',
  );
  String get chooseYourGiftPrompt => _t(ar: 'انقر على هديتك المفضلة للاختيار', en: 'Tap your favorite gift to select', hi: 'चुनने के लिए अपने पसंदीदा उपहार पर टैप करें');
  String get confirmGiftSelection => _t(ar: 'تأكيد اختيار الهدية', en: 'Confirm Gift Selection', hi: 'उपहार चयन की पुष्टि करें');
  String get selectGiftForChance => _t(ar: 'اختر الهدية للفرصة رقم', en: 'Select gift for chance #', hi: 'अवसर # के लिए उपहार चुनें');
  String get claimDirectGift => _t(ar: 'تسليم الهدية للعميل', en: 'Handover Gift to Customer', hi: 'ग्राहक को उपहार सौंपें');
  String get directGiftQuantity => _t(ar: 'الكمية المستحقة', en: 'Claim Quantity', hi: 'हकदार मात्रा');
  String get testGameAction => _t(ar: 'تجربة اللعبة (ديمو تفاعلي)', en: 'Play Game (Live Demo)', hi: 'गेम टेस्ट करें (लाइव डेमो)');
  String get demoModeBannerTitle => _t(ar: 'وضع المحاكاة والتجربة الحية (Demo Simulation)', en: 'Live Interactive Simulation (Demo Mode)', hi: 'लाइव इंटरैक्टिव सिमुलेशन (डेमो मोड)');
  String get demoModeBannerDesc => _t(
    ar: 'هذه محاكاة حية لطريقة ظهور وتفاعل اللعبة مع العميل دون التأثير على رصيد المخزون الفعلي.',
    en: 'This is a live simulation of the customer gameplay experience without affecting live prize inventory.',
    hi: 'यह वास्तविक स्टॉक को प्रभावित किए बिना ग्राहक अनुभव का एक लाइव सिमुलेशन है।',
  );
  String get demoExitBtn => _t(ar: 'إنهاء الديمو والعودة', en: 'Exit Demo', hi: 'डेमो समाप्त करें');
  
  // ---------------------------------------------------------------------------
  // 14.0 Branch Stock Balances System (منظومة تغذية وتوزيع أرصدة الفروع)
  // ---------------------------------------------------------------------------
  String get branchBalancesNavTitle => _t(
    ar: 'الأرصدة',
    en: 'Branch Balances',
    hi: 'शाखा शेष',
  );
  // Gift stock report tab (TAG-79). Arabic & English only: `hi` falls back to English.
  String get partnerNavGiftStock => _t(ar: 'مخزون الهدايا', en: 'Gift Stock', hi: 'Gift Stock');
  String get giftStockNavSubtitle => _t(
    ar: 'رصيد الهدايا لكل فرع ودفعات التوريد وسجل الحركات',
    en: 'Gift balances per branch, supply batches & movements',
    hi: 'Gift balances per branch, supply batches & movements',
  );
  String get giftStockNavTooltip => _t(
    ar: 'تقرير للعرض فقط لمخزون الهدايا وحركاته',
    en: 'Read-only report of gift stock and its movements',
    hi: 'Read-only report of gift stock and its movements',
  );
  // Brand portal branch filter (TAG-193).
  String get portalBranchPick => _t(ar: 'تحديد الفرع', en: 'Choose branch', hi: 'शाखा चुनें');
  String get portalBranchAll => _t(ar: 'كل الفروع', en: 'All branches', hi: 'सभी शाखाएं');
  String get portalAllDays => _t(ar: 'كل الأيام', en: 'All days', hi: 'सभी दिन');
  String get portalBranchShowAll => _t(ar: 'اعرض كل الفروع', en: 'Show all branches', hi: 'सभी शाखाएं दिखाएं');
  String get portalBranchPickHint => _t(
    ar: 'كل الأقسام والتصدير هيعرضوا الفرع ده بس، والاختيار بيفضل محفوظ.',
    en: 'Every section and export shows this branch only. The choice is saved.',
    hi: 'हर अनुभाग और निर्यात केवल यही शाखा दिखाएगा। चयन सहेजा जाता है।',
  );
  String get portalBranchSearch => _t(ar: 'ابحث عن فرع', en: 'Search branches', hi: 'शाखा खोजें');
  String get portalBranchNoResults => _t(ar: 'مفيش فرع بالاسم ده', en: 'No branch found', hi: 'कोई शाखा नहीं मिली');
  String portalBranchCode(String code) => _t(ar: 'كود $code', en: 'Code $code', hi: 'कोड $code');
  String portalBranchOnly(String name) {
    final arName = name.trim().startsWith('فرع') ? name.trim() : 'فرع ${name.trim()}';
    return _t(ar: '$arName بس', en: '$name only', hi: 'केवल $name');
  }

  String portalBranchUnknownReceipts(int count, int accepted) => _t(
    ar: '$count فاتورة فرعها مش معروف ومش محسوبة هنا${accepted > 0 ? ' (منها $accepted مقبولة)' : ''}',
    en: '$count invoices with no known branch are not counted here${accepted > 0 ? ' ($accepted accepted)' : ''}',
    hi: '$count इनवॉइस की शाखा अज्ञात है, यहां शामिल नहीं${accepted > 0 ? ' ($accepted स्वीकृत)' : ''}',
  );
  /// Where the section counts accepted invoices only.
  String portalBranchUnknownAccepted(int count) => _t(
    ar: '$count فاتورة مقبولة فرعها مش معروف ومش محسوبة هنا',
    en: '$count accepted invoices with no known branch are not counted here',
    hi: '$count स्वीकृत इनवॉइस की शाखा अज्ञात है, यहां शामिल नहीं',
  );
  String get portalBranchSharedStock => _t(
    ar: 'رصيد الهدايا في الحملة دي مشترك لكل الفروع، مش متقسم على فرع',
    en: 'This campaign shares its gift stock between all branches',
    hi: 'इस अभियान का उपहार स्टॉक सभी शाखाओं में साझा है',
  );
  String portalBranchNotInCampaign(String name) {
    final arName = name.trim().startsWith('فرع') ? name.trim() : 'فرع ${name.trim()}';
    return _t(
      ar: '$arName مش في الحملة دي',
      en: '$name is not in this campaign',
      hi: '$name इस अभियान में नहीं है',
    );
  }

  String get portalBranchCompanyLevel => _t(
    ar: 'على مستوى الشركة، مش الفرع',
    en: 'Company level, not this branch',
    hi: 'कंपनी स्तर पर, इस शाखा का नहीं',
  );
  // The rep's own branch, a helper on the receipt page (TAG-198).
  static String _arabicGifts(int n) => arabicCount(
    n,
    one: 'هدية واحدة',
    two: 'هديتين',
    few: 'هدايا',
    many: 'هدية',
  );
  String get repBranchOptional => _t(
    ar: 'حدد فرعك (اختياري)',
    en: 'Choose your branch (optional)',
    hi: 'अपनी शाखा चुनें (वैकल्पिक)',
  );
  String repBranchName(String name) => _t(ar: _arabicBranch(name), en: name, hi: name);
  String get repBranchSheetTitle => _t(ar: 'فرعك فين؟', en: 'Which branch are you in?', hi: 'आप किस शाखा में हैं?');
  String get repBranchSheetHint => _t(
    ar: 'مرة واحدة، ويفضل محفوظ على الموبايل ده',
    en: 'Choose once. It stays saved on this phone.',
    hi: 'एक बार चुनें। यह इस फ़ोन पर सहेजा रहता है।',
  );
  String get repBranchClear => _t(ar: 'إلغاء التحديد', en: 'Clear', hi: 'चयन हटाएं');
  String repBranchLeft(int n) => n <= 0
      ? _t(ar: 'مفيش رصيد هدايا', en: 'No gifts left', hi: 'कोई उपहार नहीं बचा')
      : _t(ar: 'متبقي ${_arabicGifts(n)}', en: n == 1 ? '1 gift left' : '$n gifts left', hi: '$n उपहार बचे');
  String repBranchSharedLeft(int n) => n <= 0
      ? repBranchLeft(n)
      : _t(
          ar: 'رصيد مشترك: ${_arabicGifts(n)}',
          en: 'Shared stock: $n',
          hi: 'साझा स्टॉक: $n',
        );
  String repBranchLeftAllOffers(int n) => n <= 0
      ? repBranchLeft(n)
      : _t(
          ar: '${repBranchLeft(n)} لكل العروض',
          en: '${repBranchLeft(n)} in all offers',
          hi: 'सभी ऑफ़र में ${repBranchLeft(n)}',
        );
  String repBranchMismatchTitle(List<String> receipt) => _t(
    ar: 'الفاتورة من ${receipt.map(_arabicBranch).join(' و')}',
    en: 'The receipt is from ${receipt.join(' and ')}',
    hi: 'बिल ${receipt.join(' और ')} का है',
  );
  String repBranchMismatchBody(String mine, List<String> receipt) => _t(
    ar: 'إنت محدد ${_arabicBranch(mine)}. الهدية هتتخصم من رصيد ${receipt.map(_arabicBranch).join(' و')}، زي ما مكتوب في الفاتورة.',
    en: 'You chose $mine. The gift comes from the stock of ${receipt.join(' and ')}, as printed on the receipt.',
    hi: 'आपने $mine चुना है। उपहार ${receipt.join(' और ')} के स्टॉक से जाएगा, जैसा बिल पर छपा है।',
  );
  String get repBranchContinue => _t(ar: 'كمّل', en: 'Continue', hi: 'जारी रखें');
  String get repBranchChange => _t(ar: 'غيّر فرعي', en: 'Change my branch', hi: 'मेरी शाखा बदलें');

  // TAG-236: «الفواتير» and «الرصيد» ask for the branch before they load.
  String get branchFirstTitle => _t(ar: 'اختار الفرع الأول', en: 'Choose the branch first', hi: 'पहले शाखा चुनें');
  String get branchFirstHint => _t(
    ar: 'مفيش حاجة بتتحمّل قبل ما تختار',
    en: 'Nothing loads before you choose',
    hi: 'चुनने से पहले कुछ लोड नहीं होता',
  );
  String get branchFirstAll => _t(ar: 'كل الفروع', en: 'All branches', hi: 'सभी शाखाएं');
  String get branchFirstAllSlower => _t(ar: 'كل الفروع (أبطأ)', en: 'All branches (slower)', hi: 'सभी शाखाएं (धीमा)');
  String get branchFirstChange => _t(ar: 'تغيير', en: 'Change', hi: 'बदलें');
  String branchPinOfferTitle(String name) => _t(
    ar: 'تثبّت ${_arabicBranch(name)}؟',
    en: 'Pin $name?',
    hi: '$name को पिन करें?',
  );
  String get branchPinOfferBody => _t(
    ar: 'المرة الجاية هيفتح عليه على طول',
    en: 'Next time it opens on this branch',
    hi: 'अगली बार सीधे यही शाखा खुलेगी',
  );
  String get branchPinOfferYes => _t(ar: 'تثبيت', en: 'Pin', hi: 'पिन करें');
  String get branchPinOfferNo => _t(ar: 'مش دلوقتي', en: 'Not now', hi: 'अभी नहीं');
  String get receiptWithoutBranch => _t(ar: 'من غير فرع محدد', en: 'No branch set', hi: 'शाखा तय नहीं');
  String get receiptUnderReview => _t(ar: 'تحت المراجعة', en: 'Under review', hi: 'समीक्षा में');
  String receiptsNewestOnly(int count) => _t(
    ar: 'دي أحدث $count فاتورة، والأرقام والبحث عليهم بس. وفيه أقدم.',
    en: 'These are the newest $count receipts; numbers and search cover them only. There are older ones.',
    hi: 'ये सबसे नई $count रसीदें हैं; संख्या और खोज केवल इन्हीं पर है। पुरानी भी हैं।',
  );

  String get portalBranchReadOnlyStock => _t(
    ar: 'أرصدة الفرع للعرض بس. للتعديل اعرض كل الفروع.',
    en: 'Branch balances are view only. Show all branches to edit.',
    hi: 'शाखा शेष केवल देखने के लिए है। संपादन हेतु सभी शाखाएं दिखाएं।',
  );
  String get balancesCampaignDeleted => _t(
    ar: 'الحملة اللي كنت فاتحها اتمسحت',
    en: 'The campaign you had open was deleted',
    hi: 'आपका खुला अभियान हटा दिया गया',
  );
  String get balancesCampaignDeletedHint => _t(
    ar: 'أي أرقام كتبتها وما حفظتهاش مش هتتحفظ على حملة تانية.',
    en: 'Numbers you typed and did not save will not go to another campaign.',
    hi: 'जो संख्याएं सहेजी नहीं गईं, वे किसी दूसरे अभियान में नहीं जाएंगी।',
  );
  String get balancesShowOtherCampaigns => _t(
    ar: 'اعرض باقي الحملات',
    en: 'Show other campaigns',
    hi: 'अन्य अभियान दिखाएं',
  );
  String get branchBalancesNavSubtitle => _t(
    ar: 'تغذية وتوزيع أرصدة الهدايا والقسائم على الفروع',
    en: 'Direct gift & voucher quota allocation across branches',
    hi: 'शाखाओं में प्रत्यक्ष उपहार और वाउचर कोटा आवंटन',
  );
  String get branchBalancesNavTooltip => _t(
    ar: 'المكان المركزي لتغذية وتحديد أرصدة الهدايا لكافة الفروع ومتابعة السحب',
    en: 'Central hub for feeding branch gift quotas and tracking live claims',
    hi: 'शाखा उपहार कोटा खिलाने और वास्तविक समय के दावों को ट्रैक करने का केंद्रीय केंद्र',
  );
  String get saveAllBalancesBtn => _t(
    ar: 'حفظ وتثبيت كافة الأرصدة',
    en: 'Save & Sync All Balances',
    hi: 'सभी शेष राशि सहेजें',
  );
  String get bulkDistributeTitle => _t(
    ar: 'شريط التوزيع الموحد السريع',
    en: 'Quick Bulk Distribution',
    hi: 'त्वरित थोक वितरण',
  );
  String get applyToAllBranchesBtn => _t(
    ar: 'تطبيق موحد على كافة الفروع',
    en: 'Apply to All Branches',
    hi: 'सभी शाखाओं पर लागू करें',
  );
  String get matrixGridView => _t(
    ar: 'كشف مصفوفة الفروع',
    en: 'Branch Matrix Grid',
    hi: 'शाखा मैट्रिक्स ग्रिड',
  );
  String get branchCardsView => _t(
    ar: 'بطاقات الفروع',
    en: 'Branch Cards',
    hi: 'शाखा कार्ड',
  );

  // ---------------------------------------------------------------------------
  // 15.0 Daily Branch Sales & Disbursals System (منظومة المبيعات وسحب الهدايا اليومي)
  // ---------------------------------------------------------------------------
  String get dailyBranchSalesNavTitle => _t(
    ar: 'المبيعات اليومية',
    en: 'Daily Sales & Gifts',
    hi: 'दैनिक बिक्री और उपहार',
  );
  String get dailyBranchSalesNavSubtitle => _t(
    ar: 'متابعة المبيعات والهدايا المنصرفة يومياً لكل فرع',
    en: 'Daily sales revenue and gift disbursals per branch',
    hi: 'प्रत्येक शाखा में दैनिक बिक्री और उपहार वितरण',
  );
  String get dailyBranchSalesNavTooltip => _t(
    ar: 'كشف تحليلي مفصل للمبيعات اليومية وتوزيع الهدايا والقسائم عبر أيام الفعالية',
    en: 'Detailed daily sales breakdown & gift disbursals across campaign days',
    hi: 'अभियान के दिनों में विस्तृत दैनिक बिक्री और उपहार वितरण विवरण',
  );
  String get syncAndBackfillDailySalesBtn => _t(
    ar: 'مزامنة وترميم السجلات',
    en: 'Sync & Backfill Daily Logs',
    hi: 'दैनिक लॉग सिंक और रीफ्रेश करें',
  );
  String get dailySalesTotalKpi => _t(
    ar: 'إجمالي مبيعات اليوم',
    en: 'Today\'s Total Sales',
    hi: 'आज की कुल बिक्री',
  );
  String get dailyInvoicesCountKpi => _t(
    ar: 'عدد الفواتير المنفذة',
    en: 'Invoices Processed',
    hi: 'संसाधित चालान',
  );
  String get dailyGiftsDisbursedKpi => _t(
    ar: 'إجمالي الهدايا المنصرفة',
    en: 'Gifts Handed Over',
    hi: 'वितरित कुल उपहार',
  );
  String get dailyVouchersValueKpi => _t(
    ar: 'قيمة الفواتشرات المنصرفة',
    en: 'Vouchers Disbursed',
    hi: 'वितरित वाउचर मूल्य',
  );
  String get prevDayBtn => _t(
    ar: 'اليوم السابق',
    en: 'Previous Day',
    hi: 'पिछला दिन',
  );
  String get nextDayBtn => _t(
    ar: 'اليوم التالي',
    en: 'Next Day',
    hi: 'अगला दिन',
  );
  String get todayBtn => _t(
    ar: 'اليوم الحالي',
    en: 'Today',
    hi: 'आज',
  );
  String get allCampaignDaysBtn => _t(
    ar: 'إجمالي أيام الحملة',
    en: 'All Campaign Days',
    hi: 'अभियान के सभी दिन',
  );
  String get branchSalesShareCol => _t(
    ar: 'نسبة مساهمة الفرع',
    en: 'Branch Share',
    hi: 'शाखा योगदान',
  );
  String get topProductsDailyTitle => _t(
    ar: 'أكثر المنتجات مبيعاً اليوم',
    en: 'Top Selling Products Today',
    hi: 'आज के सबसे अधिक बिकने वाले उत्पाद',
  );
  String get playAgainDemo => _t(ar: 'تجربة مرة أخرى 🔄', en: 'Try Again 🔄', hi: 'पुनः प्रयास करें 🔄');
  String get mysteryBoxInstruction => _t(
    ar: 'المس أحد الصناديق الثلاثة لفتحه واكتشاف هديتك المفاجئة!',
    en: 'Tap one of the three mystery gift boxes to open it and reveal your surprise reward!',
    hi: 'अपना सरप्राइज उपहार प्रकट करने के लिए तीन में से किसी एक बॉक्स पर टैप करें!',
  );
  String get mysteryBoxSubtitle => _t(
    ar: 'الصندوق الغامض — اختر واكشف جائزتك',
    en: 'Mystery Box — Choose & Reveal Reward',
    hi: 'रहस्यमयी बॉक्स — चुनें और जीतें',
  );
  String get directGiftDemoSuccess => _t(
    ar: 'تمت محاكاة تسليم الهدية بنجاح!',
    en: 'Gift handover simulated successfully!',
    hi: 'उपहार सौंपने का सिमुलेशन सफल रहा!',
  );
  String get directGiftCustomerCongrats => _t(
    ar: 'مبروك! استحققت الهدية الفورية',
    en: 'Congratulations! You earned the instant gift',
    hi: 'बधाई हो! आप तत्काल उपहार के हकदार हैं',
  );
  String get directGiftCustomerVerified => _t(
    ar: 'تم التحقق من الفاتورة بنجاح واستيفاء شروط العرض الترويجي.',
    en: 'Receipt verified successfully and all promotion terms met.',
    hi: 'रसीद का सफलतापूर्वक सत्यापन किया गया और प्रचार की शर्तें पूरी हुईं।',
  );
  String get directGiftCustomerHandoverNote => _t(
    ar: 'يرجى استلام هديتك المعتمدة من ممثل الشركة في الفرع.',
    en: 'Please receive your approved gift from the company representative in the branch.',
    hi: 'कृपया शाखा में कंपनी प्रतिनिधि से अपना स्वीकृत उपहार प्राप्त करें।',
  );
  String get promoterLowStockWarningSingle => _t(
    ar: '⚠️ تنبيه للمندوب: متبقي قطعة واحدة فقط من هذا الصنف في المخزون!',
    en: '⚠️ Promoter Alert: Only 1 unit remaining in stock!',
    hi: '⚠️ प्रमोटर चेतावनी: स्टॉक में केवल 1 इकाई शेष है!',
  );
  String get promoterLowStockWarningDouble => _t(
    ar: '⚠️ تنبيه للمندوب: متبقي قطعتان فقط من هذا الصنف في المخزون!',
    en: '⚠️ Promoter Alert: Only 2 units remaining in stock!',
    hi: '⚠️ प्रमोटر चेतावनी: स्टॉक में केवल 2 इकाइयां शेष हैं!',
  );
  String get directGiftOutOfStock => _t(
    ar: 'تم نفاد مخزون هذه الهدية بالفرع، يرجى مراجعة المشرف.',
    en: 'This gift is currently out of stock at the branch. Please check with supervisor.',
    hi: 'यह उपहार वर्तमान में शाखा में समाप्त हो गया है। कृपया पर्यवेक्षक से संपर्क करें।',
  );
  String directGiftOutOfStockAtBranch(String branchName) => _t(
    ar: 'تم نفاد مخزون هذه الهدية من ($branchName)، يرجى مراجعة المشرف.',
    en: 'This gift is out of stock at ($branchName). Please check with supervisor.',
    hi: '($branchName) में यह उपहार समाप्त हो गया है। कृपया पर्यवेक्षक से संपर्क करें।',
  );

  // ---------------------------------------------------------------------------
  // 12. Client Portal / Promoter Flow
  // ---------------------------------------------------------------------------
  String get clientWelcomeTitle => _t(ar: 'أهلاً بك في العرض الترويجي', en: 'Welcome to the Promotion', hi: 'प्रचार अभियान में आपका स्वागत है');
  String get uploadReceiptPrompt => _t(ar: 'التقط صورة الفاتورة للمشاركة في السحب', en: 'Take a photo of your receipt to participate', hi: 'भाग लेने के लिए अपनी रसीद की फोटो लें');
  String get scanReceiptBtn => _t(ar: 'تصوير الفاتورة الآن', en: 'Scan Receipt Now', hi: 'रसीद स्कैन करें');
  String get analyzingReceiptMsg => _t(ar: 'جاري فحص الفاتورة والتحقق بالذكاء الاصطناعي...', en: 'AI is analyzing and verifying your receipt...', hi: 'एआई आपकी रसीद का सत्यापन कर रहा है...');
  String get congratulationsWon => _t(ar: 'مبروك! لقد فزت بجائزة قيمة!', en: 'Congratulations! You won a prize!', hi: 'बधाई हो! आपने एक शानदार उपहार जीता है!');
  String get claimPrizeBtn => _t(ar: 'استلام الجائزة من المندوب', en: 'Claim Prize from Promoter', hi: 'प्रमोटर से पुरस्कार प्राप्त करें');

  // ---------------------------------------------------------------------------
  // 13. Enterprise Invoices Log & Audit (سجل الفواتير وتدقيق المنتجات)
  // ---------------------------------------------------------------------------
  String get allCampaigns => _t(ar: 'كافة الحملات', en: 'All Campaigns', hi: 'सभी अभियान');
  String get filterByCampaign => _t(ar: 'تصفية حسب الحملة / الفعالية', en: 'Filter by Campaign / Event', hi: 'अभियान / इवेंट द्वारा फ़िल्टर करें');
  String get filterByDate => _t(ar: 'نطاق التاريخ', en: 'Date Range', hi: 'दिनांक सीमा');
  String get filterToday => _t(ar: 'اليوم', en: 'Today', hi: 'आज');
  String get filterLast7Days => _t(ar: 'آخر 7 أيام', en: 'Last 7 Days', hi: 'पिछले 7 दिन');
  String get filterThisMonth => _t(ar: 'هذا الشهر', en: 'This Month', hi: 'इस महीने');
  String get filterCustomDate => _t(ar: 'مخصص...', en: 'Custom...', hi: 'कस्टम...');
  String get searchReceiptPlaceholder => _t(
    ar: 'ابحث برقم الفاتورة، اسم العميل، الهاتف، أو الفرع...',
    en: 'Search by receipt #, customer, phone, or branch...',
    hi: 'रसीद संख्या, ग्राहक, फोन या शाखा द्वारा खोजें...',
  );
  String get totalReceiptsCount => _t(ar: 'إجمالي الفواتير المفحوصة', en: 'Total Invoices Audited', hi: 'कुल ऑडिट की गई रसीदें');
  String get totalPromotionalSales => _t(ar: 'إجمالي مبيعات منتجات العرض', en: 'Total Promotional Sales', hi: 'कुल प्रचार बिक्री');
  String get totalItemsPurchased => _t(ar: 'إجمالي الأصناف المستخرجة', en: 'Total Items Extracted', hi: 'कुल निकाले गए उत्पाद');
  String get avgAiSpeed => _t(ar: 'متوسط سرعة الفحص (AI)', en: 'Avg AI Verification Speed', hi: 'औसत एआई सत्यापन गति');
  String get viewReceiptProducts => _t(ar: 'عرض الأصناف والباركود', en: 'View Items & Barcodes', hi: 'उत्पाद और बारकोड देखें');
  String get viewOriginalPhoto => _t(ar: 'معاينة صورة الفاتورة', en: 'View Receipt Photo', hi: 'रसीद फोटो देखें');
  String get exportCsvBtn => _t(ar: 'CSV', en: 'CSV', hi: 'CSV');
  String get productNameCol => _t(ar: 'اسم المنتج', en: 'Product Name', hi: 'उत्पाद का नाम');
  String get barcodeCol => _t(ar: 'الباركود', en: 'Barcode', hi: 'बारकोड');
  String get quantityCol => _t(ar: 'الكمية', en: 'Qty', hi: 'मात्रा');
  String get unitPriceCol => _t(ar: 'السعر', en: 'Price', hi: 'मूल्य');
  String get totalPriceCol => _t(ar: 'الإجمالي', en: 'Total', hi: 'कुल');
  String get itemCategoryCol => _t(ar: 'حالة الصنف', en: 'Item Status', hi: 'उत्पाद स्थिति');
  String get includedInPromo => _t(ar: 'مشمول بالعرض', en: 'Promo Target', hi: 'प्रचार में शामिल');
  String get generalItem => _t(ar: 'صنف عام 🛒', en: 'General Item 🛒', hi: 'सामान्य उत्पाद 🛒');
  String get noBarcodesAvailable => _t(ar: 'غير مسجل بالكتالوج', en: 'Not In Catalog', hi: 'कैटलॉग में नहीं');
  String get receiptDetailsTitle => _t(ar: 'تفاصيل الفاتورة والأصناف', en: 'Receipt Details & Items', hi: 'रसीद विवरण और उत्पाद');
  String get receiptImageDialogTitle => _t(ar: 'صورة الفاتورة المرفوعة', en: 'Uploaded Receipt Photo', hi: 'अपलोड की गई रसीद फोटो');
  String get copyReceiptNumber => _t(ar: 'نسخ رقم الفاتورة', en: 'Copy Receipt Number', hi: 'रसीद संख्या कॉपी करें');
  String get receiptNumberCopied => _t(ar: 'تم نسخ رقم الفاتورة بنجاح', en: 'Receipt number copied', hi: 'रसीद संख्या कॉपी की गई');
  String get itemsCountLabel => _t(ar: 'أصناف', en: 'items', hi: 'उत्पाद');
  String get clearFiltersBtn => _t(ar: 'مسح الفلاتر', en: 'Clear Filters', hi: 'फ़िल्टर साफ़ करें');
  String get noMatchingInvoices => _t(ar: 'لا توجد فواتير مطابقة لمعايير البحث الحالية.', en: 'No invoices match your current filter criteria.', hi: 'आपके वर्तमान फ़िल्टर मानदंडों से कोई रसीद मेल नहीं खाती।');
  String get companyField => _t(ar: 'الشركة', en: 'Company', hi: 'कंपनी');
  String get retailChainField => _t(ar: 'السلسلة التجارية', en: 'Retail Chain', hi: 'रिटेल चेन');
  String get branchField => _t(ar: 'الفرع', en: 'Branch', hi: 'शाखा');
  String get customerNameField => _t(ar: 'اسم العميل', en: 'Customer Name', hi: 'ग्राहक का नाम');
  String get customerPhoneField => _t(ar: 'رقم الهاتف', en: 'Phone Number', hi: 'फ़ोन नंबर');

  // Rejection reasons & Smart Re-verification actions
  String get recheckInvoiceAction => _t(ar: 'إعادة الفحص', en: 'Re-verify', hi: 'पुنः जाँचें');
  String get recheckInvoiceTooltip => _t(
    ar: 'إعادة فحص الفاتورة ومطابقتها لشروط الحملة المحدثة',
    en: 'Re-verify receipt against updated campaign conditions',
    hi: 'अद्यतन अभियान शर्तों के विरुद्ध रसीद की पुनः जाँच करें',
  );
  String get rejectionReasonLabel => _t(ar: 'سبب الرفض:', en: 'Rejection Reason:', hi: 'अस्वीकृति का कारण:');
  String get recheckSuccessTitle => _t(
    ar: 'تم قبول الفاتورة بنجاح!',
    en: 'Receipt Approved Successfully!',
    hi: 'रसीद सफलतापूर्वक स्वीकृत!',
  );
  String get recheckSuccessMessage => _t(
    ar: 'أصبحت الفاتورة مطابقة لكافة الشروط والأحكام المعتمدة.',
    en: 'The receipt now meets all campaign terms and rules.',
    hi: 'रसीद अब सभी अभियान नियमों और शर्तों को पूरा करती है।',
  );
  String get recheckStillRejectedMessage => _t(
    ar: 'لا تزال الفاتورة غير مستوفية لشروط الحملة',
    en: 'Receipt still does not satisfy campaign requirements',
    hi: 'रसीद अभी भी अभियान आवश्यकताओं को पूरा नहीं करती है',
  );
  String get quickRecheckTitle => _t(
    ar: 'فحص سريع للقواعد الحالية',
    en: 'Quick Rule Re-Match',
    hi: 'त्वरित नियम मिलान',
  );
  String get quickRecheckSubtitle => _t(
    ar: 'إعادة تدقيق الأصناف والفرع ضد شروط الحملة المحدثة (لحظي)',
    en: 'Re-audit extracted items and branch against updated rules (Instant)',
    hi: 'अद्यतन नियमों के विरुद्ध निकाले गए उत्पादों और शाखा का पुनः ऑडिट (त्वरित)',
  );
  String get fullAiRecheckTitle => _t(
    ar: 'إعادة المسح الشامل بالذكاء الاصطناعي',
    en: 'Full AI Re-Scan (${AiConfig.fastTierModel})',
    hi: 'पूर्ण एआई पुनः स्कैन (${AiConfig.fastTierModel})',
  );
  String get fullAiRecheckSubtitle => _t(
    ar: 'إعادة قراءة صورة الفاتورة الأصلية بأحدث كتالوج وتوجيهات للذكاء الاصطناعي',
    en: 'Re-read original receipt image with updated catalog barcodes & directives',
    hi: 'अद्यतन कैटलॉग बारकोड और निर्देशों के साथ मूल रसीद छवि को फिर से पढ़ें',
  );
  String get recheckingReceiptLoading => _t(
    ar: 'جاري إعادة فحص الفاتورة...',
    en: 'Re-verifying receipt...',
    hi: 'रसीद की पुनः जाँच की जा रही है...',
  );

  // Promoter Invoices Dialog Date & Status filter strings
  String get pickDateOrRangeTitle => _t(
    ar: 'تحديد تاريخ أو فترة زمنية',
    en: 'Select Date or Range',
    hi: 'तारीख या अवधि चुनें',
  );
  String get singleDayOption => _t(
    ar: 'اختيار يوم محدد',
    en: 'Specific Single Day',
    hi: 'एक विशिष्ट दिन',
  );
  String get singleDaySubtitle => _t(
    ar: 'عرض فواتير يوم بعينه بالتقويم',
    en: 'View receipts for a specific day',
    hi: 'विशिष्ट दिन की रसीदें देखें',
  );
  String get dateRangeOption => _t(
    ar: 'اختيار فترة زمنية (من - إلى)',
    en: 'Date Range (From - To)',
    hi: 'तिथि सीमा (से - तक)',
  );
  String get dateRangeSubtitle => _t(
    ar: 'تحديد نطاق أيام مرن مع أنيميشن التحديد',
    en: 'Flexible range selection with animated highlight',
    hi: 'एनिमेटेड हाइलाइट के साथ लचीली रेंज',
  );
  String get filterAcceptedInvoices => _t(
    ar: 'المعتمدة',
    en: 'Approved',
    hi: 'स्वीकृत',
  );
  String get filterRejectedInvoices => _t(
    ar: 'المرفوضة',
    en: 'Rejected',
    hi: 'अस्वीकृत',
  );
  String get clearCustomDate => _t(
    ar: 'إلغاء التاريخ المخصص',
    en: 'Clear Custom Date',
    hi: 'कस्टम तारीख हटाएं',
  );

  // ---------------------------------------------------------------------------
  // Sound & Audio Effects (Material 3 & Google Sound System)
  // ---------------------------------------------------------------------------
  String get soundEffects => _t(ar: 'المؤثرات الصوتية', en: 'Sound Effects', hi: 'ध्वनि प्रभाव');
  String get soundEnabled => _t(ar: 'الأصوات مفعلة', en: 'Sound On', hi: 'ध्वनि चालू');
  String get soundMuted => _t(ar: 'كتم الأصوات', en: 'Mute Sound', hi: 'ध्वनि बंद');
  String get previewSound => _t(ar: 'معاينة الصوت', en: 'Preview Sound', hi: 'ध्वनि पूर्वावलोकन');
  String get volumeLevel => _t(ar: 'مستوى الصوت', en: 'Volume Level', hi: 'ध्वनि स्तर');
  String get gameSoundSettings => _t(ar: 'إعدادات صوتيات الألعاب', en: 'Game Audio Settings', hi: 'गेम ऑडियो सेटिंग्स');

  // ---------------------------------------------------------------------------
  // 14. Dual Links & Company Manager Portal
  // ---------------------------------------------------------------------------
  String get copyPromoterLink => _t(
    ar: 'نسخ رابط العميل / المندوب',
    en: 'Copy Promoter/Client Link',
    hi: 'प्रमोटر / ग्राहक लिंक कॉपी करें',
  );
  String get copyManagerPortalLink => _t(
    ar: 'نسخ رابط بوابة مدير الشركة',
    en: 'Copy Company Manager Link',
    hi: 'कंपनी प्रबंधक पोर्टल लिंक कॉपी करें',
  );
  String get previewManagerPortal => _t(
    ar: 'معاينة بوابة المدير',
    en: 'Preview Manager Portal',
    hi: 'प्रबंधक पोर्टल पूर्वावलोकन',
  );
  String get companyManagerPortalTitle => _t(
    ar: 'بوابة مدير وشريك الشركة',
    en: 'Company Manager & Partner Portal',
    hi: 'कंपनी प्रबंधक और भागीदार पोर्टल',
  );
  String get companyPortalSubtitle => _t(
    ar: 'لوحة المتابعة التنفيذية للتقارير والتحليلات وسجل الفواتير',
    en: 'Executive Dashboard for Analytics, Reports & Audited Invoices',
    hi: 'एनालिटिक्स, रिपोर्ट और ऑडिट किए गए चालानों के लिए कार्यकारी डैशबोर्ड',
  );
  String get companyScopeBanner => _t(
    ar: 'عرض تنفيذي مخصص ومحصور لحملات وفواتير شركتكم فقط',
    en: 'Dedicated executive view scoped exclusively to your company campaigns & invoices',
    hi: 'विशेष रूप से केवल आपकी कंपनी के अभियानों और चालानों के लिए समर्पित कार्यकारी दृश्य',
  );
  String get companyAllCampaigns => _t(
    ar: 'جميع حملات وفعاليات الشركة',
    en: 'All Company Campaigns & Events',
    hi: 'कंपनी के सभी अभियान और कार्यक्रम',
  );
  String get promoterLinkCopied => _t(
    ar: 'تم نسخ رابط المندوب والعميل بنجاح',
    en: 'Promoter & Client link copied successfully',
    hi: 'प्रमोटر और ग्राहक लिंक सफलतापूर्वक कॉपी किया गया',
  );
  String get managerPortalLinkCopied => _t(
    ar: 'تم نسخ رابط بوابة مدير الشركة بنجاح',
    en: 'Company Manager Portal link copied successfully',
    hi: 'कंपनी प्रबंधक पोर्टल लिंक सफलतापूर्वक कॉपी किया गया',
  );
  String get partnerPortalBadge => _t(
    ar: 'بوابة الشريك',
    en: 'Partner Portal',
    hi: 'भागीदार पोर्टल',
  );
  String get analyticsSubtitle => _t(
    ar: 'التحليلات والمؤشرات والأداء',
    en: 'Analytics, KPIs & Performance',
    hi: 'एनालिटिक्स, केपीआई और प्रदर्शन',
  );
  String get invoicesSubtitle => _t(
    ar: 'التدقيق المباشر وتصدير البيانات',
    en: 'Live Audit & Data Export',
    hi: 'लाइव ऑडिट और डेटा निर्यात',
  );
  String get collapseSidebar => _t(
    ar: 'تصغير القائمة',
    en: 'Collapse Menu',
    hi: 'मेनू छोटा करें',
  );
  String get expandSidebar => _t(
    ar: 'توسيع القائمة',
    en: 'Expand Menu',
    hi: 'मेनू बड़ा करें',
  );

  // ---------------------------------------------------------------------------
  // 14.1 Prizes & Stock Balance System (منظومة رصيد وجرد الهدايا والمخزون)
  // ---------------------------------------------------------------------------
  String get prizesStockTitle => _t(
    ar: 'الهدايا',
    en: 'Gifts & Stock',
    hi: 'उपहार और स्टॉक',
  );
  String get prizesStockSubtitle => _t(
    ar: 'جرد وأرصدة الهدايا المباشرة بالفروع ومتابعة المسحوبات اللحظية',
    en: 'Real-time branch gift stock balances, allocations, and customer claims',
    hi: 'शाखा उपहार स्टॉक शेष, आवंटन और वास्तविक समय के दावे',
  );
  String get totalAllocatedGifts => _t(
    ar: 'إجمالي الهدايا المخصصة',
    en: 'Total Allocated Stock',
    hi: 'कुल आवंटित उपहार',
  );
  String get awardedGiftsCount => _t(
    ar: 'الهدايا المصروفة والمسحوبة',
    en: 'Awarded & Claimed Prizes',
    hi: 'वितरित एवं जीते गए उपहार',
  );
  String get remainingStockBalance => _t(
    ar: 'الرصيد المتبقي الفعلي',
    en: 'Live Remaining Stock',
    hi: 'वास्तविक शेष स्टॉक',
  );
  String get coveredOutletsCount => _t(
    ar: 'الفروع والمنافذ المغطاة',
    en: 'Covered Outlets & Branches',
    hi: 'शामिल शाखाएं और आउटलेट',
  );
  String get depletionRateLabel => _t(
    ar: 'نسبة السحب والصرف',
    en: 'Depletion Rate',
    hi: 'निकासी दर',
  );
  String get itemizedGiftsTab => _t(
    ar: 'جرد الأصناف والهدايا',
    en: 'Itemized SKU Inventory',
    hi: 'उपहार वार सूची',
  );
  String get branchBreakdownTab => _t(
    ar: 'الأرصدة حسب الفروع',
    en: 'Branch-by-Branch Stock',
    hi: 'शाखा वार स्टॉक',
  );
  String get campaignBreakdownTab => _t(
    ar: 'الأرصدة حسب الفعاليات',
    en: 'Campaign Stock Breakdown',
    hi: 'अभियान वार स्टॉक',
  );
  // The same tabs on a phone, where the full name does not fit (TAG-389).
  String get giftStockItemsShortTab => _t(ar: 'الأصناف', en: 'Items', hi: 'उपहार');
  String get giftStockBranchesShortTab => _t(ar: 'الفروع', en: 'Branches', hi: 'शाखाएँ');
  String get giftStockCampaignsShortTab => _t(ar: 'الحملات', en: 'Campaigns', hi: 'अभियान');
  String get giftStockMovementsShortTab => _t(ar: 'الحركات', en: 'Movements', hi: 'Movements');
  String get dailyTargetRateLabel => _t(
    ar: 'المعدل اليومي',
    en: 'Daily Rate',
    hi: 'दैनिक दर',
  );
  String get todayDisbursedLabel => _t(
    ar: 'صرف اليوم',
    en: 'Today Disbursed',
    hi: 'आज का वितरण',
  );
  String get dailyBranchTargetLabel => _t(
    ar: 'المستهدف اليومي للفرع',
    en: 'Branch Daily Target',
    hi: 'शाखा का दैनिक लक्ष्य',
  );
  String get dailyCampaignTargetLabel => _t(
    ar: 'المستهدف اليومي للحملة',
    en: 'Campaign Daily Target',
    hi: 'अभियान का दैनिक लक्ष्य',
  );
  String get campaignDurationLabel => _t(
    ar: 'مدة الفعالية',
    en: 'Campaign Duration',
    hi: 'अभियान की अवधि',
  );
  String get perDayUnit => _t(
    ar: 'يومياً',
    en: '/ day',
    hi: '/ दिन',
  );
  String get filterAllStock => _t(ar: 'كافة الحالات', en: 'All Statuses', hi: 'सभी स्थितियां');
  String get filterAvailableStock => _t(ar: 'متوفر 🟢', en: 'In Stock 🟢', hi: 'उपलब्ध 🟢');
  String get filterLowStock => _t(ar: 'رصيد منخفض 🟡', en: 'Low Stock 🟡', hi: 'कम स्टॉक 🟡');
  String get filterOutOfStock => _t(ar: 'نفد الرصيد 🔴', en: 'Out of Stock 🔴', hi: 'स्टॉक खत्म 🔴');
  String get searchGiftsPlaceholder => _t(
    ar: 'ابحث باسم الهدية، كود الصنف، أو اسم الفرع...',
    en: 'Search gift name, SKU code, or branch name...',
    hi: 'उपहार का नाम, एसकेयू कोड, या शाखा खोजें...',
  );
  String get exportStockReportCsv => _t(
    ar: 'تصدير تقرير الجرد (CSV)',
    en: 'Export Stock Report (CSV)',
    hi: 'स्टॉक रिपोर्ट निर्यात करें (CSV)',
  );
  String get allBranchesOption => _t(
    ar: 'كافة الفروع والمنافذ',
    en: 'All Branches & Outlets',
    hi: 'सभी शाखाएं और आउटलेट',
  );
  String get allCampaignsOption => _t(
    ar: 'كافة الفعاليات والحملات',
    en: 'All Campaigns & Events',
    hi: 'सभी अभियान और कार्यक्रम',
  );
  String get stockHealthyBadge => _t(ar: 'متوفر', en: 'Healthy Stock', hi: 'पर्याप्त स्टॉक');
  String get stockLowBadge => _t(ar: 'منخفض', en: 'Low Stock', hi: 'कम स्टॉक');
  String get stockDepletedBadge => _t(ar: 'نفد بالكامل', en: 'Depleted', hi: 'समाप्त');
  String get noGiftsFoundMsg => _t(
    ar: 'لا توجد هدايا أو أرصدة مطابقة لمعايير البحث الحالية.',
    en: 'No gifts or stock records match your current filter criteria.',
    hi: 'वर्तमान खोज मानदंडों से कोई उपहार या स्टॉक रिकॉर्ड मेल नहीं खाता।',
  );
  String get giftSkuLabel => _t(ar: 'كود الهدية', en: 'Gift SKU', hi: 'उपहार कोड');
  String get branchDistributionLabel => _t(
    ar: 'توزيع الأرصدة على الفروع المعتمدة',
    en: 'Stock Distribution Across Authorized Branches',
    hi: 'अधिकृत शाखाओं में स्टॉक वितरण',
  );
  String get remainingInBranch => _t(ar: 'متبقي بالفرع', en: 'Remaining in Branch', hi: 'शाखा में शेष');
  String get dragToReorder => _t(
    ar: 'اسحب لتغيير الترتيب',
    en: 'Drag to reorder',
    hi: 'पुनः व्यवस्थित करने के लिए खींचें',
  );
  String get dragToReorderHint => _t(
    ar: 'اضغط مطولاً على أي كارت لسحبه وتغيير ترتيبه في المخزون',
    en: 'Long press and drag any card to reorder in inventory',
    hi: 'स्टॉक में पुनः व्यवस्थित करने के लिए किसी भी कार्ड को दबाकर खींचें',
  );
  String get orderUpdatedSuccess => _t(
    ar: 'تم حفظ ترتيب الهدايا والكروت بنجاح ↕️',
    en: 'Gift and voucher order saved successfully ↕️',
    hi: 'उपहार और वाउचर का क्रम सफलतापूर्वक सहेजा गया ↕️',
  );
  String get reorderBadge => _t(
    ar: 'ترتيب حر باللمس ↕️',
    en: 'Touch Reorder ↕️',
    hi: 'टच रीऑर्डर ↕️',
  );
  String voucherValueText(dynamic amount) => _t(
    ar: 'بقيمة $amount ج.م',
    en: 'Value: $amount EGP',
    hi: 'मूल्य: $amount EGP',
  );
  String get certifiedVoucher => _t(
    ar: 'قسيمة مشتريات معتمدة 🎫',
    en: 'Certified Shopping Voucher 🎫',
    hi: 'प्रमाणित शॉपिंग वाउचर 🎫',
  );
  String get validForImmediateUse => _t(
    ar: 'صالحة للاستخدام الفوري لدى الكاشير',
    en: 'Valid for immediate redemption at cashier',
    hi: 'कैशियर पर तुरंत उपयोग के लिए मान्य',
  );
  String get voucherIntelligenceTitle => _t(
    ar: 'منظومة قسائم المشتريات والفواتشر',
    en: 'Voucher Intelligence & Budget',
    hi: 'वाउचर इंटेलिजेंस और बजट',
  );
  String get vouchersNavTitle => _t(
    ar: 'قسائم المشتريات',
    en: 'Vouchers & Gift Cards',
    hi: 'शॉपिंग वाउचर',
  );
  String get vouchersNavSubtitle => _t(
    ar: 'أرصدة وفئات القسائم وتوزيع الميزانيات بالفروع',
    en: 'Voucher Denominations, Budgets & Branch Matrix',
    hi: 'वाउचर श्रेणियां, बजट और शाखा वितरण',
  );
  String get vouchersNavTooltip => _t(
    ar: 'منظومة تفصيلية لإدارة ومتابعة قسائم المشتريات والفواتشر والميزانيات المالية',
    en: 'Comprehensive Voucher & Purchasing Gift Cards Intelligence System',
    hi: 'व्यापक वाउचर और गिफ्ट कार्ड प्रबंधन प्रणाली',
  );
  String get exportVouchersExcel => _t(
    ar: 'تصدير تقرير القسائم Excel',
    en: 'Export Vouchers Excel',
    hi: 'वाउचर एक्सेल रिपोर्ट निर्यात करें',
  );
  String get voucherIntelligenceSubtitle => _t(
    ar: 'متابعة تفصيلية لأرصدة وفئات القسائم (25، 50 ج.م) والميزانيات المالية المرصودة والمصروفة والمتبقية',
    en: 'Live tracking of voucher denominations (25, 50 EGP), allocated budgets, claimed, and branch stock',
    hi: 'वाउचर श्रेणियों (25, 50 EGP), बजट, वितरण और शाखा स्टॉक की लाइव ट्रैकिंग',
  );
  String get totalVouchersAllocated => _t(
    ar: 'إجمالي قسائم المشتريات',
    en: 'Total Vouchers Allocated',
    hi: 'कुल आवंटित वाउचर',
  );
  String get totalVouchersBudget => _t(
    ar: 'الميزانية المالية المرصودة',
    en: 'Total Financial Budget',
    hi: 'कुल वित्तीय बजट',
  );
  String get claimedVouchersValue => _t(
    ar: 'قيمة القسائم المصروفة',
    en: 'Disbursed Voucher Value',
    hi: 'वितरित वाउचर मूल्य',
  );
  String get remainingVouchersValue => _t(
    ar: 'الرصيد المالي المتبقي',
    en: 'Remaining Balance Value',
    hi: 'शेष वित्तीय शेष',
  );
  String get voucherDenominationsLabel => _t(
    ar: 'فئات القسائم المعتمدة',
    en: 'Voucher Denominations',
    hi: 'वाउचर श्रेणियां',
  );
  String get viewBranchVoucherMatrix => _t(
    ar: 'كشف توزيع القسائم على الفروع',
    en: 'Branch Voucher Matrix',
    hi: 'शाखा वाउचर आवंटन विवरण',
  );
  String get generalGiftsStockTitle => _t(
    ar: 'إجمالي حركة كافة الهدايا والأصناف',
    en: 'General Gifts & Inventory Overview',
    hi: 'सामान्य उपहार और इन्वेंटरी अवलोकन',
  );
  String get scopedToBranchNotice => _t(
    ar: 'بيانات مخصصة لـ',
    en: 'Scoped to',
    hi: 'के लिए विशेष',
  );
  String get allBranchesScopeNotice => _t(
    ar: 'شامل كافة الفروع والمنافذ',
    en: 'All Branches & Outlets',
    hi: 'सभी शाखाएं और आउटलेट',
  );
  String get voucherMatrixDialogTitle => _t(
    ar: 'كشف توزيع قسائم المشتريات على الفروع والفئات',
    en: 'Vouchers Allocation Matrix per Branch & Denomination',
    hi: 'शाखा और श्रेणी अनुसार वाउचर आवंटन मैट्रिक्स',
  );
  String get voucherMatrixDialogSubtitle => _t(
    ar: 'بيان تفصيلي بالأرصدة المخصصة، المصروفة، والمتبقية لكل فئة (25، 50 ج.م) والميزانيات المالية لكل فرع',
    en: 'Itemized breakdown of allocated, claimed, and remaining units per denomination (25, 50 EGP) and budget per branch',
    hi: 'प्रत्येक श्रेणी (25, 50 EGP) और शाखा के अनुसार आवंटित, वितरित और शेष वाउचर और बजट का विवरण',
  );
  String get filterToBranchBtn => _t(
    ar: 'تصفية لهذا الفرع',
    en: 'Filter Branch',
    hi: 'शाखा फ़िल्टर करें',
  );
  String get activeDenominationsCount => _t(
    ar: 'فئات نشطة',
    en: 'Active Denominations',
    hi: 'सक्रिय श्रेणियां',
  );
  String get vouchersCountUnit => _t(
    ar: 'قسيمة مشتريات',
    en: 'Voucher Cards',
    hi: 'वाउचर कार्ड',
  );
  String get allVoucherDenominations => _t(
    ar: 'كافة الفئات (إجمالي عام)',
    en: 'All Denominations (Combined)',
    hi: 'सभी श्रेणियां (संयुक्त)',
  );
  String get denominationBreakdownSection => _t(
    ar: 'بطاقات التحليل التفصيلي لفئات القسائم',
    en: 'Voucher Denominations Detailed Breakdown',
    hi: 'वाउचर श्रेणियों का विस्तृत विवरण',
  );
  String get denominationMasterStock => _t(
    ar: 'رصيد المخزون الكلي',
    en: 'Total Inventory Stock',
    hi: 'कुल इन्वेंटरी स्टॉक',
  );
  String get denominationCardsAllocated => _t(
    ar: 'الكروت المخصصة',
    en: 'Allocated Cards',
    hi: 'आवंटित कार्ड',
  );
  String get denominationCardsClaimed => _t(
    ar: 'الكروت المصروفة',
    en: 'Claimed Cards',
    hi: 'वितरित कार्ड',
  );
  String get denominationCardsRemaining => _t(
    ar: 'الكروت المتبقية',
    en: 'Remaining Cards',
    hi: 'शेष कार्ड',
  );


  // ---------------------------------------------------------------------------
  // 15. Authentication & System Sign In (تسجيل الدخول والنظام)
  // ---------------------------------------------------------------------------
  String get authPortalSubtitle => _t(
    ar: 'بوابة تسجيل دخول مسؤولي ومروجي النظام',
    en: 'System Administrators & Promoters Portal',
    hi: 'सिस्टम व्यवस्थापक और प्रमोटर पोर्टल',
  );
  String get authSignInTitle => _t(
    ar: 'تسجيل الدخول للنظام',
    en: 'System Sign In',
    hi: 'सिस्टम में लॉगिन करें',
  );
  String get authSignInSubtitle => _t(
    ar: 'منظومة Switch Point الذكية للترويج والتحقق',
    en: 'Switch Point Intelligent Promotion & AI Verification Platform',
    hi: 'स्विच पॉइंट स्मार्ट प्रचार और एआई सत्यापन मंच',
  );
  String get authEmailLabel => _t(
    ar: 'البريد الإلكتروني',
    en: 'Email Address',
    hi: 'ईमेल पता',
  );
  String get authEmailValidation => _t(
    ar: 'يرجى إدخال البريد الإلكتروني',
    en: 'Please enter your email address',
    hi: 'कृपया अपना ईमेल पता दर्ज करें',
  );
  String get authPasswordLabel => _t(
    ar: 'كلمة المرور',
    en: 'Password',
    hi: 'पासवर्ड',
  );
  String get authPasswordValidation => _t(
    ar: 'يرجى إدخال كلمة المرور',
    en: 'Please enter your password',
    hi: 'कृपया अपना पासवर्ड दर्ज करें',
  );
  String get authSignInBtn => _t(
    ar: 'دخول الحساب',
    en: 'Sign In',
    hi: 'साइन इन करें',
  );
  String get authQuickDemoBtn => _t(
    ar: 'دخول تجريبي سريع (تخطي التحقق)',
    en: 'Quick Demo Sign In (Bypass Auth)',
    hi: 'त्वरित डेमो लॉगिन (सत्यापन छोड़ें)',
  );
  String get authSuperAdminBtn => _t(
    ar: 'لوحة تحكم المشرف (Admin)',
    en: 'Super Admin Dashboard',
    hi: 'सुपर व्यवस्थापक डैशबोर्ड (Admin)',
  );
  String get authSuperAdminTooltip => _t(
    ar: 'لوحة التحكم الفائقة للمشرفين',
    en: 'Super Administrator Control Panel',
    hi: 'सुपर व्यवस्थापक नियंत्रण कक्ष',
  );
  String get authFailedMsg => _t(
    ar: 'فشل تسجيل الدخول، يرجى التحقق من صحة البيانات',
    en: 'Authentication failed. Please verify your credentials.',
    hi: 'प्रमाणीकरण विफल रहा। कृपया अपने क्रेडेंशियल्स की जांच करें।',
  );

  // Hero Platform Showcase & System Pillars
  String get heroBrandHeadline => _t(
    ar: 'منظومة سويتش بوينت الذكية',
    en: 'Switch Point Smart Platform',
    hi: 'स्विच पॉइंट स्मार्ट प्लेटफॉर्म',
  );
  String get heroPlatformTagline => _t(
    ar: 'المنظومة الذكية الرائدة لإدارة الحملات الترويجية والتحقق الفوري من الفواتير بالذكاء الاصطناعي',
    en: 'The Leading AI-Powered Platform for Promotional Campaigns & Smart Receipt Verification',
    hi: 'प्रचार अभियानों और स्मार्ट रसीद सत्यापन के लिए अग्रणी एआई-संचालित मंच',
  );
  String get heroGeminiModelBadge => _t(
    ar: 'مدعوم بمحرك ${AiModels.defaultPrimaryLabel}',
    en: 'Powered by ${AiModels.defaultPrimaryLabel}',
    hi: '${AiModels.defaultPrimaryLabel} द्वारा संचालित',
  );
  String get heroAntiFraudBadge => _t(
    ar: 'حوكمة وحماية من الاحتيال 100%',
    en: '100% Anti-Fraud & Single-Resolution',
    hi: '100% धोखाधड़ी-रोधी और एकल-समाधान',
  );
  String get heroPillar1Title => _t(
    ar: 'إدارة الحملات والفعاليات الترويجية',
    en: 'Promotional Campaigns & Events Engine',
    hi: 'प्रचार अभियान और कार्यक्रम इंजन',
  );
  String get heroPillar1Desc => _t(
    ar: 'إطلاق وتخصيص عروض الهايبرماركت والشركات: خصومات مباشرة، سحوبات، فوتشرات، وعجلة الحظ.',
    en: 'Launch & manage retail & brand events: direct discounts, digital raffles, instant vouchers & lucky wheels.',
    hi: 'खुदरा और ब्रांड इवेंट लॉन्च और प्रबंधित करें: सीधी छूट, डिजिटल रैफ़ल, तत्काल वाउचर और भाग्य का पहिया।',
  );
  String get heroPillar2Title => _t(
    ar: 'فحص الفواتير والأسعار بالذكاء الاصطناعي',
    en: 'AI Receipt OCR & Price Intelligence',
    hi: 'एआई रसीद ओसीआर और मूल्य खुफिया',
  );
  String get heroPillar2Desc => _t(
    ar: 'تدقيق فوري لفواتير الكاشير، استخراج دقيق للأصناف، حساب اقتصاديات القطعة، ومقارنة الأسعار لحظياً.',
    en: 'Instant POS receipt OCR, exact item extraction, single unit economics & real-time price comparison.',
    hi: 'तत्काल पीओएस रसीद ओसीआर, सटीक वस्तु निष्कर्षण, एकल इकाई अर्थशास्त्र और वास्तविक समय मूल्य तुलना।',
  );
  String get heroPillar3Title => _t(
    ar: 'حوكمة الجوائز والمخزون اللحظي',
    en: 'Gift Governance & Live Inventory',
    hi: 'उपहार शासन और लाइव इन्वेंटरी',
  );
  String get heroPillar3Desc => _t(
    ar: 'احتساب عادل للجوائز المكتسبة، إيصالات رقمية ورموز QR/OTP مؤمنة، ومزامنة حية مع أرصدة الفروع.',
    en: 'Zero duplicate allocation, tamper-proof QR/OTP digital receipts, and live sync with branch stock.',
    hi: 'शून्य दोहराव आवंटन, छेड़छाड़-रोधी क्यूआर/ओटीपी डिजिटल रसीदें, और शाखा स्टॉक के साथ लाइव सिंक।',
  );
  String get heroPillar4Title => _t(
    ar: 'بوابات وتقارير إدارية متعددة الشركات',
    en: 'Multi-Tenant Portals & Live Analytics',
    hi: 'मल्टी-टेनेंट पोर्टल और लाइव एनालिटिक्स',
  );
  String get heroPillar4Desc => _t(
    ar: 'لوحات تحكم للإدارة والشركات والمحققين، مؤشرات أداء تفاعلية (KPIs)، وقياس عائد الاستثمار الترويجي.',
    en: 'Role-based portals for Admins, Brands & Cashiers, live KPIs, branch sales logs & campaign ROI.',
    hi: 'एडमिन, ब्रांड और कैशियर के लिए भूमिका-आधारित पोर्टल, लाइव केपीआई, शाखा बिक्री लॉग और अभियान आरओआई।',
  );
  String get heroStatSpeed => _t(
    ar: '< 1.8 ث',
    en: '< 1.8s',
    hi: '< 1.8s',
  );
  String get heroStatSpeedLabel => _t(
    ar: 'سرعة التحقق والمعالجة',
    en: 'Avg AI OCR Speed',
    hi: 'औसत एआई ओसीआर गति',
  );
  String get heroStatAccuracy => _t(
    ar: '99.8%',
    en: '99.8%',
    hi: '99.8%',
  );
  String get heroStatAccuracyLabel => _t(
    ar: 'دقة استخراج البيانات',
    en: 'Extraction Accuracy',
    hi: 'निष्कर्षण सटीकता',
  );
  String get heroStatGovernance => _t(
    ar: '100%',
    en: '100%',
    hi: '100%',
  );
  String get heroStatGovernanceLabel => _t(
    ar: 'انضباط حوكمة الجوائز',
    en: 'Gift Allocation Integrity',
    hi: 'उपहार आवंटन अखंडता',
  );
  String get heroEnterpriseSecurityNote => _t(
    ar: 'منظومة مؤمنة بتشفير سحابي عالي ومطابقة لمعايير أمن المعلومات المؤسسية',
    en: 'Enterprise-grade cloud encryption and secure zero-trust session management',
    hi: 'एंटरप्राइज-ग्रेड क्लाउड एन्क्रिप्शन और सुरक्षित शून्य-विश्वास सत्र प्रबंधन',
  );

  // ---------------------------------------------------------------------------
  // 16. AI Receipt Validation Screen & Operations
  // ---------------------------------------------------------------------------
  String get validationScreenSubtitle => _t(
    ar: 'شاشة فحص وتدقيق الفواتير بالذكاء الاصطناعي',
    en: 'AI Receipt Audit & Intelligent Verification Screen',
    hi: 'एआई रसीद ऑडिट और स्मार्ट सत्यापन स्क्रीन',
  );
  String get invoicesLogTooltip => _t(
    ar: 'سجل الفواتير والتدقيق',
    en: 'Invoices Audit Log',
    hi: 'रसीद ऑडिट लॉग',
  );
  String get signOutTooltip => _t(
    ar: 'تسجيل الخروج',
    en: 'Sign Out',
    hi: 'लॉग आउट करें',
  );
  String get receiptAuditTitle => _t(
    ar: 'فحص وتدقيق الفاتورة',
    en: 'Receipt Audit & Verification',
    hi: 'रसीद ऑडिट और सत्यापन',
  );
  String get receiptAuditSubtitle => _t(
    ar: 'التقط الفاتورة وسيقوم الذكاء الاصطناعي بالتحقق الفوري',
    en: 'Capture the receipt; AI will instantly verify terms and products',
    hi: 'रसीद की तस्वीर लें; एआई तुरंत शर्तों की पुष्टि करेगा',
  );
  String get captureReceiptBtn => _t(
    ar: 'التقاط صورة الفاتورة بالكاميرا',
    en: 'Capture Receipt Photo with Camera',
    hi: 'कैमरे से रसीद की तस्वीर लें',
  );
  String get auditingAndStartingGame => _t(
    ar: 'تدقيق الفاتورة وبدء اللعبة 🎁',
    en: 'Audit Receipt & Launch Game 🎁',
    hi: 'रसीद ऑडिट करें और खेल शुरू करें 🎁',
  );
  String get auditingProgressText => _t(
    ar: 'جاري التحليل والتدقيق الذكي...',
    en: 'AI analyzing and verifying receipt...',
    hi: 'एआई रसीद का विश्लेषण और सत्यापन कर रहा है...',
  );
  String get noActiveEventError => _t(
    ar: 'لا يوجد أي حملة (Event) مفعلة حالياً.',
    en: 'No active promotional campaign found at this moment.',
    hi: 'वर्तमान में कोई सक्रिय प्रचार अभियान नहीं मिला।',
  );
  String get systemNoticeAlert => _t(
    ar: 'تنبيه النظام',
    en: 'System Notice',
    hi: 'सिस्टम सूचना',
  );
  String get processReceiptError => _t(
    ar: 'حدث خطأ أثناء معالجة الفاتورة',
    en: 'An error occurred while processing the receipt',
    hi: 'रसीद संसाधित करते समय एक त्रुटि हुई',
  );
  String get addNextReceiptPartBtn => _t(
    ar: 'إضافة جزء (فاتورة طويلة)',
    en: 'Add Part (Long Receipt)',
    hi: 'भाग जोड़ें (लंबी रसीद)',
  );
  String get longReceiptTip => _t(
    ar: 'للفواتير الطويلة التي لا تتسع لكادر واحد، التقط صور أجزاء نفس الفاتورة من الأعلى للأسفل لدمج البنود بدقة 100%.',
    en: 'For long receipts exceeding a single camera frame, capture consecutive parts of the same receipt top-to-bottom for 100% accurate stitching.',
    hi: 'एक फ्रेम में न आने वाली लंबी रसीदों के लिए, 100% सटीक मिलान के लिए एक ही रसीद के लगातार भागों को ऊपर से नीचे तक कैप्चर करें।',
  );
  String partOf(int index, int count) => _t(
    ar: 'جزء $index من $count',
    en: 'Part $index of $count',
    hi: 'भाग $index / $count',
  );
  String get repClearName =>
      _t(ar: 'مسح اسم العميل', en: 'Clear name', hi: 'नाम साफ़ करें');
  String get repClearPhone =>
      _t(ar: 'مسح رقم الهاتف', en: 'Clear phone', hi: 'फ़ोन नंबर साफ़ करें');
  String partIndexLabel(int index) => _t(
    ar: 'جزء $index',
    en: 'Part $index',
    hi: 'भाग $index',
  );
  String get deletePartTooltip => _t(
    ar: 'حذف هذا الجزء',
    en: 'Delete this part',
    hi: 'इस भाग को हटाएं',
  );
  String analyzeMultiPartsBtn(int count) => _t(
    ar: 'فحص الفاتورة بالذكاء الاصطناعي ($count أجزاء) 🎁',
    en: 'Audit Receipt with AI ($count parts) 🎁',
    hi: 'एआई से रसीद जांचें ($count भाग) 🎁',
  );
  String get clearAllPartsBtn => _t(
    ar: 'مسح الكل',
    en: 'Clear All',
    hi: 'सभी साफ़ करें',
  );
  // TAG-119: hint shown when the link is opened inside an app's browser.
  String get inAppBrowserTitle => _t(
    ar: 'افتح الرابط في المتصفح',
    en: 'Open the link in your browser',
    hi: 'लिंक अपने ब्राउज़र में खोलें',
  );
  String get inAppBrowserBodyAndroid => _t(
    ar: 'الرابط مفتوح جوه أبلكيشن. للتصوير بشكل أفضل افتحه في Chrome.',
    en: 'This link is open inside an app. For better photos, open it in Chrome.',
    hi: 'यह लिंक किसी ऐप के अंदर खुला है। बेहतर फ़ोटो के लिए इसे Chrome में खोलें।',
  );
  String get inAppBrowserBodyIos => _t(
    ar: 'الرابط مفتوح جوه أبلكيشن. اضغط ⋯ ثم «فتح في Safari» للتصوير بشكل أفضل.',
    en: 'This link is open inside an app. Tap ⋯ then "Open in Safari" for better photos.',
    hi: 'यह लिंक किसी ऐप के अंदर खुला है। बेहतर फ़ोटो के लिए ⋯ दबाएँ, फिर "Safari में खोलें"।',
  );
  String get inAppBrowserBodyOther => _t(
    ar: 'الرابط مفتوح جوه أبلكيشن. للتصوير بشكل أفضل انسخ الرابط وافتحه في المتصفح.',
    en: 'This link is open inside an app. For better photos, copy the link and open it in your browser.',
    hi: 'यह लिंक किसी ऐप के अंदर खुला है। बेहतर फ़ोटो के लिए लिंक कॉपी करके ब्राउज़र में खोलें।',
  );
  String get openInChromeBtn => _t(
    ar: 'افتح في Chrome',
    en: 'Open in Chrome',
    hi: 'Chrome में खोलें',
  );
  String get copyLinkBtn => _t(
    ar: 'نسخ الرابط',
    en: 'Copy link',
    hi: 'लिंक कॉपी करें',
  );
  String get linkCopiedAlert => _t(
    ar: 'اتنسخ الرابط. افتحه في المتصفح.',
    en: 'Link copied. Open it in your browser.',
    hi: 'लिंक कॉपी हो गया। इसे ब्राउज़र में खोलें।',
  );
  String get copyLinkManuallyTitle => _t(
    ar: 'انسخ الرابط ده',
    en: 'Copy this link',
    hi: 'यह लिंक कॉपी करें',
  );
  // TAG-120: shown when the camera/gallery pick fails (no exception text).
  String get pickImageFailedAlert => _t(
    ar: 'مقدرناش نفتح الكاميرا أو الصورة. جرّب تاني أو اختار من المعرض.',
    en: "Couldn't open the camera or the photo. Try again or pick from the gallery.",
    hi: 'कैमरा या फ़ोटो नहीं खुल सका। दोबारा कोशिश करें या गैलरी से चुनें।',
  );
  // TAG-350: the iPhone app was refused the camera.
  String get cameraRefusedAlert => _t(
    ar: 'الكاميرا مقفولة للتطبيق. افتحها من إعدادات الموبايل.',
    en: "The camera is off for this app. Turn it on in the phone's settings.",
    hi: 'इस ऐप के लिए कैमरा बंद है। फ़ोन की सेटिंग्स से चालू करें।',
  );
  // TAG-300: a newer version is live and the page updates before the photo.
  String get updatingPageNotice => _t(
    ar: 'فيه نسخة أحدث، بنحدّث الصفحة. اسم ورقم العميل محفوظين، صوّر الفاتورة بعد ما تفتح.',
    en: 'A newer version is out, updating the page. The customer name and phone are saved, take the receipt photo once it opens.',
    hi: 'नया वर्ज़न आया है, पेज अपडेट हो रहा है। ग्राहक का नाम और नंबर सुरक्षित हैं, पेज खुलने पर रसीद की फ़ोटो लें।',
  );
  // TAG-242: Android closed the app while an extra part was being taken.
  String get retakeReceiptFromStartAlert => _t(
    ar: 'الأبلكيشن اتقفل والكاميرا مفتوحة. صوّر الفاتورة من الأول.',
    en: 'The app was closed while the camera was open. Photograph the receipt again from the start.',
    hi: 'कैमरा खुला रहते हुए ऐप बंद हो गया। रसीद की फ़ोटो शुरू से फिर लें।',
  );
  String get maxPartsReachedAlert => _t(
    ar: 'الحد الأقصى لأجزاء الفاتورة الواحدة هو 4 أجزاء متتالية.',
    en: 'Maximum number of parts for a single receipt is 4 consecutive images.',
    hi: 'एक रसीद के लिए अधिकतम भागों की संख्या 4 है।',
  );
  String get pickNextPartGallery => _t(
    ar: 'اختيار جزء من الاستوديو',
    en: 'Pick part from Gallery',
    hi: 'गैलरी से भाग चुनें',
  );
  String get captureNextPartCamera => _t(
    ar: 'تصوير الجزء بالكاميرا',
    en: 'Capture part with Camera',
    hi: 'कैمरे से भाग लें',
  );

  // ---------------------------------------------------------------------------
  // 17. Receipt Validation Dialog & Unmet Conditions
  // ---------------------------------------------------------------------------
  String get dialogAuditedReceiptDetails => _t(
    ar: 'بيانات الفاتورة المفحوصة:',
    en: 'Audited Receipt Details:',
    hi: 'जांच की गई रसीद का विवरण:',
  );
  String get dialogReceiptNumberLabel => _t(
    ar: 'رقم الفاتورة:',
    en: 'Receipt #:',
    hi: 'रसीद संख्या:',
  );
  String get dialogStoreChainLabel => _t(
    ar: 'المتجر:',
    en: 'Store Outlet:',
    hi: 'स्टोर आउटलेट:',
  );
  String get dialogDateLabel => _t(
    ar: 'التاريخ:',
    en: 'Date:',
    hi: 'तारीख:',
  );
  String get dialogQualifyingSpendLabel => _t(
    ar: 'قيمة منتجات العرض:',
    en: 'Qualifying Spend:',
    hi: 'पात्र खरीद मूल्य:',
  );
  String get dialogUnmetConditionsTitle => _t(
    ar: 'قائمة الشروط غير المستوفاة',
    en: 'Unmet Conditions List',
    hi: 'अधूरी शर्तें सूची',
  );
  String get dialogCloseBtn => _t(
    ar: 'حسناً / إغلاق الفاتورة',
    en: 'OK / Dismiss Receipt',
    hi: 'ठीक है / बंद करें',
  );
  String get dialogConditionUnmet => _t(
    ar: 'شرط غير مستوفى',
    en: 'Condition Not Met',
    hi: 'शर्त पूरी नहीं हुई',
  );
  String get dialogSpendConditionTitle => _t(
    ar: 'الحد الأدنى لقيمة المشتريات',
    en: 'Minimum Spend Requirement',
    hi: 'न्यूनतम खरीद आवश्यकता',
  );
  String get dialogChainConditionTitle => _t(
    ar: 'السلسلة التجارية والفرع المعتمد',
    en: 'Authorized Retail Chain & Branch',
    hi: 'अधिकृत रिटेल चेन और शाखा',
  );
  String get dialogProductsConditionTitle => _t(
    ar: 'المنتجات المؤهلة للعرض',
    en: 'Eligible Campaign Products',
    hi: 'पात्र अभियान उत्पाद',
  );
  String get dialogDateConditionTitle => _t(
    ar: 'تاريخ الشراء وفترة الحملة',
    en: 'Purchase Date & Campaign Period',
    hi: 'खरीद तिथि और अभियान अवधि',
  );
  String get dialogAuditResultTitle => _t(
    ar: 'نتيجة التدقيق والتحقق',
    en: 'Audit & Verification Result',
    hi: 'ऑडिट और सत्यापन परिणाम',
  );
  String get dialogAuditResultFallback => _t(
    ar: 'الفاتورة غير مطابقة للشروط والأحكام الخاصة بالعرض.',
    en: 'The receipt does not meet the terms and conditions of this promotion.',
    hi: 'रसीद इस प्रचार के नियमों और शर्तों को पूरा नहीं करती है।',
  );

  // ---------------------------------------------------------------------------
  // 18. Client & Promoter Customer Submission Portal
  // ---------------------------------------------------------------------------
  String get clientPortalSubtitle => _t(
    ar: 'بوابة التحقق الذكي للعملاء والمندوب',
    en: 'Intelligent Verification Portal for Customers & Promoters',
    hi: 'ग्राहकों और प्रमोटरों के लिए स्मार्ट सत्यापन पोर्टल',
  );
  String get campaignOffersTitle => _t(
    ar: 'عروض وحملات الشركات',
    en: 'Company Campaigns & Special Offers',
    hi: 'कंपनी अभियान और विशेष ऑफ़र',
  );
  String get customerNameOptional => _t(
    ar: 'اسم العميل (اختياري)',
    en: 'Customer Name (Optional)',
    hi: 'ग्राहक का नाम (वैकल्पिक)',
  );
  String get customerPhoneLabel => _t(
    // TAG-105: short label so it fits the field at 360dp; the purpose
    // (gift message on WhatsApp) is the field's supporting text.
    ar: 'رقم هاتف العميل',
    en: 'Customer phone number',
    hi: 'ग्राहक का फ़ोन नंबर',
  );
  String get captureReceiptAction => _t(
    ar: 'التقاط صورة الفاتورة (كاميرا)',
    en: 'Capture Receipt Photo (Camera)',
    hi: 'रसीद की फोटो खींचें (कैमरा)',
  );
  String get pickFromGalleryAction => _t(
    ar: 'رفع من المعرض (الملفات)',
    en: 'Upload from Gallery (Files)',
    hi: 'गैलरी से अपलोड करें (फ़ाइलें)',
  );
  String get auditReceiptActionBtn => _t(
    ar: 'فحص الفاتورة بالذكاء الاصطناعي',
    en: 'Verify Receipt with AI',
    hi: 'एआई के साथ रसीद सत्यापित करें',
  );
  String get participationTermsTitle => _t(
    ar: 'شروط المشاركة في العرض',
    en: 'Terms & Conditions of Participation',
    hi: 'भागीदारी के नियम और शर्तें',
  );
  String get loadingCampaignData => _t(
    ar: 'جاري تحميل بيانات الحملة...',
    en: 'Loading campaign data...',
    hi: 'अभियान डेटा लोड हो रहा है...',
  );
  String get allBranchesAllowed => _t(
    ar: 'كافة الفروع معتمدة',
    en: 'All branches authorized',
    hi: 'सभी शाखाएं अधिकृत हैं',
  );
  // TAG-105 (Mohamed, 1 Dec): short campaign card on the delegate page so
  // the whole page fits one phone screen.
  String get repWelcomeTitle =>
      _t(ar: 'أهلاً بك', en: 'Welcome', hi: 'स्वागत है');
  String get repUploadPrompt => _t(
    ar: 'ارفع فواتير مشترياتك وادخل السحب',
    en: 'Upload your purchase receipts and enter the draw',
    hi: 'अपनी खरीद की रसीदें अपलोड करें और ड्रॉ में शामिल हों',
  );
  // TAG-239: the rep app's start page.
  String get repEntryBody => _t(
    ar: 'اكتب كود الشركة أو الصق لينك المندوب اللي وصلك. هتعمل ده مرة واحدة بس.',
    en: 'Type the company code, or paste the rep link you received. You do this only once.',
    hi: 'कंपनी कोड लिखें या मिला हुआ प्रतिनिधि लिंक पेस्ट करें। यह सिर्फ़ एक बार करना है।',
  );
  String get repEntryField => _t(
    ar: 'كود الشركة أو اللينك',
    en: 'Company code or link',
    hi: 'कंपनी कोड या लिंक',
  );
  String get repEntryPaste => _t(ar: 'لصق', en: 'Paste', hi: 'पेस्ट करें');
  String get repEntrySubmit => _t(ar: 'دخول', en: 'Enter', hi: 'प्रवेश करें');
  String get repEntryLanguage => _t(ar: 'اللغة', en: 'Language', hi: 'भाषा');
  String get repEntryEmpty => _t(
    ar: 'اكتب الكود أو الصق اللينك الأول',
    en: 'Type the code or paste the link first',
    hi: 'पहले कोड लिखें या लिंक पेस्ट करें',
  );
  String get repEntryInvalid => _t(
    ar: 'الكود أو اللينك ده غير صالح',
    en: 'This code or link is not valid',
    hi: 'यह कोड या लिंक मान्य नहीं है',
  );
  String get repEntryNotRepLink => _t(
    ar: 'ده مش لينك مندوب',
    en: 'This is not a rep link',
    hi: 'यह प्रतिनिधि लिंक नहीं है',
  );
  String get repEntryOtherEnvironment => _t(
    ar: 'اللينك ده مش بتاع النسخة دي',
    en: 'This link is for another version of the app',
    hi: 'यह लिंक ऐप के दूसरे संस्करण के लिए है',
  );
  String get repEntryNoCampaign => _t(
    ar: 'مفيش حملة شغالة بالكود ده',
    en: 'No campaign is running for this code',
    hi: 'इस कोड के लिए कोई अभियान नहीं चल रहा है',
  );
  String get repChangeCompany => _t(
    ar: 'تغيير الفرع',
    en: 'Change branch',
    hi: 'शाखा बदलें',
  );
  String get repChangeCompanyTitle => _t(
    ar: 'تغيّر الفرع؟',
    en: 'Change branch?',
    hi: 'शाखा बदलें?',
  );
  /// TAG-279: the phone was opened by the company code, so the same button
  /// goes back to that page and not to the branches.
  String get repSwitchCompany =>
      _t(ar: 'تغيير الشركة', en: 'Change company', hi: 'कंपनी बदलें');
  String get repSwitchCompanyTitle =>
      _t(ar: 'تغيّر الشركة؟', en: 'Change company?', hi: 'कंपनी बदलें?');
  String get repChangeCompanyBody => _t(
    ar: 'صورة الفاتورة وبيانات العميل اللي على الشاشة هتتمسح.',
    en: 'The receipt photo and customer details on this page will be cleared.',
    hi: 'इस पेज की रसीद की फ़ोटो और ग्राहक का विवरण हट जाएगा।',
  );
  // TAG-245: an old version of the rep app.
  String get repUpdateNeeded => _t(
    ar: 'النسخة دي قديمة ومابقتش شغالة. حدّث الأبلكيشن علشان تكمّل. الفواتير المحفوظة على الموبايل مش هتضيع.',
    en: 'This version is old and no longer works. Update the app to continue. Receipts saved on the phone are not lost.',
    hi: 'यह वर्शन पुराना है और अब काम नहीं करता। जारी रखने के लिए ऐप अपडेट करें। फ़ोन में सेव रसीदें सुरक्षित रहेंगी।',
  );
  String get repUpdateNow => _t(ar: 'حدّث', en: 'Update', hi: 'अपडेट करें');
  String get repUpdateLater => _t(ar: 'بعدين', en: 'Later', hi: 'बाद में');
  String repUpdateNoStore(String store) => _t(
    ar: 'المتجر ما فتحش. افتح $store وحدّث Tashil Gift من هناك.',
    en: 'The store did not open. Open $store and update Tashil Gift there.',
    hi: 'स्टोर नहीं खुला। $store खोलें और वहाँ Tashil Gift अपडेट करें।',
  );
  String get repUpdateOfferTitle =>
      _t(ar: 'فيه نسخة جديدة', en: 'New version', hi: 'नया वर्शन');
  String get repUpdateOfferBody => _t(
    ar: 'حدّث الأبلكيشن لما تكون فاضي. النسخة دي لسه شغالة.',
    en: 'Update the app when you have a moment. This version still works.',
    hi: 'समय मिलने पर ऐप अपडेट करें। यह वर्शन अभी भी काम करता है।',
  );
  // TAG-270: the super admin's branch codes page.
  // TAG-321: the users page.
  String get navUsers => _t(ar: 'المستخدمين', en: 'Users', hi: 'उपयोगकर्ता');
  String get usersRep => _t(ar: 'المندوب', en: 'Reps', hi: 'प्रतिनिधि');
  String get usersMarketing => _t(ar: 'التسويق', en: 'Marketing', hi: 'मार्केटिंग');
  String get usersBrand => _t(ar: 'شركة المنتج', en: 'Product company', hi: 'उत्पाद कंपनी');
  String get usersAgency => _t(ar: 'شركة الدعاية', en: 'Ad agency', hi: 'विज्ञापन एजेंसी');
  String get usersApprovals => _t(ar: 'الاعتمادات', en: 'Approvals', hi: 'स्वीकृतियाँ');
  String get usersInvite => _t(ar: 'دعوة', en: 'Invite', hi: 'निमंत्रण');
  String get usersInvites => _t(ar: 'الدعوات', en: 'Invitations', hi: 'निमंत्रण सूची');
  String get usersLog => _t(ar: 'السجل', en: 'Log', hi: 'लॉग');
  String get usersNoMarketing => _t(ar: 'مفيش حد من التسويق لسه. لما حد يسجّل هيظهر في «الاعتمادات».', en: 'No marketing people yet. Those who sign up show under Approvals.', hi: 'अभी कोई मार्केटिंग व्यक्ति नहीं। साइन-अप करने वाले स्वीकृतियों में दिखेंगे।');
  String get usersSearchBranch => _t(ar: 'اسم أو رقم أو فرع', en: 'Name, number or branch', hi: 'नाम, नंबर या शाखा');
  String get usersBranches => _t(ar: 'الفروع', en: 'Branches', hi: 'शाखाएँ');
  String get usersChain => _t(ar: 'السلسلة', en: 'Chain', hi: 'चेन');
  // TAG-367: the two kinds of branch marketing.
  String get usersKind => _t(ar: 'النوع', en: 'Kind', hi: 'प्रकार');
  String usersMarketingKind(bool manager) => manager
      ? _t(ar: 'مدير تسويق الفرع', en: 'Branch marketing manager', hi: 'शाखा मार्केटिंग मैनेजर')
      : _t(ar: 'موظف تسويق الفرع', en: 'Branch marketing staff', hi: 'शाखा मार्केटिंग कर्मचारी');
  String usersMarketingKindShort(bool manager) => manager
      ? _t(ar: 'مدير', en: 'Manager', hi: 'मैनेजर')
      : _t(ar: 'موظف', en: 'Staff', hi: 'कर्मचारी');
  String usersMarketingSees(bool manager) => manager
      ? _t(ar: 'بيشوف كل فروع السلسلة', en: 'Sees every branch of the chain', hi: 'चेन की सभी शाखाएँ देखते हैं')
      : _t(ar: 'بيشوف فرعه بس', en: 'Sees their own branch only', hi: 'सिर्फ़ अपनी शाखा देखते हैं');
  String get usersSearch => _t(ar: 'اسم أو رقم أو شركة', en: 'Name, number or company', hi: 'नाम, नंबर या कंपनी');
  String get usersCompany => _t(ar: 'الشركة', en: 'Company', hi: 'कंपनी');
  String get usersCompanies => _t(ar: 'الشركات', en: 'Companies', hi: 'कंपनियाँ');
  String get usersStatus => _t(ar: 'الحالة', en: 'Status', hi: 'स्थिति');
  String get usersAll => _t(ar: 'الكل', en: 'All', hi: 'सभी');
  String get usersPerson => _t(ar: 'الشخص', en: 'Person', hi: 'व्यक्ति');
  String get usersAccess => _t(ar: 'الصلاحية', en: 'Access', hi: 'अनुमति');
  String get usersLastLogin => _t(ar: 'آخر دخول', en: 'Last sign-in', hi: 'पिछला साइन-इन');
  String get usersNeverIn => _t(ar: 'لسه ما دخلش', en: 'Not yet', hi: 'अभी तक नहीं');
  String get usersActive => _t(ar: 'شغال', en: 'Active', hi: 'चालू');
  String get usersStopped => _t(ar: 'موقوف', en: 'Stopped', hi: 'रोका गया');
  String get usersCanEdit => _t(ar: 'تعديل', en: 'Edit', hi: 'संपादन');
  String get usersViewOnly => _t(ar: 'عرض', en: 'View', hi: 'देखना');
  String get usersAllCampaigns => _t(ar: 'كل الحملات', en: 'All campaigns', hi: 'सभी अभियान');
  String get usersCampaign => _t(ar: 'الحملة', en: 'Campaign', hi: 'अभियान');
  String get usersOneCampaign => _t(ar: 'حملة واحدة', en: 'One campaign', hi: 'एक अभियान');
  String get usersEdit => _t(ar: 'تعديل', en: 'Edit', hi: 'बदलें');
  String get usersPassword => _t(ar: 'كلمة السر', en: 'Password', hi: 'पासवर्ड');
  String get usersStop => _t(ar: 'إيقاف', en: 'Stop', hi: 'रोकें');
  String get usersBack => _t(ar: 'رجوع', en: 'Bring back', hi: 'वापस लाएँ');
  String get usersDelete => _t(ar: 'حذف', en: 'Delete', hi: 'हटाएँ');
  String get usersRecent => _t(ar: 'آخر اللي حصل', en: 'Recent changes', hi: 'हाल के बदलाव');
  String get usersNothingYet => _t(ar: 'مفيش حاجة لسه.', en: 'Nothing yet.', hi: 'अभी कुछ नहीं।');
  String get usersNobody => _t(ar: 'مفيش حد هنا لسه. ابعت دعوة للشركة، ولما الشخص يسجّل هيظهر في «الاعتمادات».', en: 'Nobody here yet. Send the company an invitation; people who sign up show under Approvals.', hi: 'अभी यहाँ कोई नहीं। कंपनी को निमंत्रण भेजें; साइन-अप करने वाले स्वीकृतियों में दिखेंगे।');
  String get usersNoMatch => _t(ar: 'مفيش حد بالبحث ده.', en: 'No one matches.', hi: 'कोई नहीं मिला।');
  String get usersNoRequests => _t(ar: 'مفيش طلبات مستنية.', en: 'No requests are waiting.', hi: 'कोई अनुरोध बाकी नहीं।');
  String get usersPhoneChecked => _t(ar: 'الرقم متأكد، وجاي بدعوة', en: 'Number confirmed, came by invitation', hi: 'नंबर पक्का, निमंत्रण से आया');
  String get usersApprove => _t(ar: 'موافقة', en: 'Approve', hi: 'स्वीकारें');
  String get usersReject => _t(ar: 'رفض', en: 'Refuse', hi: 'अस्वीकारें');
  String get usersApproved => _t(ar: 'اتوافق عليه، ويقدر يدخل دلوقتي.', en: 'Approved. They can sign in now.', hi: 'स्वीकृत। अब साइन-इन कर सकते हैं।');
  String get usersRejectBody => _t(ar: 'الطلب هيتشال، ولو عاوز يسجّل تاني يستعمل لينك الدعوة.', en: 'The request goes away. They can sign up again with an invitation link.', hi: 'अनुरोध हट जाएगा। वे निमंत्रण लिंक से फिर साइन-अप कर सकते हैं।');
  String get usersStopBody => _t(ar: 'هيخرج من كل الأجهزة ومش هيقدر يدخل لحد ما ترجّعه. صفحة مفتوحة عنده ممكن تفضل تعرض لحد ساعة، من غير أي تعديل.', en: 'They are signed out everywhere and can\'t sign in until you bring them back. A page already open may still show data for up to an hour, with no changes.', hi: 'वे हर जगह से साइन-आउट होंगे और वापस लाने तक साइन-इन नहीं कर सकेंगे। खुला पेज एक घंटे तक दिख सकता है, बिना बदलाव के।');
  String get usersDeleteBody => _t(ar: 'الحساب والرقم وكلمة السر هيتمسحوا ومش هيرجعوا. سطر في السجل بس هيفضل بالاسم.', en: 'The account, the number and the password are deleted for good. Only a log line with the name stays.', hi: 'खाता, नंबर और पासवर्ड हमेशा के लिए हट जाएँगे। केवल नाम वाली लॉग पंक्ति रहेगी।');
  String get usersPasswordAsk => _t(ar: 'كلمة السر القديمة هتقف، وهيخرج من كل الأجهزة.', en: 'The old password stops and they are signed out everywhere.', hi: 'पुराना पासवर्ड बंद होगा और वे हर जगह साइन-आउट होंगे।');
  String get usersPasswordNew => _t(ar: 'كلمة سر جديدة', en: 'New password', hi: 'नया पासवर्ड');
  String get usersPasswordOnce => _t(ar: 'بتظهر مرة واحدة بس. انسخها وابعتها للشخص.', en: 'Shown only once. Copy it and send it to the person.', hi: 'केवल एक बार दिखता है। कॉपी करके व्यक्ति को भेजें।');
  String get usersCopy => _t(ar: 'نسخ', en: 'Copy', hi: 'कॉपी');
  String get usersCopied => _t(ar: 'اتنسخ', en: 'Copied', hi: 'कॉपी हो गया');
  String get usersCancel => _t(ar: 'إلغاء', en: 'Cancel', hi: 'रद्द');
  String get usersClose => _t(ar: 'قفل', en: 'Close', hi: 'बंद करें');
  String get usersSave => _t(ar: 'حفظ', en: 'Save', hi: 'सेव');
  String get usersSaved => _t(ar: 'اتحفظ', en: 'Saved', hi: 'सेव हो गया');
  String get usersAddCompany => _t(ar: 'ضيف شركة', en: 'Add company', hi: 'कंपनी जोड़ें');
  String get usersRemoveCompany => _t(ar: 'شيل الشركة', en: 'Remove company', hi: 'कंपनी हटाएँ');
  String get usersNeedCompany => _t(ar: 'لازم شركة واحدة على الأقل.', en: 'At least one company is needed.', hi: 'कम से कम एक कंपनी चाहिए।');
  String get usersEditNote => _t(ar: 'بعد الحفظ الشخص بيدخل من جديد.', en: 'After saving, the person signs in again.', hi: 'सेव के बाद व्यक्ति फिर साइन-इन करेगा।');
  String get usersHalfDone => _t(ar: 'اتحفظ، بس حساب الدخول لسه ما اتحدثش.', en: 'Saved, but the sign-in account is not updated yet.', hi: 'सेव हुआ, पर साइन-इन खाता अभी अपडेट नहीं हुआ।');
  String get usersRetry => _t(ar: 'حاول تاني', en: 'Try again', hi: 'फिर कोशिश करें');
  String get usersFailed => _t(ar: 'ما حصلش. حاول تاني.', en: 'It did not work. Try again.', hi: 'नहीं हुआ। फिर कोशिश करें।');
  String get usersUnsure => _t(ar: 'مفيش رد من السيرفر، وممكن يكون اتحفظ. راجع قبل ما تعيد.', en: 'No answer from the server; it may have been saved. Check before trying again.', hi: 'सर्वर से जवाब नहीं; शायद सेव हो गया हो। दोबारा करने से पहले जाँचें।');
  String get usersLoadFailed => _t(ar: 'البيانات ما اتحملتش.', en: 'The data did not load.', hi: 'डेटा लोड नहीं हुआ।');
  String get usersRefresh => _t(ar: 'حدّث', en: 'Refresh', hi: 'रीफ़्रेश');
  String get usersInviteTitle => _t(ar: 'دعوة حساب', en: 'Account invitation', hi: 'खाता निमंत्रण');
  String get usersInviteWho => _t(ar: 'الدعوة لمين؟', en: 'Who is it for?', hi: 'किसके लिए?');
  String get usersMakeLink => _t(ar: 'اعمل لينك', en: 'Make link', hi: 'लिंक बनाएँ');
  String get usersInviteLink => _t(ar: 'لينك الدعوة', en: 'Invitation link', hi: 'निमंत्रण लिंक');
  String get usersInviteOnce => _t(ar: 'اللينك بيظهر مرة واحدة. لو ضاع اعمل لينك جديد.', en: 'The link shows only once. If it is lost, make a new one.', hi: 'लिंक एक बार दिखता है। खो जाए तो नया बनाएँ।');
  String get usersWhatsApp => _t(ar: 'واتساب', en: 'WhatsApp', hi: 'WhatsApp');
  String get usersStopInvite => _t(ar: 'وقف الدعوة', en: 'Stop invitation', hi: 'निमंत्रण रोकें');
  String get usersStopShort => _t(ar: 'وقف', en: 'Stop', hi: 'रोकें');
  String get usersNewLink => _t(ar: 'لينك جديد', en: 'New link', hi: 'नया लिंक');
  String get usersWhoUsed => _t(ar: 'مين استعملها', en: 'Who used it', hi: 'किसने इस्तेमाल किया');
  String get usersNoInvites => _t(ar: 'مفيش دعوات لسه.', en: 'No invitations yet.', hi: 'अभी कोई निमंत्रण नहीं।');
  String get usersInviteFull => _t(ar: 'وصلت لآخر عدد', en: 'Limit reached', hi: 'सीमा पूरी');
  String get usersInviteStopped => _t(ar: 'اتوقفت', en: 'Stopped', hi: 'रोका गया');
  String get usersUnused => _t(ar: 'محدش استعملها', en: 'Not used', hi: 'इस्तेमाल नहीं हुआ');
  String get usersWaiting => _t(ar: 'مستني موافقتك', en: 'Waiting for you', hi: 'आपकी स्वीकृति बाकी');
  String get usersAccepted => _t(ar: 'اتوافق عليه', en: 'Approved', hi: 'स्वीकृत');
  String get usersRefused => _t(ar: 'اترفض', en: 'Refused', hi: 'अस्वीकृत');
  String get usersMore => _t(ar: 'أقدم', en: 'Older', hi: 'पुराने');
  String get usersYesterday => _t(ar: 'امبارح', en: 'Yesterday', hi: 'कल');
  String get usersAm => _t(ar: 'ص', en: 'AM', hi: 'AM');
  String get usersPm => _t(ar: 'م', en: 'PM', hi: 'PM');
  String get usersBranch => _t(ar: 'الفرع', en: 'Branch', hi: 'शाखा');
  String get usersNumberChecked => _t(ar: 'الرقم متأكد', en: 'Number confirmed', hi: 'नंबर पक्का');
  String usersToday(String time) => _t(ar: 'النهارده $time', en: 'Today $time', hi: 'आज $time');
  String usersDaysAgo(int n) => _t(
        ar: n == 2 ? 'من يومين' : 'من $n ${n <= 10 ? 'أيام' : 'يوم'}',
        en: '$n days ago',
        hi: '$n दिन पहले',
      );
  String usersMinutesAgo(int n) => _t(
        ar: n < 1 ? 'دلوقتي' : 'من $n ${n >= 3 && n <= 10 ? 'دقايق' : 'دقيقة'}',
        en: n < 1 ? 'Just now' : '$n min ago',
        hi: n < 1 ? 'अभी' : '$n मिनट पहले',
      );
  String usersUntil(String date) => _t(ar: 'لحد $date', en: 'Until $date', hi: '$date तक');
  String usersEnded(String date) => _t(ar: 'انتهت $date', en: 'Ended $date', hi: '$date को समाप्त');
  String usersUsed(int n) => _t(ar: 'استعملها $n', en: 'Used by $n', hi: '$n ने इस्तेमाल किया');
  String usersPending(int n) => _t(ar: 'طلبات مستنية: $n', en: 'Waiting: $n', hi: 'बाकी: $n');
  String usersActiveInvites(int n) => _t(ar: 'الشغالة: $n', en: 'Active: $n', hi: 'चालू: $n');
  String usersStopTitle(String name) => _t(ar: 'إيقاف $name؟', en: 'Stop $name?', hi: '$name को रोकें?');
  String usersDeleteTitle(String name) => _t(ar: 'حذف $name؟', en: 'Delete $name?', hi: '$name को हटाएँ?');
  String usersRejectTitle(String name) => _t(ar: 'رفض طلب $name؟', en: 'Refuse $name\'s request?', hi: '$name का अनुरोध अस्वीकारें?');
  String usersPasswordTitle(String name) => _t(ar: 'كلمة سر جديدة لـ $name؟', en: 'New password for $name?', hi: '$name के लिए नया पासवर्ड?');
  String usersInviteText(String company, String url) => _t(ar: 'تسهيل جفت: دعوة لعمل حساب على $company. سجّل من اللينك ده: $url', en: 'Tashil Gift: an invitation to make an account for $company. Sign up here: $url', hi: 'Tashil Gift: $company के लिए खाता बनाने का निमंत्रण। यहाँ साइन-अप करें: $url');
  String usersLogTitle(String action, String who) => switch (action) {
        'approve' => _t(ar: 'موافقة على $who', en: 'Approved $who', hi: '$who स्वीकृत'),
        'reject' => _t(ar: 'رفض طلب $who', en: 'Refused $who', hi: '$who अस्वीकृत'),
        'update' => _t(ar: 'تعديل صلاحيات $who', en: 'Changed access of $who', hi: '$who की अनुमति बदली'),
        'updateBranches' => _t(ar: 'تعديل بيانات $who', en: 'Changed details of $who', hi: '$who का विवरण बदला'),
        'disable' => _t(ar: 'إيقاف $who', en: 'Stopped $who', hi: '$who को रोका'),
        'enable' => _t(ar: 'رجوع $who', en: 'Brought back $who', hi: '$who को वापस लाया'),
        'resetPassword' => _t(ar: 'كلمة سر جديدة لـ $who', en: 'New password for $who', hi: '$who के लिए नया पासवर्ड'),
        'resetOwnPassword' => _t(ar: '$who غيّر كلمة السر بنفسه', en: '$who set a new password', hi: '$who ने खुद नया पासवर्ड बनाया'),
        'changeOwnPassword' => _t(ar: '$who غيّر كلمة السر بنفسه', en: '$who changed their own password', hi: '$who ने खुद अपना पासवर्ड बदला'),
        'changeOwnPhone' => _t(ar: '$who غيّر رقم الموبايل بنفسه', en: '$who changed their own number', hi: '$who ने खुद अपना नंबर बदला'),
        'changeOwnEmail' => _t(ar: '$who غيّر الإيميل بنفسه', en: '$who changed their own email', hi: '$who ने खुद अपना ईमेल बदला'),
        'deleteSelf' => _t(ar: '$who مسح حسابه بنفسه', en: '$who deleted their own account', hi: '$who ने खुद अपना खाता हटाया'),
        'remove' => _t(ar: 'حذف $who', en: 'Deleted $who', hi: '$who को हटाया'),
        'invite' => _t(ar: 'دعوة لـ $who', en: 'Invitation for $who', hi: '$who के लिए निमंत्रण'),
        'stopInvite' => _t(ar: 'وقف دعوة $who', en: 'Stopped an invitation for $who', hi: '$who का निमंत्रण रोका'),
        _ => '$action $who',
      };
  String get branchCodesTitle => _t(
    ar: 'أكواد دخول الفروع',
    en: 'Branch sign-in codes',
    hi: 'शाखा प्रवेश कोड',
  );
  String get branchCodesSubtitle => _t(
    ar: 'كل شركة ليها كود لوحدها في كل فرع، والمندوب بيشوف شركة الكود بس.',
    en: 'Each company has its own code in each branch, and the rep sees that company only.',
    hi: 'हर शाखा में हर कंपनी का अपना कोड है, और प्रतिनिधि को सिर्फ़ वही कंपनी दिखती है।',
  );
  String get branchCodesChains => _t(
    ar: 'السلاسل',
    en: 'Chains',
    hi: 'चेन',
  );
  String get branchCodesFirst => _t(
    ar: 'بتظهر الأول في الأبلكيشن',
    en: 'Shown first in the app',
    hi: 'ऐप में सबसे पहले',
  );
  String get branchCodesMakeFirst => _t(
    ar: 'خليها تظهر الأول في الأبلكيشن',
    en: 'Show first in the app',
    hi: 'ऐप में सबसे पहले दिखाएं',
  );
  String get branchCodesNoBranches => _t(
    ar: 'مفيش فروع مسجلة في السلسلة دي',
    en: 'This chain has no branches yet',
    hi: 'इस चेन में अभी कोई शाखा नहीं है',
  );
  String get branchCodesNoChains => _t(
    ar: 'مفيش سلاسل مسجلة لسه',
    en: 'No chains yet',
    hi: 'अभी कोई चेन नहीं है',
  );
  String get branchCodesOn => _t(
    ar: 'شغال',
    en: 'On',
    hi: 'चालू',
  );
  String get branchCodesOff => _t(
    ar: 'موقوف',
    en: 'Stopped',
    hi: 'बंद',
  );
  String get branchCodesNone => _t(
    ar: 'من غير كود',
    en: 'No code',
    hi: 'कोड नहीं',
  );
  String get branchCodesCreate => _t(
    ar: 'اعمل كود',
    en: 'Create code',
    hi: 'कोड बनाएं',
  );
  String get branchCodesNew => _t(
    ar: 'كود جديد',
    en: 'New code',
    hi: 'नया कोड',
  );
  String get branchCodesStop => _t(
    ar: 'إيقاف',
    en: 'Stop',
    hi: 'बंद करें',
  );
  String get branchCodesTwoCodes => _t(
    ar: 'الفرع ده ليه كودين شغالين للشركة دي. اعمل كود جديد علشان يفضل واحد بس.',
    en: 'This company has two working codes in this branch. Create a new code to keep only one.',
    hi: 'इस शाखा में इस कंपनी के दो चालू कोड हैं। केवल एक रखने के लिए नया कोड बनाएं।',
  );
  String get branchCodesCompany => _t(
    ar: 'الشركة',
    en: 'Company',
    hi: 'कंपनी',
  );
  String branchCodesIdleCompany(String company) => _t(
    ar: '$company (مفيش حملة شغالة)',
    en: '$company (no running campaign)',
    hi: '$company (कोई चालू अभियान नहीं)',
  );
  String get branchCodesNoCompanies => _t(
    ar: 'مفيش شركات مسجلة لسه',
    en: 'No companies yet',
    hi: 'अभी कोई कंपनी नहीं है',
  );
  String get branchCodesNotRunning => _t(
    ar: 'مفيش حملة شغالة للشركة دي في الفرع. المندوب هيدخل بس مش هيلاقي حملة.',
    en: 'This company has no running campaign in this branch. The rep can sign in but finds no campaign.',
    hi: 'इस शाखा में इस कंपनी का कोई चालू अभियान नहीं है। प्रतिनिधि प्रवेश कर सकता है पर कोई अभियान नहीं मिलेगा।',
  );
  String get branchCodesOnce => _t(
    ar: 'ابعته لمندوب الفرع بس. تقدر تشوفه تاني من «إظهار».',
    en: 'Send it to the branch rep only. You can see it again with Show.',
    hi: 'इसे सिर्फ़ शाखा के प्रतिनिधि को भेजें। «दिखाएं» से दोबारा देख सकते हैं।',
  );
  String get branchCodesOnceAll => _t(
    ar: 'تقدر تشوف أي كود تاني من «إظهار» جنب الفرع.',
    en: 'You can see any code again with Show beside the branch.',
    hi: 'शाखा के पास «दिखाएं» से कोई भी कोड दोबारा देख सकते हैं।',
  );
  String get branchCodesAllTitle => _t(
    ar: 'أكواد الفروع الجديدة',
    en: 'New branch codes',
    hi: 'नए शाखा कोड',
  );
  String get branchCodesCopy => _t(
    ar: 'نسخ',
    en: 'Copy',
    hi: 'कॉपी',
  );
  String get branchCodesCopied => _t(
    ar: 'اتنسخ',
    en: 'Copied',
    hi: 'कॉपी हो गया',
  );
  String get branchCodesDone => _t(
    ar: 'تمام',
    en: 'Done',
    hi: 'ठीक है',
  );
  String get branchCodesCancel => _t(
    ar: 'إلغاء',
    en: 'Cancel',
    hi: 'रद्द करें',
  );
  String get branchCodesOldStops => _t(
    ar: 'الكود القديم هيقف.',
    en: 'The old code stops working.',
    hi: 'पुराना कोड बंद हो जाएगा।',
  );
  String get branchCodesStay => _t(
    ar: 'يفضلوا داخلين',
    en: 'Keep them signed in',
    hi: 'प्रवेश बना रहे',
  );
  String get branchCodesStayWhy => _t(
    ar: 'الكود ضاع، أو مندوب جديد جاي',
    en: 'The code was lost, or a new rep is coming',
    hi: 'कोड खो गया, या नया प्रतिनिधि आ रहा है',
  );
  String get branchCodesLeave => _t(
    ar: 'يخرجوا كلهم',
    en: 'Sign them all out',
    hi: 'सबको बाहर करें',
  );
  String get branchCodesLeaveWhy => _t(
    ar: 'مندوب ساب الشغل أو الكود اتسرّب',
    en: 'A rep left, or the code leaked',
    hi: 'प्रतिनिधि ने काम छोड़ा या कोड लीक हुआ',
  );
  String get branchCodesMake => _t(
    ar: 'اعمل الكود',
    en: 'Create the code',
    hi: 'कोड बनाएं',
  );
  String get branchCodesStopBody => _t(
    ar: 'الكود هيقف، وكل الموبايلات اللي داخلة بيه هتخرج.',
    en: 'The code stops, and every phone signed in with it is signed out.',
    hi: 'कोड बंद हो जाएगा और इससे जुड़े सभी फ़ोन बाहर हो जाएंगे।',
  );
  String get branchCodesNameTitle => _t(
    ar: 'اسم السلسلة بالإنجليزي',
    en: 'Chain name in English',
    hi: 'चेन का अंग्रेज़ी नाम',
  );
  String get branchCodesNameHint => _t(
    ar: 'بيظهر للمندوب في الأبلكيشن. لو فاضي بيظهر الاسم العربي.',
    en: 'Shown to the rep in the app. If empty, the Arabic name is shown.',
    hi: 'ऐप में प्रतिनिधि को दिखता है। खाली हो तो अरबी नाम दिखता है।',
  );
  String get branchCodesSave => _t(
    ar: 'حفظ',
    en: 'Save',
    hi: 'सहेजें',
  );
  String get branchCodesRefresh => _t(
    ar: 'تحديث',
    en: 'Refresh',
    hi: 'रीफ़्रेश करें',
  );
  String get branchCodesUnsure => _t(
    ar: 'مفيش رد من السيرفر. حدّث الصفحة وشوف حالة الفرع قبل ما تعيد.',
    en: 'No answer from the server. Refresh and check the branch before trying again.',
    hi: 'सर्वर से जवाब नहीं मिला। दोबारा करने से पहले रीफ़्रेश करके शाखा की स्थिति देखें।',
  );
  String get branchCodesRefused => _t(
    ar: 'السيرفر ما قبلش الطلب. حدّث الصفحة وجرّب تاني',
    en: 'The server refused the request. Reload the page and try again',
    hi: 'सर्वर ने अनुरोध स्वीकार नहीं किया। पेज रीलोड करके फिर कोशिश करें',
  );
  String get branchCodesFailed => _t(
    ar: 'ما نفعش. جرّب تاني.',
    en: 'That did not work. Try again.',
    hi: 'यह नहीं हुआ। फिर कोशिश करें।',
  );
  /// Some branches are saved as «فرع …» already.
  static String _branchAr(String branch) =>
      branch.startsWith('فرع ') ? branch : 'فرع $branch';
  String get branchCodesShow => _t(
    ar: 'إظهار',
    en: 'Show',
    hi: 'दिखाएं',
  );
  String get branchCodesNotYet => _t(
    ar: 'الكود ده معمول قبل التحديث. هيظهر هنا بعد أول مندوب يدخل بيه، أو اعمل كود جديد.',
    en: 'This code was made before the update. It shows here after the first rep signs in with it, or create a new one.',
    hi: 'यह कोड अपडेट से पहले बना था। किसी प्रतिनिधि के इससे प्रवेश करने के बाद यहां दिखेगा, या नया कोड बनाएं।',
  );
  String get branchCodesPick => _t(
    ar: 'اختار الشركة الأول علشان تشوف فروعها وأكوادها.',
    en: 'Choose the company first to see its branches and codes.',
    hi: 'शाखाएं और कोड देखने के लिए पहले कंपनी चुनें।',
  );
  String branchCodesCampaigns(List<String> names) => names.isEmpty
      ? _t(
          ar: 'مفيش حملة شغالة للشركة في السلسلة دي',
          en: 'No running campaign of this company in this chain',
          hi: 'इस चेन में इस कंपनी का कोई चालू अभियान नहीं',
        )
      : _t(
          ar: 'الحملة: ${names.join('، ')}',
          en: 'Campaign: ${names.join(', ')}',
          hi: 'अभियान: ${names.join(', ')}',
        );
  String branchCodesFirstTitle(String branch) => _t(
    ar: 'تعمل كود ل${_branchAr(branch)}؟',
    en: 'Create a code for $branch?',
    hi: '$branch के लिए कोड बनाएं?',
  );
  String get branchCodesMissingTitle => _t(
    ar: 'تعمل أكواد للفروع الناقصة؟',
    en: 'Create the missing codes?',
    hi: 'बाकी कोड बनाएं?',
  );
  String branchCodesMissingBody(int n, String chain) => _t(
    ar: '${branchCodesBranches(n)} في $chain. المندوب اللي هيدخل بالكود هيشوف الشركة دي بس.',
    en: '${branchCodesBranches(n)} in $chain. A rep who signs in with the code sees this company only.',
    hi: '$chain में ${branchCodesBranches(n)}। कोड से प्रवेश करने वाला प्रतिनिधि सिर्फ़ यही कंपनी देखेगा।',
  );
  String branchCodesMakeFor(String company) => _t(
    ar: 'اعمل لـ $company',
    en: 'Create for $company',
    hi: '$company के लिए बनाएं',
  );
  String get branchCodesStopAll => _t(
    ar: 'إيقاف الكل',
    en: 'Stop all',
    hi: 'सभी बंद करें',
  );
  String get branchCodesStopAllTitle => _t(
    ar: 'توقف كل أكواد الشركة؟',
    en: 'Stop all codes of the company?',
    hi: 'कंपनी के सभी कोड बंद करें?',
  );
  String branchCodesStopAllBody(int codes, int phones, String chain) => _t(
    ar:
        'الأكواد هتقف في ${branchCodesBranches(codes)} في $chain، وكل الموبايلات اللي داخلة بيها هتخرج'
        '${phones > 0 ? ' (${branchCodesPhones(phones)} في آخر 30 يوم)' : ''}. باقي الشركات زي ما هي.',
    en:
        'The codes stop in ${branchCodesBranches(codes)} of $chain, and every phone signed in with them is signed out'
        '${phones > 0 ? ' (${branchCodesPhones(phones)} in the last 30 days)' : ''}. Other companies are not touched.',
    hi:
        '$chain की ${branchCodesBranches(codes)} में कोड बंद होंगे और इनसे जुड़े सभी फ़ोन बाहर हो जाएंगे'
        '${phones > 0 ? ' (पिछले 30 दिन में ${branchCodesPhones(phones)})' : ''}। बाकी कंपनियां वैसी ही रहेंगी।',
  );
  String branchCodesStopFor(String company) => _t(
    ar: 'وقّف أكواد $company',
    en: 'Stop codes of $company',
    hi: '$company के कोड बंद करें',
  );
  String branchCodesNotStopped(int n) => _t(
    ar: '${branchCodesBranches(n)} كودهم لسه شغال. جرّب تاني.',
    en: 'Codes still work in ${branchCodesBranches(n)}. Try again.',
    hi: '${branchCodesBranches(n)} में कोड अभी चालू हैं। फिर कोशिश करें।',
  );
  String branchCodesOneTitle(String branch) => _t(
    ar: 'كود ${_branchAr(branch)}',
    en: 'Code of $branch',
    hi: '$branch का कोड',
  );
  String branchCodesNewTitle(String branch) => _t(
    ar: 'كود جديد ل${_branchAr(branch)}',
    en: 'New code for $branch',
    hi: '$branch के लिए नया कोड',
  );
  String branchCodesStopTitle(String branch) => _t(
    ar: 'توقف كود ${_branchAr(branch)}؟',
    en: 'Stop the code of $branch?',
    hi: '$branch का कोड बंद करें?',
  );
  String branchCodesCreateMissing(int n) => _t(
    ar: 'اعمل كود للفروع الناقصة ($n)',
    en: 'Create the missing codes ($n)',
    hi: 'बाकी कोड बनाएं ($n)',
  );
  String branchCodesSomeFailed(int n) => _t(
    ar: '$n فرع ما اتعملهمش كود. جرّب تاني.',
    en: '$n branches got no code. Try again.',
    hi: '$n शाखाओं का कोड नहीं बना। फिर कोशिश करें।',
  );
  String branchCodesBranches(int n) => _t(
    ar: switch (n) {
      0 => 'مفيش فروع',
      1 => 'فرع واحد',
      2 => 'فرعين',
      <= 10 => '$n فروع',
      _ => '$n فرع',
    },
    en: n == 1 ? '1 branch' : '$n branches',
    hi: '$n शाखाएं',
  );
  String branchCodesPhones(int n) => _t(
    ar: switch (n) {
      0 => 'محدش دخل لسه',
      1 => 'موبايل واحد',
      2 => 'موبايلين',
      <= 10 => '$n موبايلات',
      _ => '$n موبايل',
    },
    en: switch (n) {
      0 => 'Nobody yet',
      1 => '1 phone',
      _ => '$n phones',
    },
    hi: n == 0 ? 'अभी कोई नहीं' : '$n फ़ोन',
  );
  String branchCodesSignedIn(int n) => _t(
    ar: switch (n) {
      1 => 'والموبايل اللي داخل دلوقتي؟',
      2 => 'والموبايلين اللي داخلين دلوقتي؟',
      _ => 'والموبايلات الـ $n اللي داخلة دلوقتي؟',
    },
    en: 'What about the phones signed in now ($n)?',
    hi: 'अभी जुड़े फ़ोन ($n) का क्या करें?',
  );
  // TAG-324: the app's sign-in for companies and marketing.
  String get accountRep => _t(
    ar: 'المندوب',
    en: 'Rep',
    hi: 'प्रतिनिधि',
  );
  String get accountProduct => _t(
    ar: 'شركة المنتج',
    en: 'Product company',
    hi: 'उत्पाद कंपनी',
  );
  String get accountAgency => _t(
    ar: 'شركة الدعاية',
    en: 'Ad agency',
    hi: 'विज्ञापन एजेंसी',
  );
  String get accountMarketing => _t(
    ar: 'التسويق',
    en: 'Marketing',
    hi: 'मार्केटिंग',
  );
  String get accountPhone => _t(
    ar: 'رقم الموبايل',
    en: 'Mobile number',
    hi: 'मोबाइल नंबर',
  );
  String get accountPassword => _t(
    ar: 'كلمة السر',
    en: 'Password',
    hi: 'पासवर्ड',
  );
  String get accountShowPassword => _t(
    ar: 'اظهر كلمة السر',
    en: 'Show password',
    hi: 'पासवर्ड दिखाएँ',
  );
  String get accountHidePassword => _t(
    ar: 'اخفي كلمة السر',
    en: 'Hide password',
    hi: 'पासवर्ड छिपाएँ',
  );
  String get accountNew => _t(
    ar: 'حساب جديد',
    en: 'New account',
    hi: 'नया खाता',
  );
  String get accountNewCompany => _t(
    ar: 'افتح لينك الدعوة اللي وصلك من تسهيل، وسجّل منه. لو ما وصلكش، اطلبه منهم.',
    en: 'Open the invitation link you got from Tashil and sign up there. If you have none, ask them for it.',
    hi: 'तसहील से मिला निमंत्रण लिंक खोलें और वहीं पंजीकरण करें। लिंक नहीं मिला तो उनसे माँगें।',
  );
  String get accountBadPhone => _t(
    ar: 'اكتب رقم موبايل مصري صح، زي 01000000000',
    en: 'Enter a valid Egyptian mobile number, like 01000000000',
    hi: 'सही मिस्री मोबाइल नंबर लिखें, जैसे 01000000000',
  );
  String get accountBadLogin => _t(
    ar: 'الرقم أو كلمة السر غلط',
    en: 'The number or the password is wrong',
    hi: 'नंबर या पासवर्ड ग़लत है',
  );
  String get accountPending => _t(
    ar: 'حسابك لسه مستني الموافقة',
    en: 'Your account is still waiting for approval',
    hi: 'आपके खाते को अभी मंज़ूरी मिलनी बाकी है',
  );
  String get accountStopped => _t(
    ar: 'الحساب ده موقوف. كلّم تسهيل',
    en: 'This account is stopped. Please contact Tashil',
    hi: 'यह खाता बंद है। तसहील से संपर्क करें',
  );
  String get accountEnded => _t(
    ar: 'الدخول انتهى. اكتب رقمك وكلمة السر تاني',
    en: 'You were signed out. Type your number and password again',
    hi: 'आप साइन आउट हो गए हैं। नंबर और पासवर्ड फिर लिखें',
  );
  String get accountCompanyRemoved => _t(
    ar: 'الشركة دي مابقتش على حسابك',
    en: 'This company is no longer on your account',
    hi: 'यह कंपनी अब आपके खाते में नहीं है',
  );
  String get accountOffline => _t(
    ar: 'لا يوجد اتصال',
    en: 'No connection',
    hi: 'कनेक्शन नहीं है',
  );
  String get accountNotWiped => _t(
    ar: 'بيانات الشركة اللي فاتت لسه على الموبايل، فمش هينفع نفتح غيرها. اقفل الأبلكيشن وافتحه وجرّب تاني',
    en: 'The last company\'s data is still on this phone, so nothing else can open. Close the app, open it and try again',
    hi: 'पिछली कंपनी का डेटा अभी फ़ोन पर है, इसलिए दूसरी नहीं खुल सकती। ऐप बंद करके फिर खोलें और कोशिश करें',
  );
  String get accountPick => _t(
    ar: 'اختار الشركة اللي هتشتغل عليها',
    en: 'Choose the company to work on',
    hi: 'काम के लिए कंपनी चुनें',
  );
  String get accountNoCompanies => _t(
    ar: 'مفيش شركات على حسابك دلوقتي. كلّم تسهيل',
    en: 'There is no company on your account now. Please contact Tashil',
    hi: 'अभी आपके खाते में कोई कंपनी नहीं है। तसहील से संपर्क करें',
  );
  String get accountAgencyOnWeb => _t(
    ar:
        'حساب شركة الدعاية لسه مش متاح من الأبلكيشن. '
        'ادخل من لينك الشركة على المتصفح.',
    en:
        'Agency accounts are not in the app yet. '
        'Open the company link in your browser.',
    hi:
        'विज्ञापन एजेंसी का खाता अभी ऐप में उपलब्ध नहीं है। '
        'ब्राउज़र में कंपनी का लिंक खोलें।',
  );
  String get accountEdit => _t(
    ar: 'تعديل',
    en: 'Edit',
    hi: 'बदलाव',
  );
  String get accountView => _t(
    ar: 'عرض',
    en: 'View',
    hi: 'देखना',
  );
  String get accountViewOnly => _t(
    ar: 'عرض بس',
    en: 'View only',
    hi: 'सिर्फ़ देखना',
  );
  String get accountSwitch => _t(
    ar: 'تبديل',
    en: 'Switch',
    hi: 'बदलें',
  );
  String get accountMine => _t(
    ar: 'حسابي',
    en: 'My account',
    hi: 'मेरा खाता',
  );
  // TAG-395: «حسابي» of branch marketing.
  String get accountPhoneRow => _t(
    ar: 'رقم الموبايل (بتدخل بيه)',
    en: 'Mobile number (you sign in with it)',
    hi: 'मोबाइल नंबर (इसी से साइन इन)',
  );
  String get accountEmail => _t(
    ar: 'الإيميل',
    en: 'Email',
    hi: 'ईमेल',
  );
  String get accountNoEmail => _t(
    ar: 'مش مكتوب',
    en: 'Not added',
    hi: 'नहीं जोड़ा गया',
  );
  String get accountEmailTitle => _t(
    ar: 'تغيير الإيميل',
    en: 'Change email',
    hi: 'ईमेल बदलें',
  );
  String get accountEmailText => _t(
    ar: 'للتواصل بس. الدخول بيفضل برقم الموبايل. سيبه فاضي لو عاوز تشيله.',
    en: 'For contact only. You still sign in with your mobile number. Leave it empty to remove it.',
    hi: 'सिर्फ़ संपर्क के लिए। साइन इन मोबाइल नंबर से ही होगा। हटाने के लिए खाली छोड़ें।',
  );
  String get accountBadEmail => _t(
    ar: 'اكتب إيميل صح، زي name@example.com',
    en: 'Enter a valid email, like name@example.com',
    hi: 'सही ईमेल लिखें, जैसे name@example.com',
  );
  String get accountEmailSaved => _t(
    ar: 'الإيميل اتحفظ',
    en: 'Email saved',
    hi: 'ईमेल सहेजा गया',
  );
  String get accountPasswordTitle => _t(
    ar: 'تغيير كلمة السر',
    en: 'Change password',
    hi: 'पासवर्ड बदलें',
  );
  String get accountPasswordText => _t(
    ar: 'أي موبايل تاني داخل بحسابك هيخرج.',
    en: 'Any other phone signed in to your account will be signed out.',
    hi: 'आपके खाते में साइन इन बाकी सभी फ़ोन साइन आउट हो जाएँगे।',
  );
  String get accountPasswordNow => _t(
    ar: 'كلمة السر الحالية',
    en: 'Current password',
    hi: 'मौजूदा पासवर्ड',
  );
  String get accountPasswordNew => _t(
    ar: 'كلمة السر الجديدة',
    en: 'New password',
    hi: 'नया पासवर्ड',
  );
  String get accountPasswordSaved => _t(
    ar: 'كلمة السر اتغيرت',
    en: 'Password changed',
    hi: 'पासवर्ड बदल गया',
  );
  String get accountPhoneTitle => _t(
    ar: 'تغيير رقم الموبايل',
    en: 'Change mobile number',
    hi: 'मोबाइल नंबर बदलें',
  );
  String get accountPhoneText => _t(
    ar: 'هنبعت كود على الرقم الجديد. بعد التأكيد هتدخل بيه بدل القديم.',
    en: 'We will send a code to the new number. Once confirmed, sign in with it instead of the old one.',
    hi: 'हम नए नंबर पर कोड भेजेंगे। पुष्टि के बाद पुराने की जगह इसी से साइन इन करें।',
  );
  String get accountPhoneNew => _t(
    ar: 'الرقم الجديد',
    en: 'New number',
    hi: 'नया नंबर',
  );
  String get accountPhoneSend => _t(
    ar: 'ابعت الكود',
    en: 'Send the code',
    hi: 'कोड भेजें',
  );
  String get accountPhoneSaved => _t(
    ar: 'الرقم اتغير. ادخل بيه من هنا ورايح',
    en: 'Number changed. Sign in with it from now on',
    hi: 'नंबर बदल गया। अब से इसी से साइन इन करें',
  );
  String get accountSamePhone => _t(
    ar: 'ده رقمك دلوقتي. اكتب رقم تاني.',
    en: 'This is your number now. Enter another one.',
    hi: 'यह आपका मौजूदा नंबर है। दूसरा नंबर लिखें।',
  );
  String get accountPhoneNotConfirmed => _t(
    ar: 'وقت التأكيد انتهى. اطلب كود جديد.',
    en: 'The confirmation has expired. Ask for a new code.',
    hi: 'पुष्टि का समय खत्म हो गया। नया कोड माँगें।',
  );
  String get accountSignOut => _t(
    ar: 'تسجيل خروج',
    en: 'Sign out',
    hi: 'साइन आउट',
  );
  String get accountForgot => _t(
    ar: 'نسيت السر؟',
    en: 'Forgot password?',
    hi: 'पासवर्ड भूले?',
  );
  String get accountDelete => _t(
    ar: 'حذف الحساب',
    en: 'Delete account',
    hi: 'खाता हटाएँ',
  );
  String get accountDeleteTitle => _t(
    ar: 'تمسح حسابك؟',
    en: 'Delete your account?',
    hi: 'अपना खाता हटाएँ?',
  );
  String get accountDeleteBody => _t(
    ar: 'هيتمسح رقمك وكلمة السر ودخولك على كل الشركات. اسمك بيفضل في سجل الشغل اللي عملته، من غير رقمك. مش هتقدر ترجّعه.',
    en: 'Your number, your password and your access to every company are deleted. Your name stays, without your number, in the log of the work you did. This cannot be undone.',
    hi: 'आपका नंबर, पासवर्ड और सभी कंपनियों की पहुँच हट जाएगी। आपके किए काम के लॉग में आपका नाम, नंबर के बिना, रहेगा। इसे वापस नहीं किया जा सकता।',
  );
  String get accountDeleteYes => _t(
    ar: 'حذف',
    en: 'Delete',
    hi: 'हटाएँ',
  );
  String get accountDeleteNo => _t(
    ar: 'إلغاء',
    en: 'Cancel',
    hi: 'रद्द करें',
  );
  String get accountDeleteWrong => _t(
    ar: 'كلمة السر غلط',
    en: 'The password is wrong',
    hi: 'पासवर्ड ग़लत है',
  );
  String get accountDeleted => _t(
    ar: 'الحساب اتمسح',
    en: 'The account is deleted',
    hi: 'खाता हटा दिया गया',
  );
  String get accountClosing => _t(
    ar: 'الحساب اتقفل ورقمك اتمسح. باقي الحذف بيخلص عند تسهيل.',
    en: 'The account is closed and your number is deleted. Tashil will finish the rest.',
    hi: 'खाता बंद है और आपका नंबर हटा दिया गया। बाकी काम तसहील पूरा करेगा।',
  );
  String accountOpenPage(String page) => _t(
    ar: 'افتح $page في المتصفح',
    en: 'Open $page in your browser',
    hi: 'ब्राउज़र में $page खोलें',
  );
  String get accountUnsavedTitle => _t(
    ar: 'تتجاهل التعديلات؟',
    en: 'Discard changes?',
    hi: 'बदलाव छोड़ें?',
  );
  String get accountUnsavedBody => _t(
    ar: 'التعديلات اللي ما اتحفظتش هتضيع.',
    en: 'Changes that were not saved will be lost.',
    hi: 'जो बदलाव सहेजे नहीं गए वे खो जाएँगे।',
  );
  String get accountKeepEditing => _t(
    ar: 'كمّل تعديل',
    en: 'Keep editing',
    hi: 'बदलते रहें',
  );
  String get accountDiscard => _t(
    ar: 'تجاهل',
    en: 'Discard',
    hi: 'छोड़ें',
  );
  String accountHello(String name) => _t(
    ar: 'أهلاً $name',
    en: 'Hello $name',
    hi: 'नमस्ते $name',
  );
  String accountIsOther(String type) => _t(
    ar: 'الحساب ده تبع $type',
    en: 'This account is for: $type',
    hi: 'यह खाता इसका है: $type',
  );
  // TAG-325: the branch marketing screens and their sign-up. The sign-up says
  // the same as web/join.js.
  String get marketingCampaigns => _t(
    ar: 'الحملات',
    en: 'Campaigns',
    hi: 'अभियान',
  );
  String get marketingStock => _t(
    ar: 'الأرصدة',
    en: 'Balances',
    hi: 'स्टॉक',
  );
  String get marketingEnded => _t(
    ar: 'المنتهية',
    en: 'Ended',
    hi: 'समाप्त',
  );
  String get marketingEndedTitle => _t(
    ar: 'حملات خلصت أو وقفت',
    en: 'Campaigns that ended or stopped',
    hi: 'समाप्त या रुके हुए अभियान',
  );
  String get marketingEndedNone => _t(
    ar: 'مفيش حملات خلصت في آخر 30 يوم',
    en: 'No campaign ended in the last 30 days',
    hi: 'पिछले 30 दिनों में कोई अभियान समाप्त नहीं हुआ',
  );
  String get marketingRunningTag => _t(
    ar: 'شغالة',
    en: 'Running',
    hi: 'चालू',
  );
  String get marketingEndedTag => _t(
    ar: 'خلصت',
    en: 'Ended',
    hi: 'समाप्त',
  );
  String get marketingStoppedTag => _t(
    ar: 'واقفة',
    en: 'Stopped',
    hi: 'रुका हुआ',
  );
  String get marketingAccepted => _t(
    ar: 'فواتير مقبولة',
    en: 'Accepted receipts',
    hi: 'स्वीकृत रसीदें',
  );
  String get marketingLeft => _t(
    ar: 'هدايا باقية',
    en: 'Gifts left',
    hi: 'बचे उपहार',
  );
  String get marketingCampaign => _t(
    ar: 'الحملة',
    en: 'Campaign',
    hi: 'अभियान',
  );
  String get marketingDay => _t(
    ar: 'اليوم',
    en: 'Day',
    hi: 'दिन',
  );
  String get marketingOtherDay => _t(
    ar: 'يوم تاني',
    en: 'Another day',
    hi: 'दूसरा दिन',
  );
  String get marketingPickBranch => _t(
    ar: 'اختار الفرع',
    en: 'Choose the branch',
    hi: 'शाखा चुनें',
  );
  String get marketingAcceptedTag => _t(
    ar: 'مقبولة',
    en: 'Accepted',
    hi: 'स्वीकृत',
  );
  String get marketingRejectedTag => _t(
    ar: 'مرفوضة',
    en: 'Refused',
    hi: 'अस्वीकृत',
  );
  String get marketingOlder => _t(
    ar: 'الأقدم',
    en: 'Older',
    hi: 'पुरानी',
  );
  String get marketingNoReceipts => _t(
    ar: 'مفيش فواتير هنا',
    en: 'No receipts here',
    hi: 'यहाँ कोई रसीद नहीं',
  );
  String get marketingUnknownBranch => _t(
    ar: 'الفواتير اللي فرعها مش معروف ما بتظهرش هنا',
    en: 'Receipts whose branch is unknown do not show here',
    hi: 'जिन रसीदों की शाखा पता नहीं, वे यहाँ नहीं दिखतीं',
  );
  String get marketingReceipt => _t(
    ar: 'الفاتورة',
    en: 'Receipt',
    hi: 'रसीद',
  );
  String get marketingItems => _t(
    ar: 'الأصناف',
    en: 'Items',
    hi: 'सामान',
  );
  String get marketingNoItems => _t(
    ar: 'مفيش أصناف متسجلة',
    en: 'No items were recorded',
    hi: 'कोई सामान दर्ज नहीं',
  );
  String get marketingCounted => _t(
    ar: 'من أصناف الشركة',
    en: 'A product of the company',
    hi: 'कंपनी का उत्पाद',
  );
  String get marketingReasons => _t(
    ar: 'سبب الرفض',
    en: 'Why it was refused',
    hi: 'अस्वीकृति का कारण',
  );
  String get marketingGifts => _t(
    ar: 'الهدايا',
    en: 'Gifts',
    hi: 'उपहार',
  );
  String get marketingCustomer => _t(
    ar: 'رقم العميل',
    en: 'Customer number',
    hi: 'ग्राहक का नंबर',
  );
  String get marketingCompanyTotal => _t(
    ar: 'منتجات الشركة',
    en: 'Company products',
    hi: 'कंपनी के उत्पाद',
  );
  String get marketingTotal => _t(
    ar: 'إجمالي الفاتورة',
    en: 'Receipt total',
    hi: 'रसीद का कुल',
  );
  String get marketingReceiptDate => _t(
    ar: 'تاريخ الفاتورة',
    en: 'Receipt date',
    hi: 'रसीद की तारीख',
  );
  String get marketingSentAt => _t(
    ar: 'وقت التسجيل',
    en: 'Recorded at',
    hi: 'दर्ज होने का समय',
  );
  String get marketingNoBranch => _t(
    ar: 'مفيش فرع على حسابك دلوقتي. كلّم تسهيل',
    en: 'There is no branch on your account now. Please contact Tashil',
    hi: 'अभी आपके खाते में कोई शाखा नहीं है। तसहील से संपर्क करें',
  );
  String get marketingCampaignGone => _t(
    ar: 'الحملة دي مابقتش في فرعك',
    en: 'This campaign is no longer in your branch',
    hi: 'यह अभियान अब आपकी शाखा में नहीं है',
  );
  String get joinName => _t(
    ar: 'الاسم الثنائي',
    en: 'First and last name',
    hi: 'नाम और उपनाम',
  );
  String get joinPasswordNote => _t(
    ar: '8 حروف على الأقل',
    en: 'At least 8 characters',
    hi: 'कम से कम 8 अक्षर',
  );
  String get joinNext => _t(
    ar: 'التالي',
    en: 'Next',
    hi: 'आगे',
  );
  String get joinCodeTitle => _t(
    ar: 'كود التأكيد',
    en: 'Confirmation code',
    hi: 'पुष्टि कोड',
  );
  String get joinConfirm => _t(
    ar: 'تأكيد',
    en: 'Confirm',
    hi: 'पुष्टि करें',
  );
  String get joinResend => _t(
    ar: 'إعادة الإرسال',
    en: 'Send again',
    hi: 'फिर भेजें',
  );
  String get joinChangePhone => _t(
    ar: 'غيّر الرقم',
    en: 'Change number',
    hi: 'नंबर बदलें',
  );
  String get joinPendingTitle => _t(
    ar: 'طلبك وصل',
    en: 'Request received',
    hi: 'अनुरोध मिल गया',
  );
  String get joinPendingText => _t(
    ar: 'هنراجع بياناتك، وتقدر تدخل بعد الموافقة برقم موبايلك وكلمة السر.',
    en: 'We will review your details. After approval, sign in with your mobile number and password.',
    hi: 'हम आपकी जानकारी देखेंगे। मंज़ूरी के बाद अपने मोबाइल नंबर और पासवर्ड से साइन इन करें।',
  );
  String get joinApprovedTitle => _t(
    ar: 'تمت الموافقة',
    en: 'Approved',
    hi: 'मंज़ूरी मिल गई',
  );
  String get joinApprovedText => _t(
    ar: 'ادخل برقم موبايلك وكلمة السر.',
    en: 'Sign in with your mobile number and password.',
    hi: 'अपने मोबाइल नंबर और पासवर्ड से साइन इन करें।',
  );
  String get joinRejectedTitle => _t(
    ar: 'الطلب اترفض',
    en: 'Request declined',
    hi: 'अनुरोध अस्वीकृत',
  );
  String get joinRejectedText => _t(
    ar: 'كلّم تسهيل لو محتاج تعرف السبب.',
    en: 'Please contact Tashil if you need to know why.',
    hi: 'कारण जानने के लिए तसहील से संपर्क करें।',
  );
  String get joinRefresh => _t(
    ar: 'تحديث',
    en: 'Refresh',
    hi: 'अपडेट करें',
  );
  String get joinEnter => _t(
    ar: 'دخول',
    en: 'Sign in',
    hi: 'साइन इन',
  );
  String get joinStatusFailed => _t(
    ar: 'ما قدرناش نحدّث. جرّب تاني.',
    en: 'Could not refresh. Try again.',
    hi: 'अपडेट नहीं हो सका। फिर कोशिश करें।',
  );
  String get joinBadName => _t(
    ar: 'اكتب الاسم الثنائي، بالحروف بس.',
    en: 'Enter first and last name, letters only.',
    hi: 'नाम और उपनाम लिखें, सिर्फ़ अक्षरों में।',
  );
  String get joinPassShort => _t(
    ar: '8 حروف على الأقل.',
    en: 'At least 8 characters.',
    hi: 'कम से कम 8 अक्षर।',
  );
  String get joinPassDigits => _t(
    ar: 'كلمة السر لازم يكون فيها حروف، مش أرقام بس.',
    en: 'The password needs letters, not only digits.',
    hi: 'पासवर्ड में अक्षर भी होने चाहिए, सिर्फ़ अंक नहीं।',
  );
  String get joinPassPhone => _t(
    ar: 'ما تكتبش رقم موبايلك في كلمة السر.',
    en: 'Do not use your mobile number in the password.',
    hi: 'पासवर्ड में अपना मोबाइल नंबर न लिखें।',
  );
  String get joinPassSpace => _t(
    ar: 'شيل المسافة من أول أو آخر كلمة السر.',
    en: 'Remove the space at the start or end of the password.',
    hi: 'पासवर्ड के शुरू या अंत की खाली जगह हटाएँ।',
  );
  String get joinPassWeak => _t(
    ar: 'اختار كلمة سر أقوى.',
    en: 'Choose a stronger password.',
    hi: 'ज़्यादा मज़बूत पासवर्ड चुनें।',
  );
  String get joinBadBranch => _t(
    ar: 'اختار الفرع من القايمة.',
    en: 'Choose the branch from the list.',
    hi: 'सूची से शाखा चुनें।',
  );
  String get joinCodeLength => _t(
    ar: 'اكتب الـ 6 أرقام.',
    en: 'Enter the 6 digits.',
    hi: '6 अंक लिखें।',
  );
  String get joinCodeWrong => _t(
    ar: 'الكود غلط.',
    en: 'The code is wrong.',
    hi: 'कोड ग़लत है।',
  );
  String get joinCodeOld => _t(
    ar: 'الكود انتهى. اطلب كود جديد.',
    en: 'The code has expired. Ask for a new one.',
    hi: 'कोड की समय-सीमा खत्म हो गई। नया कोड माँगें।',
  );
  String get joinTooMany => _t(
    ar: 'محاولات كتير. استنى شوية وحاول تاني.',
    en: 'Too many tries. Wait a little and try again.',
    hi: 'बहुत ज़्यादा कोशिशें हुईं। थोड़ा रुककर फिर कोशिश करें।',
  );
  String get joinNoSms => _t(
    ar: 'مش قادرين نبعت كود للرقم ده دلوقتي. كلّم تسهيل.',
    en: 'We cannot send a code to this number now. Please contact Tashil.',
    hi: 'अभी इस नंबर पर कोड नहीं भेजा जा सकता। तसहील से संपर्क करें।',
  );
  String get joinLocked => _t(
    ar: 'الرقم ده ليه طلب مستني أو حساب متوقف. كلّم تسهيل.',
    en: 'This number has a waiting request or a stopped account. Please contact Tashil.',
    hi: 'इस नंबर का अनुरोध लंबित है या खाता बंद है। तसहील से संपर्क करें।',
  );
  String get joinInUse => _t(
    ar: 'الرقم ده متسجل قبل كده. كلّم تسهيل.',
    en: 'This number is already registered. Please contact Tashil.',
    hi: 'यह नंबर पहले से पंजीकृत है। तसहील से संपर्क करें।',
  );
  String get joinMember => _t(
    ar: 'عندك حساب شغال. ادخل برقم موبايلك وكلمة السر.',
    en: 'You already have an account. Sign in with your mobile number and password.',
    hi: 'आपका खाता पहले से है। मोबाइल नंबर और पासवर्ड से साइन इन करें।',
  );
  String get joinOtherKind => _t(
    ar: 'الرقم ده على حساب من نوع تاني. استعمل رقم تاني.',
    en: 'This number belongs to another kind of account. Use another number.',
    hi: 'यह नंबर दूसरे प्रकार के खाते का है। दूसरा नंबर इस्तेमाल करें।',
  );
  String get joinStale => _t(
    ar: 'وقت التأكيد انتهى. دوس «التالي» لكود جديد.',
    en: 'The confirmation has expired. Press Next for a new code.',
    hi: 'पुष्टि का समय खत्म हो गया। नए कोड के लिए «आगे» दबाएँ।',
  );
  String get joinAgain => _t(
    ar: 'حصلت مشكلة. حاول تاني.',
    en: 'Something went wrong. Try again.',
    hi: 'कुछ गड़बड़ हुई। फिर कोशिश करें।',
  );
  String marketingRunning(int n) => _t(
    ar: switch (n) {
      0 => 'مفيش حملات شغالة',
      1 => 'حملة واحدة شغالة',
      2 => 'حملتين شغالين',
      <= 10 => '$n حملات شغالة',
      _ => '$n حملة شغالة',
    },
    en: n == 1 ? '1 running campaign' : '$n running campaigns',
    hi: '$n चालू अभियान',
  );
  String marketingAgency(String name) => _t(
    ar: 'الدعاية: $name',
    en: 'Agency: $name',
    hi: 'एजेंसी: $name',
  );
  /// [more]: older ones were not asked for yet.
  String marketingReceipts(int n, {bool more = false}) {
    final count = more ? '+$n' : '$n';
    return _t(
      ar: n == 2 && !more
          ? 'فاتورتين'
          : '$count ${!more && n >= 3 && n <= 10 ? 'فواتير' : 'فاتورة'}',
      en: '$count ${n == 1 && !more ? 'receipt' : 'receipts'}',
      hi: '$count रसीदें',
    );
  }
  String joinCodeSent(String phone) => _t(
    ar: 'بعتنا كود في رسالة للرقم $phone',
    en: 'We sent a code by SMS to $phone',
    hi: 'हमने $phone पर SMS से कोड भेजा है',
  );
  String joinResendIn(int seconds) => _t(
    ar: 'إعادة الإرسال بعد $seconds ثانية',
    en: 'Send again in $seconds seconds',
    hi: '$seconds सेकंड बाद फिर भेजें',
  );
  String joinStill(String time) => _t(
    ar: 'لسه مستني الموافقة. آخر تحديث $time',
    en: 'Still waiting for approval. Last checked $time',
    hi: 'अभी मंज़ूरी बाकी है। पिछली जाँच $time',
  );
  // TAG-270: the rep app's branch sign-in.
  String get repSignInBody => _t(
    ar: 'اختار فرعك واكتب الكود. مرة واحدة بس.',
    en: 'Choose your branch and type its code. You do this only once.',
    hi: 'अपनी शाखा चुनें और उसका कोड लिखें। यह सिर्फ़ एक बार करना है।',
  );
  String get repSignInRevoked => _t(
    ar: 'الدخول وقف على الموبايل ده. اكتب كود الفرع الجديد.',
    en: 'This phone was signed out. Type the new branch code.',
    hi: 'इस फ़ोन का प्रवेश बंद हो गया है। शाखा का नया कोड लिखें।',
  );
  String get repSignInChain => _t(
    ar: 'السلسلة',
    en: 'Chain',
    hi: 'चेन',
  );
  String get repSignInBranch => _t(
    ar: 'الفرع',
    en: 'Branch',
    hi: 'शाखा',
  );
  String get repSignInCode => _t(
    ar: 'كود الفرع',
    en: 'Branch code',
    hi: 'शाखा कोड',
  );
  String get repSignInCodeHint => _t(
    ar: '8 أرقام، من المسؤول',
    en: '8 digits, from your supervisor',
    hi: '8 अंक, आपके सुपरवाइज़र से',
  );
  String get repSignInCodeLength => _t(
    ar: 'الكود 8 أرقام',
    en: 'The code has 8 digits',
    hi: 'कोड 8 अंकों का होता है',
  );
  String get repSignInWrongCode => _t(
    ar: 'الكود مش مظبوط للفرع ده',
    en: 'This code is not right for this branch',
    hi: 'यह कोड इस शाखा के लिए सही नहीं है',
  );
  String repSignInTooMany(int minutes) => _t(
    ar: 'محاولات كتير. جرّب تاني بعد $minutes دقيقة',
    en: 'Too many tries. Try again in $minutes min',
    hi: 'बहुत ज़्यादा प्रयास। $minutes मिनट बाद फिर कोशिश करें',
  );
  String get repSignInDevice => _t(
    ar: 'تعذّر التحقق من الجهاز. اقفل الأبلكيشن وافتحه تاني',
    en: 'This phone could not be verified. Close the app and open it again',
    hi: 'इस फ़ोन की पुष्टि नहीं हो सकी। ऐप बंद करके फिर खोलें',
  );
  String get repSignInNoAnswer => _t(
    ar: 'مفيش رد من السيرفر. اتأكد من النت وجرّب تاني',
    en: 'No answer from the server. Check the internet and try again',
    hi: 'सर्वर से जवाब नहीं मिला। इंटरनेट जाँचें और फिर कोशिश करें',
  );
  String get repSignInNoBranches => _t(
    ar: 'مفيش فروع متاحة للدخول دلوقتي. كلّم المسؤول',
    en: 'No branch is open for sign-in now. Contact your supervisor',
    hi: 'अभी प्रवेश के लिए कोई शाखा उपलब्ध नहीं है। अपने सुपरवाइज़र से बात करें',
  );
  String get repSignInRetry => _t(
    ar: 'حاول تاني',
    en: 'Try again',
    hi: 'पुनः प्रयास',
  );
  String get repSignInByLink => _t(
    ar: 'دخول بلينك',
    en: 'Use link',
    hi: 'लिंक से',
  );
  String get repCompaniesTitle => _t(
    ar: 'اختار الشركة',
    en: 'Choose the company',
    hi: 'कंपनी चुनें',
  );
  String get repCompaniesNone => _t(
    ar: 'مفيش حملة شغالة في فرعك دلوقتي',
    en: 'No campaign is running in your branch now',
    hi: 'अभी आपकी शाखा में कोई अभियान नहीं चल रहा है',
  );
  String repCompaniesNoneOf(String company) => _t(
    ar: 'مفيش حملة شغالة في فرعك دلوقتي ($company)',
    en: 'No campaign is running in your branch now ($company)',
    hi: 'अभी आपकी शाखा में कोई अभियान नहीं चल रहा है ($company)',
  );
  String get repCompaniesRefresh => _t(
    ar: 'تحديث',
    en: 'Refresh',
    hi: 'रीफ़्रेश करें',
  );
  String get repChangeBranch => _t(
    ar: 'تغيير الفرع',
    en: 'Change branch',
    hi: 'शाखा बदलें',
  );
  // TAG-271: receipts kept without internet.
  String get repQueueOpening => _t(
    ar: 'بنفتح الفاتورة المحفوظة',
    en: 'Opening the saved receipt',
    hi: 'सहेजी गई रसीद खोली जा रही है',
  );
  String get repQueuePhoneHint => _t(
    ar: 'مطلوب من غير نت، علشان نعرف نكلمه',
    en: 'Needed with no internet, so we can call them',
    hi: 'इंटरनेट न होने पर ज़रूरी, ताकि हम कॉल कर सकें',
  );
  // TAG-278: the rep app's own menu, home and balance page.
  String get repMenu => _t(ar: 'القايمة', en: 'Menu', hi: 'मेनू');
  String get repMenuGuide => _t(ar: 'دليل الحملة', en: 'Campaign guide', hi: 'अभियान गाइड');
  String get repMenuStock => _t(ar: 'رصيد الهدايا', en: 'Gift balance', hi: 'उपहार स्टॉक');
  String get repMenuInvoices => _t(ar: 'سجل الفواتير', en: 'Receipts log', hi: 'रसीदों की सूची');
  String get repMenuSettings => _t(ar: 'الإعدادات', en: 'Settings', hi: 'सेटिंग्स');
  String get repMenuDarkMode => _t(ar: 'الوضع الداكن', en: 'Dark mode', hi: 'डार्क मोड');
  String get repMenuCountry =>
      _t(ar: 'الدولة والعملة', en: 'Country and currency', hi: 'देश और मुद्रा');
  // TAG-314: the menu's choices and signing out of the branch.
  String get repMenuLanguage => _t(ar: 'اللغة', en: 'Language', hi: 'भाषा');
  String get repSignOut => _t(ar: 'تسجيل خروج', en: 'Sign out', hi: 'साइन आउट');
  String get repSignOutTitle => _t(ar: 'تسجيل خروج؟', en: 'Sign out?', hi: 'साइन आउट करें?');
  String get repSignOutBody => _t(
    ar: 'هتحتاج كود الفرع علشان تدخل تاني.',
    en: 'You will need the branch code to sign in again.',
    hi: 'दोबारा साइन इन करने के लिए शाखा कोड चाहिए होगा।',
  );
  String repSignOutKept(int n) => _t(
    ar: n == 2
        ? 'فيه فاتورتين مستنيين. هيفضلوا محفوظين على الموبايل، وتكمّلهم بعد ما تدخل.'
        : 'فيه ${arabicCount(n, one: 'فاتورة واحدة', two: '', few: 'فواتير', many: 'فاتورة')} مستنية. هتفضل محفوظة على الموبايل، وتكمّلها بعد ما تدخل.',
    en: n == 1
        ? '1 receipt is waiting. It stays on the phone, and you can continue it after you sign in.'
        : '$n receipts are waiting. They stay on the phone, and you can continue them after you sign in.',
    hi: '$n रसीदें बाकी हैं। वे फ़ोन में सेव रहेंगी, और साइन इन के बाद आप उन्हें जारी रख सकते हैं।',
  );
  String get repSignOutOffline => _t(
    ar: 'تسجيل الخروج محتاج نت. جرّب لما يرجع.',
    en: 'Signing out needs internet. Try when it is back.',
    hi: 'साइन आउट के लिए इंटरनेट चाहिए। नेट आने पर कोशिश करें।',
  );
  String get repSignOutBusy => _t(
    ar: 'فيه فاتورة بتتحفظ دلوقتي. جرّب كمان شوية.',
    en: 'A receipt is being saved now. Try again in a moment.',
    hi: 'अभी एक रसीद सेव हो रही है। थोड़ी देर में कोशिश करें।',
  );
  String get repAppCapture => _t(ar: 'صوّر الفاتورة', en: 'Take a photo of the receipt', hi: 'रसीद की फ़ोटो लें');
  String get repAppCaptureTip => _t(
    ar: 'الفاتورة طويلة؟ صوّرها على أجزاء من فوق لتحت',
    en: 'Long receipt? Photograph it in parts, top to bottom',
    hi: 'लंबी रसीद? ऊपर से नीचे भागों में फ़ोटो लें',
  );
  String get repAppGallery =>
      _t(ar: 'المعرض', en: 'Gallery', hi: 'गैलरी');
  String get repAppNextPart => _t(ar: 'جزء تاني', en: 'Next part', hi: 'अगला भाग');
  String get repAppClear => _t(ar: 'مسح', en: 'Clear', hi: 'साफ़ करें');
  String repStockGifts(int n) =>
      _t(ar: _arabicGifts(n), en: n == 1 ? '1 gift' : '$n gifts', hi: '$n उपहार');
  String get repStockRemaining => _t(ar: 'الباقي', en: 'Left', hi: 'बचे हुए');
  String get repGivenTotal => _t(ar: 'اتصرف', en: 'Given', hi: 'दिए गए');
  String get repGivenDay => _t(ar: 'التاريخ', en: 'Date', hi: 'तारीख');
  String get repGivenYesterday => _t(ar: 'امبارح', en: 'Yesterday', hi: 'कल');
  String get repGivenAll => _t(ar: 'الكل', en: 'All', hi: 'सभी');
  String get repGivenOther => _t(ar: 'هدايا تانية', en: 'Other gifts', hi: 'अन्य उपहार');
  String get repGivenNone =>
      _t(ar: 'مفيش هدايا اتصرفت', en: 'No gifts were given', hi: 'कोई उपहार नहीं दिया गया');
  String get repBranchInNoCampaign => _t(
    ar: 'فرعك مش في الحملة دي',
    en: 'Your branch is not in this campaign',
    hi: 'आपकी शाखा इस अभियान में नहीं है',
  );
  String get repStockShared => _t(
    ar: 'رصيد مشترك لكل فروع الحملة',
    en: 'Shared by all branches of the campaign',
    hi: 'अभियान की सभी शाखाओं का साझा स्टॉक',
  );
  String get repStockEmpty => _t(
    ar: 'مفيش هدايا متسجلة للفرع ده',
    en: 'No gifts are set for this branch',
    hi: 'इस शाखा के लिए कोई उपहार दर्ज नहीं है',
  );
  String get repStockUntracked => _t(
    ar: 'الحملة دي مالهاش أرقام رصيد',
    en: 'This campaign has no stock numbers',
    hi: 'इस अभियान में स्टॉक की संख्या नहीं है',
  );
  String get repStockSaved => _t(
    ar: 'أرقام محفوظة على الموبايل، بنحدّثها…',
    en: 'Numbers saved on this phone, updating…',
    hi: 'फ़ोन पर सहेजी गई संख्याएँ, अपडेट हो रही हैं…',
  );

  // TAG-272, TAG-365: the official terms of the rep app, approved by Mohamed
  // on 2026-12-30. Every line must stay true for what the server does. Change
  // kRepTermsVersion (rep_consent.dart) with every change here.
  String get repTermsTitle => _t(ar: 'شروط العرض', en: 'Offer terms', hi: 'ऑफ़र की शर्तें');
  String get privacyPolicy => _t(ar: 'سياسة الخصوصية', en: 'Privacy policy', hi: 'गोपनीयता नीति');
  String privacyPolicyFailed(String url) => _t(
    ar: 'الصفحة ما فتحتش. افتحها من المتصفح: $url',
    en: 'The page did not open. Open it in your browser: $url',
    hi: 'पेज नहीं खुला। इसे अपने ब्राउज़र में खोलें: $url',
  );
  String repTermsVersion(String version) =>
      _t(ar: 'نسخة الشروط $version', en: 'Terms version $version', hi: 'शर्तों का संस्करण $version');
  String repTermsOrganiser(String company) => _t(
    ar: 'المنظم: Switch Point هي منظم هذا السحب وراعيه الرسمي، وهي المسؤولة عن تشغيله وعن قواعده. تقدم شركة $company المنتجات والهدايا.',
    en: 'Organiser: Switch Point organises and is the official sponsor of this draw, and is responsible for running it and for its rules. $company supplies the products and gifts.',
    hi: 'आयोजक: Switch Point इस ड्रॉ का आयोजक और आधिकारिक प्रायोजक है, और इसे चलाने तथा इसके नियमों के लिए ज़िम्मेदार है। उत्पाद और उपहार $company देती है।',
  );
  String repTermsPeriod(String first, String last, {required bool hasFirst, required bool hasLast}) {
    if (!hasFirst) {
      return _t(
        ar: 'المدة: حتى $last بتوقيت القاهرة. آخر موعد للمشاركة هو نهاية هذا اليوم.',
        en: 'Period: until $last, Cairo time. Entry closes at the end of that day.',
        hi: 'अवधि: $last तक, काहिरा समय। भागीदारी उस दिन के अंत में बंद होती है।',
      );
    }
    if (!hasLast) {
      return _t(
        ar: 'المدة: من $first بتوقيت القاهرة.',
        en: 'Period: from $first, Cairo time.',
        hi: 'अवधि: $first से, काहिरा समय।',
      );
    }
    return _t(
      ar: 'المدة: من $first إلى $last بتوقيت القاهرة. آخر موعد للمشاركة هو نهاية آخر يوم.',
      en: 'Period: from $first to $last, Cairo time. Entry closes at the end of the last day.',
      hi: 'अवधि: $first से $last तक, काहिरा समय। भागीदारी अंतिम दिन के अंत में बंद होती है।',
    );
  }
  String get repTermsAllBranches => _t(
    ar: 'الفروع: كل فروع السلسلة',
    en: 'Branches: every branch of the chain',
    hi: 'शाखाएँ: श्रृंखला की सभी शाखाएँ',
  );
  String repTermsBranches(String names) =>
      _t(ar: 'الفروع: $names', en: 'Branches: $names', hi: 'शाखाएँ: $names');
  String repTermsMinimum(String amount, String currency) => _t(
    ar: 'أقل قيمة لمنتجات العرض: $amount $currency',
    en: 'Lowest total of the offer items: $amount $currency',
    hi: 'ऑफ़र के उत्पादों की न्यूनतम राशि: $amount $currency',
  );
  String repTermsPick(RepGiftPick pick) => switch (pick) {
    // The server picks (pickWheelPrize in functions/security_functions.js).
    RepGiftPick.wheel => _t(
      ar: 'اختيار الهدية في العجلة: يختار النظام الهدية عشوائيًا وقت اللعب، وبفرصة متساوية بين أنواع هدايا شريحة الفاتورة المتاحة في الفرع وقتها. مثال: لو المتاح 4 أنواع، ففرصة كل نوع 1 من 4. لا يستطيع المندوب ولا العميل التأثير في النتيجة. قد تظهر على العجلة هدايا نفدت من الفرع، وهذه لا تدخل في الاختيار.',
      en: 'How the wheel picks: the system picks at random at the time of play, with equal chances between the kinds of gifts for the receipt’s tier that the branch has at that time. For example, with 4 kinds available each has a 1 in 4 chance. Neither the representative nor the customer can affect the result. The wheel may show gifts the branch has run out of; those are not part of the pick.',
      hi: 'पहिया कैसे चुनता है: खेलते समय सिस्टम रसीद के स्तर के, उस समय शाखा में मौजूद उपहारों के प्रकारों में से बराबर संभावना के साथ यादृच्छिक रूप से चुनता है। उदाहरण: 4 प्रकार उपलब्ध हों तो हर एक की संभावना 4 में से 1 है। प्रतिनिधि या ग्राहक परिणाम को प्रभावित नहीं कर सकते। पहिये पर वे उपहार भी दिख सकते हैं जो शाखा में खत्म हो चुके हैं; वे चुनाव में शामिल नहीं हैं।',
    ),
    // The phone picks between the gifts of the rule, whatever the branch has
    // left, and the server refuses a gift that has run out.
    RepGiftPick.scratch => _t(
      ar: 'اختيار الهدية في كارت الكشط: يختار التطبيق الهدية عشوائيًا وبفرصة متساوية بين أنواع هدايا الشريحة التي حققتها الفاتورة، ولا تُسلّم إلا إذا كان لها رصيد في الفرع.',
      en: 'How the scratch card picks: the app picks at random, with equal chances between the kinds of gifts for the tier the receipt reached. It is handed over only if the branch has it in stock.',
      hi: 'स्क्रैच कार्ड कैसे चुनता है: ऐप रसीद के स्तर के उपहारों के प्रकारों में से बराबर संभावना के साथ यादृच्छिक रूप से चुनता है। उपहार तभी दिया जाता है जब वह शाखा में बचा हो।',
    ),
    RepGiftPick.choose => _t(
      ar: 'اختيار الهدية: يختار العميل هديته بنفسه من المتاح في الفرع.',
      en: 'How the gift is picked: the customer chooses from what the branch has.',
      hi: 'उपहार का चुनाव: ग्राहक शाखा में मौजूद उपहारों में से स्वयं चुनता है।',
    ),
    RepGiftPick.direct => _t(
      ar: 'اختيار الهدية: الهدية محددة في العرض من دون سحب.',
      en: 'How the gift is picked: the offer sets the gift, with no draw.',
      hi: 'उपहार का चुनाव: उपहार ऑफ़र में तय है, कोई ड्रॉ नहीं।',
    ),
  };
  String repTermsGifts(String names) => _t(ar: 'الهدايا: $names', en: 'Gifts: $names', hi: 'उपहार: $names');

  /// Not a promise: the balances can change while the offer runs.
  String repTermsGiftUnits(String count) => _t(
    ar: 'العدد المخصص للعرض حاليًا: $count. وقد يغيّر المنظم هذا العدد خلال مدة العرض.',
    en: 'The number of gifts set aside for the offer at the moment is $count; the organiser may change it during the offer.',
    hi: 'ऑफ़र के लिए अभी तय उपहारों की संख्या $count है; आयोजक ऑफ़र के दौरान इसे बदल सकता है।',
  );
  String get repTermsEveryOffer => _t(ar: 'الشروط العامة', en: 'General terms', hi: 'सामान्य शर्तें');
  List<String> get repTermsGeneral => [
    _t(
      ar: 'من يشارك: أي شخص أتم 18 سنة. لا توجد أي رسوم للمشاركة.',
      en: 'Who may enter: anyone aged 18 or over. There is no fee.',
      hi: 'कौन भाग ले सकता है: 18 वर्ष या उससे अधिक उम्र का कोई भी व्यक्ति। कोई शुल्क नहीं है।',
    ),
    _t(
      ar: 'طريقة المشاركة: اشترِ منتجات العرض من فرع مشارك خلال المدة، ثم قدم الفاتورة الأصلية للمندوب. منتجات العرض فقط هي التي تُحسب.',
      en: 'How to enter: buy the offer’s products in a participating branch during the period and give the original receipt to the representative. Only the offer’s products count.',
      hi: 'भाग कैसे लें: अवधि के दौरान भाग लेने वाली शाखा से ऑफ़र के उत्पाद खरीदें और असली रसीद प्रतिनिधि को दें। केवल ऑफ़र के उत्पाद गिने जाते हैं।',
    ),
    _t(
      ar: 'عدد الفرص: حسب شرائح العرض المكتوبة أعلاه. تُستخدم الفاتورة مرة واحدة في نفس العرض.',
      en: 'Number of chances: by the tiers of the offer above. A receipt is used once per offer.',
      hi: 'मौकों की संख्या: ऊपर लिखे ऑफ़र के स्तरों के अनुसार। एक ऑफ़र में रसीद एक बार इस्तेमाल होती है।',
    ),
    _t(
      ar: 'التسليم: تُسلّم الهدية في الفرع بعد ظهور النتيجة مباشرة. لا تُستبدل بنقود، إلا إذا نص القانون على ذلك. وتسري على الفاوتشر شروط الجهة التي أصدرته.',
      en: 'Delivery: in the branch, straight after the result is shown. Gifts are not exchanged for cash unless the law says so. A voucher follows the terms of whoever issued it.',
      hi: 'वितरण: परिणाम दिखते ही शाखा में। उपहार नकद में नहीं बदले जाते, जब तक कानून ऐसा न कहे। वाउचर पर उसे जारी करने वाले की शर्तें लागू होती हैं।',
    ),
    _t(
      ar: 'الفواتير التي لا تُقبل: غير الواضحة، أو المعدلة، أو المصورة من شاشة، أو المكتوبة بخط اليد، أو المرتجعة، أو المستخدمة من قبل، أو التي لا تحقق شروط العرض.',
      en: 'Receipts that are refused: unclear, altered, photographed from a screen, handwritten, returned, already used, or not meeting the conditions.',
      hi: 'अस्वीकार की जाने वाली रसीदें: अस्पष्ट, बदली हुई, स्क्रीन से खींची गई, हाथ से लिखी, लौटाई गई, पहले इस्तेमाल हुई, या शर्तें पूरी न करने वाली।',
    ),
    // The game itself must be over by then: the server looks at the campaign
    // and the stock when it is played, not when the receipt arrived.
    _t(
      ar: 'ضعف الإنترنت ونفاد الهدايا: يجب أن تصل الفاتورة إلى النظام وأن يلعب العميل قبل نهاية آخر يوم في العرض، وطالما توجد هدايا في الفرع. بعد ذلك لا تُستحق هدية.',
      en: 'Slow internet or no gifts left: the receipt must reach the system, and the customer must play, before the end of the last day of the offer and while the branch still has gifts. After that no gift is due.',
      hi: 'धीमा इंटरनेट या उपहार खत्म: रसीद का सिस्टम तक पहुँचना और ग्राहक का खेलना ऑफ़र के अंतिम दिन के अंत से पहले, और शाखा में उपहार रहते होना चाहिए। उसके बाद कोई उपहार देय नहीं है।',
    ),
    _t(
      ar: 'البيانات الشخصية: يُستخدم رقم الهاتف والاسم وصورة الفاتورة لفحص الفاتورة وتسليم الهدية ومنع التكرار، وتقرأ خدمة ذكاء اصطناعي من Google صورة الفاتورة على خوادم خارج مصر. التفاصيل في سياسة الخصوصية.',
      en: 'Personal data: the phone number, name and receipt photo are used to check the receipt, give the gift and stop repeats. An artificial intelligence service from Google reads the receipt photo on servers outside Egypt. The privacy policy has the details.',
      hi: 'व्यक्तिगत डेटा: फ़ोन नंबर, नाम और रसीद की फ़ोटो रसीद जाँचने, उपहार देने और दोहराव रोकने के लिए इस्तेमाल होती है। Google की कृत्रिम बुद्धिमत्ता सेवा मिस्र के बाहर के सर्वर पर रसीद की फ़ोटो पढ़ती है। विवरण गोपनीयता नीति में है।',
    ),
    _t(
      ar: 'الشكاوى: \u2066support@sw-point.com\u2069 ويحق للعميل أيضًا التواصل مع جهاز حماية المستهلك.',
      en: 'Complaints: support@sw-point.com. The customer may also contact the Consumer Protection Agency.',
      hi: 'शिकायतें: support@sw-point.com। ग्राहक उपभोक्ता संरक्षण एजेंसी से भी संपर्क कर सकता है।',
    ),
    _t(
      ar: 'Apple وGoogle ليستا من رعاة هذا العرض، ولا علاقة لهما به بأي شكل.',
      en: 'Apple and Google are not sponsors of this offer and are not involved in it in any way.',
      hi: 'Apple और Google इस ऑफ़र के प्रायोजक नहीं हैं और इससे उनका किसी भी तरह का संबंध नहीं है।',
    ),
  ];

  // TAG-282: the app's scan card.
  String get repCustomerData => _t(ar: 'بيانات العميل', en: 'Customer', hi: 'ग्राहक');
  String repScanStep(RepScanStep step) => switch (step) {
    RepScanStep.prepare => _t(ar: 'بنجهّز الصورة', en: 'Preparing the photo', hi: 'फ़ोटो तैयार हो रही है'),
    RepScanStep.read => _t(ar: 'بنقرا الفاتورة', en: 'Reading the receipt', hi: 'रसीद पढ़ी जा रही है'),
    RepScanStep.prices => _t(ar: 'بنراجع الأسعار', en: 'Checking the prices', hi: 'कीमतें जाँची जा रही हैं'),
    RepScanStep.readAgain => _t(ar: 'بنتأكد تاني', en: 'Checking again', hi: 'दोबारा जाँच हो रही है'),
    RepScanStep.savePhoto => _t(ar: 'بنحفظ الصورة', en: 'Saving the photo', hi: 'फ़ोटो सहेजी जा रही है'),
    RepScanStep.gift => _t(ar: 'بنجهّز الهدية', en: 'Preparing the gift', hi: 'उपहार तैयार हो रहा है'),
  };
  List<String> get repScanStages => [
    _t(ar: 'تجهيز', en: 'Prepare', hi: 'तैयारी'),
    _t(ar: 'قراية', en: 'Read', hi: 'पढ़ना'),
    _t(ar: 'الهدية', en: 'Gift', hi: 'उपहार'),
  ];
  String repScanMoreItems(int n) => _t(
    ar: n == 1
        ? 'وكمان صنف'
        : n == 2
        ? 'وكمان صنفين'
        : n <= 10
        ? 'وكمان $n أصناف'
        : 'وكمان $n صنف',
    en: 'And $n more',
    hi: 'और $n',
  );

  // TAG-278: the chances card.
  String _chances(int n) => _t(
    ar: n == 1
        ? 'فرصة واحدة'
        : n == 2
        ? 'فرصتين'
        : n <= 10
        ? '$n فرص'
        : '$n فرصة',
    en: n == 1 ? '1 chance' : '$n chances',
    hi: '$n मौके',
  );
  String chancesTitle({required int won, required int left}) {
    if (left <= 0) {
      return _t(ar: 'لعبت كل فرصك', en: 'All chances played', hi: 'सभी मौके खेले गए');
    }
    if (won == 0) {
      return _t(ar: 'ليك ${_chances(left)}', en: 'You have ${_chances(left)}', hi: 'आपके पास ${_chances(left)} हैं');
    }
    return left == 1
        ? _t(ar: 'لسه ليك فرصة تانية', en: 'You still have 1 more chance', hi: 'आपके पास 1 मौका और है')
        : _t(
            ar: 'لسه ليك ${_chances(left)}',
            en: 'You still have ${_chances(left)}',
            hi: 'आपके पास अभी ${_chances(left)} हैं',
          );
  }

  String chanceNumber(int n) => _t(ar: 'الفرصة $n', en: 'Chance $n', hi: 'मौका $n');
  String get chancePlayNow => _t(ar: 'العبها دلوقتي', en: 'Play it now', hi: 'अभी खेलें');
  String get chanceLater => _t(ar: 'بعدها', en: 'After that', hi: 'इसके बाद');
  String chancesWonSoFar(String gifts) =>
      _t(ar: 'كسبت: $gifts', en: 'Won so far: $gifts', hi: 'अब तक जीता: $gifts');
  // TAG-244: a rep link tapped in another app during a receipt.
  String get repOpenLinkTitle => _t(
    ar: 'تفتح اللينك الجديد؟',
    en: 'Open the new link?',
    hi: 'नया लिंक खोलें?',
  );
  String get repOpenLinkBody => _t(
    ar: 'فيه فاتورة شغال عليها دلوقتي. لو فتحت اللينك هتقفلها.',
    en: 'You are working on a receipt. Opening the link will close it.',
    hi: 'आप एक रसीद पर काम कर रहे हैं। लिंक खोलने पर वह बंद हो जाएगी।',
  );
  String get repOpenLinkStay => _t(
    ar: 'كمّل الفاتورة',
    en: 'Stay here',
    hi: 'यहीं रहें',
  );
  String get repOpenLinkGo =>
      _t(ar: 'افتح اللينك', en: 'Open link', hi: 'लिंक खोलें');
  // TAG-243: the back button while a receipt is being read or saved.
  String get repLeaveScanTitle => _t(
    ar: 'الفاتورة لسه بتتفحص',
    en: 'The receipt is still being checked',
    hi: 'रसीद की जाँच अभी चल रही है',
  );
  String get repLeaveScanBody => _t(
    ar: 'لو خرجت دلوقتي ممكن الفحص يقف، وهتصوّر الفاتورة تاني.',
    en: 'If you leave now the check may stop, and you will photograph the receipt again.',
    hi: 'अभी बाहर जाने पर जाँच रुक सकती है और रसीद की फ़ोटो फिर लेनी होगी।',
  );
  String get repLeaveScanLeave =>
      _t(ar: 'اخرج', en: 'Leave', hi: 'बाहर जाएँ');
  String get repLeaveScanStay =>
      _t(ar: 'استنى النتيجة', en: 'Keep waiting', hi: 'इंतज़ार करें');
  // TAG-143: the rep page's auto mode (every company offer is checked).
  String get repAutoAllCampaigns => _t(
    ar: 'كل عروض الشركة',
    en: 'All company offers',
    hi: 'कंपनी के सभी ऑफ़र',
  );
  String get repAutoAllCampaignsOption => _t(
    ar: 'كل عروض الشركة (تلقائي)',
    en: 'All company offers (auto)',
    hi: 'कंपनी के सभी ऑफ़र (स्वचालित)',
  );
  String get minSpendPrefix => _t(
    ar: 'الحد الأدنى للمشاركة:',
    en: 'Minimum spend:',
    hi: 'न्यूनतम खरीद:',
  );
  String get uploadReceiptInstruction => _t(
    ar: 'قم برفع صورة فاتورة الشراء للحصول على فرص فوز فورية بأحد جوائزنا!',
    en: 'Upload your purchase receipt photo for instant chances to win exciting prizes!',
    hi: 'रोमांचक पुरस्कार जीतने के त्वरित अवसरों के लिए अपनी खरीद रसीद फोटो अपलोड करें!',
  );

  // ---------------------------------------------------------------------------
  // 19. AI Campaign Prompt & Rules Assistant (مساعد الذكاء الاصطناعي للحملات)
  // ---------------------------------------------------------------------------
  String get aiCampaignAssistantTitle => _t(
    ar: 'مساعد الذكاء الاصطناعي لصياغة شروط المهرجان',
    en: 'AI Campaign Idea & Rules Assistant',
    hi: 'एआई अभियान विचार और नियम सहायक',
  );
  String get aiCampaignAssistantSubtitle => _t(
    ar: 'اكتب فكرة العرض بحرية وسيقوم الذكاء الاصطناعي بهيكلة قواعد التدقيق فورياً',
    en: 'Type your promotional offer freely in natural language; AI will format audit rules instantly',
    hi: 'अपनी प्रचार पेशकश को स्वाभाविक भाषा में लिखें; एआई तुरंत ऑडिट नियम तैयार करेगा',
  );
  String get aiCampaignIdeaHint => _t(
    ar: 'اكتب فكرة المهرجان أو شروط العرض هنا بحرية... مثال: عند شراء أي عبوة اسبراي ريكسونا أو أكس يحصل العميل على قسيمة 50 ج.م، وعند شراء كلير 360 مل يحصل على كلير 90 مل هدية، وإذا اشترى قطعتين تريزمي يحصل على عبوة تريزمي 250 مل هدية...',
    en: 'Write your promotional campaign idea or conditions here freely... e.g., Buy 1 Rexona/Axe spray get 50 EGP voucher, Buy Clear 360ml get Clear 90ml free gift, Buy 2 Tresemme get Tresemme 250ml free...',
    hi: 'अपने प्रचार अभियान का विचार या शर्तें यहां स्वतंत्र रूप से लिखें... जैसे, 1 रेक्सोना/एक्स स्प्रे खरीदें और 50 ईजीपी वाउचर पाएं, क्लीयर 360 मिली खरीदें और क्लीयर 90 मिली मुफ़्त उपहार पाएं...',
  );
  String get aiGenerateRulesBtn => _t(
    ar: 'توليد وتنسيق قواعد الفحص بالذكاء الاصطناعي',
    en: 'Generate & Structure Rules with AI',
    hi: 'एआई के साथ नियम बनाएं और व्यवस्थित करें',
  );
  String get aiGeneratingRulesLoading => _t(
    ar: 'جاري صياغة وهيكلة شروط العرض بالذكاء الاصطناعي...',
    en: 'Analyzing campaign idea and structuring rules with AI...',
    hi: 'एआई के साथ अभियान विचार का विश्लेषण और नियमों की संरचना की जा रही है...',
  );
  String get aiValidationSummaryHeader => _t(
    ar: '📋 ملخص منطق التدقيق الذي سيطبقه الذكاء الاصطناعي على الفواتير',
    en: '📋 AI Receipt Audit Logic & Rules Summary',
    hi: '📋 एआई रसीद ऑडिट तर्क और नियम सारांश',
  );
  String get aiPromotionalRulesListTitle => _t(
    ar: 'قواعد العروض والجوائز المستخلصة',
    en: 'Extracted Promotional Rules & Rewards',
    hi: 'निकाले गए प्रचार नियम और पुरस्कार',
  );
  String get voucherRewardLabel => _t(
    ar: 'قسيمة مشتريات',
    en: 'Shopping Voucher',
    hi: 'शॉपिंग वाउचर',
  );
  String get freeProductRewardLabel => _t(
    ar: 'هدية عينية مجانية',
    en: 'Free Gift Item',
    hi: 'मुफ़्त उपहार वस्तु',
  );
  String get gameSpinRewardLabel => _t(
    ar: 'دورة سحب / لعبة',
    en: 'Game Spin Chance',
    hi: 'गेम स्पिन का अवसर',
  );
  String get multipliersAllowedLabel => _t(
    ar: 'مضاعفة الهدايا مع زيادة الكمية',
    en: 'Multipliers active (more qty = more gifts)',
    hi: 'गुणक सक्रिय (अधिक मात्रा = अधिक उपहार)',
  );
  String get clearAiSummaryBtn => _t(
    ar: 'إعادة الصياغة / مسح',
    en: 'Reset / Clear',
    hi: 'रीसेट / साफ़ करें',
  );
  String get presetIdea1 => _t(
    ar: '🎁 اشتري عبوة كبيرة واحصل على عبوة صغيرة هدية',
    en: '🎁 Buy large pack, get small pack free',
    hi: '🎁 बड़ा पैक खरीदें, छोटा पैक मुफ़्त पाएं',
  );
  String get presetIdea2 => _t(
    ar: '🎟️ اشتري أي اسبراي واحصل على قسيمة 50 ج.م',
    en: '🎟️ Buy any spray, get 50 EGP voucher',
    hi: '🎟️ कोई भी स्प्रे खरीदें, 50 ईजीपी वाउचर पाएं',
  );
  String get presetIdea3 => _t(
    ar: '✨ اشتري قطعتين واحصل على قطعة ثالثة مجاناً',
    en: '✨ Buy 2 items, get 3rd item free',
    hi: '✨ 2 वस्तुएं खरीदें, तीसरी वस्तु मुफ़्त पाएं',
  );
  String get presetIdea4 => _t(
    ar: '🎟️ عرض الفاوتشر المتدرج (اسبراي ورول أون)',
    en: '🎟️ Tiered Voucher Offer (Sprays & Roll-ons)',
    hi: '🎟️ स्तरीय वाउचर ऑफ़र (स्प्रे और रोल-ऑन)',
  );
  String get linkedCompanyGiftLabel => _t(
    ar: '🎁 الهدية المربوطة من مخزون الشركة:',
    en: '🎁 Linked Gift from Company Inventory:',
    hi: '🎁 कंपनी इन्वेंट्री से जुड़ा उपहार:',
  );
  String get unlinkedGiftOption => _t(
    ar: '➕ (غير مربوط بهدية محددة من المخزون)',
    en: '➕ (Not linked to specific inventory gift)',
    hi: '➕ (विशिष्ट इन्वेंट्री उपहार से जुड़ा नहीं है)',
  );
  String get ruleLinkedBadge => _t(
    ar: 'مربوط بالمخزون',
    en: 'Linked to Inventory',
    hi: 'इन्वेंट्री से जुड़ा हुआ',
  );
  String get ruleUnlinkedBadge => _t(
    ar: 'بحاجة لاختيار هدية',
    en: 'Gift Unlinked',
    hi: 'उपहार लिंक नहीं है',
  );
  String get deleteRuleTooltip => _t(
    ar: 'حذف / إلغاء هذه القاعدة',
    en: 'Delete / Remove this rule',
    hi: 'इस नियम को हटाएं',
  );
  String get autoDecomposeLabel => _t(
    ar: '⚡ تفكيك تلقائي للمبلغ',
    en: '⚡ Auto-Decompose Amount',
    hi: '⚡ स्वचालित राशि विभाजन',
  );
  String get addGiftToRule => _t(
    ar: '+ إضافة هدية / كارت للمكافأة',
    en: '+ Add Gift / Card to Reward',
    hi: '+ इनाम में उपहार/कार्ड जोड़ें',
  );
  String get cardsBreakdownTitle => _t(
    ar: 'بطاقات وكروت التسليم المعتمدة:',
    en: 'Approved Voucher Breakdown:',
    hi: 'स्वीकृत वाउचर कार्ड विवरण:',
  );
  String get totalCardsValueLabel => _t(
    ar: 'إجمالي قيمة الكروت المربوطة:',
    en: 'Total Linked Cards Value:',
    hi: 'कुल जुड़े कार्डों का मूल्य:',
  );
  String get syncPromptFromRulesBtn => _t(
    ar: '🔄 تنسيق وتحديث تعليمات قراءة الفواتير تلقائياً من القواعد المعتمدة',
    en: '🔄 Auto-Format & Sync Prompt from Rules',
    hi: '🔄 नियमों से प्रॉम्प्ट को स्वतः प्रारूपित और समन्वयित करें',
  );
  String get syncPromptSuccessMsg => _t(
    ar: 'تم تحديث وتنسيق برومبت الفحص بنجاح بناءً على القواعد والمخزون',
    en: 'Audit prompt formatted and synced successfully from rules & inventory',
    hi: 'प्रॉम्प्ट नियमों और इन्वेंट्री के आधार पर सफलतापूर्वक समन्वयित किया गया',
  );
  String get addCustomRuleBtn => _t(
    ar: '+ إضافة شرط / قاعدة ترويجية جديدة',
    en: '+ Add New Promotional Rule',
    hi: '+ नया प्रचार नियम जोड़ें',
  );
  String get editRuleTitle => _t(
    ar: 'تعديل القاعدة الترويجية',
    en: 'Edit Promotional Rule',
    hi: 'प्रचार नियम संपादित करें',
  );
  String get ruleTitleLabel => _t(
    ar: 'عنوان القاعدة الترويجية',
    en: 'Rule Title',
    hi: 'نियम का शीर्षक',
  );
  String get triggerProductLabel => _t(
    ar: 'المنتج / الأصناف المشروطة (الكلمات المفتاحية)',
    en: 'Trigger Product / Required Keywords',
    hi: 'शर्त वाले उत्पाद/कीवर्ड',
  );
  String get minQuantityLabel => _t(
    ar: 'الكمية المشروطة الدنيا',
    en: 'Minimum Required Quantity',
    hi: 'न्यूनतम आवश्यक मात्रा',
  );
  String get rewardTypeLabel => _t(
    ar: 'نوع المكافأة',
    en: 'Reward Type',
    hi: 'इनाम का प्रकार',
  );
  String get chooseInventoryGiftLabel => _t(
    ar: 'اختر الهدية من مخزون هدايا الشركة',
    en: 'Choose Gift from Company Inventory',
    hi: 'कंपनी इन्वेंट्री से उपहार चुनें',
  );
  String get presetRulesDropdownHint => _t(
    ar: '📋 نماذج عروض وقواعد شائعة جاهزة...',
    en: '📋 Quick Preset Offer Templates...',
    hi: '📋 त्वरित पूर्व निर्धारित ऑफ़र टेम्पलेट...',
  );
  String get presetIdeasHeader => _t(
    ar: '💡 نماذج مقترحة لصياغة الأفكار (انقر للإضافة للبرومبت):',
    en: '💡 Template Inspiration Chips (Tap to add to prompt):',
    hi: '💡 टेम्पलेट प्रेरणा चिप्स (प्रॉम्प्ट में जोड़ने के लिए टैप करें):',
  );
  String get dynamicInventoryChipsHeader => _t(
    ar: '📦 هدايا مخزون الشركة المتاحة للعرض:',
    en: '📦 Available Company Inventory Gifts:',
    hi: '📦 उपलब्ध कंपनी इन्वेंट्री उपहार:',
  );
  String get aiScanReceiptTemplate => _t(
    ar: 'استخراج بصمة البونة والفرع بالذكاء الاصطناعي',
    en: 'AI Scan Receipt & Extract Branch Signature',
    hi: 'एआई रसीद स्कैन और शाखा हस्ताक्षर निकालें',
  );
  String get aiScanReceiptTemplateSub => _t(
    ar: 'قم برفع أو تصوير بونة الفاتورة لاستخراج السلسلة والفرع وكود المتجر ونمط الباركود آلياً',
    en: 'Upload or snap a sample receipt to auto-extract chain, branch, store code, and barcode pattern',
    hi: 'श्रृंखला, शाखा, स्टोर कोड और बारकोड पैटर्न को स्वतः निकालने के लिए रसीद अपलोड करें',
  );
  String get uploadReceiptSampleBtn => _t(
    ar: 'رفع صورة بونة الفاتورة',
    en: 'Upload Sample Receipt',
    hi: 'नमूना रसीद अपलोड करें',
  );
  String get analyzingReceiptSignature => _t(
    ar: 'جاري تحليل بصمة البونة ونظام الكاشير POS بالذكاء الاصطناعي...',
    en: 'Analyzing receipt signature & POS cashier system via AI...',
    hi: 'एआई के माध्यम से रसीद हस्ताक्षर और पीओएस कैशियर सिस्टम का विश्लेषण...',
  );
  String get signatureExtractedSuccess => _t(
    ar: 'تم استخراج بصمة البونة والفرع بنجاح',
    en: 'Receipt & Branch Signature Extracted Successfully',
    hi: 'रसीद और शाखा हस्ताक्षर सफलतापूर्वक निकाला गया',
  );
  String get saveChainAndBranchWithSignature => _t(
    ar: '💾 حفظ واعتماد السلسلة والفرع بالبصمة الذكية',
    en: '💾 Save & Verify Chain & Branch with Smart Signature',
    hi: '💾 स्मार्ट हस्ताक्षर के साथ श्रृंखला और शाखा सहेजें और सत्यापित करें',
  );
  String get posStoreId => _t(
    ar: 'كود المتجر في الـ POS',
    en: 'POS Store ID',
    hi: 'पीओएस स्टोर आईडी',
  );
  String get receiptBarcodePattern => _t(
    ar: 'نمط وهيكل رقم الفاتورة والباركود',
    en: 'Receipt & Barcode Pattern',
    hi: 'रसीद और बारकोड पैटर्न',
  );
  String get headerKeywordsLabel => _t(
    ar: 'الكلمات الدلالية لرأس البونة',
    en: 'Header Keywords',
    hi: 'शीर्षक कीवर्ड',
  );
  String get hasSmartSignatureBadge => _t(
    ar: 'بصمة ذكية معتمدة',
    en: 'Verified Smart Signature',
    hi: 'सत्यापित स्मार्ट हस्ताक्षर',
  );
  String get linkWithExistingChain => _t(
    ar: 'ربط بسلسلة تجارية مسجلة',
    en: 'Link to Existing Retail Chain',
    hi: 'मौजूदा खुदरा श्रृंखला से लिंक करें',
  );
  String get createNewChain => _t(
    ar: 'إنشاء سلسلة تجارية جديدة',
    en: 'Create New Retail Chain',
    hi: 'नई खुदरा श्रृंखला बनाएं',
  );
  String get confidenceScoreLabel => _t(
    ar: 'نسبة الدقة',
    en: 'Confidence',
    hi: 'सटीकता',
  );

  // Admin Auth & Security
  String get rememberMe => _t(
    ar: 'تذكر بيانات الدخول',
    en: 'Remember Me',
    hi: 'मुझे याद रखें',
  );
  String get signOutBtn => _t(
    ar: 'تسجيل الخروج',
    en: 'Sign Out',
    hi: 'साइन आउट',
  );
  String get confirmSignOutTitle => _t(
    ar: 'تأكيد تسجيل الخروج',
    en: 'Confirm Sign Out',
    hi: 'साइन आउट की पुष्टि करें',
  );
  String get confirmSignOutMsg => _t(
    ar: 'هل أنت متأكد من رغبتك في تسجيل الخروج وقفل الجلسة الإدارية؟',
    en: 'Are you sure you want to sign out and lock the administrative session?',
    hi: 'क्या आप वाकई साइन आउट करना चाहते हैं और व्यवस्थापकीय सत्र लॉक करना चाहते हैं?',
  );
  String get unauthorizedAccessTitle => _t(
    ar: 'وصول غير مصرح به',
    en: 'Unauthorized Access',
    hi: 'अनधिकृत पहुंच',
  );
  String get unauthorizedAccessMsg => _t(
    ar: 'يرجى تسجيل الدخول بحساب الإدارة المعتمد للوصول إلى لوحة التحكم.',
    en: 'Please sign in with the authorized admin account to access the dashboard.',
    hi: 'डैशबोर्ड तक पहुंचने के लिए कृपया अधिकृत व्यवस्थापक खाते से साइन इन करें।',
  );
  String get secureAdminPortalBadge => _t(
    ar: 'بوابة الإدارة الآمنة (Protected)',
    en: 'Secure Admin Portal (Protected)',
    hi: 'सुरक्षित व्यवस्थापक पोर्टल (संरक्षित)',
  );
  String get invalidAdminCredentialsMsg => _t(
    ar: 'بيانات الدخول غير صحيحة أو الحساب غير مصرح له كمسؤول نظام.',
    en: 'Invalid credentials or account is not authorized as system admin.',
    hi: 'अमान्य क्रेडेंशियल या खाता सिस्टम व्यवस्थापक के रूप में अधिकृत नहीं है।',
  );
  String get unauthorizedError => _t(
    ar: 'غير مصرح لك بتنفيذ هذه العملية. يتطلب صلاحيات مسؤول النظام.',
    en: 'You are not authorized to perform this operation. Admin permissions required.',
    hi: 'आप इस ऑपरेशन को करने के लिए अधिकृत नहीं हैं। व्यवस्थापक अनुमतियां आवश्यक हैं।',
  );
  String get adminProfileTooltip => _t(
    ar: 'الملف الشخصي والحساب',
    en: 'Admin Profile & Account',
    hi: 'व्यवस्थापक प्रोफ़ाइल और खाता',
  );
  String get systemAdminRole => _t(
    ar: 'مسؤول النظام',
    en: 'System Admin',
    hi: 'सिस्टम प्रशासक',
  );
  String get activeSessionLabel => _t(
    ar: 'جلسة إدارية نشطة',
    en: 'Active Admin Session',
    hi: 'सक्रिय प्रशासनिक सत्र',
  );

  // Promoter Gift Inventory & Branch Balance
  String get promoterGiftsBalanceTooltip => _t(
    ar: 'استعراض رصيد ومخزون الهدايا المتبقي بالفروع',
    en: 'View Remaining Gifts & Branch Inventory Balance',
    hi: 'शेष उपहार और शाखा स्टॉक बैलेंस देखें',
  );
  String get promoterGiftsBalanceTitle => _t(
    ar: 'رصيد ومخزون الهدايا المتبقي',
    en: 'Remaining Gifts & Stock Balance',
    hi: 'शेष उपहार और स्टॉक बैलेंस',
  );
  String get promoterGiftsBalanceSubtitle => _t(
    ar: 'متابعة حية ولحظية للكميات المتبقية والمخصصة لكل فرع بالحملة',
    en: 'Real-time monitoring of remaining & allocated quantities per branch',
    hi: 'प्रत्येक शाखा के लिए शेष और आवंटित मात्रा की रीयल-टाइम निगरानी',
  );
  String get campaignBranchesTitle => _t(
    ar: 'فروع الحملة الترويجية',
    en: 'Campaign Branches',
    hi: 'अभियान की शाखाएं',
  );
  String get allBranchesScope => _t(
    ar: 'كافة فروع السلسلة (مخزون مركزي للحملة)',
    en: 'All Chain Branches (Central Campaign Stock)',
    hi: 'सभी शाखाएं (केंद्रीय अभियान स्टॉक)',
  );
  String get selectBranchToViewStock => _t(
    ar: 'اختر الفرع لعرض تفاصيل الهدايا المتبقية فيه:',
    en: 'Select a branch to view remaining gift inventory:',
    hi: 'उपहार स्टॉक देखने के लिए शाखा चुनें:',
  );
  String get remainingOutOfTotal => _t(
    ar: 'متبقي',
    en: 'Remaining',
    hi: 'शेष',
  );
  String get outOfLabel => _t(
    ar: 'من إجمالي',
    en: 'of total',
    hi: 'कुल में से',
  );
  String get giftStatusAvailable => _t(
    ar: 'متوفر',
    en: 'In Stock',
    hi: 'उपलब्ध',
  );
  String get giftStatusLow => _t(
    ar: 'متبقي قليل',
    en: 'Low Stock',
    hi: 'कम स्टॉक',
  );
  /// TAG-109: count left in a branch, in the branch picker («5 متبقي»).
  String remainingInBranchShort(int n) => _t(
    ar: '$n متبقي',
    en: '$n left',
    hi: '$n शेष',
  );
  /// TAG-109: pin the selected branch as the default.
  String get pinBranchAction => _t(
    ar: 'تثبيت',
    en: 'Pin',
    hi: 'पिन करें',
  );
  String get giftStatusEmpty => _t(
    ar: 'نفد المخزون',
    en: 'Out of Stock',
    hi: 'स्टॉक समाप्त',
  );
  String get noGiftsAllocatedForBranch => _t(
    ar: 'لا توجد هدايا مخصصة لهذا الفرع حالياً',
    en: 'No gifts allocated for this branch currently',
    hi: 'वर्तमान में इस शाखा के लिए कोई उपहार आवंटित नहीं है',
  );
  String get totalBranchStock => _t(
    ar: 'إجمالي رصيد الفرع',
    en: 'Total Branch Stock',
    hi: 'कुल शाखा स्टॉक',
  );
  String get closeInventoryDialog => _t(
    ar: 'إغلاق نافذة الرصيد',
    en: 'Close Inventory',
    hi: 'विंडो बंद करें',
  );
  String get branchGiftsCountLabel => _t(
    ar: 'أنواع هدايا',
    en: 'Gift Types',
    hi: 'उपहार प्रकार',
  );
  String get promoterDailyDisbursalTab => _t(
    ar: 'حركة السحب والتوزيع اليومي',
    en: 'Daily Handover & Disbursals',
    hi: 'दैनिक वितरण और हैंडओवर',
  );
  String get promoterStockBalanceTab => _t(
    ar: 'رصيد ومخزون الهدايا',
    en: 'Gifts & Stock Balance',
    hi: 'उपहार और स्टॉक बैलेंस',
  );
  String get promoterDailyDisbursalTitle => _t(
    ar: 'سجل السحب والتوزيع اليومي للهدايا',
    en: 'Daily Gifts Handover & Disbursal Log',
    hi: 'दैनिक उपहार वितरण लॉग',
  );
  String get disbursedOnDateLabel => _t(
    ar: 'المنصرف في هذا اليوم',
    en: 'Disbursed on this date',
    hi: 'इस तिथि पर वितरित',
  );
  String get totalDisbursedCountLabel => _t(
    ar: 'إجمالي الهدايا المنصرفة',
    en: 'Total Disbursed Gifts',
    hi: 'कुल वितरित उपहार',
  );
  String get totalDisbursedVouchersLabel => _t(
    ar: 'إجمالي الفواتشرات المنصرفة',
    en: 'Total Disbursed Vouchers',
    hi: 'कुल वितरित वाउचर',
  );
  String get disbursedInvoicesCountLabel => _t(
    ar: 'عدد الفواتير المنفذة',
    en: 'Processed Invoices',
    hi: 'संसाधित बिल',
  );
  String get todayShortcut => _t(
    ar: 'اليوم',
    en: 'Today',
    hi: 'आज',
  );
  String get allTimeShortcut => _t(
    ar: 'إجمالي الحملة',
    en: 'All-Time Total',
    hi: 'कुल अभियान',
  );
  String get previousDayTooltip => _t(
    ar: 'اليوم السابق',
    en: 'Previous Day',
    hi: 'पिछला दिन',
  );
  String get nextDayTooltip => _t(
    ar: 'اليوم التالي',
    en: 'Next Day',
    hi: 'अगला दिन',
  );
  String get selectDateTooltip => _t(
    ar: 'اختيار تاريخ محدد',
    en: 'Select Specific Date',
    hi: 'विशिष्ट तिथि चुनें',
  );
  String get noDisbursalsOnDate => _t(
    ar: 'لم يتم تسجيل أي عمليات صرف هدايا في هذا التاريخ',
    en: 'No gift disbursements recorded on this date',
    hi: 'इस तिथि पर कोई उपहार वितरण दर्ज नहीं किया गया',
  );
  String get branchRemainingStockLabel => _t(
    ar: 'الرصيد المتبقي بالفرع',
    en: 'Branch Remaining Stock',
    hi: 'शाखा में शेष स्टॉक',
  );
  String get disbursedVoucherAmountLabel => _t(
    ar: 'إجمالي قيمة الفواتشر المنصرفة',
    en: 'Disbursed Vouchers Value',
    hi: 'वितरित वाउचर मूल्य',
  );

  // ---------------------------------------------------------------------------
  // 30.5 Voucher Serial Numbers Tracking & Admin Reset System
  // ---------------------------------------------------------------------------
  String get voucherSerialsSectionTitle => _t(
    ar: 'أرقام بطاقات الفواتشرات المستحقة (إلزامي)',
    en: 'Voucher Card Serial Numbers (Mandatory)',
    hi: 'वाउचर कार्ड सीरियल नंबर (अनिवार्य)',
  );
  String get voucherSerialsSectionTitleOptional => _t(
    ar: 'أرقام بطاقات الفواتشرات المستحقة (اختياري)',
    en: 'Voucher Card Serial Numbers (Optional)',
    hi: 'वाउचर कार्ड सीरियल नंबर (वैकल्पिक)',
  );
  String get voucherSerialsSectionSubtitle => _t(
    ar: 'يرجى تسجيل الأرقام التسلسلية المطبوعة على بطاقات الفواتشرات لتأكيد الصرف والمطابقة مع العهدة',
    en: 'Please enter the serial numbers printed on physical voucher cards for inventory audit',
    hi: 'ऑडिट के लिए भौतिक वाउचर कार्ड पर मुद्रित सीरियल नंबर दर्ज करें',
  );
  String get voucherSerialsSectionSubtitleOptional => _t(
    ar: 'يمكنك تسجيل الأرقام التسلسلية المطبوعة على بطاقات الفواتشرات لمطابقة العهدة (اختياري)',
    en: 'You can record physical voucher card serial numbers for stock verification (optional)',
    hi: 'स्टॉक सत्यापन के लिए भौतिक वाउचर कार्ड सीरियल नंबर दर्ज कर सकते हैं (वैकल्पिक)',
  );
  String get campaignVoucherSerialsSettingTitle => _t(
    ar: 'تسجيل أرقام كروت الفواتشرات',
    en: 'Voucher Card Serial Numbers',
    hi: 'वाउचर कार्ड सीरियल नंबर',
  );
  String get campaignVoucherSerialsSettingSubtitle => _t(
    ar: 'تحديد ما إذا كان إدخال الأرقام التسلسلية لكروت الفواتشرات إلزامياً للمندوب عند تسليم الهدية أو اختيارياً (الافتراضي: اختياري)',
    en: 'Determine whether entering voucher serial numbers is mandatory or optional for promoters upon gift handover (Default: Optional)',
    hi: 'निर्धारित करें कि उपहार सौंपते समय प्रमोटरों के लिए वाउचर सीरियल दर्ज करना अनिवार्य है या वैकल्पिक (डिफ़ॉल्ट: वैकल्पिक)',
  );
  String get voucherSerialsMandatoryBadge => _t(
    ar: 'إلزامي للمندوب',
    en: 'Mandatory for Promoter',
    hi: 'प्रमोटर के लिए अनिवार्य',
  );
  String get voucherSerialsOptionalBadge => _t(
    ar: 'اختياري (الافتراضي)',
    en: 'Optional (Default)',
    hi: 'वैकल्पिक (डिफ़ॉल्ट)',
  );
  String get voucherSerialInputLabel => _t(
    ar: 'رقم كارت الفواتشر',
    en: 'Voucher Serial Number',
    hi: 'वाउचर सीरियल नंबर',
  );
  String get voucherSerialInputHint => _t(
    ar: 'مثال: 2789241/1',
    en: 'e.g. 2789241/1',
    hi: 'उदा. 2789241/1',
  );
  String get voucherSerialRequiredError => _t(
    ar: 'يرجى إدخال رقم كارت الفواتشر',
    en: 'Please enter the voucher serial number',
    hi: 'कृपया वाउचर सीरियल नंबर दर्ज करें',
  );
  String get voucherSerialDuplicateInTxError => _t(
    ar: 'تم إدخال هذا الرقم لكارت آخر في نفس المعاملة',
    en: 'This serial number was entered for another card in this transaction',
    hi: 'यह सीरियल नंबर इस लेनदेन में दूसरे कार्ड के लिए दर्ज किया गया है',
  );
  String get voucherSerialAlreadyClaimedError => _t(
    ar: 'هذا الكارت مسجل كمنصرف مسبقاً في الحملة',
    en: 'This voucher card is already recorded as claimed in this campaign',
    hi: 'यह वाउचर कार्ड इस अभियान में पहले से दावा किया गया है',
  );
  String get voucherSerialsManagementTitle => _t(
    ar: 'إدارة وسجل أرقام بطاقات الفواتشرات',
    en: 'Voucher Cards Registry & Reset',
    hi: 'वाउचर कार्ड रजिस्ट्री और रीसेट',
  );
  String get voucherSerialsManagementSubtitle => _t(
    ar: 'استعلام وبحث أرقام كروت الفواتشرات المسلمة وإعادة تعيينها لإعادة الاستخدام في حملات جديدة',
    en: 'Search claimed voucher card serials and reset them for future campaign cycles',
    hi: 'दावा किए गए वाउचर सीरियल खोजें और नए अभियान के लिए रीसेट करें',
  );
  String get resetVoucherSerialsBtn => _t(
    ar: 'إعادة تعيين أرقام الفواتشرات لإعادة الاستخدام',
    en: 'Reset Voucher Serials for Reuse',
    hi: 'पुनः उपयोग के लिए वाउचर रीसेट करें',
  );
  String get resetVoucherSerialsConfirmTitle => _t(
    ar: 'تأكيد إعادة تعيين أرقام الفواتشرات',
    en: 'Confirm Voucher Serials Reset',
    hi: 'वाउचर सीरियल रीसेट की पुष्टि करें',
  );
  String get resetVoucherSerialsConfirmMsg => _t(
    ar: 'سيتم فك حظر الأرقام التسلسلية السابقة والسماح بإعادة استخدام نفس البطاقات البلاستيكية في دورات وحملات جديدة، مع بقاء كافة سجلات الفواتير التاريخية محفوظة بالكامل.',
    en: 'Previous serial numbers will be released for reuse in new campaigns while all historical transaction records remain completely intact.',
    hi: 'पिछले सीरियल नंबर नए अभियानों में पुनः उपयोग के लिए अनलॉक हो जाएंगे जबकि सभी पिछले रिकॉर्ड सुरक्षित रहेंगे।',
  );
  String get voucherSerialsResetSuccess => _t(
    ar: 'تمت إعادة تعيين سجل أرقام الفواتشرات بنجاح وإتاحة استخدامها مجدداً',
    en: 'Voucher serial numbers registry reset successfully for reuse',
    hi: 'वाउचर सीरियल रजिस्ट्री सफलतापूर्वक रीसेट हो गई',
  );
  String get totalClaimedVoucherCards => _t(
    ar: 'إجمالي كروت الفواتشرات المسجلة',
    en: 'Total Registered Voucher Cards',
    hi: 'कुल पंजीकृत वाउचर कार्ड',
  );
  String get searchVoucherSerialPlaceholder => _t(
    ar: 'بحث برقم كارت الفواتشر (مثال: 2789241/1)...',
    en: 'Search by voucher serial (e.g. 2789241/1)...',
    hi: 'वाउचर नंबर से खोजें (उदा. 2789241/1)...',
  );
  String get noVouchersClaimedYet => _t(
    ar: 'لم يتم تسجيل أي كروت فواتشرات مسلمة حتى الآن',
    en: 'No claimed voucher cards recorded yet',
    hi: 'अभी तक कोई वाउचर कार्ड रिकॉर्ड नहीं हुआ है',
  );

  // ---------------------------------------------------------------------------
  // 31. Promoter & Client Portal: Campaign Brief & Offer Rules Dialog
  // ---------------------------------------------------------------------------
  String get promoterCampaignBriefTooltip => _t(
    ar: 'فكرة وشروط العرض الترويجي (Campaign Brief)',
    en: 'Campaign Brief & Promotional Conditions',
    hi: 'अभियान का संक्षिप्त विवरण और शर्तें',
  );
  String get campaignBriefTitle => _t(
    ar: 'فكرة وشروط العرض الترويجي',
    en: 'Campaign Brief & Offer Rules',
    hi: 'प्रचार अभियान के नियम और विवरण',
  );
  String get campaignBriefSubtitle => _t(
    ar: 'دليل بنود العرض الترويجي وشروط استحقاق الهدايا والقسائم المعتمدة',
    en: 'Guide to promotional rules, eligibility conditions, and certified rewards',
    hi: 'प्रचार नियमों, पात्रता शर्तों और प्रमाणित पुरस्कारों की गाइड',
  );
  String get promotionalConditionsListTitle => _t(
    ar: 'بنود وشروط العروض الترويجية المعتمدة',
    en: 'Approved Promotional Conditions & Rules',
    hi: 'स्वीकृत प्रचार नियम और शर्तें',
  );
  String get campaignIdeaSummaryTitle => _t(
    ar: 'ملخص فكرة المهرجان والعرض',
    en: 'Campaign Overview & Concept',
    hi: 'अभियान की मुख्य अवधारणा',
  );
  String get ruleConditionBuy => _t(
    ar: 'الشرط: شراء',
    en: 'Condition: Buy',
    hi: 'शर्त: खरीदें',
  );
  String get ruleConditionGet => _t(
    ar: 'المكافأة المستحقة',
    en: 'Earned Reward',
    hi: 'पात्र इनाम',
  );
  String get ruleMultiplierAllowed => _t(
    ar: 'مضاعفة الهدايا مع زيادة الكمية',
    en: 'Multipliers allowed with increased quantity',
    hi: 'मात्रा बढ़ने पर इनाम कई गुना',
  );
  String get campaignValidityPeriod => _t(
    ar: 'فترة سريان العرض',
    en: 'Validity Period',
    hi: 'वैधता अवधि',
  );
  String get noSpecificPromotionalRules => _t(
    ar: 'لا توجد شروط خاصة للأصناف، يتم الفوز وفقاً للحد الأدنى للشراء.',
    en: 'No specific item rules; eligibility based on minimum purchase amount.',
    hi: 'कोई विशेष आइटम नियम नहीं, न्यूनतम खरीद राशि पर लागू।',
  );
  String get closeBriefDialog => _t(
    ar: 'إغلاق الدليل',
    en: 'Close Guide',
    hi: 'गाइड बंद करें',
  );
  String get campaignGeneralConditions => _t(
    ar: 'الشروط العامة للحملة',
    en: 'General Campaign Conditions',
    hi: 'अभियान की सामान्य शर्तें',
  );

  // ---------------------------------------------------------------------------
  // 21. Granular Portal Status Controls & Suspended Campaign Screens
  // ---------------------------------------------------------------------------
  String get promoterPortalLabel => _t(
    ar: 'بوابة المندوب والعميل',
    en: 'Promoter & Client Portal',
    hi: 'प्रमोटर और ग्राहक पोर्टल',
  );
  String get managerPortalLabel => _t(
    ar: 'بوابة مدير الشركة',
    en: 'Company Manager Portal',
    hi: 'कंपनी प्रबंधक पोर्टल',
  );
  String get portalStatusActive => _t(
    ar: 'مفعلة',
    en: 'Active',
    hi: 'सक्रिय',
  );
  String get portalStatusPaused => _t(
    ar: 'متوقفة',
    en: 'Paused',
    hi: 'रुकी हुई',
  );
  String get promoterPortalToggleTooltipActive => _t(
    ar: 'بوابة المندوب والعميل مفعلة حالياً - اضغط لإيقاف استقبال الفواتير',
    en: 'Promoter portal is active - tap to pause receipt submission',
    hi: 'प्रमोटर पोर्टल सक्रिय है - रसीद सबमिशन रोकने के लिए टैप करें',
  );
  String get promoterPortalToggleTooltipPaused => _t(
    ar: 'بوابة المندوب والعميل متوقفة - اضغط لإعادة تفعيلها فورياً',
    en: 'Promoter portal is paused - tap to reactivate immediately',
    hi: 'प्रमोटर पोर्टल रुका हुआ है - तुरंत पुनः सक्रिय करने के लिए टैप करें',
  );
  String get managerPortalToggleTooltipActive => _t(
    ar: 'بوابة مدير الشركة مفعلة حالياً - اضغط لتعليق صلاحية الوصول',
    en: 'Manager portal is active - tap to suspend dashboard access',
    hi: 'प्रबंधक पोर्टल सक्रिय है - डैशबोर्ड पहुंच निलंबित करने के लिए टैप करें',
  );
  String get managerPortalToggleTooltipPaused => _t(
    ar: 'بوابة مدير الشركة متوقفة - اضغط لإعادة فتح البوابة فورياً',
    en: 'Manager portal is paused - tap to reopen portal immediately',
    hi: 'प्रबंधक पोर्टल रुका हुआ है - पोर्टल तुरंत पुनः खोलने के लिए टैप करें',
  );
  String get promoterSuspendedTitle => _t(
    ar: 'تم إيقاف هذه الحملة الترويجية مؤقتاً',
    en: 'Promotion Temporarily Suspended',
    hi: 'अभियान अस्थायी रूप से निलंबित है',
  );
  String get promoterSuspendedMessage => _t(
    ar: 'نحيطكم علماً بأن استقبال الفواتير والمشاركة في هذه الحملة متوقف حالياً من قِبل إدارة النظام. إذا كنت أحد ممثلي الترويج المعتمدين، يرجى مراجعة مشرفك أو التواصل مع الإدارة.',
    en: 'Receipt submission and promotion participation are currently paused by system administration. If you are an authorized promoter, please check with your supervisor or contact administration.',
    hi: 'सिस्टम प्रशासन द्वारा रसीद सबमिशन और अभियान भागीदारी वर्तमान में रोक दी गई है। यदि आप एक अधिकृत प्रमोटर हैं, तो कृपया अपने पर्यवेक्षक से संपर्क करें या प्रशासन से संपर्क करें।',
  );
  String get managerSuspendedTitle => _t(
    ar: 'تم تعليق صلاحية الوصول لبوابة الإدارة',
    en: 'Manager Dashboard Access Suspended',
    hi: 'प्रबंधक डैशबोर्ड का उपयोग निलंबित है',
  );
  String get managerSuspendedMessage => _t(
    ar: 'تم إيقاف صلاحية استعراض التقارير وسجل الفواتير لهذه الحملة مؤقتاً. يرجى التواصل مع إدارة النظام المركزية لإعادة تفعيل الصلاحية.',
    en: 'Access to analytics and invoice logs for this campaign is temporarily paused. Please contact central system administration for reactivation.',
    hi: 'इस अभियान के लिए एनालिटिक्स और रसीद ऑडिट तक पहुंच अस्थायी रूप से रोक दी गई है। कृपया पुनः सक्रियण के लिए केंद्रीय प्रशासन से संपर्क करें।',
  );
  String get contactAdminBtn => _t(
    ar: 'تواصل مع الإدارة',
    en: 'Contact Administration',
    hi: 'प्रशासन से संपर्क करें',
  );
  String get refreshStatusBtn => _t(
    ar: 'تحديث وفحص الحالة',
    en: 'Refresh & Check Status',
    hi: 'रीफ्रेश करें और स्थिति जांचें',
  );
  String get contactAdminCopied => _t(
    ar: 'تم نسخ بيانات التواصل مع الإدارة للحافظة',
    en: 'Admin contact details copied to clipboard',
    hi: 'व्यवस्थापक संपर्क विवरण क्लिपबोर्ड पर कॉपी किया गया',
  );
  String get supportTeamNotice => _t(
    ar: 'فريق دعم وإدارة المنصة متاح للمساعدة.',
    en: 'Platform support and administration team is available to assist.',
    hi: 'प्लेटफ़ॉर्म सहायता और प्रशासन टीम सहायता के लिए उपलब्ध है।',
  );

  // ---------------------------------------------------------------------------
  // 22. Enhanced Duplicate & Already Drawn Receipt Messages
  // ---------------------------------------------------------------------------
  String get duplicateReceiptAlreadyDrawnTitle => _t(
    ar: 'تم السحب على هذه الفاتورة من قبل (مسجلة مسبقاً)',
    en: 'Receipt Already Participated / Drawn',
    hi: 'रसीद पहले ही ड्रा में भाग ले चुकी है',
  );
  String get duplicateReceiptAlreadyDrawnSubtitle => _t(
    ar: 'عفواً، هذه الفاتورة تم استخدامها ودخول السحب واستلام الجائزة مسبقاً، ولا يمكن تكرار المشاركة بنفس الفاتورة.',
    en: 'This receipt was previously submitted, entered the draw, and claimed a prize. Duplicate participation is not permitted.',
    hi: 'यह रसीद पहले सबमिट की गई थी, ड्रा में प्रवेश किया था, और पुरस्कार प्राप्त किया था। पुनः भागीदारी की अनुमति नहीं है।',
  );
  String get duplicateReceiptConditionTitle => _t(
    ar: 'حالة الفاتورة: مستخدمة مسبقاً',
    en: 'Receipt Status: Previously Used',
    hi: 'रसीद स्थिति: पहले से उपयोग की गई',
  );
  String get duplicateReceiptConditionDesc => _t(
    ar: 'رقم الفاتورة مسجل بالنظام وتمت المشاركة بها من قبل. تم تحديث بيانات الإيصال في السجلات مع الحفاظ على الجائزة المسجلة.',
    en: 'Receipt number is already recorded in the system with a claimed prize. Receipt data was updated in the audit logs.',
    hi: 'रसीद संख्या पहले से ही सिस्टम में दर्ज है। ऑडिट लॉग में रसीद डेटा अपडेट कर दिया गया है।',
  );
  String get duplicateReceiptBadge => _t(
    ar: 'تم السحب مسبقاً',
    en: 'Already Drawn',
    hi: 'पहले ही ड्रा हुआ',
  );

  // ---------------------------------------------------------------------------
  // 23. Promoter Invoices Log & Branch History
  // ---------------------------------------------------------------------------
  String get promoterInvoicesLogTooltip => _t(
    ar: 'سجل الفواتير والمدخلات للفروع',
    en: 'Campaign & Branch Invoices Log',
    hi: 'अभियान और शाखा रसीदें',
  );
  String get promoterInvoicesDialogTitle => _t(
    ar: 'سجل فواتير الحملة ومدخلات الفروع',
    en: 'Campaign & Branch Invoices Log',
    hi: 'अभियान और शाखा रसीदें',
  );
  String get promoterInvoicesDialogSubtitle => _t(
    ar: 'مرجع كامل لجميع الفواتير المدخلة مع تصفية وتثبيت الفرع',
    en: 'Complete reference of submitted invoices with branch filtering & pinning',
    hi: 'शाखा फ़िल्टरिंग और पिनिंग के साथ प्रस्तुत रसीदों का पूरा संदर्भ',
  );
  String get promoterAllBranchesOption => _t(
    ar: 'جميع الفروع',
    en: 'All Branches',
    hi: 'सभी शाखाएं',
  );
  String get pinMyBranchTooltip => _t(
    ar: 'تثبيت كفرعي الافتراضي',
    en: 'Pin as my default branch',
    hi: 'मेरी डिफ़ॉल्ट शाखा के रूप में पिन करें',
  );
  String get unpinBranchTooltip => _t(
    ar: 'إلغاء تثبيت الفرع',
    en: 'Unpin branch',
    hi: 'शाखा अनपिन करें',
  );
  String get branchPinnedSuccess => _t(
    ar: 'تم تثبيت هذا الفرع كفرعك الافتراضي بنجاح',
    en: 'Branch pinned as your default branch successfully',
    hi: 'शाखा को आपकी डिफ़ॉल्ट शाखा के रूप में सफलतापूर्वक पिन किया गया',
  );
  String get branchUnpinnedSuccess => _t(
    ar: 'تم إلغاء تثبيت الفرع الافتراضي',
    en: 'Default branch unpinned',
    hi: 'डिफ़ॉल्ट शाखा अनपिन की गई',
  );
  String get searchInvoicesPlaceholder => _t(
    ar: 'بحث برقم الفاتورة، هاتف العميل، التاريخ، أو اسم العميل...',
    en: 'Search by receipt #, customer phone, date, or name...',
    hi: 'रसीद #, ग्राहक फोन, तारीख, या नाम से खोजें...',
  );
  String get totalInvoicesCountLabel => _t(
    ar: 'إجمالي الفواتير',
    en: 'Total Invoices',
    hi: 'कुल रसीदें',
  );
  String get totalInvoicesValueLabel => _t(
    ar: 'إجمالي القيمة',
    en: 'Total Value',
    hi: 'कुल मूल्य',
  );
  String get noInvoicesForBranch => _t(
    ar: 'لا توجد فواتير مسجلة لهذا الفرع حتى الآن.',
    en: 'No invoices recorded for this branch yet.',
    hi: 'इस शाखा के लिए अभी तक कोई रसीद दर्ज नहीं है।',
  );
  String get noInvoicesFoundSearch => _t(
    ar: 'لا توجد فواتير مطابقة لمعايير البحث.',
    en: 'No invoices matching search criteria.',
    hi: 'खोज मानदंडों से मेल खाने वाली कोई रसीद नहीं मिली।',
  );
  // TAG-279: the receipts log and the campaign guide. [app] is the rep app,
  // which has the short texts; the web link keeps its Arabic as it was.
  String repLogAccepted({bool app = false}) => app
      ? _t(ar: 'مقبولة', en: 'Accepted', hi: 'स्वीकृत')
      : _t(ar: 'معتمدة ومقبولة', en: 'Accepted', hi: 'स्वीकृत');
  String repLogRejected({bool app = false}) => app
      ? _t(ar: 'مرفوضة', en: 'Rejected', hi: 'अस्वीकृत')
      : _t(ar: 'مرفوضة وغير مقبولة', en: 'Rejected', hi: 'अस्वीकृत');
  String repLogReason({bool app = false}) => app
      ? _t(ar: 'سبب الرفض', en: 'Reason', hi: 'कारण')
      : _t(ar: 'سبب الرفض وعدم الاستحقاق:', en: 'Rejection Reason:', hi: 'अस्वीकृति का कारण:');
  String get repLogNoReason => _t(
    ar: 'الفاتورة غير مطابقة لشروط الحملة أو تفتقر للمنتجات المؤهلة.',
    en: 'Receipt does not meet promotion conditions.',
    hi: 'रसीद अभियान की शर्तें पूरी नहीं करती।',
  );
  // TAG-289: a saved refusal reason is Arabic text; these are its short titles.
  String get repLogHandwritten => _t(ar: 'فاتورة مكتوبة بخط اليد', en: 'Handwritten receipt', hi: 'हाथ से लिखी रसीद');
  String get repLogTampered => _t(ar: 'فيه تعديل أو شطب في الفاتورة', en: 'Receipt looks edited', hi: 'रसीद में बदलाव दिखता है');
  String get repLogScreenPhoto => _t(ar: 'الصورة ملتقطة من شاشة', en: 'Photo taken of a screen', hi: 'स्क्रीन से ली गई फ़ोटो');
  String get repLogNotReceipt => _t(ar: 'الصورة مش بون كاشير', en: 'Not a cashier receipt', hi: 'यह कैशियर की रसीद नहीं है');
  String get repLogUnreadable => _t(ar: 'الصورة مش واضحة', en: 'Photo is not clear', hi: 'फ़ोटो साफ़ नहीं है');
  String get repLogIncomplete => _t(ar: 'الفاتورة مش كاملة في الصورة', en: 'Receipt is cut off', hi: 'रसीद पूरी नहीं दिखती');
  String get repLogOutOfDate => _t(ar: 'تاريخ الفاتورة بره فترة العرض', en: 'Receipt date is outside the offer', hi: 'रसीद की तारीख ऑफ़र अवधि से बाहर है');
  String get repLogWrongBranch => _t(ar: 'الفرع مش مشارك في العرض', en: 'Branch not in this offer', hi: 'शाखा इस ऑफ़र में नहीं है');
  String get repLogWrongChain => _t(ar: 'السلسلة مش مشاركة في العرض', en: 'Store chain not in this offer', hi: 'स्टोर चेन इस ऑफ़र में नहीं है');
  String get repLogShown => _t(ar: 'الفواتير المعروضة', en: 'Shown receipts', hi: 'दिखाई गई रसीदें');
  /// [shown] is a count, or «…» while it is not known; a «+» means more.
  String repLogCount(String shown, {bool app = false}) {
    final n = int.tryParse(shown);
    if (app && n != null) {
      return _t(
        ar: n == 0
            ? '0 فاتورة'
            : arabicCount(n, one: 'فاتورة واحدة', two: 'فاتورتين', few: 'فواتير', many: 'فاتورة'),
        en: n == 1 ? '1 receipt' : '$n receipts',
        hi: n == 1 ? '1 रसीद' : '$n रसीदें',
      );
    }
    return _t(ar: '$shown فاتورة', en: shown == '1' ? '1 receipt' : '$shown receipts', hi: '$shown रसीदें');
  }
  String get repLogRejectedFilter => _t(ar: 'المرفوضة', en: 'Rejected', hi: 'अस्वीकृत');
  String repLogRejectedCount(String n) => _t(ar: '$n مرفوضة', en: '$n Rejected', hi: '$n अस्वीकृत');
  String get repLogSales => _t(ar: 'المبيعات', en: 'Sales', hi: 'बिक्री');
  String repLogAcceptedFilter({bool app = false}) => app
      ? _t(ar: 'المقبولة', en: 'Accepted', hi: 'स्वीकृत')
      : _t(ar: 'المعتمدة', en: 'Accepted', hi: 'स्वीकृत');
  String repLogToday({bool app = false}) =>
      _t(ar: app ? 'النهارده' : 'اليوم', en: 'Today', hi: 'आज');
  String repLogAllDays({bool app = false}) => app
      ? _t(ar: 'كل الأيام', en: 'All days', hi: 'सभी दिन')
      : _t(ar: 'الكل', en: 'All', hi: 'सभी');
  String repLogDate({bool app = false}) => app
      ? _t(ar: 'تاريخ', en: 'Date', hi: 'तारीख')
      : _t(ar: 'يوم / فترة...', en: 'Date / Range...', hi: 'तारीख / अवधि...');
  String repLogDateTitle({bool app = false}) =>
      app ? _t(ar: 'التاريخ', en: 'Date', hi: 'तारीख') : pickDateOrRangeTitle;
  String repLogOneDay({bool app = false}) =>
      app ? _t(ar: 'يوم واحد', en: 'One day', hi: 'एक दिन') : singleDayOption;
  String repLogDayRange({bool app = false}) =>
      app ? _t(ar: 'من يوم ليوم', en: 'From day to day', hi: 'एक दिन से दूसरे दिन तक') : dateRangeOption;
  String repLogSearch({bool app = false}) => app
      ? _t(ar: 'رقم الفاتورة أو الموبايل', en: 'Receipt or phone number', hi: 'रसीद या फ़ोन नंबर')
      : searchInvoicesPlaceholder;
  String get repLogRecent => _t(ar: 'الأخيرة', en: 'Recent', hi: 'हाल की खोज');
  String get repLogRemoveRecent => _t(ar: 'شيل', en: 'Remove', hi: 'हटाएँ');
  String repLogNoResults(String query) => _t(
    ar: 'مفيش نتايج لـ "$query"',
    en: 'No results for "$query"',
    hi: '"$query" के लिए कुछ नहीं मिला',
  );
  String repLogResults(int n) => _t(ar: 'النتايج: $n', en: 'Results: $n', hi: 'परिणाम: $n');
  String get repLogClear => _t(ar: 'مسح', en: 'Clear', hi: 'साफ़ करें');
  String get repLogDeviceNote => _t(
    ar: 'تظهر فواتيرك المرفوعة من هذا الجهاز فقط (السجل محفوظ على هذا الجهاز)',
    en: 'Showing receipts uploaded from this device (history saved on this device)',
    hi: 'केवल इस डिवाइस से अपलोड की गई रसीदें दिख रही हैं (सूची इसी डिवाइस पर है)',
  );
  String repLogOtherDevice(int n) => _t(
    ar: 'يتضمن السجل $n فاتورة لهذا الفرع مسجلة من جلسة/جهاز آخر.',
    en: 'Includes $n receipt(s) for this branch from another session/device.',
    hi: 'इसमें इस शाखा की $n रसीदें किसी दूसरे सत्र/डिवाइस की हैं।',
  );
  // TAG-383: how old the list is (rep app only).
  String repLogTime(String time, [String? day]) => _t(
    ar: day == null ? 'الساعة $time' : 'يوم $day الساعة $time',
    en: day == null ? time : '$day, $time',
    hi: day == null ? time : '$day, $time',
  );
  String repLogUpdated(String when) =>
      _t(ar: 'آخر تحديث $when', en: 'Updated at $when', hi: '$when पर अपडेट किया गया');
  String repLogSavedUpdating(String when) => _t(
    ar: 'محفوظة من $when، بنحدّثها…',
    en: 'Saved at $when, updating…',
    hi: '$when की सहेजी सूची, अपडेट हो रही है…',
  );
  String repLogSavedFailed(String when) => _t(
    ar: 'ما اتحدّثتش من $when',
    en: 'Not updated since $when',
    hi: '$when से अपडेट नहीं हुई',
  );
  /// TAG-400: not updated, and the saved list has nothing on the picked days.
  String repLogSavedNone({required bool oneDay, required bool range}) => oneDay
      ? _t(
          ar: 'القايمة المحفوظة مفيهاش فواتير في اليوم ده',
          en: 'The saved list has no receipts on this day',
          hi: 'सहेजी सूची में इस दिन की कोई रसीद नहीं है',
        )
      : range
      ? _t(
          ar: 'القايمة المحفوظة مفيهاش فواتير في الفترة دي',
          en: 'The saved list has no receipts in this period',
          hi: 'सहेजी सूची में इस अवधि की कोई रसीद नहीं है',
        )
      : _t(
          ar: 'القايمة المحفوظة مفيهاش فواتير',
          en: 'The saved list has no receipts',
          hi: 'सहेजी सूची में कोई रसीद नहीं है',
        );
  String get repLogSavedNoneHint => _t(
    ar: 'ممكن يكون فيه فواتير جديدة لسه ما ظهرتش.',
    en: 'There may be new receipts that do not show yet.',
    hi: 'हो सकता है नई रसीदें अभी न दिख रही हों।',
  );
  String get repLogBranchLoading => _t(
    ar: 'بنحمّل فواتير الفرع…',
    en: 'Loading the branch receipts…',
    hi: 'शाखा की रसीदें लोड हो रही हैं…',
  );
  String get repLogPhoneOnly => _t(
    ar: 'فواتير الفرع ما اتحمّلتش، دي فواتير الموبايل ده بس',
    en: 'The branch receipts did not load. These are from this phone only.',
    hi: 'शाखा की रसीदें लोड नहीं हुईं। ये केवल इस फ़ोन की हैं।',
  );
  String repLogNewestOnly(int n) => _t(
    ar: 'الأرقام من أحدث $n فاتورة في الفرع، وفيه أقدم.',
    en: 'Counted from the newest $n receipts of the branch. There are older ones.',
    hi: 'संख्या शाखा की सबसे नई $n रसीदों की है। पुरानी भी हैं।',
  );
  String get repLogOlderFailed => _t(
    ar: 'الفواتير الأقدم ما اتحمّلتش. جرّب تاني.',
    en: 'Older receipts did not load. Try again.',
    hi: 'पुरानी रसीदें लोड नहीं हुईं। फिर कोशिश करें।',
  );
  String get repLogOlder => _t(ar: 'فواتير أقدم', en: 'Older receipts', hi: 'पुरानी रसीदें');
  String get repLogLoadFailed => _t(
    ar: 'حدث خطأ أثناء تحميل الفواتير',
    en: 'The receipts did not load',
    hi: 'रसीदें लोड नहीं हुईं',
  );
  String repLogNet(double total) =>
      _t(ar: 'صافي الفاتورة $total', en: 'Receipt net $total', hi: 'रसीद की कुल राशि $total');
  String get repLogCopyNumber => _t(ar: 'نسخ الرقم', en: 'Copy number', hi: 'नंबर कॉपी करें');
  String repLogPrize(String prize) => _t(ar: 'الجائزة: $prize', en: 'Gift: $prize', hi: 'उपहार: $prize');
  String repLogPlayed(int chances) =>
      _t(ar: 'تم السحب ($chances فرص)', en: 'Played ($chances chances)', hi: 'खेला गया ($chances मौके)');
  String repLogVouchers(String serials) =>
      _t(ar: 'كروت الفواتشر: $serials', en: 'Voucher Cards: $serials', hi: 'वाउचर कार्ड: $serials');
  String repLogNote(String text) =>
      _t(ar: 'ملاحظة الذكاء الاصطناعي: $text', en: 'AI note: $text', hi: 'एआई टिप्पणी: $text');
  String repLogProducts(int n) => _t(
    ar: 'المنتجات المكتشفة في الفاتورة ($n):',
    en: 'Products found on the receipt ($n):',
    hi: 'रसीद में मिले उत्पाद ($n):',
  );
  String get repLogProduct => _t(ar: 'منتج', en: 'Product', hi: 'उत्पाद');
  String repLogProductLine(int qty, String price, String line, String currency) => _t(
    ar: 'الكمية: $qty | السعر: $price | السطر $line $currency',
    en: 'Quantity: $qty | Price: $price | Line $line $currency',
    hi: 'मात्रा: $qty | मूल्य: $price | पंक्ति $line $currency',
  );
  // TAG-382: the campaign's items in an opened receipt card (rep app only).
  String repItemsCount(int n) => _t(
    ar: switch (n) { 1 => 'صنف واحد', 2 => 'صنفين', <= 10 => '$n أصناف', _ => '$n صنف' },
    en: n == 1 ? '1 item' : '$n items',
    hi: '$n उत्पाद',
  );
  String get repItemsTotal => _t(ar: 'الإجمالي', en: 'Total', hi: 'कुल');
  String repItemsQuantity(String n) => _t(ar: 'الكمية $n', en: 'Quantity $n', hi: 'मात्रा $n');
  String repItemsRest(int n) => _t(ar: 'الباقي $n', en: '$n more', hi: '$n और');
  String get repItemsNoBarcode => _t(ar: 'من غير باركود', en: 'No barcode', hi: 'बारकोड नहीं');
  String get repItemsNoPrice => _t(ar: 'من غير سعر', en: 'No price', hi: 'मूल्य नहीं');
  String get repItemsNone => _t(ar: 'مفيش أصناف من الحملة', en: 'No campaign items', hi: 'अभियान का कोई उत्पाद नहीं');
  String get repItemsNotSaved => _t(
    ar: 'الأصناف مش محفوظة للفاتورة دي',
    en: 'Items were not saved for this receipt',
    hi: 'इस रसीद के उत्पाद सेव नहीं हैं',
  );
  String get repItemsRetry => _t(ar: 'حاول تاني', en: 'Try again', hi: 'पुनः प्रयास');
  String get repItemsFailed => _t(ar: 'الأصناف ما اتحمّلتش', en: 'Items did not load', hi: 'उत्पाद लोड नहीं हुए');
  /// The empty list on the web link.
  String get repLogNoneInCampaign => _t(
    ar: 'لا توجد فواتير مسجلة في هذه الحملة حتى الآن.',
    en: 'No receipts in this campaign yet.',
    hi: 'इस अभियान में अभी तक कोई रसीद नहीं है।',
  );
  String get repLogNoneHint => _t(
    ar: 'ستظهر جميع الفواتير التي يقوم المندوب برفعها وتدقيقها بالذكاء الاصطناعي هنا مباشرة.',
    en: 'Every receipt the rep uploads shows here.',
    hi: 'प्रतिनिधि की अपलोड की गई हर रसीद यहाँ दिखेगी।',
  );
  /// The empty list in the app. It says what was looked at, so a branch with
  /// older receipts is never said to have none. [accepted] is the state filter.
  String repLogNone({bool? accepted, required bool oneDay, required bool range}) {
    final state = switch (accepted) {
      null => '',
      true => _t(ar: ' مقبولة', en: 'accepted ', hi: 'स्वीकृत '),
      false => _t(ar: ' مرفوضة', en: 'rejected ', hi: 'अस्वीकृत '),
    };
    if (oneDay) {
      return _t(ar: 'مفيش فواتير$state في اليوم ده', en: 'No ${state}receipts on this day', hi: 'इस दिन कोई $stateरसीद नहीं');
    }
    if (range) {
      return _t(ar: 'مفيش فواتير$state في الفترة دي', en: 'No ${state}receipts in this period', hi: 'इस अवधि में कोई $stateरसीद नहीं');
    }
    return _t(ar: 'مفيش فواتير$state لسه', en: 'No ${state}receipts yet', hi: 'अभी कोई $stateरसीद नहीं');
  }

  String repGuideHeading({bool app = false}) => app ? repMenuGuide : campaignBriefTitle;
  String repGuideOffers({bool app = false}) =>
      app ? _t(ar: 'العروض', en: 'Offers', hi: 'ऑफ़र') : promotionalConditionsListTitle;
  String repGuideGift({bool app = false}) =>
      app ? _t(ar: 'هدية', en: 'Gift', hi: 'उपहार') : freeProductRewardLabel;
  String repGuideActive({bool app = false}) =>
      app ? _t(ar: 'شغالة', en: 'Active', hi: 'सक्रिय') : repGuideActiveLabel;
  String repGuideTo({bool app = false}) =>
      app ? _t(ar: 'لحد', en: 'Until', hi: 'तक') : repGuideToInclusive;
  String repGuideCondition({bool app = false}) =>
      app ? _t(ar: 'الشرط', en: 'Condition', hi: 'शर्त') : ruleConditionBuy;
  // TAG-289: the last part of the guide, short in the app.
  String repGuideBranches({bool app = false}) =>
      app ? _t(ar: 'الفروع', en: 'Branches', hi: 'शाखाएँ') : repGuideParticipatingOrgs;
  String repGuideGet({bool app = false}) =>
      app ? _t(ar: 'تاخد', en: 'You get', hi: 'आपको मिलेगा') : ruleConditionGet;
  String get repGuideWheelSpin =>
      _t(ar: 'لفة على عجلة الحظ', en: 'A spin of the prize wheel', hi: 'प्राइज़ व्हील का एक स्पिन');
  String get repGuideOfferItems => _t(ar: 'أصناف العرض', en: 'the offer items', hi: 'ऑफ़र के आइटम');
  String repGuideSpendFromShort(String amount, String currency, String products) => _t(
    ar: 'اشتري بـ $amount $currency أو أكتر من $products',
    en: 'Spend $amount $currency or more on $products',
    hi: '$products पर $amount $currency या अधिक खर्च करें',
  );
  String repGuideSpendRangeShort(String min, String max, String currency, String products) => _t(
    ar: 'اشتري بـ $min لحد $max $currency من $products',
    en: 'Spend $min to $max $currency on $products',
    hi: '$products पर $min से $max $currency तक खर्च करें',
  );
  // TAG-311: the app's condition as lines, the amount and then the products.
  String repGuideSpendAmount(String amount, String currency) => _t(
    ar: 'اشتري بـ $amount $currency أو أكتر',
    en: 'Spend $amount $currency or more',
    hi: '$amount $currency या अधिक खर्च करें',
  );
  String repGuideSpendRangeAmount(String min, String max, String currency) => _t(
    ar: 'اشتري بـ $min لحد $max $currency',
    en: 'Spend $min to $max $currency',
    hi: '$min से $max $currency तक खर्च करें',
  );
  String repGuideBuyPieces(int n) => _t(
    ar: 'اشتري ${arabicCount(n, one: 'قطعة واحدة', two: 'قطعتين', few: 'قطع', many: 'قطعة')}',
    en: n == 1 ? 'Buy 1 piece' : 'Buy $n pieces',
    hi: '$n पीस खरीदें',
  );
  String get repGuideFromThese =>
      _t(ar: 'من الأصناف دي:', en: 'From these items:', hi: 'इन आइटम में से:');
  String repGuideFromProducts(String products) =>
      _t(ar: 'من $products:', en: 'From $products:', hi: '$products में से:');
  String get repGuideAllTogether =>
      _t(ar: 'لازم مع بعض:', en: 'All of these together:', hi: 'ये सभी एक साथ:');
  String repGuideShowAll(int n) => _t(ar: 'الكل ($n)', en: 'All ($n)', hi: 'सभी ($n)');
  String get repGuideShowLess => _t(ar: 'أقل', en: 'Less', hi: 'कम');

  String get viewReceiptDetails => _t(
    ar: 'تفاصيل الفاتورة',
    en: 'Receipt Details',
    hi: 'रसीद विवरण',
  );
  String get receiptZoomImage => _t(
    ar: 'معاينة صورة الفاتورة',
    en: 'Preview Receipt Image',
    hi: 'रसीद छवि पूर्वावलोकन',
  );

  // ---------------------------------------------------------------------------
  // 24. Branch Prize Allocation & Supply Management (Manager Portal)
  // ---------------------------------------------------------------------------
  String get adjustBranchAllocationTitle => _t(
    ar: 'تعديل وتزويد حصة الفرع',
    en: 'Adjust & Supply Branch Allocation',
    hi: 'शाखा कोटा संशोधित और आपूर्ति करें',
  );
  String get adjustBranchAllocationSubtitle => _t(
    ar: 'زيادة أو تعديل رصيد الهدايا المخصص لهذا الفرع في الفعالية',
    en: 'Increase or adjust the allocated prize quantity for this branch in the campaign',
    hi: 'इस अभियान में इस शाखा के लिए आवंटित उपहार मात्रा बढ़ाएं या समायोजित करें',
  );
  String get quickSupplyBranchBtn => _t(
    ar: 'تزويد رصيد الفرع',
    en: 'Supply Branch Stock',
    hi: 'शाखा स्टॉक आपूर्ति करें',
  );
  String get availableMasterStockLabel => _t(
    ar: 'الرصيد المتاح للشركة بالمخزن',
    en: 'Available Company Master Stock',
    hi: 'कंपनी मास्टर स्टॉक उपलब्ध',
  );
  String get currentBranchAllocation => _t(
    ar: 'الحصة الحالية للفرع',
    en: 'Current Branch Allocation',
    hi: 'वर्तमान शाखा आवंटन',
  );
  String get currentBranchRemaining => _t(
    ar: 'المتبقي الحالي بالفرع',
    en: 'Current Left in Branch',
    hi: 'शाखा में शेष वर्तमान',
  );
  String get currentBranchClaimed => _t(
    ar: 'المصروف / المسلّم للعملاء',
    en: 'Awarded to Shoppers',
    hi: 'ग्राहकों को दिया गया',
  );
  String get addQuantityLabel => _t(
    ar: 'الكمية الإضافية المراد تزويدها (+)',
    en: 'Additional Quantity to Supply (+)',
    hi: 'आपूर्ति के लिए अतिरिक्त मात्रा (+)',
  );
  String get newTotalBranchAllocation => _t(
    ar: 'إجمالي الحصة الجديد بعد التزويد',
    en: 'New Total Branch Allocation',
    hi: 'आपूर्ति के बाद नया कुल शाखा आवंटन',
  );
  String get branchAllocationSuccessMsg => _t(
    ar: 'تم تحديث وتزويد حصة الفرع بنجاح وتفعيلها في السحب',
    en: 'Branch prize allocation updated & activated successfully',
    hi: 'शाखा उपहार आवंटन सफलतापूर्वक अपडेट और सक्रिय किया गया',
  );
  String get cannotReduceBelowClaimedError => _t(
    ar: 'لا يمكن تقليل حصة الفرع عن عدد الهدايا التي تم صرفها بالفعل للعملاء',
    en: 'Cannot reduce branch allocation below already awarded/claimed prizes',
    hi: 'शाखा आवंटन को पहले से दिए गए उपहारों से कम नहीं किया जा सकता',
  );
  String get supplyReasonOptionalLabel => _t(
    ar: 'ملاحظات / سبب التزويد (اختياري)',
    en: 'Notes / Supply Reason (Optional)',
    hi: 'टिप्पणियाँ / आपूर्ति का कारण (वैकल्पिक)',
  );
  String get saveBranchAllocationBtn => _t(
    ar: 'حفظ وتحديث حصة الفرع',
    en: 'Save & Update Branch Quota',
    hi: 'शाखा कोटा सहेजें और अपडेट करें',
  );
  String get editBranchAllocationBtn => _t(
    ar: 'تعديل الحصة',
    en: 'Edit Quota',
    hi: 'कोटा संपादित करें',
  );
  String get zeroAllocationBtn => _t(
    ar: 'تصفير الحصة (0)',
    en: 'Zero Out (0)',
    hi: 'शून्य करें (0)',
  );
  String get zeroAllAllocationsBtn => _t(
    ar: 'تصفير حصص جميع الفروع (0)',
    en: 'Zero All Branches (0)',
    hi: 'सभी शाखा कोटा शून्य करें (0)',
  );
  String get setAllocationDirectlyLabel => _t(
    ar: 'المخصص الإجمالي للفرع',
    en: 'Total Branch Allocation',
    hi: 'कुल शाखा आवंटन',
  );
  String get editGiftAllocationsTitle => _t(
    ar: 'تعديل وتصفير مخصصات الفروع',
    en: 'Edit & Zero Branch Allocations',
    hi: 'शाखा आवंटन संशोधित और शून्य करें',
  );
  String get editGiftAllocationsSubtitle => _t(
    ar: 'تعديل أو تصفير حصة كل فرع من هذا الصنف وإرجاع الفائض للمخزن المركزي',
    en: 'Adjust or zero out each branch quota for this gift & return surplus to master stock',
    hi: 'इस उपहार के लिए प्रत्येक शाखा कोटा समायोजित या शून्य करें',
  );
  String get saveAllAllocationsBtn => _t(
    ar: 'حفظ وتحديث كافة المخصصات',
    en: 'Save & Update All Allocations',
    hi: 'सभी आवंटन सहेजें और अपडेट करें',
  );
  String get allocationsSavedSuccess => _t(
    ar: 'تم تحديث مخصصات الفروع بنجاح ومزامنة المخزن المركزي',
    en: 'Branch allocations updated successfully & master stock synchronized',
    hi: 'शाखा आवंटन सफलतापूर्वक अपडेट और मास्टर स्टॉक सिंक किया गया',
  );

  // ---------------------------------------------------------------------------
  // 26. Chain Products & Price Intelligence (رادار حماية ودفاع أسعار أسواق فتح الله)
  // ---------------------------------------------------------------------------
  String get productsIntelligenceTitle => _t(
    ar: 'رادار مراقبة وحماية الأسعار عبر السلاسل',
    en: 'Cross-Chain Price Defense & Intelligence',
    hi: 'क्रॉस-चेन मूल्य रक्षा और खुफिया',
  );
  String get productsIntelligenceSubtitle => _t(
    ar: 'رصد فوري لأسعار المنافسين، إنذار مبكر لكسر الأسعار، ومقارنة حية لأسواق فتح الله',
    en: 'Real-time competitor price tracking, threat alerts & live comparison against Fathalla Markets',
    hi: 'रीयल-टाइम प्रतियोगी मूल्य ट्रैकिंग, खतरा अलर्ट और फथल्ला मार्केट्स के खिलाफ लाइव तुलना',
  );
  String get fathallaBaselineTag => _t(
    ar: 'المرجع الأساسي: أسواق فتح الله',
    en: 'Baseline Chain: Fathalla Markets',
    hi: 'आधारभूत श्रृंखला: फथल्ला मार्केट्स',
  );
  String get metricPriceThreats => _t(
    ar: 'تنبيهات كسر الأسعار (المنافس أرخص)',
    en: 'Price Threat Alerts (Competitor Cheaper)',
    hi: 'मूल्य खतरा अलर्ट (प्रतियोगी सस्ता)',
  );
  String get metricCompetitorPromosNotAtFathalla => _t(
    ar: 'عروض غير متوفرة بفتح الله (فرص جديدة)',
    en: 'Competitor Promos not at Fathalla (Opportunities)',
    hi: 'प्रतियोगी ऑफर जो फथल्ला में नहीं हैं',
  );
  String get metricCompetitorPromosNotAtFathallaSubtitle => _t(
    ar: 'فرص إضافة وتوفير أصناف جديدة',
    en: 'New SKU Sourcing Opportunities',
    hi: 'नए उत्पाद सोर्सिंग अवसर',
  );
  String get metricAllCompetitorPromotions => _t(
    ar: 'كافة عروض وخصومات المنافسين',
    en: 'All Competitor Active Promos',
    hi: 'सभी प्रतियोगी सक्रिय ऑफर',
  );
  String get metricThreatsWithPromo => _t(
    ar: 'كسر أسعار مقترن بعروض ترويجية',
    en: 'Threats with Promo Discount',
    hi: 'प्रमोशन के साथ मूल्य खतरे',
  );
  String get headToHeadModeLabel => _t(
    ar: 'مقارنة مباشرة بين سلسلتين',
    en: 'Head-to-Head Chain Comparison',
    hi: 'आमने-सामने श्रृंखला तुलना',
  );
  String get omniRadarModeLabel => _t(
    ar: 'رادار مراقبة السوق الشامل',
    en: 'Omni-Chain Market Radar',
    hi: 'सर्वव्यापी बाजार रडार',
  );
  String get chain1SelectorLabel => _t(
    ar: 'السلسلة الأولى (المرجع)',
    en: 'First Chain (Anchor)',
    hi: 'पहली श्रृंखला (आधार)',
  );
  String get chain2SelectorLabel => _t(
    ar: 'السلسلة الثانية (المنافس)',
    en: 'Second Chain (Competitor)',
    hi: 'दूसरी श्रृंखला (प्रतियोगी)',
  );
  String get metricFathallaWinning => _t(
    ar: 'أصناف تفوق فتح الله (أنت الأرخص 🏆)',
    en: 'Fathalla Best Price (Winning 🏆)',
    hi: 'फथल्ला सर्वोत्तम मूल्य (विजेता 🏆)',
  );
  String get metricSharedSkus => _t(
    ar: 'الأصناف المشتركة بالمقارنة',
    en: 'Shared Compared SKUs',
    hi: 'तुलना किए गए उत्पाद',
  );
  String get metricArchivedSkus => _t(
    ar: 'كافة الأصناف بالأرشيف',
    en: 'All Archived SKUs',
    hi: 'सभी संग्रहीत उत्पाद',
  );
  String get filterSegmentThreatsOnly => _t(
    ar: 'الأصناف الأرخص عند المنافسين',
    en: 'Cheaper at Competitors',
    hi: 'प्रतियोगियों पर सस्ता',
  );
  String get filterSegmentFathallaWinning => _t(
    ar: 'أصناف تفوق فتح الله 🏆',
    en: 'Fathalla Best Price 🏆',
    hi: 'फथल्ला सर्वोत्तम मूल्य 🏆',
  );
  String get filterSegmentSharedOnly => _t(
    ar: 'الأصناف المشتركة (سلسلتين فأكثر) 📊',
    en: 'Shared SKUs (2+ Chains) 📊',
    hi: 'साझा उत्पाद (2+ श्रृंखलाएं) 📊',
  );
  String get filterSegmentAllArchive => _t(
    ar: 'جميع الأصناف بالأرشيف',
    en: 'All Archived SKUs (Full Search)',
    hi: 'संग्रह में सभी उत्पाद (पूर्ण खोज)',
  );
  String get fathallaMarketPositionLabel => _t(
    ar: 'موقف فتح الله التنافسي',
    en: 'Fathalla Market Position',
    hi: 'फथल्ला बाजार स्थिति',
  );
  String get competitorCheaperWarningBadge => _t(
    ar: 'المنافس أرخص منك',
    en: 'Competitor Cheaper',
    hi: 'प्रतियोगी सस्ता है',
  );
  String get fathallaBestInMarketBadge => _t(
    ar: 'فتح الله الأرخص في السوق 🌟',
    en: 'Fathalla Best in Market 🌟',
    hi: 'बाजार में फथल्ला सबसे सस्ता 🌟',
  );
  String get marketPricesMatchedBadge => _t(
    ar: 'سعر متطابق مع المنافسين ⚪',
    en: 'Matched Competitor Price ⚪',
    hi: 'प्रतियोगी के समान मूल्य ⚪',
  );
  String get fathallaPriceMissingBadge => _t(
    ar: 'غير مسجل بفتح الله 🏷️',
    en: 'Not in Fathalla 🏷️',
    hi: 'फथल्ला में नहीं 🏷️',
  );
  String get proofOfReceiptLabel => _t(
    ar: 'معاينة البون والإثبات',
    en: 'Proof of Receipt',
    hi: 'रसीद का प्रमाण',
  );
  String get allChainsTab => _t(
    ar: 'جميع السلاسل (مقارنة شاملة)',
    en: 'All Chains (Matrix)',
    hi: 'सभी श्रृंखलाएं (तुलना)',
  );
  String get metricTotalSkus => _t(
    ar: 'إجمالي الأصناف المرصودة',
    en: 'Tracked SKUs',
    hi: 'ट्रैक किए गए उत्पाद',
  );
  String get metricActiveChains => _t(
    ar: 'السلاسل النشطة',
    en: 'Active Chains',
    hi: 'सक्रिय खुदरा श्रृंखलाएं',
  );
  String get metricPromotedItems => _t(
    ar: 'أصناف العروض والخصومات',
    en: 'Promotions Detected',
    hi: 'पहचाने गए प्रचार',
  );
  String get metricPriceFluctuations => _t(
    ar: 'تنبيهات تغير الأسعار',
    en: 'Price Change Alerts',
    hi: 'मूल्य परिवर्तन अलर्ट',
  );
  String get searchProductPlaceholder => _t(
    ar: 'ابحث باسم المنتج، الباركود، أو البراند...',
    en: 'Search by product name, barcode, or brand...',
    hi: 'उत्पाद नाम, बारकोड या ब्रांड द्वारा खोजें...',
  );
  String get viewModeCards => _t(
    ar: 'بطاقات المنتجات',
    en: 'Cards View',
    hi: 'कार्ड दृश्य',
  );
  String get viewModeMatrix => _t(
    ar: 'جدول المقارنة السعرية',
    en: 'Price Matrix Table',
    hi: 'मूल्य मैट्रिक्स तालिका',
  );
  String get cheapestStoreBadge => _t(
    ar: 'الأرخص سعراً',
    en: 'Cheapest Store',
    hi: 'सबसे सस्ता स्टोर',
  );
  String get highestPriceStoreBadge => _t(
    ar: 'الأعلى سعراً',
    en: 'Highest Price',
    hi: 'उच्चतम मूल्य',
  );
  String get priceDifferenceLabel => _t(
    ar: 'فارق السعر:',
    en: 'Price Gap:',
    hi: 'मूल्य अंतर:',
  );
  String get priceHistoryTitle => _t(
    ar: 'سجل وتاريخ تغير الأسعار',
    en: 'Price History & Audit Log',
    hi: 'मूल्य इतिहास और ऑडिट लॉग',
  );
  String get priceHistorySubtitle => _t(
    ar: 'تتبع زمني لكافة الأسعار والخصومات المرصودة لهذا الصنف بالفواتير',
    en: 'Chronological timeline of all observed prices & discounts on receipts for this SKU',
    hi: 'इस उत्पाद के लिए सभी देखी गई कीमतों का कालानुक्रमिक इतिहास',
  );
  String get noProductsFound => _t(
    ar: 'لم يتم العثور على منتجات مطابقة للبحث أو الفلتر الحالي.',
    en: 'No products match your search or filter criteria.',
    hi: 'कोई उत्पाद आपके खोज मानदंड से मेल नहीं खाता।',
  );
  String get noProductsInDatabase => _t(
    ar: 'لم يتم رصد أي منتجات من الفواتير بعد.',
    en: 'No products detected from receipts yet.',
    hi: 'अभी तक रसीदों से कोई उत्पाद नहीं मिला है।',
  );
  String get lastObservedDateLabel => _t(
    ar: 'آخر رصد:',
    en: 'Last Observed:',
    hi: 'अंतिम देखा गया:',
  );
  String get barcodeLabel => _t(
    ar: 'الباركود:',
    en: 'Barcode:',
    hi: 'बारकोड:',
  );
  String get brandLabel => _t(
    ar: 'العلامة التجارية:',
    en: 'Brand:',
    hi: 'ब्रांड:',
  );
  String get categoryLabel => _t(
    ar: 'التصنيف:',
    en: 'Category:',
    hi: 'श्रेणी:',
  );
  String get scansCountLabel => _t(
    ar: 'مرات الرصد بالفواتير:',
    en: 'Total Receipt Scans:',
    hi: 'कुल रसीद स्कैन:',
  );
  String get quantitySoldLabel => _t(
    ar: 'الكمية الإجمالية بالفواتير:',
    en: 'Total Qty in Invoices:',
    hi: 'रसीदों में कुल मात्रा:',
  );
  String get originalPriceLabel => _t(
    ar: 'السعر قبل الخصم:',
    en: 'Original Price:',
    hi: 'छूट से पहले मूल्य:',
  );
  String get discountAmountLabel => _t(
    ar: 'قيمة الخصم:',
    en: 'Discount Amount:',
    hi: 'छूट राशि:',
  );
  String get netPriceLabel => _t(
    ar: 'السعر الصافي:',
    en: 'Net Price:',
    hi: 'शुद्ध मूल्य:',
  );
  String get exportPriceIntelligenceCsv => _t(
    ar: 'تصدير تقرير الأسعار (Excel/CSV)',
    en: 'Export Price Report (Excel/CSV)',
    hi: 'मूल्य रिपोर्ट निर्यात करें',
  );
  String get filterByBrand => _t(
    ar: 'تصفية حسب البراند',
    en: 'Filter by Brand',
    hi: 'ब्रांड द्वारा फ़िल्टर करें',
  );
  String get filterByPromotionsOnly => _t(
    ar: 'الأصناف المخفضة فقط',
    en: 'Discounted Only',
    hi: 'केवल छूट वाले',
  );
  String get sortByLatest => _t(
    ar: 'الأحدث رصداً',
    en: 'Recently Observed',
    hi: 'हाल ही में देखा गया',
  );
  String get sortByPriceLow => _t(
    ar: 'السعر: من الأقل للأعلى',
    en: 'Price: Low to High',
    hi: 'मूल्य: कम से अधिक',
  );
  String get sortByPriceHigh => _t(
    ar: 'السعر: من الأعلى للأقل',
    en: 'Price: High to Low',
    hi: 'मूल्य: अधिक से कम',
  );
  String get sortByVariance => _t(
    ar: 'الأعلى تفاوتاً في السعر',
    en: 'Highest Price Variance',
    hi: 'उच्चतम मूल्य भिन्नता',
  );
  String get sortByThreatDiff => _t(
    ar: 'فارق كسر السعر (الأكبر أولاً)',
    en: 'Price Threat Gap (Highest First)',
    hi: 'मूल्य अंतर (सबसे अधिक पहले)',
  );
  String get viewReceiptPhoto => _t(
    ar: 'معاينة صورة الفاتورة',
    en: 'View Receipt Image',
    hi: 'रसीद छवि देखें',
  );

  // ---------------------------------------------------------------------------
  // AI Product Discovery & Company Products Filter
  // ---------------------------------------------------------------------------
  String get aiProductDiscoveryTitle => _t(
    ar: 'استكشاف الأصناف الجديدة بالذكاء الاصطناعي',
    en: 'AI Product Discovery from Invoices',
    hi: 'रसीदों से एआई उत्पाद खोज',
  );
  String get aiProductDiscoverySubtitle => _t(
    ar: 'تحليل الفواتير واكتشاف الأصناف التابعة للشركة وغير المسجلة بالداتابيز واعتمادها فوراً',
    en: 'Scan invoices with AI to discover uncataloged company products and save to Firebase',
    hi: 'एआई के साथ रसीदों को स्कैन करें और नए उत्पादों को डेटाबेस में सहेजें',
  );
  String get aiDiscoveredBannerTitle => _t(
    ar: 'تم اكتشاف أصناف جديدة غير مسجلة عبر الفواتير!',
    en: 'New uncataloged products discovered from invoices!',
    hi: 'रसीदों से नए असूचीबद्ध उत्पाद खोजे गए!',
  );
  String aiDiscoveredBannerSubtitle(int count, String company) => _t(
    ar: 'رصد الذكاء الاصطناعي ($count) أصناف جديدة تابعة لشركة $company. يمكنك مراجعتها واعتمادها لحفظها بقاعدة البيانات.',
    en: 'AI detected $count new items for $company. Review and approve them to save into database.',
    hi: 'एआई ने $company के लिए $count नए आइटम खोजे। डेटाबेस में सहेजने के लिए समीक्षा करें।',
  );
  String get reviewDiscoveredProducts => _t(
    ar: 'فحص واعتماد الأصناف (AI Review)',
    en: 'Review & Approve Products (AI)',
    hi: 'उत्पादों की समीक्षा और अनुमोदन (AI)',
  );
  String get discoverFromInvoicesBtn => _t(
    ar: 'استكشاف من الفواتير بالـ AI',
    en: 'AI Discover from Invoices',
    hi: 'रसीदों से एआई खोज',
  );
  String get approveAndSaveToCatalog => _t(
    ar: 'موافقة وحفظ في كتالوج الشركة',
    en: 'Approve & Save to Company Catalog',
    hi: 'स्वीकार करें और कंपनी सूची में सहेजें',
  );
  String get selectAllProducts => _t(
    ar: 'تحديد الكل',
    en: 'Select All',
    hi: 'सभी चुनें',
  );
  String get deselectAllProducts => _t(
    ar: 'إلغاء تحديد الكل',
    en: 'Deselect All',
    hi: 'सभी अचयनित करें',
  );
  String get appearedInInvoices => _t(
    ar: 'ظهر في الفواتير',
    en: 'Appeared in Invoices',
    hi: 'रसीदों में दिखाई दिया',
  );
  String get aiConfidenceHigh => _t(
    ar: 'مطابقة مؤكدة',
    en: 'High Confidence',
    hi: 'उच्च विश्वास',
  );
  String get companyProductsOnlyFilter => _t(
    ar: 'أصناف الشركة فقط',
    en: 'Company Products Only',
    hi: 'केवल कंपनी के उत्पाद',
  );
  String get allInvoiceProductsFilter => _t(
    ar: 'كافة أصناف الفواتير',
    en: 'All Invoice Products',
    hi: 'सभी रसीद उत्पाद',
  );
  String get noNewProductsDiscovered => _t(
    ar: 'جميع أصناف الفواتير مسجلة مسبقاً في كتالوج الشركة أو لا توجد أصناف جديدة غير مسجلة.',
    en: 'All invoice items are already in catalog, or no new uncataloged products were found.',
    hi: 'सभी रसीद आइटम पहले से ही कैटलॉग में हैं, या कोई नया उत्पाद नहीं मिला।',
  );
  String productsSavedSuccess(int count, String company) => _t(
    ar: 'تمت الموافقة بنجاح! تم حفظ ($count) صنف جديد في قاعدة بيانات $company بالفايربيز.',
    en: 'Successfully approved! Saved $count new products to $company catalog in Firebase.',
    hi: 'सफलतापूर्वक स्वीकृत! $company के लिए $count नए उत्पाद Firebase में सहेजे गए।',
  );
  String get compactTableDensity => _t(
    ar: 'عرض مدمج فائق الكثافة',
    en: 'Compact High-Density',
    hi: 'सघन उच्च-घनत्व',
  );
  String get standardTableDensity => _t(
    ar: 'عرض عادي مريح',
    en: 'Comfortable Standard',
    hi: 'आरामदायक मानक',
  );
  String get densityToggleTooltip => _t(
    ar: 'تبديل كثافة وحجم صفوف الجدول',
    en: 'Toggle table row density',
    hi: 'तालिका पंक्ति घनत्व बदलें',
  );
  String get discoveredProductsPendingApproval => _t(
    ar: 'أصناف جديدة مكتشفة من الفواتير بانتظار المراجعة والاعتماد',
    en: 'Discovered Products Pending Review & Approval',
    hi: 'समीक्षा और अनुमोदन के लिए लंबित नए उत्पाद',
  );
  String get discoveredProductsPendingSubtitle => _t(
    ar: 'تم استخراج هذه الأصناف تلقائياً من فواتير المشتريات ولم تسجل بعد في قاعدة البيانات. راجعها واضغط موافقة لاعتمادها.',
    en: 'These products were extracted from invoices and are not yet in database. Review and click approve to catalog them.',
    hi: 'ये उत्पाद रसीदों से निकाले गए हैं और अभी तक डेटाबेस में नहीं हैं। समीक्षा करें और अनुमोदित करें।',
  );
  String get barcodeAutoLinkedFromInvoices => _t(
    ar: 'تم ربط الباركود تلقائياً من الفواتير',
    en: 'Barcode auto-linked from invoices',
    hi: 'रसीदों से बारकोड स्वतः लिंक किया गया',
  );
  String get barcodeMissingInAllInvoices => _t(
    ar: 'لا يوجد باركود بالفواتير',
    en: 'No barcode in invoices',
    hi: 'रसीदों में कोई बारकोड नहीं',
  );
  String get approveAndCommitSelected => _t(
    ar: 'اعتماد وإضافة الأصناف المحددة لقاعدة البيانات',
    en: 'Approve & Save Selected to Database',
    hi: 'चयनित को डेटाबेस में स्वीकृत और सहेजें',
  );
  String get reviewDiscoveredProductsBtn => _t(
    ar: 'مراجعة الأصناف الجديدة',
    en: 'Review New Products',
    hi: 'नए उत्पादों की समीक्षा करें',
  );
  String get discoveryHubTitle => _t(
    ar: 'مركز استكشاف وتحديث أصناف الشركات بالذكاء الاصطناعي',
    en: 'AI Product Discovery & Catalog Enrichment Hub',
    hi: 'एआई उत्पाद खोज और कैटलॉग संवर्धन केंद्र',
  );
  String get discoveryHubSubtitle => _t(
    ar: 'الحصاد التلقائي للأصناف والباركودات الجديدة من واقع فواتير المبيعات واعتمادها في كتالوج الشركات',
    en: 'Automated harvesting of new products and barcodes from real sales receipts and syncing to catalogs',
    hi: 'बिक्री रसीदों से नए उत्पादों और बारकोड का स्वचालित संकलन और कैटलॉग में सिंक',
  );
  String get pendingTabLabel => _t(ar: 'بانتظار الاعتماد', en: 'Pending Review', hi: 'समीक्षा लंबित');
  String get approvedTabLabel => _t(ar: 'المعتمدة بالكتالوج', en: 'Approved & Synced', hi: 'स्वीकृत और सिंक');
  String get rejectedTabLabel => _t(ar: 'المستبعدة', en: 'Dismissed', hi: 'खारिज');
  String get allCompaniesFilter => _t(ar: 'كافة الشركات', en: 'All Companies', hi: 'सभी कंपनियां');
  String get cleanInboxCriteriaAction => _t(ar: 'تطبيق المعايير وتنظيف الصندوق', en: 'Apply Criteria & Clean Inbox', hi: 'मानदंड लागू करें और इनबॉक्स साफ़ करें');
  String get criteriaCompliantBadge => _t(ar: 'مطابق 5/5 معايير', en: '5/5 Compliant', hi: '5/5 अनुरूप');
  String get scanPastInvoicesAction => _t(ar: 'فحص واستكشاف الفواتير السابقة', en: 'Deep Scan Historical Invoices', hi: 'पिछली रसीदें स्कैन करें');
  String get approveAllPendingAction => _t(ar: 'اعتماد الكل وإضافتها للكتالوج', en: 'Approve All & Sync to Catalog', hi: 'सभी को स्वीकार और सिंक करें');
  String get approveSingleItemAction => _t(ar: 'اعتماد', en: 'Approve', hi: 'स्वीकार करें');
  String get rejectSingleItemAction => _t(ar: 'استبعاد', en: 'Dismiss', hi: 'खारिज करें');
  String get editItemTitle => _t(ar: 'تعديل بيانات الصنف قبل الاعتماد', en: 'Edit Product Details Before Approval', hi: 'अनुमोदन से पहले विवरण संपादित करें');
  String get canonicalNameField => _t(ar: 'الاسم المعتمد للصنف', en: 'Canonical Product Name', hi: 'मानक उत्पाद का नाम');
  String get brandField => _t(ar: 'العلامة التجارية', en: 'Brand', hi: 'ब्रांड');
  String get discoveryCategoryField => _t(ar: 'القسم والتصنيف', en: 'Category', hi: 'श्रेणी');
  String get unitSizeField => _t(ar: 'الحجم / العبوة', en: 'Unit Size', hi: 'इकाई आकार');
  String get discoveryBarcodeField => _t(ar: 'الباركود الدولي', en: 'Barcode', hi: 'बारकोड');
  String get averagePriceField => _t(ar: 'متوسط السعر', en: 'Average Price', hi: 'औसत मूल्य');
  String get retailChainsObserved => _t(ar: 'السلاسل التي رُصد بها', en: 'Observed Retail Chains', hi: 'देखी गई रिटेल चेन');
  String get frequencyCount => _t(ar: 'مرات الظهور', en: 'Frequency', hi: 'बारंबारता');
  String get confidenceMetric => _t(ar: 'مؤشر الثقة', en: 'Confidence', hi: 'विश्वास सूचकांक');
  String get emptyDiscoveryStateTitle => _t(ar: 'لا توجد أصناف جديدة بانتظار الاعتماد', en: 'No Pending Products to Review', hi: 'समीक्षा के लिए कोई नया उत्पाद नहीं');
  String get emptyDiscoveryStateSubtitle => _t(
    ar: 'جميع أصناف فواتير المبيعات الحالية مسجلة مسبقاً في الكتالوج، وسيقوم الذكاء الاصطناعي بحصاد أي صنف جديد تلقائياً عند فحص الفواتير.',
    en: 'All current sales receipt items are already cataloged. AI will automatically harvest any new item during future scans.',
    hi: 'सभी वर्तमान रसीद उत्पाद पहले से ही कैटलॉग में हैं। भविष्य के स्कैन में एआई स्वतः नए आइटम एकत्र करेगा।',
  );
  String get rowsPerPageLabel => _t(
    ar: 'عدد الصفوف:',
    en: 'Rows per page:',
    hi: 'प्रति पृष्ठ पंक्तियाँ:',
  );

  // ---------------------------------------------------------------------------
  // Branch & Chain Distribution Charts Localization
  // ---------------------------------------------------------------------------
  String get chartViewDonut => _t(
    ar: 'مخطط دائري تفاعلي',
    en: 'Interactive Donut',
    hi: 'डोनट चार्ट',
  );
  String get chartViewBar => _t(
    ar: 'مخطط أعمدة مقارن',
    en: 'Bar Chart',
    hi: 'बार चार्ट',
  );
  String get chartViewList => _t(
    ar: 'ترتيب وبطاقات الأداء',
    en: 'Leaderboard Cards',
    hi: 'रैंकिंग कार्ड',
  );
  String get aggregationBranches => _t(
    ar: 'فروع ومنافذ البيع',
    en: 'Individual Outlets',
    hi: 'शाखाएं और आउटलेट',
  );
  String get aggregationChains => _t(
    ar: 'السلاسل والماركت',
    en: 'Retail Chains',
    hi: 'रिटेल चेन',
  );
  String get metricRevenue => _t(
    ar: 'حجم المبيعات المالية',
    en: 'Sales Revenue',
    hi: 'बिक्री राजस्व',
  );
  String get metricReceiptsCount => _t(
    ar: 'عدد الفواتير',
    en: 'Receipts Count',
    hi: 'रसीदों की संख्या',
  );
  String get branchPerformanceBreakdown => _t(
    ar: 'توزيع وتحليلات أداء الفروع والسلاسل التجارية',
    en: 'Branch & Retail Chain Performance Intelligence',
    hi: 'शाखा और रिटेल चेन प्रदर्शन विश्लेषण',
  );
  String get avgTicketValue => _t(
    ar: 'متوسط الفاتورة',
    en: 'Avg Receipt',
    hi: 'औसत रसीद',
  );
  String get totalActiveBranches => _t(
    ar: 'المنافذ النشطة',
    en: 'Active Outlets',
    hi: 'सक्रिय आउटलेट',
  );
  String get topPerformingBranch => _t(
    ar: 'الأعلى مبيعاً',
    en: 'Top Performer',
    hi: 'शीर्ष प्रदर्शनकर्ता',
  );
  String get allChainsShare => _t(
    ar: 'الحصة السوقية للسلاسل',
    en: 'Chain Market Share',
    hi: 'चेन बाजार हिस्सेदारी',
  );
  String get allBranchesShare => _t(
    ar: 'توزيع مبيعات الفروع',
    en: 'Branch Sales Share',
    hi: 'शाखा बिक्री शेयर',
  );

  // ---------------------------------------------------------------------------
  // 17. AI Brain & Knowledge Base Directives
  // ---------------------------------------------------------------------------
  String get aiBrainTitle => _t(
    ar: 'مركز حوكمة وتعليم الذكاء الاصطناعي لفحص الفواتير والعروض',
    en: 'AI Receipt & Promotional Intelligence Knowledge Base',
    hi: 'एआई रसीद और प्रचार नियम ज्ञानकोष',
  );
  String get aiBrainSubtitle => _t(
    ar: 'السجل الشامل للقواعد والخوارزميات والمعايير الذكية التي تم تدريب نموذج الذكاء الاصطناعي عليها لتطبيقها تلقائياً عبر كافة الحملات',
    en: 'The comprehensive registry of intelligent heuristics, algorithms, and rules taught to the AI engine, applied automatically across all campaigns',
    hi: 'एआई इंजन को सिखाए गए नियमों और एल्गोरिदम की व्यापक निर्देशिका, जो सभी अभियानों में स्वचालित रूप से लागू होती है',
  );
  String get totalAiDirectivesCount => _t(
    ar: 'إجمالي بنود وقواعد الذكاء المعتمدة',
    en: 'Total Intelligence Directives',
    hi: 'कुल स्वीकृत एआई निर्देश',
  );
  String get activeAiModelPrimary => _t(
    ar: 'النموذج القياسي الأساسي',
    en: 'Primary AI Architecture',
    hi: 'प्राथमिक एआई मॉडल',
  );
  String get overallAiAccuracyScore => _t(
    ar: 'معدل دقة استخراج وفحص البونات',
    en: 'POS Accuracy Score',
    hi: 'रसीद सत्यापन सटीकता',
  );
  String get filterAllDirectives => _t(ar: 'كافة البنود (الكل)', en: 'All Directives', hi: 'सभी निर्देश');
  String get searchDirectivesPlaceholder => _t(
    ar: 'بحث في قواعد وخوارزميات الذكاء الاصطناعي...',
    en: 'Search AI directives, rules, or algorithms...',
    hi: 'एआई नियमों या एल्गोरिदम में खोजें...',
  );
  String get directiveStatusActive => _t(
    ar: 'مفعل عالمياً على كافة الحملات',
    en: 'Globally Active across All Campaigns',
    hi: 'सभी अभियानों पर सक्रिय',
  );
  String get directiveStatusInactive => _t(
    ar: 'معطل مؤقتاً',
    en: 'Temporarily Disabled',
    hi: 'अस्थायी रूप से अक्षम',
  );
  String get directiveLogicHeader => _t(ar: 'المنطق والخوارزمية البرمجية:', en: 'Logic & Algorithm:', hi: 'तर्क और एल्गोरिदम:');
  String get directiveExampleHeader => _t(ar: 'مثال عملي حي من واقع البونات:', en: 'Real-world Receipt Example:', hi: 'वास्तविक रसीद उदाहरण:');
  String get addNewDirectiveBtn => _t(ar: 'توثيق وإضافة بند تدريبي جديد', en: 'Teach AI / Add New Directive', hi: 'नया एआई निर्देश जोड़ें');
  String get resetToDefaultsBtn => _t(ar: 'استعادة البنود المعيارية الأساسية', en: 'Restore Default Directives', hi: 'डिफ़ॉल्ट निर्देश पुनर्स्थापित करें');
  String get directiveDetailsTitle => _t(ar: 'تفاصيل البند المعياري الذكي', en: 'Directive Specifications', hi: 'निर्देश विवरण');
  String get directiveSavedSuccess => _t(ar: 'تم حفظ وتوثيق البند بنجاح في عقل الذكاء الاصطناعي', en: 'Directive successfully recorded in AI Brain', hi: 'निर्देश सफलतापूर्वक एआई में दर्ज किया गया');
  String get directiveDeletedSuccess => _t(ar: 'تم حذف البند بنجاح', en: 'Directive deleted successfully', hi: 'निर्देश सफलतापूर्वक हटा दिया गया');
  String get aiBrainCatalogTab => _t(
    ar: 'سجل القواعد المعتمدة (AIR Catalog)',
    en: 'Approved Directives Catalog',
    hi: 'स्वीकृत निर्देश सूची',
  );
  String get aiBrainStudioTab => _t(
    ar: 'استوديو الشات والتدريب التفاعلي (AI Co-Pilot)',
    en: 'Interactive AI Co-Pilot Studio',
    hi: 'इंटरएक्टिव एआई को-पायलट स्टूडियो',
  );
  String get askAiBrainAboutReceipt => _t(
    ar: 'تشخيص البون في عقل الذكاء الاصطناعي',
    en: 'Diagnose in AI Brain',
    hi: 'एआई ब्रेन से रसीद का विश्लेषण करें',
  );
  String get aiBrainQuickDiagnoseTooltip => _t(
    ar: 'فتح استوديو الذكاء الاصطناعي التفاعلي لفحص وتشخيص سبب رفض البون وتدريب الذكاء فوراً',
    en: 'Open AI Co-Pilot Studio to diagnose rejection reasons and teach the AI',
    hi: 'रसीद अस्वीकृति के कारणों का विश्लेषण करने के लिए एआई स्टूडियो खोलें',
  );
  String get voiceRecordTooltip => _t(
    ar: 'التحدث بالصوت / تسجيل ملاحظة صوتية (Voice Note)',
    en: 'Voice Note / Speak to AI Co-Pilot',
    hi: 'वॉयस नोट / एआई को-पायलट से बात करें',
  );
  String get recordingVoiceNow => _t(
    ar: 'جاري تسجيل الصوت... تحدث بوضوح',
    en: 'Recording voice... Speak clearly',
    hi: 'ऑडियो रिकॉर्ड हो रहा है... स्पष्ट बोलें',
  );
  String get cancelRecording => _t(ar: 'إلغاء التسجيل', en: 'Cancel Recording', hi: 'रिकॉर्डिंग रद्द करें');
  String get sendVoiceNote => _t(ar: 'إرسال التسجيل الصوتي', en: 'Send Voice Note', hi: 'वॉयस नोट भेजें');
  String get dictateToText => _t(ar: 'تحويل الصوت إلى نص', en: 'Transcribe to Text', hi: 'टेक्स्ट में बदलें');
  String get transcribingAudio => _t(
    ar: 'جاري الاستماع وتفريغ الصوت عبر ${AiModels.helperServicesLabel}...',
    en: 'Transcribing and analyzing voice with ${AiModels.helperServicesLabel}...',
    hi: 'मिथुन के साथ ऑडियो का विश्लेषण हो रहा है...',
  );
  String get voiceTranscriptionHeader => _t(
    ar: '🎙️ تفريغ الصوت المنطوق (Voice Transcription):',
    en: '🎙️ Spoken Voice Transcription:',
    hi: '🎙️ वॉयस ट्रांसक्रिप्शन:',
  );
  String get voiceNoteLabel => _t(ar: 'رسالة صوتية', en: 'Voice Note', hi: 'वॉयस नोट');
  String get micPermissionDenied => _t(
    ar: 'تعذر الوصول للميكروفون، يرجى السماح بالوصول في إعدادات المتصفح أو الجهاز',
    en: 'Microphone permission denied, please allow access in browser or device settings',
    hi: 'माइक्रोफ़ोन एक्सेस अस्वीकृत, कृपया अनुमतियां जांचें',
  );
  String get recordingTooShort => _t(
    ar: 'التسجيل الصوتي قصير جداً (أقل من ثانية)',
    en: 'Recording is too short (under 1 second)',
    hi: 'रिकॉर्डिंग बहुत छोटी है',
  );
  String get pasteImageSuccess => _t(
    ar: 'تم لصق صورة البون من الحافظة (Clipboard) بنجاح 📋🖼️',
    en: 'Receipt image pasted from clipboard! 📋🖼️',
    hi: 'क्लिपबोर्ड से रसीद کی छवि सफलतापूर्वक चिपकाई गई! 📋🖼️',
  );
  String get stopAndKeepDraft => _t(
    ar: 'إيقاف وحفظ التسجيل (كمرفق)',
    en: 'Stop & Keep Voice Note (as attachment)',
    hi: 'रिकॉर्डिंग रोकें और रखें (संलग्नक के रूप में)',
  );
  String get draftVoiceNoteLabel => _t(
    ar: 'تسجيل صوتي مرفق (جاهز للإرسال)',
    en: 'Attached Voice Note (Ready to send)',
    hi: 'संलग्न वॉयस नोट (भेजने के लिए तैयार)',
  );
  String get removeDraftVoiceNote => _t(
    ar: 'حذف التسجيل الصوتي المرفق',
    en: 'Remove attached voice note',
    hi: 'संलग्न वॉयस नोट हटाएं',
  );

  // ---------------------------------------------------------------------------
  // 18. Spend Conditions, Combo Bundles & Catalog Selection
  // ---------------------------------------------------------------------------
  String get conditionTypeLabel => _t(ar: 'نوع شرط العرض:', en: 'Condition Type:', hi: 'शर्त का प्रकार:');
  String get byQuantityCondition => _t(ar: 'حسب الكمية (عدد القطع)', en: 'By Quantity (Piece Count)', hi: 'मात्रा के अनुसार (टुकड़ों की संख्या)');
  String get bySpendCondition => _t(ar: 'حسب القيمة (إجمالي المبلغ)', en: 'By Spend (Total EGP)', hi: 'खर्च के अनुसार (कुल राशि)');
  String get comboSpendCondition => _t(ar: 'حزمة كومبو (شراء علامات معاً بقيمة محددة)', en: 'Combo Bundle (Brands Together for Target Spend)', hi: 'कॉम्बो बंडल (लक्षित खर्च के लिए एक साथ ब्रांड)');
  String get minSpendLabel => _t(ar: 'الحد الأدنى لقيمة المشتريات (ج.م):', en: 'Minimum Spend Amount (EGP):', hi: 'न्यूनतम खरीद राशि (EGP):');
  String get minSpendRangeLabel => _t(ar: 'الحد الأدنى للنطاق (من ج.م):', en: 'Min Spend (From EGP):', hi: 'न्यूनतम खर्च (EGP से):');
  String get maxSpendRangeLabel => _t(ar: 'الحد الأقصى للنطاق (إلى ج.م - اختياري):', en: 'Max Spend (To EGP - Optional):', hi: 'अधिकतम खर्च (EGP तक - वैकल्पिक):');
  String get discountToleranceLabel => _t(ar: 'سماحية خصومات الكاشير (ج.م):', en: 'Discount Tolerance (EGP):', hi: 'छूट सहनशीलता (EGP):');
  String get discountToleranceHint => _t(
    ar: 'مثال: 5 ج.م لسماح الفواتير التي تبلغ 95 ج.م بدلاً من 100 ج.م بسبب الخصم',
    en: 'e.g. 5 EGP tolerance allows 95 EGP receipts instead of 100 EGP due to discounts',
    hi: 'उदा. 5 EGP छूट के कारण 100 EGP के बजाय 95 EGP रसीद की अनुमति देता है',
  );
  String get oralBundleToleranceTitle => _t(
    ar: '🦷 حزم العناية بالفم بنطاق الأسعار والخصومات (95-140-190 ج.م)',
    en: '🦷 Oral Care Bundles with Discount Ranges (95-140-190 EGP)',
    hi: '🦷 मौखिक देखभाल बंडल मूल्य सीमा के साथ (95-140-190 EGP)',
  );
  String get requiredBrandsLabel => _t(ar: 'العلامات التجارية المشروطة معاً في الفاتورة:', en: 'Required Brands Together in Receipt:', hi: 'रसीद में एक साथ आवश्यक ब्रांड:');
  // TAG-128: «every company product except rule X» spend scope.
  String get productScopeToggle => _t(ar: 'كل منتجات الشركة ما عدا أصناف عرض تاني', en: 'All company products except another offer\'s items', hi: 'कंपनी के सभी उत्पाद, दूसरे ऑफ़र की वस्तुओं को छोड़कर');
  String get productScopeHelp => _t(ar: 'أي منتج للشركة يتحسب في القاعدة دي، حتى لو جديد ومش في القايمة، ما عدا أصناف العروض اللي تختارها تحت (وكرتونتها).', en: 'Any company product counts for this rule, even a new one not on the list, except the items (and cartons) of the offers you pick below.', hi: 'कंपनी का कोई भी उत्पाद इस नियम में गिना जाता है, नया भी, नीचे चुने गए ऑफ़र की वस्तुओं (और कार्टन) को छोड़कर।');
  String get productScopeExcludeLabel => _t(ar: 'ما عدا أصناف:', en: 'Except the items of:', hi: 'इनकी वस्तुओं को छोड़कर:');
  String get productScopeBrandWordsLabel => _t(ar: 'ماركات الشركة في الحملة (افصل بفاصلة)', en: 'Company brands in the campaign (comma separated)', hi: 'अभियान में कंपनी के ब्रांड (कॉमा से अलग)');
  String get productScopeNoOtherRules => _t(ar: 'ضيف العرض الخاص الأول، وبعدين اختاره هنا.', en: 'Add the special offer first, then pick it here.', hi: 'पहले विशेष ऑफ़र जोड़ें, फिर उसे यहाँ चुनें।');
  String get productScopeMissingExclude => _t(ar: 'اختار العرض اللي أصنافه مستثناة.', en: 'Pick the offer whose items are excluded.', hi: 'वह ऑफ़र चुनें जिसकी वस्तुएँ बाहर हैं।');
  // TAG-159
  String get brandFallbackToggle => _t(ar: 'احسب أي منتج للشركة بالبراند لو ما اتطابقش بالباركود أو الاسم', en: 'Count any company product by brand when the barcode and the name did not match', hi: 'बारकोड और नाम न मिलने पर कंपनी के किसी भी उत्पाद को ब्रांड से गिनें');
  String get brandFallbackHelp => _t(ar: 'الأول الباركود، وبعده الاسم بالظبط، والبراند حالة تالتة بس: سطر للشركة فيه كلمة من ماركاتها ومفيهوش ماركة شركة تانية.', en: 'Barcode first, then the exact name; the brand is only the third step: a company line with one of its brand words and no other company\'s brand.', hi: 'पहले बारकोड, फिर सटीक नाम; ब्रांड केवल तीसरा चरण है।');
  String get productScopeMissingBrands => _t(ar: 'اكتب ماركات الشركة في الحملة.', en: 'Enter the company brands of the campaign.', hi: 'अभियान के कंपनी ब्रांड लिखें।');
  String productScopeSummary(String rules) => _t(ar: 'كل منتجات الشركة ما عدا أصناف: $rules', en: 'All company products except the items of: $rules', hi: 'कंपनी के सभी उत्पाद, इनकी वस्तुओं को छोड़कर: $rules');
  String get selectFromCatalogBtn => _t(ar: 'اختيار من الكتالوج', en: 'Select from Catalog', hi: 'कैटलॉग से चुनें');
  String get chooseProductsFromCatalogTitle => _t(ar: 'اختيار الأصناف والباركودات المعتمدة من كتالوج الشركة', en: 'Select Approved Products & Barcodes from Catalog', hi: 'कैटलॉग से स्वीकृत उत्पाद और बारकोड चुनें');
  String get searchCatalogProductsHint => _t(ar: 'بحث باسم الصنف أو الباركود...', en: 'Search by product name or barcode...', hi: 'उत्पाद के नाम या बारकोड से खोजें...');
  String get selectAll => _t(ar: 'تحديد الكل', en: 'Select All', hi: 'सभी चुनें');
  String get deselectAll => _t(ar: 'إلغاء التحديد', en: 'Deselect All', hi: 'अचयनित करें');

  // ---------------------------------------------------------------------------
  // 19. Customer Marketing & WhatsApp Gateway
  // ---------------------------------------------------------------------------
  String get customersMarketingNavTitle => _t(ar: 'تسويق وواتساب العملاء', en: 'Customer Marketing & WhatsApp', hi: 'ग्राहक विपणन और व्हाट्सएप');
  String get customersMarketingTitle => _t(ar: 'تسويق وتواصل العملاء (WhatsApp Marketing)', en: 'Customer Marketing & WhatsApp Outreach', hi: 'ग्राहक विपणन और आउटरीच');
  String get customersMarketingSubtitle => _t(
    ar: 'استعراض قاعدة بيانات عملاء الحملات، وتصفية المتسوقين والـ VIP، وإرسال رسائل وعروض ترويجية مخصصة عبر واتساب',
    en: 'Manage customer database, segment shoppers and VIPs, and broadcast personalized WhatsApp marketing campaigns',
    hi: 'अभियान ग्राहकों का डेटाबेस प्रबंधित करें और वैयक्तिकृत व्हाट्सएप अभियान भेजें',
  );
  String get noCustomersFound => _t(ar: 'لا يوجد عملاء مطابقون لمعايير البحث الحالية', en: 'No customers found matching search criteria', hi: 'कोई ग्राहक नहीं मिला');
  String get totalCustomersKpi => _t(ar: 'إجمالي العملاء', en: 'Total Shoppers', hi: 'कुल ग्राहक');
  String get totalCustomerSpendKpi => _t(ar: 'مشتريات العملاء', en: 'Total Sales Spend', hi: 'कुल ग्राहक खर्च');
  String get totalPrizesWonKpi => _t(ar: 'الجوائز المسلمة', en: 'Claimed Rewards', hi: 'वितरित पुरस्कार');
  String get testPhonePlaceholder => _t(ar: 'رقم الهاتف للتجربة (مثال: 01012345678)...', en: 'Test phone number (e.g. 01012345678)...', hi: 'परीक्षण फ़ोन नंबर...');
  String get testCustomerNameOptional => _t(ar: 'اسم العميل التجريبي (اختياري)', en: 'Test customer name (optional)', hi: 'परीक्षण ग्राहक का नाम');
  String get sendTestWhatsApp => _t(ar: 'إرسال رسالة الاختبار', en: 'Send Test WhatsApp', hi: 'परीक्षण संदेश भेजें');
  String get testMessageSentSuccess => _t(ar: 'تم تجهيز وفتح رسالة الاختبار بنجاح', en: 'Test message prepared successfully', hi: 'परीक्षण संदेश सफलतापूर्वक तैयार किया गया');
  String get addCustomRecipient => _t(ar: 'إضافة مستلم مخصص', en: 'Add Custom Recipient', hi: 'कस्टम प्राप्तकर्ता जोड़ें');

  String get repeatShoppersKpi => _t(ar: 'العملاء المتكررون', en: 'Repeat Shoppers', hi: 'बार-बार आने वाले ग्राहक');
  String get composeWhatsAppCampaign => _t(ar: 'صياغة رسالة حملة الواتساب', en: 'Compose WhatsApp Campaign', hi: 'व्हाट्सएप अभियान संदेश लिखें');
  String get launchWhatsAppQueue => _t(ar: 'إطلاق طابور الإرسال للعملاء', en: 'Launch WhatsApp Queue', hi: 'व्हाट्सएप प्रेषण कतार शुरू करें');
  String get presetTemplatesTitle => _t(ar: 'نماذج ورسائل جاهزة سريعة:', en: 'Quick Ready Templates:', hi: 'त्वरित तैयार संदेश:');
  String get templateNewEvent => _t(ar: 'حملة جديدة', en: 'New Campaign', hi: 'नया अभियान');
  String get templateRewardVoucher => _t(ar: 'استلام قسيمة', en: 'Claim Voucher', hi: 'वाउचर प्राप्त करें');
  String get templateWeekendOffer => _t(ar: 'عروض الويك إند', en: 'Weekend Offers', hi: 'सप्ताहांत के ऑफ़र');
  String get messageTemplatePlaceholder => _t(
    ar: 'اكتب نص الرسالة التسويقية هنا...',
    en: 'Write marketing message text here...',
    hi: 'यहाँ विपणन संदेश लिखें...',
  );
  String get insertVariable => _t(ar: 'إدراج متغير', en: 'Insert Variable', hi: 'वेरिएबल डालें');
  String get sendTestMessage => _t(ar: 'إرسال رسالة تجريبية', en: 'Send Test Message', hi: 'परीक्षण संदेश भेजें');
  String get testMessageNotice => _t(
    ar: 'سيتم إرسال الرسالة إلى رقم هاتفك المسجل للاختبار والمعاينة قبل الإرسال للجمهور.',
    en: 'A preview test message will be sent to your number before sending to customers.',
    hi: 'ग्राहकों को भेजने से पहले आपके नंबर पर एक परीक्षण संदेश भेजा जाएगा।',
  );
  String get quickTestSend => _t(ar: 'إرسال تجريبي سريع', en: 'Quick Test Send', hi: 'त्वरित परीक्षण भेजें');
  String get filterSegmentAll => _t(ar: 'كافة العملاء', en: 'All Customers', hi: 'सभी ग्राहक');
  String get filterSegmentWinners => _t(ar: 'الفائزون بجوائز', en: 'Prize Winners', hi: 'विजेता ग्राहक');
  String get filterSegmentTopSpenders => _t(ar: 'الأعلى إنفاقاً (VIP)', en: 'Top Spenders (VIP)', hi: 'शीर्ष खरीदार (वीआईपी)');
  String get filterSegmentRepeat => _t(ar: 'المتسوقون المتكررون', en: 'Repeat Shoppers', hi: 'बार-बार आने वाले ग्राहक');
  String get filterSegmentCompanySupervisors => _t(
    ar: 'مشرفين الشركات',
    en: 'Company Supervisors',
    hi: 'कंपनी पर्यवेक्षक',
  );
  String get companySupervisorName => _t(ar: 'اسم الشخص', en: 'Name', hi: 'नाम');
  String get companySupervisorMobile => _t(ar: 'رقم الموبايل', en: 'Mobile', hi: 'मोबाइल');
  String get companySupervisorAlternate => _t(ar: 'اسم بديل', en: 'Alternate name', hi: 'वैकल्पिक नाम');
  String get companySupervisorSearchPlaceholder => _t(
    ar: 'بحث بالاسم أو رقم الموبايل...',
    en: 'Search by name or mobile...',
    hi: 'नाम या मोबाइल से खोजें...',
  );
  String get companySupervisorsEmpty => _t(
    ar: 'لا يوجد مشرفون مطابقون. يمكن تحديث القائمة من ملف Excel.',
    en: 'No matching supervisors. Update the list from an Excel file.',
    hi: 'कोई मेल खाता पर्यवेक्षक नहीं। सूची को एक्सेल से अपडेट करें।',
  );
  String get companySupervisorsLoading => _t(
    ar: 'جاري تحميل مشرفين الشركات',
    en: 'Loading company supervisors',
    hi: 'कंपनी पर्यवेक्षक लोड हो रहे हैं',
  );
  String get companySupervisorsLoadError => _t(
    ar: 'تعذر تحميل قائمة مشرفين الشركات',
    en: 'Could not load company supervisors',
    hi: 'कंपनी पर्यवेक्षकों की सूची लोड नहीं हो सकी',
  );
  String get importCompanySupervisors => _t(
    ar: 'تحديث قائمة المشرفين',
    en: 'Update supervisor list',
    hi: 'पर्यवेक्षक सूची अपडेट करें',
  );
  String get importCompanySupervisorsHelp => _t(
    ar: 'ارفع ملف Excel بعمودي رقم الموبايل واسم الشخص. الرقم المكرر يُحفظ مرة واحدة، ويُحفظ الاسم الأطول كاسم أساسي والاسم الآخر كاسم بديل.',
    en: 'Upload an Excel file with mobile and name columns. A repeated mobile is stored once: the longer name is kept and the other name is stored as an alternate.',
    hi: 'मोबाइल और नाम कॉलम वाली एक्सेल फ़ाइल अपलोड करें। दोहराया मोबाइल एक बार रखा जाता है: लंबा नाम मुख्य रहता है और दूसरा नाम वैकल्पिक रहता है।',
  );
  String companySupervisorsImportSummary(int rows, int unique, int duplicates) => _t(
    ar: 'صفوف الملف: $rows • أرقام فريدة: $unique • صفوف مكررة دُمجت: $duplicates',
    en: 'File rows: $rows • Unique mobiles: $unique • Duplicate rows merged: $duplicates',
    hi: 'फ़ाइल पंक्तियाँ: $rows • अद्वितीय मोबाइल: $unique • मिली हुई दोहराई पंक्तियाँ: $duplicates',
  );
  String companySupervisorsInvalidRows(int count) => _t(
    ar: 'صفوف غير صالحة تم تجاهلها: $count',
    en: 'Invalid rows skipped: $count',
    hi: 'अमान्य पंक्तियाँ छोड़ी गईं: $count',
  );
  String get companySupervisorsDuplicateTitle => _t(
    ar: 'الأرقام المكررة والاسم المحفوظ',
    en: 'Duplicate mobiles and the kept name',
    hi: 'दोहराए मोबाइल और रखा गया नाम',
  );
  String get companySupervisorsReplaceMissing => _t(
    ar: 'حذف الأرقام غير الموجودة في هذا الملف',
    en: 'Delete mobiles that are not in this file',
    hi: 'इस फ़ाइल में न होने वाले मोबाइल हटाएँ',
  );
  String get companySupervisorsSaveList => _t(ar: 'حفظ القائمة', en: 'Save list', hi: 'सूची सहेजें');
  String get companySupervisorsSaveFailed => _t(
    ar: 'تعذر حفظ قائمة المشرفين',
    en: 'Could not save the supervisor list',
    hi: 'पर्यवेक्षक सूची सहेजी नहीं जा सकी',
  );
  String selectedSupervisorsCount(int count) => _t(
    ar: 'تم تحديد $count مشرف',
    en: '$count supervisors selected',
    hi: '$count पर्यवेक्षक चयनित',
  );
  String companySupervisorsSaved(int count) => _t(
    ar: 'تم حفظ $count مشرف في القائمة',
    en: 'Saved $count supervisors',
    hi: '$count पर्यवेक्षक सहेजे गए',
  );
  String showingSupervisorsRange(int start, int end, int total) => _t(
    ar: 'عرض $start إلى $end من إجمالي $total مشرف',
    en: 'Showing $start to $end of $total supervisors',
    hi: 'कुल $total में से $start से $end पर्यवेक्षक दिखाए जा रहे हैं',
  );
  String get pdfAttachmentHint => _t(
    ar: 'رابط ينتهي بـ PDF يُرسل كمستند مرفق مع نص الرسالة',
    en: 'A link ending in PDF is sent as a document attachment with the message',
    hi: 'PDF पर समाप्त होने वाला लिंक संदेश के साथ दस्तावेज़ अनुलग्नक के रूप में भेजा जाता है',
  );
  String get pdfAttachmentReady => _t(
    ar: 'سيتم إرسال ملف PDF كمرفق',
    en: 'The PDF will be sent as an attachment',
    hi: 'PDF अनुलग्नक के रूप में भेजा जाएगा',
  );
  String get campaignMediaPickFile => _t(
    ar: 'اختيار ملف من الجهاز',
    en: 'Choose a file from this device',
    hi: 'इस डिवाइस से फ़ाइल चुनें',
  );
  String get campaignMediaPickHint => _t(
    ar: 'ارفع ملف PDF أو صورة JPG أو PNG أو WEBP. يُحفظ الملف ثم يُرسل مع الرسالة.',
    en: 'Upload a PDF or a JPG, PNG, or WEBP image. The file is saved, then sent with the message.',
    hi: 'PDF या JPG, PNG, WEBP छवि अपलोड करें। फ़ाइल सहेजी जाती है, फिर संदेश के साथ भेजी जाती है।',
  );
  String get campaignMediaReplace => _t(
    ar: 'استبدال الملف',
    en: 'Replace file',
    hi: 'फ़ाइल बदलें',
  );
  String get campaignMediaClear => _t(
    ar: 'إزالة الملف',
    en: 'Remove file',
    hi: 'फ़ाइल हटाएँ',
  );
  String get campaignMediaReady => _t(
    ar: 'الملف جاهز للإرسال',
    en: 'The file is ready to send',
    hi: 'फ़ाइल भेजने के लिए तैयार है',
  );
  String get campaignMediaUploading => _t(
    ar: 'جاري حفظ الملف',
    en: 'Saving the file',
    hi: 'फ़ाइल सहेजी जा रही है',
  );
  String get campaignMediaUploadFailed => _t(
    ar: 'تعذر حفظ الملف. حاول مرة أخرى.',
    en: 'Could not save the file. Try again.',
    hi: 'फ़ाइल सहेजी नहीं जा सकी। फिर कोशिश करें।',
  );
  String get campaignMediaReadFailed => _t(
    ar: 'تعذر قراءة الملف من الجهاز',
    en: 'Could not read the file from this device',
    hi: 'इस डिवाइस से फ़ाइल नहीं पढ़ी जा सकी',
  );
  String get campaignMediaTypeRejected => _t(
    ar: 'يُقبل فقط ملف PDF أو صورة JPG أو PNG أو WEBP',
    en: 'Only a PDF or a JPG, PNG, or WEBP image is accepted',
    hi: 'केवल PDF या JPG, PNG, WEBP छवि स्वीकार है',
  );
  String get campaignMediaUnauthorized => _t(
    ar: 'رفع الملف متاح لمدير النظام فقط',
    en: 'Only a system admin can upload this file',
    hi: 'यह फ़ाइल केवल सिस्टम व्यवस्थापक अपलोड कर सकता है',
  );
  String get campaignMediaEmpty => _t(
    ar: 'الملف فارغ',
    en: 'The file is empty',
    hi: 'फ़ाइल खाली है',
  );
  String get campaignMediaTooLarge => _t(
    ar: 'حجم الملف أكبر من 20 ميجابايت',
    en: 'The file is larger than 20 MB',
    hi: 'फ़ाइल 20 एमबी से बड़ी है',
  );
  String get campaignMediaUrlFallback => _t(
    ar: 'أو الصق رابط ملف جاهز إن كان محفوظاً في مكان آخر',
    en: 'Or paste a link to a file you already have',
    hi: 'या किसी तैयार फ़ाइल का लिंक चिपकाएँ',
  );
  String get campaignMediaRequired => _t(
    ar: 'أضف ملفاً أو رابط بوستر أولاً',
    en: 'Add a file or a poster link first',
    hi: 'पहले एक फ़ाइल या पोस्टर लिंक जोड़ें',
  );
  String get campaignMediaUploadedWins => _t(
    ar: 'سيُرسل الملف المرفوع مع الرسالة. الرابط يُستخدم فقط بعد إزالة الملف.',
    en: 'The uploaded file is sent with the message. The link is used only after you remove the file.',
    hi: 'अपलोड की गई फ़ाइल संदेश के साथ भेजी जाती है। लिंक तभी उपयोग होता है जब फ़ाइल हटा दी जाए।',
  );
  String get searchCustomerPlaceholder => _t(ar: 'بحث بالاسم أو رقم الهاتف أو الفرع...', en: 'Search by name, phone, or branch...', hi: 'नाम, फोन या शाखा द्वारा खोजें...');
  String get deselectAllCustomers => _t(ar: 'إلغاء تحديد الكل', en: 'Deselect All', hi: 'सभी अचयनित करें');
  String get selectAllCustomers => _t(ar: 'تحديد كافة العملاء', en: 'Select All Customers', hi: 'सभी ग्राहकों का चयन करें');
  String selectedCustomersCount(int count) => _t(
    ar: 'تم تحديد $count عميل',
    en: '$count customers selected',
    hi: '$count ग्राहक चयनित',
  );
  String get exportContactsExcel => _t(ar: 'تصدير Excel', en: 'Export Excel', hi: 'एक्सेल निर्यात करें');
  String get exportVcfContacts => _t(ar: 'تصدير جهات اتصال (VCF)', en: 'Export Contacts (VCF)', hi: 'संपर्क निर्यात करें (वीसीएफ)');
  String get totalReceiptsCountCol => _t(ar: 'عدد الفواتير', en: 'Receipts Count', hi: 'रसीद संख्या');
  String get totalSpendAmountCol => _t(ar: 'إجمالي المشتريات', en: 'Total Spend', hi: 'कुल खरीद');
  String get prizesWonCol => _t(ar: 'الجوائز المستلمة', en: 'Prizes Claimed', hi: 'प्राप्त पुरस्कार');
  String get branchesCol => _t(ar: 'الفروع التي زارها', en: 'Visited Outlets', hi: 'देखी गई शाखाएं');
  String get lastVisitCol => _t(ar: 'آخر زيارة', en: 'Last Visit', hi: 'अंतिम यात्रा');
  String get sendDirectWhatsApp => _t(ar: 'إرسال واتساب مباشر', en: 'Direct WhatsApp', hi: 'सीधा व्हाट्सएप भेजें');
  String get callCustomerPhone => _t(ar: 'اتصال هاتفي', en: 'Call Phone', hi: 'फ़ोन कॉल करें');

  String showingCustomersRange(int start, int end, int total) => _t(
    ar: 'عرض $start إلى $end من إجمالي $total عميل',
    en: 'Showing $start to $end of $total customers',
    hi: 'कुल $total में से $start से $end ग्राहक दिखाए जा रहे हैं',
  );
  String get allRowsOption => _t(ar: 'الكل', en: 'All', hi: 'सभी');
  String get previousCustomer => _t(ar: 'العميل السابق', en: 'Previous Customer', hi: 'पिछला ग्राहक');
  String get nextCustomer => _t(ar: 'العميل التالي', en: 'Next Customer', hi: 'अगला ग्राहक');
  String pageOfTotal(int page, int totalPages) => _t(
    ar: 'صفحة $page من $totalPages',
    en: 'Page $page of $totalPages',
    hi: 'पृष्ठ $page का $totalPages',
  );
  String get whatsappGatewayTitle => _t(
    ar: 'بوابة إرسال واتساب للعملاء',
    en: 'WhatsApp Customer Gateway',
    hi: 'व्हाट्सएप ग्राहक गेटवे',
  );
  String get whatsappGatewaySubtitle => _t(
    ar: 'إعدادات سيرفر الواتساب للإرسال التلقائي للرسائل والعروض الترويجية',
    en: 'Configure Private WhatsApp Server (WAHA) or Custom Gateway for automated promotions with zero fees',
    hi: 'स्वचालित संदेशों के लिए अल्ट्रा-मैसेज या वासापी गेटवे सेटिंग्स',
  );
  String get gatewayProviderLabel => _t(ar: 'مزود الخدمة', en: 'Service Provider', hi: 'सेवा प्रदाता');
  String get instanceIdLabel => _t(ar: 'معرف النسخة (Instance ID)', en: 'Instance ID', hi: 'इंस्टेंस आईडी');
  String get apiTokenLabel => _t(ar: 'رمز المصادقة (API Token)', en: 'API Token', hi: 'एपीआई टोकन');
  String get customEndpointLabel => _t(ar: 'رابط البوابة المخصصة (Webhook/API Endpoint)', en: 'Custom API Endpoint', hi: 'कस्टम एपीआई यूआरएल');
  String get delayBetweenMessagesLabel => _t(ar: 'الفاصل الزمني بين كل رسالة (ثواني)', en: 'Delay Between Messages (seconds)', hi: 'संदेशों के बीच का समय (सेकंड)');
  String get gatewayConnectedBadge => _t(ar: 'متصل وجاهز', en: 'Connected & Ready', hi: 'सक्रिय और तैयार');
  String get gatewayDisconnectedBadge => _t(ar: 'غير متصل', en: 'Not Configured', hi: 'कॉन्फ़िगर नहीं किया गया');
  String get testGatewayConnection => _t(ar: 'اختبار الاتصال', en: 'Test Connection', hi: 'कनेक्शन का परीक्षण करें');
  String get saveGatewaySettings => _t(ar: 'حفظ الإعدادات', en: 'Save Settings', hi: 'सेटिंग्स सहेजें');
  String get autoGatewayDispatchMode => _t(ar: 'إرسال آلي عبر سيرفر الواتساب (WAHA)', en: 'Auto Dispatch via WhatsApp Server (WAHA)', hi: 'गेटवे के माध्यम से स्वचालित प्रेषण');
  String get manualDispatchMode => _t(ar: 'إرسال يدوي فردي (WhatsApp Web / App)', en: 'Manual One-by-One Dispatch (WhatsApp Web / App)', hi: 'मैन्युअल एक-एक करके प्रेषण');
  String get autoAdvanceToggle => _t(ar: 'الانتقال التلقائي للعميل التالي بعد الإرسال', en: 'Auto-advance to next customer after dispatch', hi: 'भेजने के बाद स्वचालित रूप से अगले ग्राहक पर जाएं');
  String get gatewayNotConfiguredBadge => _t(ar: 'البوابة غير مهيأة', en: 'Gateway Not Configured', hi: 'गेटवे कॉन्फ़िगर नहीं किया गया');
  String get autoDispatchTitle => _t(ar: 'حملة الإرسال التلقائي', en: 'Automated Campaign Dispatcher', hi: 'स्वचालित अभियान प्रेषण');
  String get autoDispatchNotice => _t(ar: 'سيتم إرسال الرسائل المخصصة لكل عميل تباعاً عبر البوابة مع مراعاة الفاصل الزمني لتجنب حظر الأرقام.', en: 'Customized messages will be sent sequentially via the gateway with safety delays to prevent number banning.', hi: 'सुरक्षा देरी के साथ गेटवे के माध्यम से संदेश स्वचालित रूप से भेजे जाएंगे।');
  String get startAutoDispatch => _t(ar: 'بدء الإرسال الآلي الآن', en: 'Start Auto Dispatch Now', hi: 'अब स्वचालित प्रेषण शुरू करें');
  String get resendToAllNow => _t(
    ar: 'إعادة الإرسال الآلي للجميع الآن',
    en: 'Resend to All Contacts Now',
    hi: 'अब सभी संपर्कों को पुनः प्रेषित करें',
  );
  String get resetContactStatuses => _t(
    ar: 'إعادة تعيين الحالة (قيد الانتظار)',
    en: 'Reset Statuses (Pending)',
    hi: 'स्थिति रीसेट करें',
  );
  String get pollRequiresTwoOptions => _t(
    ar: 'يتطلب استطلاع الرأي خيارين على الأقل للتصويت',
    en: 'Poll requires at least 2 voting options',
    hi: 'मतदान के लिए कम से कम 2 विकल्पों की आवश्यकता है',
  );
  String get pollQuestionRequired => _t(
    ar: 'يرجى إدخال سؤال الاستطلاع قبل الإرسال',
    en: 'Please enter poll question before dispatching',
    hi: 'कृपया भेजने से पहले मतदान प्रश्न दर्ज करें',
  );
  String get pollPreviewTitle => _t(
    ar: 'استطلاع رأي تفاعلي (WhatsApp Poll)',
    en: 'Interactive WhatsApp Poll',
    hi: 'इंटरएक्टिव व्हाट्सएप पोल',
  );
  String get resumeDispatch => _t(ar: 'استئناف الإرسال', en: 'Resume Dispatch', hi: 'प्रेषण फिर से शुरू करें');
  String get pauseDispatch => _t(ar: 'إيقاف مؤقت', en: 'Pause Dispatch', hi: 'प्रेषण रोकें');
  String get cancelDispatch => _t(ar: 'إلغاء الحملة', en: 'Cancel Dispatch', hi: 'अभियान रद्द करें');
  String get customerQueueProgress => _t(ar: 'قائمة انتظار العملاء وحالة الإرسال', en: 'Customer Queue & Progress', hi: 'ग्राहक कतार और स्थिति');
  String get liveMessagePreview => _t(ar: 'معاينة حية للرسالة المخصصة للعميل الحالي', en: 'Live Customer Message Preview', hi: 'ग्राहक संदेश का पूर्वावलोकन');
  String get sendAndOpenWhatsApp => _t(ar: 'إرسال وفتح واتساب', en: 'Send & Open WhatsApp', hi: 'व्हाट्सएप भेजें और खोलें');
  String get skipToNextCustomer => _t(ar: 'تخطي للعميل التالي', en: 'Skip to Next Customer', hi: 'अगले ग्राहक पर जाएं');
  String get dispatchCompleted => _t(ar: 'اكتمل إرسال الحملة بنجاح لكافة العملاء المحددِين!', en: 'Campaign dispatch completed successfully for all targeted customers!', hi: 'सभी लक्षित ग्राहकों के लिए अभियान सफलतापूर्वक पूरा हुआ!');

  // WhatsApp Winner Automatic Notification
  String get enableWhatsAppWinnerNotificationTitle => _t(
    ar: 'إرسال التهنئة التلقائي للفائزين عبر الواتساب',
    en: 'Auto WhatsApp Winner Greetings',
    hi: 'विजेताओं को स्वचालित व्हाट्सएप बधाई',
  );
  String get enableWhatsAppWinnerNotificationDesc => _t(
    ar: 'إرسال رسالة تهنئة احتفالية رسمية برقم الفاتورة وبيانات الهدية لهاتف العميل عبر الواتساب فور تأكيد تسليم الجائزة.',
    en: 'Automatically dispatch official celebratory WhatsApp greetings with receipt and prize details to winners upon gift handover.',
    hi: 'उपहार सौंपने पर विजेताओं को रसीद और पुरस्कार विवरण के साथ स्वचालित उत्सव व्हाट्सएप संदेश भेजें।',
  );
  String get enableWhatsAppWinnerNotificationActive => _t(
    ar: 'إرسال تلقائي مفعل',
    en: 'Auto-send Active',
    hi: 'स्वचालित प्रेषण सक्रिय',
  );
  String get enableWhatsAppWinnerNotificationDisabled => _t(
    ar: 'إرسال متوقف',
    en: 'Auto-send Paused',
    hi: 'स्वचालित प्रेषण रुका हुआ',
  );
  String get campaignWhatsAppWinnerTileTitle => _t(
    ar: 'تهنئة الفائزين عبر الواتساب',
    en: 'WhatsApp Winner Greetings',
    hi: 'व्हाट्सएप विजेता बधाई',
  );
  String get campaignWhatsAppWinnerTileSubtitle => _t(
    ar: 'إرسال فوري فور تسليم الهدية',
    en: 'Instant send on gift handover',
    hi: 'उपहार सौंपने पर तुरंत भेजें',
  );

  // ---------------------------------------------------------------------------
  // 22. 3-Tier Enterprise Portal Hierarchy (منظومة البوابات الثلاثية)
  // ---------------------------------------------------------------------------
  String get agencyOpsPortalLabel => _t(
    ar: 'بوابة شركة الدعاية والعمليات',
    en: 'Agency Operations Portal',
    hi: 'एजेंसी ऑपरेशन्स पोर्टल',
  );
  String get brandExecutivePortalLabel => _t(
    ar: 'البوابة التنفيذية للعلامة التجارية',
    en: 'Brand Executive Master Portal',
    hi: 'ब्रांड एक्जीक्यूटिव मास्टर पोर्टल',
  );
  String get agencyOpsPortalToggleTooltipActive => _t(
    ar: 'بوابة شركة الدعاية والعمليات مفعلة حالياً - اضغط لتعليق صلاحية الوصول',
    en: 'Agency operations portal is active - tap to pause access',
    hi: 'एजेंसी पोर्टल सक्रिय है - पहुंच रोकने के लिए टैप करें',
  );
  String get agencyOpsPortalToggleTooltipPaused => _t(
    ar: 'بوابة شركة الدعاية والعمليات متوقفة - اضغط لإعادة تفعيلها فورياً',
    en: 'Agency operations portal is paused - tap to reactivate immediately',
    hi: 'एजेंसी पोर्टल रुका हुआ है - तुरंत सक्रिय करने के लिए टैप करें',
  );
  String get copyAgencyOpsLink => _t(
    ar: 'نسخ رابط بوابة شركة الدعاية',
    en: 'Copy Agency Ops Link',
    hi: 'एजेंसी पोर्टल लिंक कॉपी करें',
  );
  String get copyBrandExecutiveLink => _t(
    ar: 'نسخ رابط مدير الشركة الدائم',
    en: 'Copy Brand Executive Link',
    hi: 'ब्रांड एक्जीक्यूटिव लिंक कॉपी करें',
  );
  String get previewAgencyOpsPortal => _t(
    ar: 'معاينة بوابة الدعاية والعمليات',
    en: 'Preview Agency Ops Portal',
    hi: 'एजेंसी पोर्टल पूर्वावलोकन',
  );
  String get previewBrandExecutivePortal => _t(
    ar: 'معاينة البوابة التنفيذية للشركة',
    en: 'Preview Brand Executive Portal',
    hi: 'ब्रांड मास्टर पोर्टल पूर्वावलोकन',
  );
  String get livePromoterSimulationNavTitle => _t(
    ar: 'محاكاة تطبيق المندوب الميداني',
    en: 'Live Promoter In-Store Simulation',
    hi: 'लाइव प्रमोटर सिमुलेशन',
  );
  String get livePromoterSimulationNavSubtitle => _t(
    ar: 'معاينة حية لتجربة المتسوق والمندوب في رفع الفواتير واستلام الجوائز',
    en: 'Live preview of in-store customer & promoter receipt scanning flow',
    hi: 'इन-स्टोर प्रमोटर रसीद स्कैनिंग का लाइव पूर्वावलोकन',
  );
  String get livePromoterSimulationNavTooltip => _t(
    ar: 'تجربة ومعاينة رحلة المندوب والعميل في السوبرماركت مباشرة داخل البوابة',
    en: 'Experience in-store customer scanning journey directly inside executive portal',
    hi: 'कार्यकारी पोर्टल के अंदर इन-स्टोर प्रमोटर यात्रा का अनुभव करें',
  );
  String get agencyOpsLinkCopied => _t(
    ar: 'تم نسخ رابط بوابة شركة الدعاية والعمليات الميدانية بنجاح',
    en: 'Agency Field Operations Portal link copied successfully',
    hi: 'एजेंसी ऑपरेशन्स पोर्टल लिंक कॉपी किया गया',
  );
  String get brandExecutiveLinkCopied => _t(
    ar: 'تم نسخ الرابط التنفيذي لمدير الشركة (الدائم لجميع الحملات) بنجاح',
    en: 'Brand Executive Master Portal link (Permanent across all campaigns) copied',
    hi: 'ब्रांड एक्जीक्यूटिव मास्टर पोर्टल लिंक कॉपी किया गया',
  );
  String get managerPortalArchiveNotice => _t(
    ar: 'وضع المراجعة وقراءة التقارير والأرشيف • الحملات متوقفة حالياً في الفروع',
    en: 'Historical Audit & Reporting Mode • Campaigns are currently paused in stores',
    hi: 'ऐतिहासिक ऑडिट और रिपोर्टिंग मोड • अभियान वर्तमान में स्टोर्स में रोके गए हैं',
  );
  String get promoterPortalTooltip => _t(
    ar: 'نسخ رابط العميل والمندوب المباشر لرفع الفواتير وتجربة الألعاب واستلام الجوائز',
    en: 'Copy direct Promoter / Client submission link to scan receipts & play games',
    hi: 'रसीद स्कैन करने और गेम खेलने के लिए प्रमोटर लिंक कॉपी करें',
  );
  String get agencyOpsPortalTooltip => _t(
    ar: 'نسخ رابط بوابة شركة الدعاية والعمليات (متابعة الأرصدة وسجل الفواتير وقسائم الشراء)',
    en: 'Copy Agency Operations Portal link (Stock, Vouchers & Invoices Audit)',
    hi: 'एजेंसी ऑपरेशन्स पोर्टल लिंक कॉपी करें',
  );
  String get brandExecutivePortalTooltip => _t(
    ar: 'نسخ رابط البوابة التنفيذية للعلامة التجارية (مؤشرات الـ ROI وتحليلات جميع الحملات)',
    en: 'Copy Brand Executive Master Portal link (ROI KPIs & All Campaigns Analytics)',
    hi: 'ब्रांड मास्टर पोर्टल लिंक कॉपी करें',
  );

  // ---------------------------------------------------------------------------
  // 23. Campaigns Comparison & Intelligence Analytics (مقارنة وتحليلات الحملات)
  // ---------------------------------------------------------------------------
  String get campaignsComparisonNavTitle => _t(
    ar: 'مقارنة وتحليلات الحملات',
    en: 'Campaigns Comparison & Benchmarks',
    hi: 'अभियान तुलना और बेंचमार्क',
  );
  String get campaignsComparisonNavSubtitle => _t(
    ar: 'مقارنة المبيعات، الفواتير، والعملاء بين حملات الشركة',
    en: 'Benchmark revenue, receipts & shoppers across brand campaigns',
    hi: 'ब्रांड अभियानों में राजस्व, रसीदों और ग्राहकों की तुलना करें',
  );
  String get campaignsComparisonNavTooltip => _t(
    ar: 'مقارنة أداء حملات الشركة المختلفة وتحليل نسب النمو والفرق',
    en: 'Compare company campaigns performance, growth rates and ROI deltas',
    hi: 'कंपनी के अभियानों के प्रदर्शन और विकास दर की तुलना करें',
  );
  String get campaignComparisonScreenTitle => _t(
    ar: 'مقارنة وتحليلات أداء الحملات الترويجية',
    en: 'Campaigns Benchmark & Intelligence Analytics',
    hi: 'प्रचार अभियान तुलनात्मक बुद्धिमत्ता और विश्लेषण',
  );
  String get campaignComparisonScreenSubtitle => _t(
    ar: 'تحليل مقارن تفصيلي للإيرادات، الفواتير، عدد المنتجات المباعة، والمتسوقين الفريدين',
    en: 'Detailed comparative intelligence of sales, invoices, units sold and unique customers',
    hi: 'बिक्री, इनवॉइस, बेची गई इकाइयों और ग्राहकों का विस्तृत तुलनात्मक विश्लेषण',
  );
  String get headToHeadComparisonTab => _t(
    ar: 'مقارنة حملتين',
    en: 'Compare 2',
    hi: 'दो अभियान',
  );
  String get allCampaignsPortfolioTab => _t(
    ar: 'المصفوفة',
    en: 'Matrix',
    hi: 'मैट्रिक्स',
  );
  String get selectCampaignA => _t(
    ar: 'الحملة الأولى (A)',
    en: 'Primary Campaign (A)',
    hi: 'पहला अभियान (A)',
  );
  String get selectCampaignB => _t(
    ar: 'الحملة المقارنة (B)',
    en: 'Benchmark Campaign (B)',
    hi: 'तुलनात्मक अभियान (B)',
  );
  String get sameCampaignWarning => _t(
    ar: 'يرجى اختيار حملتين مختلفتين لمشاهدة نسب المقارنة والفروق بدقة',
    en: 'Please select two different campaigns for accurate benchmark analysis',
    hi: 'सटीक बेंचमार्क विश्लेषण के लिए कृपया दो अलग-अलग अभियानों का चयन करें',
  );
  String get needAtLeastTwoCampaigns => _t(
    ar: 'تتطلب صفحة المقارنة وجود حملتين ترويجيتين على الأقل للشركة',
    en: 'At least two company campaigns are required for benchmark comparisons',
    hi: 'तुलनात्मक विश्लेषण के लिए कम से कम दो अभियानों की आवश्यकता है',
  );
  String get metricDifferenceLabel => _t(
    ar: 'الفارق / نسبة النمو',
    en: 'Delta / Variance',
    hi: 'अंतर / परिवर्तन दर',
  );
  String get winningCampaignTag => _t(
    ar: 'الحملة المتفوقة',
    en: 'Leading Campaign',
    hi: 'अग्रणी अभियान',
  );
  String get tiedCampaignsTag => _t(
    ar: 'أداء متماثل / تعادل',
    en: 'Even / Tied Performance',
    hi: 'समान प्रदर्शन',
  );
  String get uniqueShoppersLabel => _t(
    ar: 'المتسوقون والعملاء الفريدون',
    en: 'Unique Shoppers & Customers',
    hi: 'अद्वितीय खरीदार और ग्राहक',
  );
  String get avgBasketSpendLabel => _t(
    ar: 'متوسط قيمة سلة المشتريات',
    en: 'Average Basket Spend',
    hi: 'औसत बास्केट खर्च',
  );
  String get totalProductsSoldLabel => _t(
    ar: 'إجمالي المنتجات والقطع المباعة',
    en: 'Total Units Sold',
    hi: 'कुल बेची गई इकाइयाँ',
  );
  String get totalRevenueLabel => _t(
    ar: 'إجمالي المبيعات المحققة',
    en: 'Total Promo Sales Revenue',
    hi: 'कुल प्रचार बिक्री राजस्व',
  );
  String get disbursedPrizesValueLabel => _t(
    ar: 'قيمة الجوائز وقسائم الشراء',
    en: 'Claimed Rewards & Vouchers Value',
    hi: 'वितरित पुरस्कार और वाउचर मूल्य',
  );
  String get exportComparisonExcel => _t(
    ar: 'تصدير التقرير المقارن Excel',
    en: 'Export Benchmark Excel',
    hi: 'तुलनात्मक एक्सेल निर्यात करें',
  );
  String get exportComparisonCsv => _t(
    ar: 'CSV',
    en: 'CSV',
    hi: 'CSV',
  );
  String get comparisonBarChartTitle => _t(
    ar: 'المقارنة البيانية المزدوجة لأداء الحملتين',
    en: 'Dual Grouped Benchmark Bar Chart',
    hi: 'दोहरा समूहीकृत बार चार्ट',
  );
  String get comparisonDimensionRevenue => _t(
    ar: 'المبيعات المالية',
    en: 'Revenue',
    hi: 'राजस्व',
  );
  String get comparisonDimensionInvoices => _t(
    ar: 'عدد الفواتير',
    en: 'Invoices Count',
    hi: 'इनवॉइस संख्या',
  );
  String get comparisonDimensionProducts => _t(
    ar: 'عدد المنتجات',
    en: 'Products Sold',
    hi: 'उत्पाद मात्रा',
  );
  String get comparisonDimensionShoppers => _t(
    ar: 'عدد العملاء',
    en: 'Unique Shoppers',
    hi: 'ग्राहक संख्या',
  );
  String get intraCampaignWeekendTab => _t(
    ar: 'مقارنة ويك إند',
    en: 'Weekend Waves',
    hi: 'सप्ताहांत तुलना',
  );
  // The same tabs on a phone, where the full name does not fit (TAG-389).
  String get headToHeadShortTab => _t(ar: 'حملتين', en: 'Compare', hi: 'तुलना');
  String get weekendShortTab => _t(ar: 'ويك إند', en: 'Weekend', hi: 'सप्ताहांत');
  String get selectTargetCampaignToAnalyze => _t(
    ar: 'اختر الحملة المراد تحليل فتراتها',
    en: 'Select Campaign to Analyze',
    hi: 'विश्लेषण के लिए अभियान चुनें',
  );
  String get periodComparisonModeAuto => _t(
    ar: 'دورات الويك إند',
    en: 'Weekend Cycles',
    hi: 'सप्ताहांत चक्र',
  );
  String get periodComparisonModeCustom => _t(
    ar: 'تحديد فترة',
    en: 'Custom Period',
    hi: 'कस्टम अवधि',
  );
  String get weekendPeriodA => _t(
    ar: 'الويك إند / الفترة الأولى (A)',
    en: 'Primary Weekend / Period (A)',
    hi: 'पहला सप्ताहांत / अवधि (A)',
  );
  String get weekendPeriodB => _t(
    ar: 'الويك إند / الفترة المقارنة (B)',
    en: 'Benchmark Weekend / Period (B)',
    hi: 'तुलनात्मक सप्ताहांत / अवधि (B)',
  );
  String get allWeekendsProgressionView => _t(
    ar: 'مسار الويك إند',
    en: 'Weekend Progression',
    hi: 'सप्ताहांत प्रगति',
  );
  String get weekendHeadToHeadView => _t(
    ar: 'مقارنة بين فترتين',
    en: 'Period vs Period',
    hi: 'अवधि बनाम अवधि',
  );
  String get dailySalesVelocityLabel => _t(
    ar: 'كثافة المبيعات اليومية',
    en: 'Daily Sales Velocity',
    hi: 'दैनिक बिक्री गति',
  );
  String get peakWeekendBadge => _t(
    ar: 'الويك إند الذهبي الأفضل أداءً',
    en: 'Peak Performance Weekend',
    hi: 'सर्वश्रेष्ठ سप्ताहांत',
  );
  String get noWeekendsFoundNotice => _t(
    ar: 'لم يتم العثور على دورات تفعيل أو فواتير مسجلة لهذه الحملة حتى الآن',
    en: 'No recorded invoices or weekend cycles found for this campaign yet',
    hi: 'इस अभियान के लिए अभी तक कोई सप्ताहांत चक्र नहीं मिला',
  );
  String get selectCustomDateRange => _t(
    ar: 'اختر نطاق التاريخ',
    en: 'Select Date Range',
    hi: 'तिथि सीमा चुनें',
  );
  String get winningPeriodTag => _t(
    ar: 'الفترة المتفوقة',
    en: 'Leading Period',
    hi: 'अग्रणी अवधि',
  );
  String get weekendWavePrefix => _t(
    ar: 'الويك إند',
    en: 'Weekend',
    hi: 'सप्ताहांत',
  );
  String get activeDaysLabel => _t(
    ar: 'أيام التفعيل',
    en: 'Active Days',
    hi: 'सक्रिय दिन',
  );
  String get comparisonDimensionDailyVelocity => _t(
    ar: 'كثافة المبيعات اليومية',
    en: 'Daily Velocity',
    hi: 'दैनिक गति',
  );
  String get weekendProgressionChartTitle => _t(
    ar: 'تطور ومسار أداء الحملة عبر الويك إندات المتعاقبة',
    en: 'Campaign Performance Progression across Sequential Weekends',
    hi: 'क्रमिक सप्ताहांतों में अभियान प्रदर्शन प्रगति',
  );
  String get visualPerformanceComparisonTitle => _t(
    ar: 'التقرير والتحليل البياني الشامل للأداء',
    en: 'Comprehensive Visual Performance Benchmark & Report',
    hi: 'व्यापक दृश्य प्रदर्शन बेंचमार्क और रिपोर्ट',
  );
  String get visualPerformanceComparisonSubtitle => _t(
    ar: 'أعمدة بيانية تفاعلية ونسب تفوق ومخططات شارت لكافة مؤشرات الأداء',
    en: 'Interactive visual columns, proportional bars and growth charts across all KPIs',
    hi: 'सभी संकेतकों पर दृश्य कॉलम, आनुपातिक बार और चार्ट',
  );
  String get visualViewModeBars => _t(
    ar: 'أعمدة الحصص والتفوق',
    en: 'Proportional Columns & Shares',
    hi: 'आनुपातिक कॉलम और हिस्सेदारी',
  );
  String get visualViewModeChart => _t(
    ar: 'مخطط الأعمدة المقارن',
    en: 'Multi-Metric Grouped Columns',
    hi: 'मल्टी-मीट्रिक समूहीकृत कॉलम',
  );
  String get visualViewModeCombined => _t(
    ar: 'التقرير المتكامل',
    en: 'Combined Report',
    hi: 'संयुक्त रिपोर्ट',
  );
  String get leadingWinnerTag => _t(
    ar: 'متفوقة بـ',
    en: 'Leading by',
    hi: 'से आगे',
  );
  String get performanceDifferenceDelta => _t(
    ar: 'فارق الأداء',
    en: 'Delta Difference',
    hi: 'प्रदर्शन अंतर',
  );
  String get metricTiedPerformance => _t(
    ar: 'أداء متكافئ متعادل',
    en: 'Tied Performance',
    hi: 'समान प्रदर्शन',
  );

  // ---------------------------------------------------------------------------
  // 24. Customer Management & Excel Import (إدارة واستيراد العملاء)
  // ---------------------------------------------------------------------------
  String get addCustomerOrImportExcel => _t(ar: 'إضافة عملاء / استيراد إكسيل', en: 'Add Customers / Excel Import', hi: 'ग्राहक जोड़ें / एक्सेल आयात');
  String get addOrImportCustomers => addCustomerOrImportExcel;
  String get addSingleCustomer => _t(ar: 'إضافة عميل يدوي', en: 'Add Manual Customer', hi: 'मैन्युअल ग्राहक जोड़ें');
  String get importExcelBulk => _t(ar: 'استيراد جماعي من Excel', en: 'Bulk Excel/CSV Import', hi: 'एक्सेल/सीएसवी से थोक आयात');
  String get downloadExcelTemplate => _t(ar: 'تحميل نموذج Excel جاهز للتعبئة', en: 'Download Excel Template', hi: 'एक्सेल टेम्पलेट डाउनलोड करें');
  String get customerImportTitle => _t(ar: 'إدارة وإضافة عملاء الحملات', en: 'Campaign Customer Management', hi: 'अभियान ग्राहक प्रबंधन');
  String get customerImportSubtitle => _t(ar: 'إدخال عملاء جدد يدوياً أو رفع ملف Excel/CSV لإرسال رسائل وحملات الواتساب', en: 'Enter new customers manually or upload Excel/CSV to send WhatsApp campaigns', hi: 'व्हाट्सएप अभियान भेजने के लिए मैन्युअल रूप से ग्राहक जोड़ें या एक्सेल अपलोड करें');
  String get selectExcelOrCsvFile => _t(ar: 'اختر ملف Excel (.xlsx) أو CSV', en: 'Select Excel (.xlsx) or CSV File', hi: 'एक्सेल या सीएसवी फ़ाइल चुनें');
  String get fileParsedSuccessfully => _t(ar: 'تم فحص الملف واستخراج العملاء بنجاح', en: 'File analyzed & customers extracted successfully', hi: 'फ़ाइल का विश्लेषण किया गया और ग्राहक सफलतापूर्वक निकाले गए');
  String get confirmImportCustomers => _t(ar: 'تأكيد وحفظ العملاء في النظام', en: 'Confirm & Save Customers', hi: 'पुष्टि करें और ग्राहकों को सहेजें');
  String get importedFromExcelBadge => _t(ar: 'استيراد إكسيل', en: 'Excel Import', hi: 'एक्सेल आयात');
  String get excelSourceTag => importedFromExcelBadge;
  String get manuallyAddedBadge => _t(ar: 'إدخال يدوي', en: 'Manual Entry', hi: 'मैन्युअल प्रविष्टि');
  String get manualSourceTag => manuallyAddedBadge;
  String get customerAddedSuccess => _t(ar: 'تمت إضافة العميل وحفظه في قاعدة البيانات بنجاح', en: 'Customer added and saved successfully', hi: 'ग्राहक सफलतापूर्वक जोड़ा और सहेजा गया');
  String get customersImportedSuccess => _t(ar: 'تم استيراد وحفظ العملاء بنجاح في قاعدة البيانات', en: 'Customers imported and saved successfully', hi: 'ग्राहक सफलतापूर्वक आयात और सहेजे गए');
  String get validNumbersCount => _t(ar: 'أرقام صالحة', en: 'Valid Numbers', hi: 'मान्य नंबर');
  String get invalidNumbersCount => _t(ar: 'أرقام غير صالحة', en: 'Invalid Numbers', hi: 'अमान्य नंबर');
  String get duplicateNumbersCount => _t(ar: 'أرقام مكررة تم استبعادها', en: 'Duplicates Filtered', hi: 'डुप्लिकेट हटाए गए');
  String get branchNameCol => _t(ar: 'الفرع أو المدينة', en: 'Branch / City', hi: 'शाखा या शहर');

  // ---------------------------------------------------------------------------
  // 25. Advanced WhatsApp WAHA Server Features (ميزات سيرفر الواتساب المتقدمة)
  // ---------------------------------------------------------------------------
  String get liveScreenshotBtn => _t(ar: 'شاشة واتساب الحية', en: 'Live WhatsApp Screen', hi: 'लाइव व्हाट्सएप स्क्रीन');
  String get liveScreenshotTooltip => _t(ar: 'عرض لقطة شاشة مباشرة لشاشة واتساب ويب داخل السيرفر', en: 'View live screenshot of server WhatsApp Web session', hi: 'सर्वर व्हाट्सएप वेब स्क्रीन का लाइव स्क्रीनशॉट देखें');
  String get verifyActiveWhatsAppNumbers => _t(ar: 'فحص أرقام الواتساب النشطة', en: 'Verify Active WhatsApp Numbers', hi: 'सक्रिय व्हाट्सएप नंबर सत्यापित करें');
  String get verifyingNumbers => _t(ar: 'جارٍ فحص أرقام الواتساب للعملاء...', en: 'Verifying customer WhatsApp numbers...', hi: 'ग्राहक व्हाट्सएप नंबर सत्यापित कर रहे हैं...');
  String get activeWhatsAppOnlyFilter => _t(ar: 'أرقام واتساب نشطة فقط', en: 'Active WhatsApp Only', hi: 'केवल सक्रिय व्हाट्सएप');
  String get activeWhatsAppBadge => _t(ar: 'واتساب نشط', en: 'WhatsApp Active', hi: 'व्हाट्सएप सक्रिय');
  String get unregisteredWhatsAppBadge => _t(ar: 'غير مسجل بالواتساب', en: 'No WhatsApp', hi: 'व्हाट्सएप नहीं है');
  String get mediaMessageTab => _t(ar: 'إرفاق بوستر العرض', en: 'Attach Offer Poster', hi: 'ऑफ़र पोस्टर संलग्न करें');
  String get textMessageTab => _t(ar: 'رسالة نصية', en: 'Text Message', hi: 'टेक्स्ट संदेश');
  String get pollMessageTab => _t(ar: 'استطلاع رأي تفاعلي', en: 'Interactive Poll', hi: 'इंटरएक्टिव पोल');
  String get mediaUrlHint => _t(ar: 'رابط صورة أو بوستر العرض (URL)', en: 'Poster/Image URL', hi: 'छवि यूआरएल');
  String get pollQuestionLabel => _t(ar: 'سؤال استطلاع الرأي', en: 'Poll Question', hi: 'पोल प्रश्न');
  String get pollOptionLabel => _t(ar: 'خيار الإجابة', en: 'Option', hi: 'विकल्प');
  String get addPollOptionBtn => _t(ar: 'إضافة خيار', en: 'Add Option', hi: 'विकल्प जोड़ें');
  String get typingSimulatorLabel => _t(ar: 'محاكاة الكتابة الحقيقية (Typing Simulator)', en: 'Typing Simulator', hi: 'टाइपिंग सिम्युलेटर');
  String get typingSimulatorDesc => _t(ar: 'تشغيل إشارة "يكتب الآن..." قبل الإرسال لمحاكاة السلوك البشري الطبيعي وحماية الرقم من الحظر.', en: 'Display "Typing..." indicator before sending to mimic natural human messaging and protect number.', hi: 'मानव व्यवहार की नकल करने के लिए टाइपिंग दिखाएं।');
  String get aiAutoReplyLabel => _t(ar: 'المجيب الآلي الذكي (AI Auto-Reply Bot)', en: 'AI Auto-Reply Bot', hi: 'एआई ऑटो-रिप्लाई बॉट');
  String get aiAutoReplyDesc => _t(ar: 'الرد الفوري والذكي على ردود واستفسارات العملاء على الواتساب بذكاء ${AiModels.helperServicesLabel}.', en: 'Instant intelligent replies to incoming customer queries using ${AiModels.helperServicesLabel}.', hi: '${AiModels.helperServicesLabel} के साथ स्वचालित उत्तर।');
  String get qrPairingTitle => _t(ar: 'ربط الواتساب بالهاتف (QR Code)', en: 'Link WhatsApp via QR Code', hi: 'व्हाट्सएप क्यूआर लिंक');
  String get qrPairingSubtitle => _t(ar: 'امسح رمز الاستجابة السريعة بكاميرا الواتساب لربط رقم الهاتف فوراً بالسيرفر', en: 'Scan QR code with your WhatsApp camera to link your phone number to the server', hi: 'अपने फोन को जोड़ने के लिए क्यूआर कोड स्कैन करें');
  String get scanQrTab => _t(ar: 'مسح كود QR', en: 'Scan QR Code', hi: 'क्यूआर स्कैन');
  String get pairingCodeTab => _t(ar: 'كود الاقتران بالرقم', en: 'Pairing Code', hi: 'पेयरिंग कोड');
  String get enterPhoneToGetCode => _t(ar: 'أدخل رقم الهاتف لطلب كود الاقتران المكون من 8 خانات:', en: 'Enter phone number to generate 8-character pairing code:', hi: 'पेयरिंग कोड प्राप्त करने के लिए फोन नंबर दर्ज करें:');
  String get requestPairingCodeBtn => _t(ar: 'طلب كود الاقتران', en: 'Request Pairing Code', hi: 'कोड का अनुरोध करें');
  String get enterPairingCodeInWhatsApp => _t(ar: 'افتح واتساب > الأجهزة المرتبطة > ربط برقم الهاتف وأدخل الكود التالي:', en: 'Open WhatsApp > Linked Devices > Link with phone number and enter this code:', hi: 'व्हाट्सएप में यह कोड दर्ज करें:');
  String get unlinkAndChangeNumber => _t(ar: 'فك الارتباط وتغيير الرقم', en: 'Unlink & Change Number', hi: 'नंबर बदलें और अनलिंक करें');
  String get unlinkConfirmTitle => _t(ar: 'تأكيد فك الارتباط من هذا الرقم', en: 'Confirm Unlinking Current Phone', hi: 'अनलिंक की पुष्टि करें');
  String get unlinkConfirmDesc => _t(ar: 'سيتم تسجيل الخروج من جلسة الواتساب الحالية على السيرفر لتتمكن من ربط رقم هاتف جديد. هل ترغب بالاستمرار؟', en: 'This will log out the active WhatsApp session on the server to allow linking a new number. Continue?', hi: 'यह वर्तमान सत्र को लॉग आउट करेगा। क्या आप जारी रखना चाहते हैं?');
  String get pairingSuccessTitle => _t(ar: 'تم ربط رقم الهاتف بنجاح!', en: 'WhatsApp Linked Successfully!', hi: 'व्हाट्सएप सफलतापूर्वक लिंक हो गया!');
  String get restartSessionBtn => _t(ar: 'إعادة تشغيل الجلسة', en: 'Restart Session', hi: 'सत्र पुनरारंभ करें');
  String get linkNewWhatsAppNumber => _t(ar: 'ربط رقم واتساب جديد', en: 'Link New WhatsApp Number', hi: 'नया नंबर लिंक करें');
  String get linkViaQrOrCode => _t(ar: 'مسح كود QR أو كود الاقتران', en: 'Scan QR or Pairing Code', hi: 'क्यूआर या कोड स्कैन करें');
  String get sessionStatusStarting => _t(ar: 'جارٍ بدء تشغيل محرك الواتساب بالسيرفر...', en: 'Starting WhatsApp engine on server...', hi: 'सर्वर पर व्हाट्सएप शुरू हो रहा है...');
  String get sessionStatusScanQr => _t(ar: 'بانتظار مسح رمز الـ QR من هاتفك...', en: 'Waiting for QR scan from your phone...', hi: 'क्यूआर स्कैन की प्रतीक्षा है...');
  String get sessionStatusWorking => _t(ar: 'الجلسة متصلة وتعمل بنجاح', en: 'Session connected & active', hi: 'सत्र सक्रिय है');
  String get sessionStatusFailed => _t(ar: 'تعطلت الجلسة، يرجى إعادة التشغيل', en: 'Session failed, please restart', hi: 'सत्र विफल रहा, पुनः प्रयास करें');

  // ---------------------------------------------------------------------------
  // 26. Branch Invoices Distribution & Analytics (بيان إحصائي لتوزيع فواتير الفروع)
  // ---------------------------------------------------------------------------
  String get branchInvoicesChartTitle => _t(
    ar: 'توزيع فواتير الفروع',
    en: 'Branch Invoices Distribution',
    hi: 'शाखा चालान वितरण',
  );
  String get branchInvoicesChartSubtitle => _t(
    ar: 'رسم بياني يوضح عدد الفواتير ومبيعات العرض لكل فرع حسب الفترة المحددة',
    en: 'Graphical distribution of invoice counts and sales per branch for the selected period',
    hi: 'चयनित अवधि के लिए प्रति शाखा चालान संख्या और बिक्री का ग्राफिकल वितरण',
  );
  String get invoicesCountMetric => _t(ar: 'عدد الفواتير', en: 'Invoices Count', hi: 'चालान संख्या');
  String get promoSalesMetric => _t(ar: 'مبيعات العرض', en: 'Promo Sales', hi: 'प्रचार बिक्री');
  String get branchSharePercentage => _t(ar: 'نسبة الحصة', en: 'Share %', hi: 'हिस्सा %');
  String get filterByThisBranchTooltip => _t(
    ar: 'اضغط لحصر الفواتير على هذا الفرع فقط',
    en: 'Click to filter invoices strictly for this branch',
    hi: 'केवल इस शाखा के लिए चालान फ़िल्टर करने के लिए क्लिक करें',
  );
  String get showAllBranchesBtn => _t(ar: 'كافة الفروع', en: 'All Branches', hi: 'सभी शाखाएं');
  String get noInvoicesForSelectedPeriod => _t(
    ar: 'لا توجد فواتير مسجلة في الفروع للفترة الزمنية المحددة',
    en: 'No invoices recorded across branches for the selected time period',
    hi: 'चयनित समय अवधि के लिए शाखाओं में कोई चालान दर्ज नहीं है',
  );
  String get activeBranchIndicator => _t(ar: 'الفرع المحدد حالياً', en: 'Currently Selected Branch', hi: 'वर्तमान में चयनित शाखा');

  // ---------------------------------------------------------------------------
  // 27. WhatsApp webhook control (لوحة تحكم وبّهوك واتساب)
  // ---------------------------------------------------------------------------
  String get webhookInboxTab => _t(ar: 'وارد الويب هوك', en: 'Webhook Inbox', hi: 'वेबहुक इनबॉक्स');
  String get webhookStaffOnly => _t(
    ar: 'إدارة وبّهوك واتساب متاحة للمشرف الأعلى ومدير الشركة فقط.',
    en: 'WhatsApp webhook controls are available to the super admin and company admin only.',
    hi: 'व्हाट्सएप वेबहुक नियंत्रण केवल सुपर एडमिन और कंपनी एडमिन के लिए है।',
  );
  String get webhookTabControl => _t(ar: 'التحكم', en: 'Control', hi: 'नियंत्रण');
  String get webhookTabInbox => _t(ar: 'الفواتير الواردة', en: 'Incoming invoices', hi: 'आने वाले चालान');
  String get webhookTabReplies => _t(ar: 'الردود', en: 'Replies', hi: 'उत्तर');
  String get webhookTabNumbers => _t(ar: 'الأرقام المسموحة', en: 'Allowed numbers', hi: 'अनुमत नंबर');
  String get webhookTabInvites => _t(ar: 'روابط الدعوة', en: 'Invite links', hi: 'आमंत्रण लिंक');
  String get webhookEnabled => _t(ar: 'تشغيل استقبال الويب هوك', en: 'Webhook receiving', hi: 'वेबहुक प्राप्त करना');
  String get webhookEnabledHint => _t(
    ar: 'عند الإيقاف يُؤكد الخادم الاستلام ويتجاهل الرسائل دون منح هدايا.',
    en: 'When off, the server acknowledges the call and ignores messages without awarding gifts.',
    hi: 'बंद होने पर सर्वर कॉल स्वीकार करता है और संदेशों को अनदेखा करता है।',
  );
  String get webhookAutoReplies => _t(ar: 'الردود التلقائية', en: 'Auto replies', hi: 'स्वचालित उत्तर');
  String get webhookAutoRepliesHint => _t(
    ar: 'إرسال رد واتساب بعد التحقق أو الرفض أو التسجيل.',
    en: 'Send a WhatsApp reply after verification, rejection, or registration.',
    hi: 'सत्यापन, अस्वीकृति या पंजीकरण के बाद व्हाट्सएप उत्तर भेजें।',
  );
  String get webhookAllowListOnly => _t(ar: 'القائمة المسموحة فقط', en: 'Allow-list only', hi: 'केवल अनुमति सूची');
  String get webhookAllowListOnlyHint => _t(
    ar: 'الأرقام غير المسجلة تُرفض برسالة «غير مسموح» بدل المراجعة.',
    en: 'Unregistered numbers are rejected with the not-allowed reply instead of pending review.',
    hi: 'अपंजीकृत नंबर समीक्षा के बजाय अस्वीकृत उत्तर पाते हैं।',
  );
  String get webhookHealth => _t(ar: 'حالة الويب هوك', en: 'Webhook health', hi: 'वेबहुक स्थिति');
  String get webhookNoEventsYet => _t(ar: 'لم يصل أي حدث بعد.', en: 'No events yet.', hi: 'अभी कोई इवेंट नहीं।');
  String webhookLastEvent(String name, String time) => _t(
    ar: 'آخر حدث: $name · $time',
    en: 'Last event: $name · $time',
    hi: 'अंतिम इवेंट: $name · $time',
  );
  String get webhookSessionUnknown => _t(ar: 'حالة الجلسة غير معروفة', en: 'Session status unknown', hi: 'सत्र स्थिति अज्ञात');
  String get webhookAckCounts => _t(ar: 'حالات التسليم', en: 'Delivery statuses', hi: 'डिलीवरी स्थिति');
  String get webhookBusinessNumber => _t(ar: 'رقم واتساب المسجّل', en: 'Registered WhatsApp number', hi: 'पंजीकृत व्हाट्सएप नंबर');
  String get webhookBusinessNumberHint => _t(
    ar: 'الرقم الظاهر للعملاء في رابط الدعوة. رقم الجلسة الحي يظهر في الشارة أعلاه.',
    en: 'The number customers see on the invite link. The live session number is the chip above.',
    hi: 'आमंत्रण लिंक पर ग्राहकों को दिखने वाला नंबर। लाइव सत्र नंबर ऊपर चिप में है।',
  );
  String get webhookDisplayName => _t(ar: 'اسم العرض', en: 'Display name', hi: 'प्रदर्शित नाम');
  String get webhookSearchPhone => _t(ar: 'بحث برقم الهاتف', en: 'Search by phone', hi: 'फ़ोन से खोजें');
  String get webhookInboxEmpty => _t(ar: 'لا توجد رسائل مطابقة.', en: 'No matching messages.', hi: 'कोई मेल खाता संदेश नहीं।');
  String get webhookDetailTitle => _t(ar: 'تفاصيل الرسالة', en: 'Message detail', hi: 'संदेश विवरण');
  String get webhookPhone => _t(ar: 'الهاتف', en: 'Phone', hi: 'फ़ोन');
  String get webhookReceipt => _t(ar: 'رقم الفاتورة', en: 'Receipt number', hi: 'रसीद संख्या');
  String get webhookPrize => _t(ar: 'الجائزة', en: 'Prize', hi: 'पुरस्कार');
  String get webhookPrizeOptional => _t(ar: 'الجائزة (اختياري)', en: 'Prize (optional)', hi: 'पुरस्कार (वैकल्पिक)');
  String get webhookCampaign => _t(ar: 'الحملة', en: 'Campaign', hi: 'अभियान');
  String get webhookAnalysis => _t(ar: 'نتيجة التحليل', en: 'Analysis result', hi: 'विश्लेषण परिणाम');
  String get webhookVerdict => _t(ar: 'الحكم', en: 'Verdict', hi: 'निर्णय');
  String get webhookConfidence => _t(ar: 'درجة الثقة', en: 'Confidence', hi: 'विश्वास');
  String get webhookReply => _t(ar: 'الرد التلقائي', en: 'Auto reply', hi: 'स्वचालित उत्तर');
  String get webhookNoReply => _t(ar: 'لم يُنشأ رد.', en: 'No reply was generated.', hi: 'कोई उत्तर नहीं बना।');
  String get webhookTemplateHint => _t(
    ar: 'المتغيرات: {name} {prize} {receipt} {campaign}',
    en: 'Placeholders: {name} {prize} {receipt} {campaign}',
    hi: 'प्लेसहोल्डर: {name} {prize} {receipt} {campaign}',
  );
  String webhookTemplateLabel(String key) {
    switch (key) {
      case 'verified':
        return _t(ar: 'تم التحقق ومنح الجائزة', en: 'Verified with prize', hi: 'पुरस्कार के साथ सत्यापित');
      case 'pendingReview':
        return _t(ar: 'قيد المراجعة', en: 'Pending review', hi: 'समीक्षा लंबित');
      case 'rejected':
        return _t(ar: 'مرفوضة', en: 'Rejected', hi: 'अस्वीकृत');
      case 'dateOutside':
        return _t(ar: 'تاريخ برّه الحملة', en: 'Date outside the campaign', hi: 'अभियान से बाहर की तारीख');
      case 'duplicate':
        return _t(ar: 'فاتورة مكررة', en: 'Duplicate receipt', hi: 'डुप्लिकेट रसीद');
      case 'notAllowed':
        return _t(ar: 'رقم غير مسموح', en: 'Number not allowed', hi: 'नंबर अनुमत नहीं');
      case 'registered':
        return _t(ar: 'تم التسجيل بكود الدعوة', en: 'Registered with invite code', hi: 'आमंत्रण कोड से पंजीकृत');
      default:
        return key;
    }
  }

  String webhookStatusLabel(String key) {
    switch (key) {
      case 'all':
        return all;
      case 'verified':
        return _t(ar: 'تم التحقق', en: 'Verified', hi: 'सत्यापित');
      case 'pending_review':
        return _t(ar: 'قيد المراجعة', en: 'Pending review', hi: 'समीक्षा लंबित');
      case 'rejected':
        return _t(ar: 'مرفوضة', en: 'Rejected', hi: 'अस्वीकृत');
      case 'verified_without_prize':
        return _t(ar: 'تحققت بدون جائزة', en: 'Verified without prize', hi: 'पुरस्कार के बिना सत्यापित');
      case 'not_allowed':
        return _t(ar: 'غير مسموح', en: 'Not allowed', hi: 'अनुमत नहीं');
      case 'registered':
        return _t(ar: 'تم التسجيل', en: 'Registered', hi: 'पंजीकृत');
      case 'stored':
        return _t(ar: 'نص محفوظ', en: 'Stored text', hi: 'सहेजा पाठ');
      case 'ignored':
        return _t(ar: 'تم التجاهل', en: 'Ignored', hi: 'अनदेखा');
      case 'error':
        return _t(ar: 'خطأ', en: 'Error', hi: 'त्रुटि');
      default:
        return key;
    }
  }

  String get webhookCustomerName => _t(ar: 'اسم العميل', en: 'Customer name', hi: 'ग्राहक का नाम');
  String get webhookNumberActive => _t(ar: 'نشط', en: 'Active', hi: 'सक्रिय');
  String get webhookNumberInactive => _t(ar: 'موقوف', en: 'Inactive', hi: 'निष्क्रिय');
  String get webhookNoNumbers => _t(ar: 'لا توجد أرقام مسجّلة.', en: 'No registered numbers.', hi: 'कोई पंजीकृत नंबर नहीं।');
  String get webhookNoCampaigns => _t(ar: 'لا توجد حملات ظاهرة في هذا النطاق.', en: 'No campaigns are visible in this scope.', hi: 'इस दायरे में कोई अभियान नहीं है।');
  String get webhookInviteHelp => _t(
    ar: 'رابط wa.me يفتح محادثة مع رقم النشاط ورسالة تحتوي كود الانضمام. إذا كان التسجيل الذاتي مفعلاً، يُسجَّل الرقم تلقائياً على الحملة.',
    en: 'The wa.me link opens a chat with the business number and a prefilled join code. When self-registration is on, that number is linked to the campaign.',
    hi: 'wa.me लिंक व्यवसाय नंबर पर जुड़ने का कोड भरकर चैट खोलता है। स्वयं-पंजीकरण चालू होने पर नंबर अभियान से जुड़ जाता है।',
  );
  String get webhookSelfRegistration => _t(ar: 'تسجيل ذاتي لهذه الحملة', en: 'Self-registration for this campaign', hi: 'इस अभियान के लिए स्वयं-पंजीकरण');
  String get webhookSelfRegistrationHint => _t(
    ar: 'رسالة تحتوي كوداً صالحاً من رقم غير مسجل تُنشئ ربطاً تلقائياً.',
    en: 'A message with a valid code from an unknown number creates the sender link.',
    hi: 'अज्ञात नंबर से मान्य कोड वाला संदेश लिंक बनाता है।',
  );
  String get webhookJoinCode => _t(ar: 'كود الانضمام', en: 'Join code', hi: 'जुड़ने का कोड');
  String get webhookGenerateCode => _t(ar: 'توليد كود', en: 'Generate code', hi: 'कोड बनाएँ');
  String get webhookInviteNeedsNumber => _t(
    ar: 'احفظ رقم النشاط وكود الانضمام ليظهر الرابط ورمز QR.',
    en: 'Save the business number and a join code to show the link and QR code.',
    hi: 'लिंक और क्यूआर दिखाने के लिए व्यवसाय नंबर और जुड़ने का कोड सहेजें।',
  );
  String get webhookShareLink => _t(ar: 'فتح الرابط', en: 'Open link', hi: 'लिंक खोलें');

  // ---------------------------------------------------------------------------
  // TAG-113: rep campaign guide and gift balance dialogs. The Arabic text is
  // exactly the text the dialogs showed before (Maestro and Patrol look for it).
  // ---------------------------------------------------------------------------
  /// TAG-134: Arabic count forms. 1 and 2 have their own words; 0 and 3-10
  /// take the plural; 11+ take the singular noun after the number.
  /// [one]/[two] are full phrases, [few]/[many] are nouns after the number.
  static String arabicCount(
    int n, {
    required String one,
    required String two,
    required String few,
    required String many,
  }) {
    if (n == 1) return one;
    if (n == 2) return two;
    if (n == 0 || (n >= 3 && n <= 10)) return '$n $few';
    return '$n $many';
  }

  String repGuideOffersCount(int n) => _t(
    ar: arabicCount(n, one: 'عرض واحد', two: 'عرضين', few: 'عروض', many: 'عرض'),
    en: n == 1 ? '1 offer' : '$n offers',
    hi: '$n ऑफ़र',
  );
  String repOffersAvailable(int n) => _t(
    ar: arabicCount(n, one: 'عرض واحد متاح', two: 'عرضين متاحين', few: 'عروض متاحة', many: 'عرض متاح'),
    en: n == 1 ? '1 offer available' : '$n offers available',
    hi: '$n ऑफ़र उपलब्ध',
  );
  // TAG-186: chances cancelled for lack of branch gift stock.
  static String _arabicChances(int n) => arabicCount(
    n,
    one: 'فرصة واحدة',
    two: 'فرصتين',
    few: 'فرص',
    many: 'فرصة',
  );
  String repChancesCancelledTitle(int cancelled) => _t(
    ar: 'اتلغت ${_arabicChances(cancelled)} لعدم وجود رصيد هدايا',
    en: cancelled == 1
        ? '1 chance cancelled: no gift stock'
        : '$cancelled chances cancelled: no gift stock',
    hi: 'उपहार स्टॉक न होने से $cancelled मौके रद्द हुए',
  );
  String repChancesCancelledBody({
    required int earned,
    required int granted,
  }) => _t(
    ar:
        'الفاتورة تستحق ${_arabicChances(earned)}، ورصيد الفرع يكفي '
        '${_arabicChances(granted)} بس.',
    en:
        'The receipt earned $earned ${earned == 1 ? 'chance' : 'chances'}, '
        'but the branch only has stock for $granted.',
    hi: 'बिल पर $earned मौके मिले, पर शाखा में केवल $granted के लिए स्टॉक है।',
  );
  /// TAG-190: a dropped connection during a spin. The next press returns the
  /// gift the server may already have recorded.
  String get wheelSpinConnectionLost => _t(
    ar: 'النت فصل وقت اللفة. لف العجلة تاني، ومش هتضيع عليك هدية.',
    en: 'The connection dropped during the spin. Spin again, no gift is lost.',
    hi: 'स्पिन के दौरान कनेक्शन टूट गया। फिर से घुमाएँ, कोई उपहार नहीं खोएगा।',
  );
  /// TAG-175: the campaign could not be read, so no gift can be given yet.
  /// TAG-217: the spin still waits for the server.
  String get wheelSlowConnection => _t(
    ar: 'النت بطيء. استنى ثواني وما تقفلش الصفحة.',
    en: 'The connection is slow. Wait a moment and keep this page open.',
    hi: 'कनेक्शन धीमा है। कुछ क्षण रुकें और यह पेज खुला रखें।',
  );

  String get wheelCampaignNotLoaded => _t(
    ar: 'بيانات الحملة ما اتحمّلتش. اتأكد من النت وجرّب تاني.',
    en: 'The campaign did not load. Check the connection and try again.',
    hi: 'अभियान लोड नहीं हुआ। कनेक्शन जाँचें और फिर कोशिश करें।',
  );
  String get wheelTryAgain => _t(ar: 'حاول تاني', en: 'Try again', hi: 'फिर कोशिश करें');
  String get wheelSpinAgain => _t(ar: 'لف تاني', en: 'Spin again', hi: 'फिर घुमाएँ');
  /// TAG-211: leaving a game before its chances are played.
  String leaveChancesTitle(int chances) => _t(
    ar: 'لسه ليك ${_arabicChances(chances)}',
    en: chances == 1 ? 'You still have 1 chance' : 'You still have $chances chances',
    hi: 'आपके पास अभी $chances मौके बाकी हैं',
  );
  String get leaveChancesBody => _t(
    ar: 'لو خرجت دلوقتي العميل مش هياخد باقي هداياه. تقدر تكمّل بعدين لو رفعت نفس الفاتورة من نفس الجهاز.',
    en: 'If you leave now, the customer misses the rest of their gifts. You can continue later by uploading the same receipt from this device.',
    hi: 'अभी बाहर निकलने पर ग्राहक को बाकी उपहार नहीं मिलेंगे। बाद में इसी डिवाइस से वही बिल अपलोड करके जारी रख सकते हैं।',
  );
  String get leaveChancesStay => _t(ar: 'كمّل اللعب', en: 'Keep playing', hi: 'खेलना जारी रखें');
  String get leaveChancesLeave => _t(ar: 'اخرج', en: 'Leave', hi: 'बाहर निकलें');
  String get leaveChancesButton => _t(
    ar: 'خروج من غير لعب الفرصة الباقية',
    en: 'Leave without playing the remaining chance',
    hi: 'बाकी मौका खेले बिना बाहर निकलें',
  );
  String get repChancesCancelledOk => _t(ar: 'تمام', en: 'OK', hi: 'ठीक है');

  /// The out-of-stock line with the branch name. Many branch names already
  /// start with «فرع», so the word is added only when it is missing.
  String repBranchNoStock(String branch) => _t(
    ar: '${_arabicBranch(branch)} مفيهوش رصيد هدايا وبرجاء إدخال رصيد.',
    en: '${_branchOr(branch, 'This branch')} has no gift stock. Please add stock.',
    hi: '${_branchOr(branch, 'इस शाखा')} में उपहार स्टॉक नहीं है। कृपया स्टॉक जोड़ें।',
  );

  /// TAG-240: the app got no device-check token.
  String get repDeviceCheckTitle => _t(
    ar: 'تعذّر التحقق من الجهاز',
    en: 'Device check failed',
    hi: 'डिवाइस की जाँच नहीं हो सकी',
  );

  /// TAG-374: on the iPhone a refused check may last until the app is opened
  /// again, so its text says that before the supervisor.
  String get repDeviceCheckRetry => defaultTargetPlatform == TargetPlatform.iOS
      ? _t(
          ar: 'الفاتورة لسه على الشاشة. تأكد من النت ودوس "حاول مرة أخرى". لو اتكررت، اقفل الأبلكيشن خالص وافتحه وصوّر الفاتورة تاني. ولو لسه، كلّم المشرف.',
          en: 'The receipt is still on the screen. Check your connection and tap "Try again". If it repeats, close the app fully, open it and photograph the receipt again. If it still fails, contact your supervisor.',
          hi: 'रसीद अभी स्क्रीन पर है। इंटरनेट जाँचें और "Try again" दबाएँ। फिर भी न हो तो ऐप पूरी तरह बंद करके खोलें और रसीद की फोटो फिर लें। तब भी न हो तो सुपरवाइज़र से बात करें।',
        )
      : _t(
          ar: 'الفاتورة لسه على الشاشة. تأكد من النت ودوس "حاول مرة أخرى"، ولو اتكررت كلّم المشرف.',
          en: 'The receipt is still on the screen. Check your connection and tap "Try again". If it repeats, contact your supervisor.',
          hi: 'रसीद अभी स्क्रीन पर है। इंटरनेट जाँचें और "Try again" दबाएँ। फिर भी न हो तो सुपरवाइज़र से बात करें।',
        );

  /// TAG-374: under a lost connection, next to the button that keeps it.
  String get repKeepHint => _t(
    ar: 'أو دوس "احفظها" والفاتورة تتحفظ على الموبايل، وتتبعت لما النت يشتغل والأبلكيشن مفتوح.',
    en: 'Or tap "Keep": the receipt stays on the phone and is sent when the internet works and the app is open.',
    hi: 'या "Keep" दबाएँ: रसीद फ़ोन में रहेगी और इंटरनेट चलने पर ऐप खुला होने पर भेजी जाएगी।',
  );

  String get repBranchNoStockTitle => _t(
    ar: 'الفرع مفيهوش رصيد هدايا',
    en: 'This branch has no gift stock',
    hi: 'इस शाखा में उपहार स्टॉक नहीं है',
  );

  /// TAG-191: the branch still holds gifts, but not the ones this receipt's
  /// offer gives.
  String repOfferNoStock(String branch) => _t(
    ar: 'هدايا العرض ده خلصت في ${_arabicBranch(branch)}. برجاء إدخال رصيد ليها.',
    en: 'The gifts of this offer ran out in ${_branchOr(branch, 'this branch')}. Please add stock for them.',
    hi: '${_branchOr(branch, 'इस शाखा')} में इस ऑफ़र के उपहार ख़त्म हो गए हैं। कृपया उनका स्टॉक जोड़ें।',
  );
  String get repOfferNoStockTitle => _t(
    ar: 'هدايا العرض ده خلصت',
    en: 'The gifts of this offer ran out',
    hi: 'इस ऑफ़र के उपहार ख़त्म हो गए',
  );
  String get repReceiptAcceptedNoGift => _t(
    ar: 'الفاتورة سليمة ومطابقة لشروط العرض.',
    en: 'The receipt is valid and meets the offer.',
    hi: 'बिल सही है और ऑफ़र की शर्तें पूरी करता है।',
  );

  static String _branchOr(String branch, String fallback) =>
      branch.trim().isEmpty ? fallback : branch.trim();
  static String _arabicBranch(String branch) {
    final name = branch.trim();
    if (name.isEmpty) return 'الفرع';
    return RegExp(r'^(ال)?فرع(\s|$)').hasMatch(name) ? name : 'فرع $name';
  }
  String get repCampaignPickerLabel => _t(
    ar: 'الحملة أو العرض للفاتورة',
    en: 'Offer / campaign for the receipt',
    hi: 'बिल के लिए ऑफ़र / अभियान',
  );
  String get repMinShort => _t(ar: 'حد أدنى', en: 'Min', hi: 'न्यूनतम');
  String get repPhoneWhatsappHelper => _t(
    ar: 'اكتب الرقم علشان العميل يوصله تهنئة الهدية على الواتساب',
    en: 'Add the number to send the gift message on WhatsApp',
    hi: 'ग्राहक को WhatsApp पर उपहार संदेश भेजने के लिए नंबर लिखें',
  );
  String get repBriefAction => _t(ar: 'الدليل', en: 'Brief', hi: 'गाइड');
  String get repBriefTooltip => _t(
    ar: 'فكرة وشروط العرض + دليل وقواعد الحملة',
    en: 'Offer brief, terms & campaign guide',
    hi: 'ऑफ़र का सार, शर्तें और अभियान गाइड',
  );
  String get repStockAction => _t(ar: 'الرصيد', en: 'Stock', hi: 'स्टॉक');
  String get repInvoicesAction => _t(ar: 'الفواتير', en: 'Receipts', hi: 'रसीदें');
  String get repGuideTitle => _t(ar: 'دليل وقواعد الحملة', en: 'Campaign Guide', hi: 'अभियान गाइड');
  String get repGuideSubtitle => _t(
    ar: 'مرجع سريع للمندوب والمبيعات',
    en: 'Rep quick reference',
    hi: 'प्रतिनिधि के लिए त्वरित संदर्भ',
  );
  String get repGuidePrizesBtn => _t(ar: 'الهدايا', en: 'Prizes', hi: 'उपहार');
  String get repGuideInvoicesBtn => _t(ar: 'الفواتير', en: 'Receipts', hi: 'रसीदें');
  String get repGuideActiveLabel => _t(ar: 'نشط ومعتمد', en: 'Active', hi: 'सक्रिय');
  String get repGuideInactiveLabel => _t(ar: 'غير نشط', en: 'Inactive', hi: 'निष्क्रिय');
  String get repGuideMinimumSpend => _t(ar: 'الحد الأدنى', en: 'Minimum spend', hi: 'न्यूनतम खर्च');
  String get repGuideFrom => _t(ar: 'من', en: 'From', hi: 'से');
  String get repGuideToInclusive => _t(
    ar: 'إلى (آخر يوم شامل)',
    en: 'To (inclusive)',
    hi: 'तक (अंतिम दिन सहित)',
  );
  String get repGuideParticipatingOrgs => _t(
    ar: 'الجهات والفروع المشاركة',
    en: 'Participating organizations & branches',
    hi: 'भाग लेने वाले संगठन और शाखाएँ',
  );
  String get repGuideParticipatingBranches => _t(
    ar: 'الفروع المشاركة',
    en: 'Participating branches',
    hi: 'भाग लेने वाली शाखाएँ',
  );
  String get repGuideAllBranches => _t(ar: 'كل الفروع', en: 'All branches', hi: 'सभी शाखाएँ');
  String repGuideBranchCount(int n) => _t(
    ar: arabicCount(n, one: 'فرع واحد', two: 'فرعين', few: 'فروع', many: 'فرع'),
    en: n == 1 ? '1 branch' : '$n branches',
    hi: n == 1 ? '1 शाखा' : '$n शाखाएँ',
  );
  /// TAG-134: no brackets around an empty product (quantity rules since
  /// TAG-102 list their items in selectedBarcodes/selectedProductNames and
  /// leave triggerProduct empty).
  String repGuideBuyQuantity(int n, String product) {
    final p = product.trim();
    if (p.isEmpty) {
      return _t(
        ar: '$n قطعة من منتجات العرض',
        en: '$n pcs of the offer products',
        hi: 'ऑफ़र उत्पादों में से $n',
      );
    }
    return _t(ar: '$n من [$p]', en: '$n of [$p]', hi: '[$p] में से $n');
  }
  /// TAG-131: listed products when the rule has no trigger text.
  String repGuideListedItems(int n) => _t(
    ar: '${arabicCount(n, one: 'صنف واحد', two: 'صنفين', few: 'أصناف', many: 'صنف')} من الكتالوج',
    en: n == 1 ? '1 catalog item' : '$n catalog items',
    hi: 'कैटलॉग के $n आइटम',
  );
  /// Same fallback text as [repGuideBuyQuantity] (TAG-134).
  String get repGuideCampaignProducts => _t(
    ar: 'منتجات العرض',
    en: 'the offer products',
    hi: 'ऑफ़र उत्पाद',
  );
  String repGuideBuyQuantityOf(int n, String products) => _t(
    ar: '$n من ($products)',
    en: '$n of ($products)',
    hi: '($products) में से $n',
  );
  String repGuideSpendFrom(String amount, String currency, String products) => _t(
    ar: 'بقيمة $amount $currency أو أكثر من ($products)',
    en: '$amount $currency or more of ($products)',
    hi: '($products) में से $amount $currency या अधिक',
  );
  /// TAG-131: a spend rule with a ceiling (e.g. 95 to 139) — never «or more».
  String repGuideSpendRange(String min, String max, String currency, String products) => _t(
    ar: 'بقيمة من $min إلى $max $currency من ($products)',
    en: '$min to $max $currency of ($products)',
    hi: '($products) में से $min से $max $currency तक',
  );
  /// TAG-131: combo products bought together.
  String repGuideTogether(String products) => _t(
    ar: '$products معاً',
    en: '$products together',
    hi: '$products एक साथ',
  );
  String get repGuideAnd => _t(ar: ' و ', en: ' and ', hi: ' और ');
  String get repGuideNoReward => _t(
    ar: 'بدون مكافأة محددة',
    en: 'No reward set',
    hi: 'कोई इनाम तय नहीं',
  );
  String repGuideBranchesCondition(String branches) => _t(
    ar: 'الفروع والمنافذ: $branches',
    en: 'Branches & outlets: $branches',
    hi: 'शाखाएँ और आउटलेट: $branches',
  );
  String get repGuideReceiptAuditCondition => _t(
    ar: 'فحص الفواتير: يتم التدقيق آلياً بواسطة الذكاء الاصطناعي مع منع التكرار.',
    en: 'Receipt check: every receipt is checked automatically by AI, and duplicates are blocked.',
    hi: 'रसीद जाँच: हर रसीद की एआई से स्वचालित जाँच होती है और डुप्लिकेट रोके जाते हैं।',
  );
  String repGuideMinInvoiceCondition(int amount, String currency) => _t(
    ar: 'الحد الأدنى لقيمة الفاتورة: $amount $currency',
    en: 'Minimum receipt value: $amount $currency',
    hi: 'न्यूनतम रसीद राशि: $amount $currency',
  );

  String get repBalanceBackToToday => _t(
    ar: 'الرجوع لليوم الحالي',
    en: 'Back to today',
    hi: 'आज पर वापस जाएँ',
  );
  String repBalanceUpdating(String time) => _t(
    ar: 'أرقام الساعة $time، بتتحدّث…',
    en: 'Numbers from $time, updating…',
    hi: '$time के आंकड़े, अपडेट हो रहे हैं…',
  );
  String repBalanceUpdatedAt(String time) => _t(
    ar: 'آخر تحديث الساعة $time',
    en: 'Updated at $time',
    hi: '$time पर अपडेट किया गया',
  );
  String repBalanceNotUpdated(String time) => _t(
    ar: 'ما اتحدّثتش، دي أرقام الساعة $time',
    en: 'Not updated, these are the numbers from $time',
    hi: 'अपडेट नहीं हुआ, ये $time के आंकड़े हैं',
  );
  String get repBalanceLogFailed => _t(
    ar: 'مش قادرين نجيب سجل الصرف دلوقتي',
    en: 'Could not load the gifts given out',
    hi: 'वितरित उपहारों की सूची लोड नहीं हो सकी',
  );
  String repBalancePieces(int n) => _t(ar: '$n قطعة', en: '$n pcs', hi: '$n पीस');
  String repBalanceInvoices(int n) => _t(ar: '$n فاتورة', en: '$n invoices', hi: '$n बिल');
  String get repBalanceDisbursedToday => _t(ar: 'منصرف اليوم', en: 'Given out today', hi: 'आज वितरित');
  String get repBalanceDisbursedOnDay => _t(ar: 'منصرف في اليوم ده', en: 'Given out that day', hi: 'उस दिन वितरित');
  String get repBalanceDisbursedAllTime => _t(ar: 'المنصرف كله', en: 'Given out (all time)', hi: 'कुल वितरित');
  /// TAG-134: label above the per-gift disbursed count, matching the period shown.
  String repBalanceDisbursedLabel({required bool isToday, required bool isAllTime}) =>
      isAllTime ? repBalanceDisbursedAllTime : (isToday ? repBalanceDisbursedToday : repBalanceDisbursedOnDay);

  /// Long date for the rep's gift balance: «الإثنين، 7 ديسمبر 2026».
  String repBalanceLongDate(DateTime dt) {
    const arDays = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    const enDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const hiDays = ['सोमवार', 'मंगलवार', 'बुधवार', 'गुरुवार', 'शुक्रवार', 'शनिवार', 'रविवार'];
    const arMonths = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    const enMonths = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    const hiMonths = [
      'जनवरी', 'फ़रवरी', 'मार्च', 'अप्रैल', 'मई', 'जून',
      'जुलाई', 'अगस्त', 'सितंबर', 'अक्टूबर', 'नवंबर', 'दिसंबर',
    ];
    final d = (dt.weekday - 1) % 7;
    final m = (dt.month - 1) % 12;
    return _t(
      ar: '${arDays[d]}، ${dt.day} ${arMonths[m]} ${dt.year}',
      en: '${enDays[d]}, ${dt.day} ${enMonths[m]} ${dt.year}',
      hi: '${hiDays[d]}, ${dt.day} ${hiMonths[m]} ${dt.year}',
    );
  }

  /// TAG-250: the admin or portal code is downloaded on its own.
  String get pagePartSlowMsg => _t(
        ar: 'التحميل بياخد وقت أطول من المعتاد. سيب الصفحة مفتوحة لحد ما يخلص.',
        en: 'This is taking longer than usual. Keep the page open until it finishes.',
        hi: 'इसमें सामान्य से ज़्यादा समय लग रहा है। पूरा होने तक पेज खुला रखें।',
      );
  String get pagePartFailedMsg => _t(
        ar: 'الصفحة ما كملتش تحميل. راجع النت وحاول تاني.',
        en: 'The page did not finish loading. Check your connection and try again.',
        hi: 'पेज पूरा लोड नहीं हुआ। इंटरनेट जाँचें और फिर कोशिश करें।',
      );
  String get pagePartRetryBtn => _t(
        ar: 'حاول تاني',
        en: 'Try again',
        hi: 'फिर कोशिश करें',
      );

  // ---------------------------------------------------------------------------
  // TAG-299: the prize pages (wheel, scratch, choose gift, direct gift, winner).
  // The Arabic is the text these pages always had, on the web and in the app.
  // ---------------------------------------------------------------------------
  /// A fixed reward text the campaign editor writes, in the page's language.
  /// Everything else (gift names) stays as it is. For showing only: what is
  /// saved and matched is always the original text.
  String shownReward(String reward) {
    if (isAr) return reward;
    return reward.split(' + ').map((part) {
      final text = part.replaceFirstMapped(
        _rewardTotal,
        (m) => isHi ? ' (कुल ${m[1]} EGP)' : ' (total ${m[1]} EGP)',
      );
      final fixed = _fixedReward.firstMatch(text.trim());
      if (fixed == null) return text;
      final name = fixed[2] == 'هدية فورية معتمدة' ? gameInstantGift : repGuideWheelSpin;
      return '${fixed[1] ?? ''}$name${fixed[3] ?? ''}';
    }).join(' + ');
  }

  // «N × » and the total are added by the app itself, and so is the campaign's
  // name in the message after the claim.
  static final _rewardTotal = RegExp(r' \(إجمالي ([\d.]+) جنيه\)$');
  static final _fixedReward =
      RegExp(r'^((?:.*: )?(?:\d+ × )?)(لفة على عجلة الحظ|هدية فورية معتمدة)( \([^)]*\))?$');

  String gameChanceOf(int round, int total, int left) => _t(
        ar: 'الفرصة $round من إجمالي $total فرص (متبقي: $left)',
        en: 'Chance $round of $total ($left left)',
        hi: 'मौका $round / $total ($left बाकी)',
      );
  String get gameWorking => _t(ar: 'جاري المعالجة...', en: 'Working…', hi: 'प्रोसेस हो रहा है…');
  String get gameDone => _t(ar: 'تم بنجاح', en: 'Done', hi: 'हो गया');
  String get gameBack =>
      _t(ar: 'الرجوع للشاشة السابقة', en: 'Back to the previous page', hi: 'पिछले पेज पर वापस');

  String get wheelSubtitle => _t(
        ar: 'عجلة الحظ التفاعلية — السحب الفوري',
        en: 'Prize wheel: instant draw',
        hi: 'प्राइज़ व्हील: तुरंत ड्रॉ',
      );
  String get wheelQualified => _t(
        ar: 'مبروك! لقد تأهلت للسحب الفوري',
        en: 'Congratulations! You qualified for the instant draw',
        hi: 'बधाई हो! आप तुरंत ड्रॉ के लिए योग्य हैं',
      );
  String wheelUseChance(int round) => _t(
        ar: 'اسحب العجلة لاستخدام الفرصة رقم ($round)',
        en: 'Spin the wheel to use chance $round',
        hi: 'मौका $round इस्तेमाल करने के लिए व्हील घुमाएँ',
      );
  String get wheelPressHint => _t(
        ar: 'اضغط على زر "لف العجلة" لتدوير العجلة وربح هديتك فوراً',
        en: 'Press the spin button to win your gift right away',
        hi: 'अपना उपहार तुरंत जीतने के लिए घुमाने वाला बटन दबाएँ',
      );
  String get wheelSpinningHint => _t(
        ar: 'العجلة تدور الآن... ترقّب هديتك القيمة!',
        en: 'The wheel is spinning... your gift is coming!',
        hi: 'व्हील घूम रहा है... आपका उपहार आने वाला है!',
      );
  String get wheelPrizeReceived => _t(
        ar: 'تم استلام الجائزة بنجاح',
        en: 'The prize was received',
        hi: 'पुरस्कार मिल गया',
      );
  String get wheelTooltip => _t(
        ar: 'اضغط هنا لتدوير العجلة الفائزة',
        en: 'Press here to spin the wheel',
        hi: 'व्हील घुमाने के लिए यहाँ दबाएँ',
      );
  String get wheelSpinningButton =>
      _t(ar: 'العجلة تدور الآن...', en: 'Spinning...', hi: 'घूम रहा है...');
  String get wheelSpinButton =>
      _t(ar: 'لف العجلة واربح!', en: 'Spin and win!', hi: 'घुमाएँ और जीतें!');
  String wheelNoGiftsTitle({required bool tier}) => tier
      ? _t(
          ar: 'عذراً، نفدت هدايا العرض الذي حققته الفاتورة في هذا الفرع',
          en: 'Sorry, the gifts of the offer this receipt earned have run out in this branch',
          hi: 'माफ़ करें, इस रसीद के ऑफ़र के उपहार इस शाखा में खत्म हो गए हैं',
        )
      : _t(
          ar: 'عذراً، نفدت كمية الهدايا في هذا الفرع حالياً',
          en: 'Sorry, this branch has no gifts left right now',
          hi: 'माफ़ करें, इस शाखा में अभी कोई उपहार नहीं बचा है',
        );
  String wheelNoGiftsBody({required bool tier, String? branch}) => _t(
        ar: '${tier ? 'هدايا العرض الذي حققته الفاتورة' : 'جميع أصناف الهدايا المخصصة'} لـ (${branch ?? 'الفرع المحدد'}) رصيدها صفر حالياً. يرجى التواصل مع إدارة الحملة لإعادة تعبئة رصيد الهدايا.',
        en: '${tier ? 'The gifts of the offer this receipt earned' : 'All the gifts set'} for (${branch ?? 'the selected branch'}) have a stock of zero right now. Please contact the campaign team to refill the gifts.',
        hi: '(${branch ?? 'चुनी गई शाखा'}) के लिए ${tier ? 'इस रसीद के ऑफ़र के उपहारों' : 'सभी उपहारों'} का स्टॉक अभी शून्य है। उपहार फिर से भरवाने के लिए कैंपेन टीम से संपर्क करें।',
      );

  String get scratchSubtitle => _t(
        ar: 'بطاقة الخدش والمكافآت الفورية',
        en: 'Scratch card: instant rewards',
        hi: 'स्क्रैच कार्ड: तुरंत इनाम',
      );
  String get scratchTitle => _t(
        ar: 'أنت عميل مميز! بطاقة الكشط الذهبية',
        en: 'You are a special customer! The golden scratch card',
        hi: 'आप खास ग्राहक हैं! सुनहरा स्क्रैच कार्ड',
      );
  String scratchUseChance(int round) => _t(
        ar: 'قم بحك البطاقة الفضية لاستخدام الفرصة رقم ($round)',
        en: 'Scratch the silver card to use chance $round',
        hi: 'मौका $round इस्तेमाल करने के लिए चाँदी वाला कार्ड खुरचें',
      );
  String get scratchHint => _t(
        ar: 'قم بحك البطاقة الفضية بيدك لاكتشاف هديتك الفورية',
        en: 'Scratch the silver card with your finger to find your gift',
        hi: 'अपना उपहार देखने के लिए चाँदी वाला कार्ड उँगली से खुरचें',
      );
  String scratchProgress(int percent) => _t(
        ar: 'تم كشط $percent% من البطاقة...',
        en: '$percent% of the card scratched...',
        hi: 'कार्ड का $percent% खुरचा गया...',
      );

  String get winnerCongrats =>
      _t(ar: 'تهانينا! ألف مبروك', en: 'Congratulations!', hi: 'बहुत-बहुत बधाई!');
  String get winnerYouWon => _t(ar: 'لقد فزت بـ:', en: 'You won:', hi: 'आपने जीता:');
  String winnerVoucherName(num value) =>
      _t(ar: 'فواتشر $value جنيه', en: '$value EGP voucher', hi: '$value EGP का वाउचर');
  String get gameVoucherCard =>
      _t(ar: 'كارت فواتشر مشتريات', en: 'Shopping voucher card', hi: 'शॉपिंग वाउचर कार्ड');
  String get gameInstantGift =>
      _t(ar: 'هدية فورية معتمدة', en: 'Approved instant gift', hi: 'स्वीकृत तुरंत उपहार');
  String get winnerVoucherApproved => _t(
        ar: 'كارت فواتشر مشتريات معتمد',
        en: 'Approved shopping voucher card',
        hi: 'स्वीकृत शॉपिंग वाउचर कार्ड',
      );
  String get gameItemApproved => _t(
        ar: 'هدية عينية فورية معتمدة',
        en: 'Certified Physical Gift',
        hi: 'स्वीकृत उपहार आइटम',
      );
  String gameWorth(String amount) =>
      _t(ar: 'بقيمة $amount ج.م', en: 'Worth $amount EGP', hi: 'मूल्य $amount EGP');
  String get winnerUseAtCashier => _t(
        ar: 'صالحة للاستخدام الفوري لدى الكاشير',
        en: 'Can be used right away at the cashier',
        hi: 'कैशियर पर तुरंत इस्तेमाल कर सकते हैं',
      );
  String get winnerTakeFromRep => _t(
        ar: 'يرجى استلام هديتك من ممثل الشركة في الفرع',
        en: 'Please take your gift from the company representative in the branch',
        hi: 'कृपया शाखा में कंपनी के प्रतिनिधि से अपना उपहार लें',
      );
  String winnerChancesLeft(int n) => _t(
        ar: '✨ متبقي لديك $n ${n == 1 ? 'فرصة سحب أخرى!' : 'فرص سحب إضافية!'}',
        en: '✨ You have $n more ${n == 1 ? 'chance' : 'chances'}!',
        hi: '✨ आपके पास $n और ${n == 1 ? 'मौका' : 'मौके'} हैं!',
      );
  String winnerNextChance(int left) => _t(
        ar: 'سحب الفرصة التالية (متبقي $left)',
        en: 'Next chance ($left left)',
        hi: 'अगला मौका ($left बाकी)',
      );
  String get winnerDone =>
      _t(ar: 'تم (العميل التالي)', en: 'Done (next customer)', hi: 'हो गया (अगला ग्राहक)');
  String winnerWhatsAppToast(String phone) => phone.isNotEmpty
      ? _t(
          ar: '✅ تنبيه للمندوبة: تم إرسال تهنئة الهدية للعميل على الواتساب ($phone) 📲',
          en: '✅ The gift message was sent to the customer on WhatsApp ($phone) 📲',
          hi: '✅ उपहार का संदेश ग्राहक को WhatsApp पर भेजा गया ($phone) 📲',
        )
      : _t(
          ar: '✅ تنبيه للمندوبة: تم إرسال تهنئة الهدية للعميل على الواتساب بنجاح 📲',
          en: '✅ The gift message was sent to the customer on WhatsApp 📲',
          hi: '✅ उपहार का संदेश ग्राहक को WhatsApp पर भेजा गया 📲',
        );
  String get winnerWaOffTitle => _t(
        ar: 'إشعار الواتساب غير مفعّل لهذه الحملة',
        en: 'WhatsApp notification is off for this campaign',
        hi: 'इस कैंपेन के लिए WhatsApp सूचना बंद है',
      );
  String get winnerWaOffBody => _t(
        ar: 'لن يتم إرسال رسالة واتساب للعميل بالجوائز في هذه الحملة',
        en: 'No WhatsApp message will be sent to the customer for this campaign',
        hi: 'इस कैंपेन में ग्राहक को WhatsApp संदेश नहीं भेजा जाएगा',
      );
  String get winnerWaNoPhoneTitle => _t(
        ar: 'لم يتم إدخال رقم هاتف العميل',
        en: 'No customer phone number was entered',
        hi: 'ग्राहक का फ़ोन नंबर नहीं डाला गया',
      );
  String winnerWaNoPhoneBody({required bool chancesLeft}) => chancesLeft
      ? _t(
          ar: 'لم يتم تسجيل رقم الهاتف عند إدخال الفاتورة، ولن يتم إرسال رسالة التهنئة بالجوائز',
          en: 'The phone number was not entered with the receipt, so no message about the prizes will be sent',
          hi: 'रसीद के साथ फ़ोन नंबर नहीं डाला गया, इसलिए पुरस्कारों का संदेश नहीं भेजा जाएगा',
        )
      : _t(
          ar: 'لم يتم إدخال رقم هاتف العميل — لم يتم إرسال رسالة واتساب للعميل بالجوائز',
          en: 'No customer phone number was entered, so no WhatsApp message was sent',
          hi: 'ग्राहक का फ़ोन नंबर नहीं डाला गया, इसलिए WhatsApp संदेश नहीं भेजा गया',
        );
  String get winnerWaLaterTitle => _t(
        ar: 'إرسال الواتساب بعد اكتمال باقي السحوبات',
        en: 'WhatsApp goes out after the remaining chances',
        hi: 'बाकी मौकों के बाद WhatsApp भेजा जाएगा',
      );
  String winnerWaLaterBody(String phone) => _t(
        ar: 'سيتم إرسال رسالة التهنئة بكافة الجوائز على الرقم ($phone) فور استكمال باقي الفرص',
        en: 'One message with all the prizes goes to ($phone) once the remaining chances are used',
        hi: 'बाकी मौके पूरे होते ही सभी पुरस्कारों का संदेश ($phone) पर भेजा जाएगा',
      );
  String get winnerWaUnknownTitle => _t(
        ar: 'لم يتم تأكيد إرسال رسالة الواتساب',
        en: 'WhatsApp message not confirmed',
        hi: 'WhatsApp संदेश की पुष्टि नहीं हुई',
      );
  String get winnerWaUnknownBody => _t(
        ar: 'لا توجد رسالة واتساب مؤكدة من هذه الشاشة — لا تُبلغ العميل بوصولها',
        en: 'No WhatsApp message was confirmed from this screen — do not tell the customer it arrived',
        hi: 'इस स्क्रीन से किसी WhatsApp संदेश की पुष्टि नहीं हुई, ग्राहक से न कहें कि संदेश पहुँच गया',
      );
  String get winnerWaSendingTitle => _t(
        ar: 'جاري إرسال رسالة الواتساب...',
        en: 'Sending the WhatsApp message...',
        hi: 'WhatsApp संदेश भेजा जा रहा है...',
      );
  String winnerWaSendingBody(String phone) => _t(
        ar: 'يتم الآن إرسال تفاصيل الهدية إلى الرقم ($phone)',
        en: 'The gift details are being sent to ($phone)',
        hi: 'उपहार की जानकारी ($phone) पर भेजी जा रही है',
      );
  String get winnerWaSentTitle =>
      _t(ar: 'تم إرسال الواتساب بنجاح', en: 'WhatsApp message sent', hi: 'WhatsApp संदेश भेजा गया');
  String winnerWaSentBody(String phone) => phone.isNotEmpty
      ? _t(
          ar: 'تم إرسال رسالة التهنئة وتفاصيل الهدية للعميل على الرقم ($phone)',
          en: 'The gift details were sent to the customer on ($phone)',
          hi: 'उपहार की जानकारी ग्राहक को ($phone) पर भेजी गई',
        )
      : _t(
          ar: 'تم إرسال رسالة التهنئة وتفاصيل الهدية للعميل عبر الواتساب',
          en: 'The gift details were sent to the customer on WhatsApp',
          hi: 'उपहार की जानकारी ग्राहक को WhatsApp पर भेजी गई',
        );
  String winnerWaFailedTitle(String phone) => phone.isNotEmpty
      ? _t(
          ar: 'تعذر وصول الرسالة إلى الرقم $phone',
          en: 'Message could not reach $phone',
          hi: 'संदेश $phone तक नहीं पहुँच सका',
        )
      : _t(ar: 'تعذر وصول الرسالة', en: 'Message could not be delivered', hi: 'संदेश नहीं पहुँच सका');
  String get winnerWaFailedBody => _t(
        ar: 'تأكد من تفعيل الرقم على الواتساب',
        en: 'Make sure the number is active on WhatsApp',
        hi: 'जाँचें कि नंबर WhatsApp पर चालू है',
      );

  String get directSubtitle => _t(
        ar: 'استحقاق الهدية الفورية المباشرة',
        en: 'Direct instant gift',
        hi: 'सीधा तुरंत उपहार',
      );
  String directVoucherName(num value) =>
      _t(ar: 'فواتشر بقيمة $value جنيه', en: '$value EGP voucher', hi: '$value EGP का वाउचर');
  String directPrizeTimes(String name, int count) =>
      _t(ar: '$name (عدد $count)', en: '$name (× $count)', hi: '$name (× $count)');
  String get directPickFirst => _t(
        ar: 'اختار المكافأة اللي العميل عايزها الأول',
        en: 'Please choose the customer\'s reward first',
        hi: 'पहले ग्राहक का इनाम चुनें',
      );
  String get directGuaranteed => _t(
        ar: 'هدية فورية معتمدة ومضمونة',
        en: 'Guaranteed Instant Gift',
        hi: 'पक्का तुरंत उपहार',
      );
  String directBundle(int count) => _t(
        ar: 'سلة هدايا مجمعة ($count هدايا مستحقة)',
        en: 'Multi-Gift Bundle ($count Items)',
        hi: 'कई उपहार एक साथ ($count आइटम)',
      );
  String get directBundleCongrats => _t(
        ar: 'ألف مبروك! استوفيت شروط العرض',
        en: 'Congratulations! Multiple Offers Unlocked',
        hi: 'बधाई हो! आपने ऑफ़र की शर्तें पूरी कीं',
      );
  String directVouchersTotal(num amount) => _t(
        ar: 'إجمالي قيمة الفواتشرات: ${amount == amount.roundToDouble() ? amount.toInt() : amount} ج.م',
        en: 'Total Vouchers: ${amount.toInt()} EGP',
        hi: 'वाउचर का कुल मूल्य: ${amount.toInt()} EGP',
      );
  String directVoucherEach(int value) => _t(
        ar: 'فواتشر معتمد بقيمة $value ج.م للقطعة',
        en: 'Approved voucher, $value EGP each',
        hi: 'स्वीकृत वाउचर, हर एक $value EGP',
      );
  String directGiftSemantics(String name, int count, {required bool voucher}) => _t(
        ar: '$name, ${voucher ? 'فواتشر' : 'هدية'}, الكمية $count',
        en: '$name, ${voucher ? 'voucher' : 'gift'}, quantity $count',
        hi: '$name, ${voucher ? 'वाउचर' : 'उपहार'}, मात्रा $count',
      );
  String get directPromoGift =>
      _t(ar: 'هدية ترويجية متميزة', en: 'Promotional Gift', hi: 'प्रमोशनल उपहार');
  String directEarned(int count) => _t(
        ar: 'عدد الهدايا المستحقة: $count قطع',
        en: 'Gifts Earned: $count Units',
        hi: 'मिले उपहार: $count',
      );
  String get directDispensed => _t(ar: 'تم الصرف', en: 'Dispensed', hi: 'दिया गया');
  String get directDue => _t(ar: 'مستحق', en: 'Due', hi: 'देना है');
  String get directDispensedAndHanded => _t(
        ar: 'تم الصرف وتأكيد التسليم',
        en: 'Dispensed & handed over',
        hi: 'दिया गया और सौंपा गया',
      );
  String get directConfirmHandover =>
      _t(ar: 'تأكيد تسليم الهدية للعميل', en: 'Confirm handover', hi: 'उपहार देने की पुष्टि करें');
  String get directOutOfStock => _t(ar: 'المخزون نافد', en: 'Out of Stock', hi: 'स्टॉक खत्म');
  String get directRetryDispense =>
      _t(ar: 'إعادة محاولة الصرف', en: 'Retry dispensing', hi: 'फिर से देने की कोशिश करें');
  String get directPickOne => _t(
        ar: 'اختار مكافأتك (اختيار واحد)',
        en: 'Choose your reward (pick one)',
        hi: 'अपना इनाम चुनें (कोई एक)',
      );
  String get directMustPick => _t(
        ar: 'لازم العميل يختار مكافأة قبل التسليم',
        en: 'The customer must pick a reward before handover',
        hi: 'उपहार देने से पहले ग्राहक को इनाम चुनना होगा',
      );

  String chooseTierSuffix(String tier) =>
      _t(ar: ' — شريحة $tier', en: ' — tier $tier', hi: ' — स्तर $tier');
  String chooseTierPrefix(String tier) =>
      _t(ar: 'شريحة $tier: ', en: 'tier $tier: ', hi: 'स्तर $tier: ');
  String chooseChipDone(int n, String? gift) => gift != null
      ? _t(ar: 'الهدية $n: $gift ✓', en: 'Gift $n: $gift ✓', hi: 'उपहार $n: $gift ✓')
      : _t(ar: 'الهدية $n: تم الاختيار ✓', en: 'Gift $n: Picked ✓', hi: 'उपहार $n: चुना गया ✓');
  String chooseChipNow(int n) =>
      _t(ar: 'الهدية $n: اختر الآن 👈', en: 'Gift $n: Pick now 👈', hi: 'उपहार $n: अभी चुनें 👈');
  String chooseChipWaiting(int n) =>
      _t(ar: 'الهدية $n: في الانتظار ⏳', en: 'Gift $n: Waiting ⏳', hi: 'उपहार $n: इंतज़ार ⏳');
  String chooseRound(int n, String text) =>
      _t(ar: 'الجولة $n — $text', en: 'Round $n — $text', hi: 'राउंड $n — $text');
  String chooseRoundNow(int n, String text) => _t(
        ar: 'الجولة $n — $text — اختر الآن',
        en: 'Round $n — $text — pick now',
        hi: 'राउंड $n — $text — अभी चुनें',
      );
  String get chooseLedgerChanged => _t(
        ar: 'تغير سجل الهدايا المحفوظ. تم تحديث الجولة ولم يُرسل طلب جديد.',
        en: 'The saved gift ledger changed. The round was refreshed and no new claim was sent.',
        hi: 'सेव की गई उपहार सूची बदल गई। राउंड अपडेट किया गया और कोई नया अनुरोध नहीं भेजा गया।',
      );
  String chooseNextGift(int left) => _t(
        ar: 'اختيار الهدية التالية (متبقي $left) 🎁',
        en: 'Choose Next Gift ($left left) 🎁',
        hi: 'अगला उपहार चुनें ($left बाकी) 🎁',
      );
  String get chooseLeaveTitle => _t(
        ar: 'العودة لشاشة رفع الفواتير',
        en: 'Return to Upload Receipts',
        hi: 'रसीद अपलोड पर वापस जाएँ',
      );
  String get chooseLeaveBody => _t(
        ar: 'هل أنت متأكد من العودة دون اختيار أي هدية؟\n\nلن يتم تسجيل صرف أي هدية لهذه الفاتورة، ولن تُحتسب في المخزون، ويمكنك إعادة فحصها أو رفعها لاحقاً.',
        en: 'Are you sure you want to return without choosing any gift?\n\nNo gift will be recorded or deducted for this receipt, and you can re-scan it later.',
        hi: 'क्या आप बिना कोई उपहार चुने वापस जाना चाहते हैं?\n\nइस रसीद के लिए कोई उपहार दर्ज नहीं होगा और स्टॉक से कम नहीं होगा। आप इसे बाद में फिर से जाँच सकते हैं।',
      );
  String get chooseStay =>
      _t(ar: 'البقاء واختيار هدية', en: 'Stay & Pick Gift', hi: 'रुकें और उपहार चुनें');
  String get chooseLeaveConfirm =>
      _t(ar: 'نعم، إلغاء والعودة', en: 'Yes, Cancel & Return', hi: 'हाँ, रद्द करें और वापस जाएँ');
  String get chooseFinishTitle =>
      _t(ar: 'إنهاء الاختيار والعودة', en: 'Finish & Exit', hi: 'चुनना खत्म करें और वापस जाएँ');
  String chooseFinishBody(int won, int total) => _t(
        ar: 'لقد قمت باختيار ($won) من إجمالي ($total) هدايا.\n\nهل تريد إنهاء الجلسة والعودة بالهدايا التي تم اختيارها بالفعل؟',
        en: 'You have chosen ($won) of ($total) gifts.\n\nDo you want to finish and exit with the chosen gifts?',
        hi: 'आपने ($total) में से ($won) उपहार चुने हैं।\n\nक्या आप चुने हुए उपहारों के साथ खत्म करके वापस जाना चाहते हैं?',
      );
  String get chooseGoOn =>
      _t(ar: 'متابعة بقية الهدايا', en: 'Continue Picking', hi: 'बाकी उपहार चुनें');
  String get chooseEnough =>
      _t(ar: 'نعم، اكتفيت بالهدايا', en: 'Yes, Exit Now', hi: 'हाँ, अब वापस जाएँ');
  String chooseTitle(int n) => _t(
        ar: 'اختر هديتك ($n ${n == 1 ? 'هدية مستحقة' : 'هدايا مستحقة'})',
        en: 'Choose Your Gift ($n ${n == 1 ? 'Gift' : 'Gifts'})',
        hi: 'अपना उपहार चुनें ($n उपहार)',
      );
  String get chooseCancel => _t(ar: 'إلغاء والعودة', en: 'Cancel', hi: 'रद्द करें');
  String chooseSelectedFor(int round, int total) => _t(
        ar: 'الهدية المختارة للفرصة ($round من إجمالي $total):',
        en: 'Selected for Chance ($round of $total):',
        hi: 'मौके ($round / $total) के लिए चुना गया:',
      );
  String get chooseSelected =>
      _t(ar: 'الهدية المختارة حالياً:', en: 'Currently Selected Gift:', hi: 'अभी चुना गया उपहार:');
  String get chooseConfirming =>
      _t(ar: 'جاري التأكيد...', en: 'Confirming...', hi: 'पुष्टि हो रही है...');
  String chooseConfirmOf(int round, int total) => _t(
        ar: 'تأكيد الهدية ($round من $total) ➔',
        en: 'Confirm Gift ($round of $total) ➔',
        hi: 'उपहार की पुष्टि करें ($round / $total) ➔',
      );
  String chooseConfirmLast(int round, int total) => _t(
        ar: 'تأكيد الهدية الأخيرة ($round من $total) 🎁',
        en: 'Confirm Final Gift ($round of $total) 🎁',
        hi: 'आखिरी उपहार की पुष्टि करें ($round / $total) 🎁',
      );
  String get chooseConfirm =>
      _t(ar: 'تأكيد الهدية 🎁', en: 'Confirm Gift 🎁', hi: 'उपहार की पुष्टि करें 🎁');
  String get chooseLedgerMissing => _t(
        ar: 'سجل هذه الفاتورة غير موجود على الخادم. لن يبدأ الاختيار قبل ظهوره.',
        en: 'This receipt ledger is not on the server. Selection stays closed until it is.',
        hi: 'इस रसीद का रिकॉर्ड सर्वर पर नहीं है। रिकॉर्ड आने तक चुनना बंद रहेगा।',
      );
  String get chooseLedgerUncertain => _t(
        ar: 'لم يصل رد الخادم. قد تكون الهدية سُجّلت. لن يُرسل طلب جديد قبل إعادة قراءة السجل.',
        en: 'The server did not answer. The gift may already be saved. No new claim is sent until the ledger is read again.',
        hi: 'सर्वर का जवाब नहीं आया। हो सकता है उपहार दर्ज हो चुका हो। रिकॉर्ड फिर से पढ़े बिना नया अनुरोध नहीं भेजा जाएगा।',
      );
  String get chooseLedgerUnread => _t(
        ar: 'تعذر قراءة سجل الهدايا المحفوظ. لن يبدأ الاختيار ولن يُسمح بالصرف قبل نجاح القراءة.',
        en: 'The saved gift ledger could not be read. Selection stays closed until a fresh read succeeds.',
        hi: 'सेव की गई उपहार सूची पढ़ी नहीं जा सकी। पढ़े जाने तक चुनना बंद रहेगा।',
      );
  String get chooseReadAgain =>
      _t(ar: 'إعادة قراءة السجل', en: 'Read the ledger again', hi: 'रिकॉर्ड फिर से पढ़ें');
  String chooseTotalWins(int n) => _t(
        ar: 'عدد مرات الفوز: ${n == 1 ? 'مرة واحدة (هدية واحدة)' : n == 2 ? 'مرتان (هديتان)' : '$n مرات ($n هدايا)'}',
        en: 'Total Wins: $n ${n == 1 ? 'Gift' : 'Gifts'}',
        hi: 'कुल जीत: $n उपहार',
      );
  String chooseLeft(int n) => _t(ar: '$n متبقية', en: '$n left', hi: '$n बाकी');
  String get chooseBackToReceipts =>
      _t(ar: 'عودة للفواتير', en: 'Back to Receipts', hi: 'रसीदों पर वापस');
  String chooseRoundHeading(int round, int total, String tier) => _t(
        ar: 'الفرصة الحالية: اختيار الهدية رقم ($round) من إجمالي ($total) هدايا$tier',
        en: 'Current Round: Choosing gift #$round of $total$tier',
        hi: 'मौजूदा राउंड: $total में से उपहार $round चुनें$tier',
      );
  String get chooseTapFavourite =>
      isAr ? 'انقر على هديتك المفضلة للاختيار' : chooseYourGiftPrompt;
  String chooseRoundHelp(int round) => _t(
        ar: 'اختر هديتك للفرصة ($round) واضغط تأكيد الهدية للانتقال للفرصة التالية',
        en: 'Pick your reward for chance #$round and confirm',
        hi: 'मौका $round के लिए अपना इनाम चुनें और पुष्टि करें',
      );
  String get chooseHelp => _t(
        ar: 'اختر الهدية التي تفضلها واضغط تأكيد الهدية',
        en: 'Tap your preferred reward and confirm',
        hi: 'अपना पसंदीदा इनाम दबाएँ और पुष्टि करें',
      );
  String chooseSoFar(String gifts) => _t(
        ar: 'الهدايا المختارة حتى الآن: $gifts',
        en: 'Claimed gifts so far: $gifts',
        hi: 'अब तक चुने गए उपहार: $gifts',
      );
  String choosePicked(int? round) => round == null
      ? _t(ar: 'تم الاختيار ✓', en: 'Selected ✓', hi: 'चुना गया ✓')
      : _t(ar: 'تم الاختيار (فرصة $round) ✓', en: 'Picked (#$round) ✓', hi: 'चुना गया (मौका $round) ✓');
  String choosePick(int? round) => round == null
      ? _t(ar: 'اضغط للاختيار', en: 'Tap to Pick', hi: 'चुनने के लिए दबाएँ')
      : _t(ar: 'اختيار للفرصة $round', en: 'Pick for #$round', hi: 'मौका $round के लिए चुनें');

  // The ad agency changes balances in the phone app (TAG-327).
  String get agencyQuotaHint => _t(ar: 'الرقم اللي بين + و − هو المخصص للفرع', en: 'The number between + and − is the branch allocation', hi: '+ और − के बीच की संख्या शाखा का आवंटन है');
  String agencyEdits(String count) => _t(ar: 'تعديلات: $count', en: 'Changes: $count', hi: 'बदलाव: $count');
  String agencyGivenAndLeft(String given, String left) => _t(ar: 'المنصرف $given · المتبقي $left', en: 'Given $given · Left $left', hi: 'वितरित $given · शेष $left');
  String agencyGiven(String given) => _t(ar: 'المنصرف $given', en: 'Given $given', hi: 'वितरित $given');
  String agencyWas(String from) => _t(ar: 'كان $from، ولسه ما اتحفظش', en: 'Was $from, not saved yet', hi: 'पहले $from, अभी सहेजा नहीं गया');
  String agencyMoved(String seen, String now) => _t(ar: 'اتغيّر من مكان تاني من $seen لـ $now', en: 'Changed elsewhere from $seen to $now', hi: 'कहीं और से $seen से $now किया गया');
  String agencyFromTo(String from, String to) => _t(ar: 'من $from لـ $to', en: '$from to $to', hi: '$from से $to');
  String agencyTooLow(String given) => _t(ar: 'مينفعش أقل من المنصرف ($given)', en: 'Not less than what was given ($given)', hi: 'वितरित ($given) से कम नहीं');
  String get agencyLess => _t(ar: 'قلّل', en: 'Less', hi: 'घटाएँ');
  String get agencyMore => _t(ar: 'زوّد', en: 'More', hi: 'बढ़ाएँ');
  String get agencySave => _t(ar: 'حفظ', en: 'Save', hi: 'सहेजें');
  String get agencyUndo => _t(ar: 'تراجع', en: 'Undo', hi: 'पूर्ववत');
  String get agencyDone => _t(ar: 'تمام', en: 'Done', hi: 'हो गया');
  String get agencyCancel => _t(ar: 'إلغاء', en: 'Cancel', hi: 'रद्द करें');
  String get agencyConfirmTitle => _t(ar: 'تحفظ الأرصدة دي؟', en: 'Save these balances?', hi: 'ये शेष सहेजें?');
  String get agencyYourName => _t(ar: 'التعديل هيتسجل باسمك.', en: 'The change is recorded under your name.', hi: 'बदलाव आपके नाम से दर्ज होगा।');
  String get agencyPickOne => _t(ar: 'اختار حملة واحدة علشان تعدّل أرصدتها', en: 'Pick one campaign to change its balances', hi: 'शेष बदलने के लिए एक अभियान चुनें');
  String get agencyLocked => _t(ar: 'التعديل هيفتح لما السيرفر يأكّد الأرقام', en: 'Editing opens when the server confirms the numbers', hi: 'सर्वर संख्याओं की पुष्टि करेगा तब बदलाव खुलेगा');
  String get agencyWebOnly => _t(ar: 'تعديل أرصدة الحملة دي من الموقع بس', en: 'The balances of this campaign are changed on the website only', hi: 'इस अभियान के शेष केवल वेबसाइट पर बदले जाते हैं');
  String get agencySaved => _t(ar: 'الأرصدة اتحفظت', en: 'The balances were saved', hi: 'शेष सहेजे गए');
  String get agencyChanged => _t(ar: 'فيه رقم اتغيّر من مكان تاني، وما اتحفظش حاجة. راجع الأرقام واحفظ تاني.', en: 'A number was changed elsewhere, and nothing was saved. Check the numbers and save again.', hi: 'एक संख्या कहीं और से बदली गई और कुछ सहेजा नहीं गया। संख्याएँ जाँचें और फिर सहेजें।');
  String get agencyRefused => _t(ar: 'السيرفر رفض الحفظ، وما اتحفظش حاجة. راجع الأرقام.', en: 'The server refused, and nothing was saved. Check that no number is below what was given.', hi: 'सर्वर ने मना किया और कुछ सहेजा नहीं गया। जाँचें कि कोई संख्या वितरित से कम न हो।');
  String get agencyLost => _t(ar: 'ما اتحفظش حاجة. راجع الأرقام واحفظ تاني.', en: 'Nothing was saved. Check the numbers and save again.', hi: 'कुछ सहेजा नहीं गया। संख्याएँ जाँचें और फिर सहेजें।');
  String get agencyTooMany => _t(ar: 'حفظت كذا مرة ورا بعض. استنى دقيقة وحاول تاني.', en: 'Too many saves in a row. Wait a minute and try again.', hi: 'लगातार कई बार सहेजा गया। एक मिनट रुककर फिर कोशिश करें।');
  String get agencyNotAllowed => _t(ar: 'حسابك مش مسموح له يعدّل الأرصدة دي دلوقتي. ما اتحفظش حاجة.', en: 'Your account may not change these balances now. Nothing was saved.', hi: 'आपका खाता अभी ये शेष नहीं बदल सकता। कुछ सहेजा नहीं गया।');
  String get agencyDevice => _t(ar: 'السيرفر ما اتأكدش من الموبايل، وما اتحفظش حاجة. حاول تاني.', en: 'The server could not verify this phone, and nothing was saved. Try again.', hi: 'सर्वर इस फ़ोन की पुष्टि नहीं कर सका और कुछ सहेजा नहीं गया। फिर कोशिश करें।');
  String get agencyUnknown => _t(ar: 'السيرفر ما ردّش، ومش مؤكد إيه اللي محفوظ دلوقتي. حدّث الأرقام الأول.', en: 'The server did not answer, so it is not certain what is saved now. Refresh the numbers first.', hi: 'सर्वर ने जवाब नहीं दिया, इसलिए पक्का नहीं कि अभी क्या सहेजा है। पहले संख्याएँ ताज़ा करें।');

  // The product company's screens in the phone app (TAG-326).
  String get phoneIndicators => _t(ar: 'المؤشرات', en: 'Totals', hi: 'सारांश');
  String get phoneReceipts => _t(ar: 'الفواتير', en: 'Receipts', hi: 'रसीदें');
  String get phoneSales => _t(ar: 'المبيعات', en: 'Sales', hi: 'बिक्री');
  String get phoneBalances => _t(ar: 'الأرصدة', en: 'Balances', hi: 'शेष');
  String get phoneVouchers => _t(ar: 'الفواتشر', en: 'Vouchers', hi: 'वाउचर');
  String get phoneStock => _t(ar: 'مخزون الهدايا', en: 'Gift stock', hi: 'उपहार स्टॉक');
  String get phoneCampaign => _t(ar: 'الحملة', en: 'Campaign', hi: 'अभियान');
  String get phoneAllCampaigns => _t(ar: 'كل الحملات', en: 'All campaigns', hi: 'सभी अभियान');
  String get phoneCampaignsTotal => _t(ar: 'إجمالي الحملات', en: 'All campaigns together', hi: 'सभी अभियानों का योग');
  String get phoneToday => _t(ar: 'النهارده', en: 'Today', hi: 'आज');
  String get phoneYesterday => _t(ar: 'امبارح', en: 'Yesterday', hi: 'कल');
  String get phonePickDay => _t(ar: 'تاريخ تاني', en: 'Another day', hi: 'दूसरा दिन');
  String get phoneDay => _t(ar: 'اليوم', en: 'Day', hi: 'दिन');
  String get phoneAccepted => _t(ar: 'فواتير مقبولة', en: 'Accepted receipts', hi: 'स्वीकृत रसीदें');
  String get phoneGiven => _t(ar: 'هدايا اتصرفت', en: 'Gifts given', hi: 'दिए गए उपहार');
  String get phoneUnits => _t(ar: 'قطع اتباعت', en: 'Units sold', hi: 'बिकी इकाइयाँ');
  String get phoneVoucherValue => _t(ar: 'قيمة الفواتشر', en: 'Voucher value', hi: 'वाउचर मूल्य');
  String get phoneQuota => _t(ar: 'المخصص', en: 'Allocated', hi: 'आवंटित');
  String get phoneGivenOut => _t(ar: 'المنصرف', en: 'Given', hi: 'वितरित');
  String get phoneLeft => _t(ar: 'المتبقي', en: 'Left', hi: 'शेष');
  String get phoneGivenValue => _t(ar: 'قيمة المنصرف', en: 'Value given', hi: 'वितरित मूल्य');
  String get phoneFiveDays => _t(ar: 'الفواتير في 5 أيام', en: 'Receipts in 5 days', hi: '5 दिनों की रसीदें');
  String get phoneTopProducts => _t(ar: 'الأصناف الأكتر مبيعاً', en: 'Best selling products', hi: 'सबसे ज़्यादा बिके उत्पाद');
  String get phoneTopBranches => _t(ar: 'الفروع الأكتر فواتير', en: 'Branches with most receipts', hi: 'सबसे ज़्यादा रसीद वाली शाखाएँ');
  String get phoneByBranch => _t(ar: 'حسب الفرع', en: 'By branch', hi: 'शाखा के अनुसार');
  String get phoneByValue => _t(ar: 'حسب القيمة', en: 'By value', hi: 'मूल्य के अनुसार');
  String get phoneByGift => _t(ar: 'حسب الهدية', en: 'By gift', hi: 'उपहार के अनुसार');
  String get phoneNothing => _t(ar: 'مفيش بيانات هنا لسه', en: 'Nothing here yet', hi: 'यहाँ अभी कुछ नहीं है');
  String get phoneNoCampaigns => _t(ar: 'مفيش حملات للشركة دي لسه', en: 'This company has no campaigns yet', hi: 'इस कंपनी का अभी कोई अभियान नहीं है');
  String get phoneCampaignGone => _t(ar: 'الحملة دي اتمسحت', en: 'This campaign was deleted', hi: 'यह अभियान हटा दिया गया');
  String get phoneSuspended => _t(ar: 'المتابعة موقوفة لحملات الشركة دلوقتي', en: 'Following is paused for the company campaigns', hi: 'कंपनी के अभियानों की निगरानी अभी रुकी है');
  String get phoneNeedsReceipts => _t(ar: 'الأرقام دي محتاجة تحميل الفواتير، وممكن ياخد وقت ونت أكتر.', en: 'These numbers need the receipts to be downloaded. It can take longer and use more data.', hi: 'इन संख्याओं के लिए रसीदें डाउनलोड करनी होंगी। इसमें अधिक समय और डेटा लग सकता है।');
  String get phoneLoad => _t(ar: 'تحميل الفواتير', en: 'Download receipts', hi: 'रसीदें डाउनलोड करें');
  String get phoneFailed => _t(ar: 'الأرقام ما وصلتش من السيرفر', en: 'The numbers did not arrive from the server', hi: 'संख्याएँ सर्वर से नहीं आईं');
  String get phoneSlow => _t(ar: 'لسه بتتحمّل من السيرفر، والأرقام دي محفوظة على الموبايل', en: 'Still loading from the server. These numbers are saved on this phone', hi: 'सर्वर से अभी लोड हो रहा है। ये संख्याएँ फ़ोन पर सहेजी हैं');
  String get phoneRefresh => _t(ar: 'تحديث', en: 'Refresh', hi: 'ताज़ा करें');
  String get phoneByPrintedDay => _t(ar: 'حسب التاريخ المطبوع على الفاتورة', en: 'By the date printed on the receipt', hi: 'रसीद पर छपी तारीख़ के अनुसार');
  String get phoneByUploadDay => _t(ar: 'حسب يوم رفع الفاتورة', en: 'By the day the receipt was uploaded', hi: 'रसीद अपलोड होने के दिन के अनुसार');
  String get phoneRefused => _t(ar: 'مرفوضة', en: 'Refused', hi: 'अस्वीकृत');
  String get phoneAcceptedOne => _t(ar: 'مقبولة', en: 'Accepted', hi: 'स्वीकृत');
  String get phoneUnderReview => _t(ar: 'تحت المراجعة', en: 'Under review', hi: 'समीक्षा में');
  String get phoneOlder => _t(ar: 'فواتير أقدم', en: 'Older receipts', hi: 'पुरानी रसीदें');
  String get phoneNoReceipts => _t(ar: 'مفيش فواتير هنا', en: 'No receipts here', hi: 'यहाँ कोई रसीद नहीं');
  String get phoneNoReceiptsYet => _t(ar: 'مفيش فواتير بالاختيار ده في اللي اتحمّل', en: 'No such receipts among those loaded', hi: 'लोड की गई रसीदों में ऐसी कोई नहीं');
  String get phoneBranchUnknown => _t(ar: 'فرعها مش معروف', en: 'Branch not known', hi: 'शाखा अज्ञात');
  String get phoneReceipt => _t(ar: 'الفاتورة', en: 'Receipt', hi: 'रसीद');
  String get phoneReceiptNumber => _t(ar: 'رقم الفاتورة', en: 'Receipt number', hi: 'रसीद संख्या');
  String get phoneReceiptDate => _t(ar: 'تاريخ الفاتورة', en: 'Receipt date', hi: 'रसीद की तारीख़');
  String get phoneUploadedAt => _t(ar: 'وقت الرفع', en: 'Uploaded at', hi: 'अपलोड का समय');
  String get phoneBranch => _t(ar: 'الفرع', en: 'Branch', hi: 'शाखा');
  String get phoneCustomer => _t(ar: 'العميل', en: 'Customer', hi: 'ग्राहक');
  String get phoneCustomerPhone => _t(ar: 'رقم العميل', en: 'Customer phone', hi: 'ग्राहक का फ़ोन');
  String get phoneCompanyItems => _t(ar: 'أصناف الشركة', en: 'Company products', hi: 'कंपनी के उत्पाद');
  String get phoneReceiptTotal => _t(ar: 'إجمالي الفاتورة', en: 'Receipt total', hi: 'रसीद का कुल');
  String get phoneCompanyTotal => _t(ar: 'إجمالي أصناف الشركة', en: 'Company products total', hi: 'कंपनी के उत्पादों का योग');
  String get phoneReason => _t(ar: 'سبب الرفض', en: 'Why it was refused', hi: 'अस्वीकृति का कारण');
  String get phoneGifts => _t(ar: 'الهدايا', en: 'Gifts', hi: 'उपहार');
  String get phonePhoto => _t(ar: 'صورة الفاتورة', en: 'Receipt photo', hi: 'रसीद की फ़ोटो');
  String get phoneNoPhoto => _t(ar: 'الصورة مش موجودة', en: 'The photo is not available', hi: 'फ़ोटो उपलब्ध नहीं है');
  String get phoneBack => _t(ar: 'رجوع', en: 'Back', hi: 'वापस');
  String phoneReceiptsAndGifts(String receipts, String gifts) => _t(
    ar: 'فواتير: $receipts · هدايا: $gifts',
    en: 'Receipts: $receipts · Gifts: $gifts',
    hi: 'रसीदें: $receipts · उपहार: $gifts',
  );
  String phoneLeftOf(String left, String quota) => _t(
    ar: 'المتبقي $left من $quota',
    en: '$left left of $quota',
    hi: '$quota में से $left शेष',
  );
  String phoneGivenOf(String given, String quota) => _t(
    ar: 'اتصرف $given من $quota',
    en: '$given given of $quota',
    hi: '$quota में से $given वितरित',
  );
  String phoneShown(String count, bool more) => _t(
    ar: 'معروض $count${more ? '، وفيه أقدم' : ''}',
    en: '$count shown${more ? ', there are older ones' : ''}',
    hi: '$count दिखाई गईं${more ? ', पुरानी भी हैं' : ''}',
  );

  // --- TAG-340: who made a stock movement -----------------------------------

  /// The name to show for a stock movement, '' for none. An e-mail is never
  /// shown: the server stores one for any account that has no person.
  String movementActor(String performedBy) {
    final name = performedBy.trim();
    return name.contains('@')
        ? _t(ar: 'حساب من غير اسم', en: 'Unnamed account', hi: 'बिना नाम का खाता')
        : name;
  }

  String movementBy(String name) => _t(ar: 'بواسطة: $name', en: 'By: $name', hi: 'द्वारा: $name');

  // --- TAG-392: labels of the refusal window -------------------------------

  /// Hindi for the English labels of the refusal window (ReceiptIssueDialog).
  static const Map<String, String> issueLabelsHi = {
    'Receipt no.': 'रसीद नंबर',
    'Branch': 'शाखा',
    'Chain': 'स्टोर चेन',
    'Date': 'तारीख',
    'Products': 'उत्पाद',
    'Min. spend': 'न्यूनतम राशि',
    'Eligible amount': 'मान्य राशि',
    'Details': 'विवरण',
    'Error code': 'त्रुटि कोड',
    'Items not counted in the offer': 'ऑफ़र में न गिने गए उत्पाद',
    'Other items not counted': 'न गिने गए अन्य उत्पाद',
    'Unreadable item': 'उत्पाद का नाम साफ़ नहीं है',
    'Not clear in the photo': 'फ़ोटो में साफ़ नहीं है',
    'We could not find them among the campaign items. If one is part of the offer, tell your supervisor.':
        'ये उत्पाद अभियान की सूची में नहीं मिले। अगर इनमें से कोई ऑफ़र में है, तो अपने सुपरवाइज़र को बताएं।',
  };
}
