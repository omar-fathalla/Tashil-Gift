// TAG-105: the delegate upload page drawn by the M3 kit (lib/core/design).
// 360dp (SUNMI V3 width), light and dark, Arabic RTL and English, one and
// two campaigns. Checks: no overflow, kit theme follows the app brightness,
// the banner's minimum spend is campaignMinSpendGate in Western digits, name
// before phone, stable keys/ids, every icon button target >= 48dp, the scan
// button at 56dp, and the C-28 source sheet.
import 'package:al_mraay/core/design/app_localizations.dart' show TashilLocale;
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_upload_m3.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:material_ui/material_ui.dart' as kit;

const _phone = Size(360, 800);

Map<String, dynamic> _event(String name, {double minimumSpend = 200}) => {
  'eventName': name,
  'welcomeTitle': 'أهلاً $name',
  'welcomeMessage': 'ارفع الفاتورة وادخل السحب',
  'targetCompany': 'Acme',
  'companySlug': 'acme',
  'isActive': true,
  'isPromoterActive': true,
  'gameType': 'directGift',
  'minimumSpend': minimumSpend,
  'termsAndConditions': 'الفاتورة صالحة لمرة واحدة.',
  'allocatedPrizes': <dynamic>[],
  // TAG-88 tolerance: the gate is 200 - 5 = 195, not the raw 200.
  'promotionalRules': [
    {
      'id': 'r1',
      'ruleTitle': 'spend',
      'conditionType': 'by_spend',
      'minSpend': minimumSpend,
      'discountTolerance': 5,
      'rewardType': 'voucher',
    },
  ],
};

Future<FakeFirebaseFirestore> _firestore(int campaigns) async {
  final fs = FakeFirebaseFirestore();
  for (var i = 1; i <= campaigns; i++) {
    await fs.collection('events').doc('ev$i').set(_event('عرض $i'));
  }
  return fs;
}

Widget _app({
  required FakeFirebaseFirestore firestore,
  required Locale locale,
  required ThemeMode mode,
}) {
  return ProviderScope(
    overrides: [
      firestoreProvider.overrideWithValue(firestore),
      firebaseAuthProvider.overrideWithValue(
        MockFirebaseAuth(
          signedIn: true,
          mockUser: MockUser(isAnonymous: true, uid: 'rep-anon'),
        ),
      ),
      localeProvider.overrideWith((ref) => locale),
    ],
    child: MaterialApp(
      locale: locale,
      themeMode: mode,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      supportedLocales: const [Locale('ar'), Locale('en'), Locale('hi')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        // Same as main.dart.
        ...TashilLocale.delegates,
      ],
      home: const ClientReceiptUploadScreen(companySlug: 'acme'),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _expectIconButtonsAtLeast48(WidgetTester tester) {
  final buttons = find.byType(kit.IconButton);
  expect(buttons, findsWidgets);
  for (final e in buttons.evaluate()) {
    final size = tester.getSize(find.byWidget(e.widget));
    expect(
      size.width >= 48 && size.height >= 48,
      isTrue,
      reason: 'icon button target is $size, M3 needs 48x48',
    );
  }
}

void main() {
  for (final campaigns in [1, 2]) {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
        final label =
            '$campaigns campaign(s), ${locale.languageCode}, ${mode.name}';
        testWidgets('360dp page: $label', (tester) async {
          tester.view.physicalSize = _phone;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final semantics = tester.ensureSemantics();

          await tester.pumpWidget(
            _app(
              firestore: await _firestore(campaigns),
              locale: locale,
              mode: mode,
            ),
          );
          await _settle(tester);
          expect(tester.takeException(), isNull, reason: 'overflow or error');

          // Kit theme follows the app's light/dark mode.
          final form = find.byType(ReceiptUploadForm);
          expect(form, findsOneWidget);
          expect(
            kit.Theme.of(tester.element(form)).brightness,
            mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
          );

          // Direction follows the locale.
          expect(
            Directionality.of(tester.element(form)),
            locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          );

          // P-07: the minimum spend is the scan's gate (195), with Western
          // digits and two decimals.
          final summary = find.byKey(
            const ValueKey('promoter-campaign-summary'),
          );
          expect(summary, findsOneWidget);
          expect(
            find.descendant(
              of: summary,
              matching: find.textContaining('195.00'),
            ),
            findsOneWidget,
          );
          expect(find.textContaining('200.00'), findsNothing);
          expect(find.textContaining(RegExp('[٠-٩]')), findsNothing);

          // C-10 only with two or more campaigns.
          expect(
            find.byType(kit.DropdownMenu<String>),
            campaigns > 1 ? findsOneWidget : findsNothing,
          );

          // Name before phone, found by key (the menu's own field does not
          // move them).
          final name = find.byKey(ReceiptUploadKeys.customerName);
          final phone = find.byKey(ReceiptUploadKeys.customerPhone);
          expect(name, findsOneWidget);
          expect(phone, findsOneWidget);
          expect(
            tester.getTopLeft(name).dy,
            lessThan(tester.getTopLeft(phone).dy),
          );
          expect(
            find.text(
              locale.languageCode == 'ar'
                  ? 'اسم العميل (اختياري)'
                  : 'Customer Name (Optional)',
            ),
            findsOneWidget,
          );

          // Stable ids for Maestro, keys for Patrol.
          for (final id in [
            E2eIds.promoterBrief,
            E2eIds.promoterGiftBalance,
            E2eIds.promoterInvoices,
            E2eIds.promoterCustomerName,
            E2eIds.promoterCustomerPhone,
          ]) {
            expect(find.bySemanticsIdentifier(id), findsOneWidget, reason: id);
          }
          expect(
            find.byKey(const ValueKey(E2eIds.promoterBrief)),
            findsOneWidget,
          );
          expect(find.byIcon(Icons.campaign_rounded), findsOneWidget);
          expect(
            find.byKey(const ValueKey(E2eIds.promoterGiftBalance)),
            findsOneWidget,
          );
          if (locale.languageCode == 'ar') {
            // The existing tooltip text stays (Patrol used it before ids).
            expect(
              find.byTooltip('سجل الفواتير والمدخلات للفروع'),
              findsOneWidget,
            );
          }

          // P-06 empty upload with both C-01 buttons.
          expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
          expect(find.byIcon(Icons.photo_library_rounded), findsOneWidget);

          // Typing shows the clear buttons; every icon button is >= 48dp.
          await tester.enterText(name, 'عميل');
          await tester.enterText(phone, '01000000000');
          await tester.pump();
          expect(find.byIcon(Icons.clear_rounded), findsNWidgets(2));
          _expectIconButtonsAtLeast48(tester);
          expect(tester.takeException(), isNull);
          semantics.dispose();
        });
      }
    }
  }

  testWidgets('C-10: picking the second campaign switches the banner', (
    tester,
  ) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        firestore: await _firestore(2),
        locale: const Locale('ar'),
        mode: ThemeMode.light,
      ),
    );
    await _settle(tester);

    await tester.tap(find.byType(kit.DropdownMenu<String>));
    await tester.pump(const Duration(milliseconds: 500));
    final entry = find.descendant(
      of: find.byType(kit.MenuItemButton),
      matching: find.textContaining('عرض 2'),
    );
    await tester.tap(entry.last);
    await _settle(tester);

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('promoter-campaign-summary')),
        matching: find.text('أهلاً عرض 2'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  group('ReceiptUploadForm with parts', () {
    var selected = -1;
    var audits = 0;

    ReceiptUploadFormData data({required bool auditing}) =>
        ReceiptUploadFormData(
          isArabic: true,
          title: 'عرض',
          message: 'رسالة',
          logoUrl: '',
          minSpendLabel: 'الحد الأدنى للمشاركة',
          minSpendValue: receiptMinSpendText(195, 'ج.م'),
          campaignSelectLabel: '',
          campaignCountLabel: '',
          campaignOptions: const [],
          selectedCampaignId: null,
          onCampaignSelected: (_) {},
          nameController: TextEditingController(),
          phoneController: TextEditingController(),
          phoneFormatters: const [],
          nameLabel: 'اسم العميل (اختياري)',
          phoneLabel: 'رقم هاتف العميل',
          phoneHelper: 'مساعدة',
          clearNameTooltip: 'مسح',
          clearPhoneTooltip: 'مسح',
          onFieldChanged: () {},
          uploadTitle: '',
          cameraLabel: '',
          galleryLabel: '',
          longReceiptTip: '',
          onCamera: () {},
          onGallery: () {},
          onSyntheticReceipt: null,
          partsCount: 2,
          selectedPart: 0,
          partLabel: (p) => 'جزء $p',
          partOfLabel: 'جزء 1 من 2',
          imageBuilder: (i, {required compact}) =>
              const ColoredBox(color: Color(0x11000000)),
          deletePartTooltip: 'حذف هذا الجزء',
          onDeletePart: () {},
          retakeLabel: 'إعادة التقاط / تغيير',
          onRetake: () {},
          onSelectPart: (i) => selected = i,
          maxParts: 4,
          addPartLabel: 'إضافة جزء (فاتورة طويلة)',
          onAddPart: () {},
          clearAllLabel: 'مسح الكل',
          onClearAll: () {},
          scanner: null,
          auditLabel: 'فحص الفاتورة بالذكاء الاصطناعي',
          isAuditing: auditing,
          onAudit: () => audits++,
          termsTitle: 'شروط المشاركة في العرض',
          terms: 'الشروط',
        );

    Widget host(Widget child, {Brightness b = Brightness.light}) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        ...TashilLocale.delegates,
      ],
      home: Scaffold(
        body: ReceiptKitScope(brightness: b, child: child),
      ),
    );

    for (final b in Brightness.values) {
      testWidgets('preview, thumbnails and the 56dp scan button (${b.name})', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        selected = -1;
        audits = 0;

        await tester.pumpWidget(
          host(ReceiptUploadForm(data: data(auditing: false)), b: b),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        expect(find.text('جزء 1 من 2'), findsOneWidget); // C-25 badge
        expect(find.byType(kit.Badge), findsNWidgets(3)); // + 2 thumbnails
        _expectIconButtonsAtLeast48(tester); // C-02 delete

        final audit = find.byKey(ReceiptUploadKeys.auditReceipt);
        expect(tester.getSize(audit).height, 56); // F-19 POS height
        await tester.tap(audit);
        expect(audits, 1);

        // Thumbnails are >= 48dp targets and select a part.
        final thumb = find.byKey(const ValueKey('receipt-part-1'));
        expect(tester.getSize(thumb).height, greaterThanOrEqualTo(48));
        await tester.tap(thumb);
        expect(selected, 1);
      });
    }

    testWidgets('while scanning: disabled, small progress indicator', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      audits = 0;

      await tester.pumpWidget(
        host(ReceiptUploadForm(data: data(auditing: true))),
      );
      await tester.pump();

      final audit = find.byKey(ReceiptUploadKeys.auditReceipt);
      expect(
        find.descendant(
          of: audit,
          matching: find.byType(kit.CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      await tester.tap(audit, warnIfMissed: false);
      expect(audits, 0);
    });

    testWidgets('C-28 source sheet returns the chosen source', (tester) async {
      final key = GlobalKey();
      ImageSource? picked;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            ...TashilLocale.delegates,
          ],
          home: Scaffold(
            body: ReceiptKitScope(
              brightness: Brightness.light,
              innerKey: key,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      final future = showReceiptSourceSheet(
        context: key.currentContext!,
        title: 'تغيير صورة الفاتورة',
        cameraLabel: 'التقاط صورة الفاتورة (كاميرا)',
        galleryLabel: 'رفع من المعرض (الملفات)',
      ).then((v) => picked = v);
      await tester.pumpAndSettle();

      expect(find.text('تغيير صورة الفاتورة'), findsOneWidget);
      expect(find.byType(kit.ListTile), findsNWidgets(2));
      await tester.tap(find.text('رفع من المعرض (الملفات)'));
      await tester.pumpAndSettle();
      await future;
      expect(picked, ImageSource.gallery);
    });
  });
}
