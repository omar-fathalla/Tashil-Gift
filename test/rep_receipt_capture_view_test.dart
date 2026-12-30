// TAG-105: the delegate's receipt page body built from the M3 kit.
import 'package:al_mraay/core/design/app_localizations.dart';
import 'package:al_mraay/core/design/m3_scope.dart';
import 'package:al_mraay/core/design/tokens.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_localizations/flutter_localizations.dart'
    as legacy_l10n;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Calls {
  final log = <String>[];
}

Widget _host({
  required Widget child,
  Brightness brightness = Brightness.light,
  Size size = const Size(360, 780),
}) => legacy.MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    WesternDigitsMaterialLocalizations.delegate,
    legacy_l10n.GlobalMaterialLocalizations.delegate,
    legacy_l10n.GlobalWidgetsLocalizations.delegate,
    legacy_l10n.GlobalCupertinoLocalizations.delegate,
  ],
  theme: legacy.ThemeData(
    brightness: brightness,
    colorSchemeSeed: const Color(0xFF5C631D),
  ),
  home: MediaQuery(
    data: MediaQueryData(size: size),
    child: legacy.Scaffold(body: M3Scope(child: child)),
  ),
);

RepReceiptCaptureView _view(
  _Calls calls, {
  int parts = 0,
  int selected = 0,
  bool scanning = false,
  bool fillScreen = false,
  List<RepCampaignOption> campaigns = const [],
  String terms = 'تطبق الشروط والأحكام.',
  TextEditingController? name,
  TextEditingController? phone,
  String campaignName = 'عرض مهرجان الصيف',
  String? minSpendText = '150 ج.م',
}) => RepReceiptCaptureView(
  fillScreen: fillScreen,
  strings: AppStrings('ar'),
  actions: [
    for (final (id, icon, label) in [
      ('e2e-promoter-brief', Icons.campaign_rounded, 'الدليل'),
      ('e2e-promoter-gift-balance', Icons.card_giftcard_rounded, 'الرصيد'),
      ('e2e-promoter-invoices', Icons.receipt_long_rounded, 'الفواتير'),
    ])
      RepPageAction(
        identifier: id,
        icon: icon,
        label: label,
        tooltip: label,
        onPressed: () => calls.log.add(id),
      ),
  ],
  title: 'أهلاً بك',
  campaignName: campaignName,
  message: 'ارفع فواتير مشترياتك وادخل السحب',
  logoUrl: '',
  minSpendText: minSpendText,
  campaigns: campaigns,
  selectedCampaignId: campaigns.isEmpty ? null : campaigns.first.id,
  onCampaignSelected: (id) => calls.log.add('campaign:$id'),
  nameController: name ?? TextEditingController(),
  phoneController: phone ?? TextEditingController(),
  showWhatsappHint: true,
  phoneFormatters: const [],
  onFieldsChanged: () => calls.log.add('fields'),
  partCount: parts,
  selectedPart: selected,
  partImageBuilder: (i, {required thumbnail}) =>
      ColoredBox(color: thumbnail ? Colors.teal : Colors.blueGrey),
  onCamera: () => calls.log.add('camera'),
  onGallery: () => calls.log.add('gallery'),
  onSyntheticReceipt: null,
  onRemovePart: (i) => calls.log.add('remove:$i'),
  onRetake: (_) => calls.log.add('retake'),
  onSelectPart: (i) => calls.log.add('select:$i'),
  onAddPart: parts < 4 ? (_) => calls.log.add('add') : null,
  onClearAll: () => calls.log.add('clear'),
  isScanning: scanning,
  scanProgress: null,
  scanLabel: scanning ? 'جاري الفحص' : 'فحص الفاتورة بالذكاء الاصطناعي',
  onScan: () => calls.log.add('scan'),
  terms: terms,
);

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('empty page fits 360dp without overflow ($brightness)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final calls = _Calls();
      await tester.pumpWidget(
        _host(child: _view(calls), brightness: brightness),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('أهلاً بك'), findsOneWidget);
      expect(find.text('عرض مهرجان الصيف'), findsOneWidget);
      // Mohamed (1 Dec): no big headline in the empty receipt card.
      expect(find.text(AppStrings('ar').receiptAuditSubtitle), findsNothing);
      expect(find.text(AppStrings('ar').longReceiptTip), findsOneWidget);
      expect(find.text('150 ج.م'), findsOneWidget);
      expect(find.text('تطبق الشروط والأحكام.'), findsOneWidget);
      // One campaign: no picker (C-10 only with 2+ offers).
      expect(find.byType(DropdownMenu<String>), findsNothing);
    });
  }

  // 411 x 891 (the M31) without the status bar, the header and three buttons.
  for (final campaigns in [
    const <RepCampaignOption>[],
    const [
      RepCampaignOption(id: 'a', label: 'عرض أ'),
      RepCampaignOption(id: 'b', label: 'عرض ب'),
    ],
  ]) {
    testWidgets('app: photo and scan button in one screen (${campaigns.length} campaigns)', (
      tester,
    ) async {
      const size = Size(411, 755);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          size: size,
          child: _view(_Calls(), parts: 1, fillScreen: true, campaigns: campaigns, terms: ''),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final scan = find.widgetWithText(FilledButton, 'فحص الفاتورة بالذكاء الاصطناعي');
      expect(tester.getRect(scan).bottom, lessThanOrEqualTo(755));
      for (final label in [AppStrings('ar').repAppNextPart, AppStrings('ar').repAppClear]) {
        expect(
          tester.getRect(find.text(label)).bottom,
          lessThanOrEqualTo(tester.getRect(scan).top),
          reason: label,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('uses the kit theme, not the app theme', (tester) async {
    await tester.pumpWidget(_host(child: _view(_Calls())));
    final ctx = tester.element(find.byType(RepReceiptCaptureView));
    expect(
      Theme.of(ctx).textTheme.bodyMedium?.fontFamily,
      startsWith('Cairo_'),
    );
  });

  testWidgets('empty state: camera and gallery at the POS height (F-19)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = _Calls();
    await tester.pumpWidget(
      _host(child: _view(calls), size: const Size(360, 1400)),
    );
    final camera = find.widgetWithText(
      FilledButton,
      AppStrings('ar').captureReceiptAction,
    );
    final gallery = find.widgetWithText(
      FilledButton,
      AppStrings('ar').pickFromGalleryAction,
    );
    expect(
      tester.getSize(camera).height,
      greaterThanOrEqualTo(TashilSizes.posButtonHeight),
    );
    expect(
      tester.getSize(gallery).height,
      greaterThanOrEqualTo(TashilSizes.posButtonHeight),
    );
    await tester.tap(camera);
    await tester.tap(gallery);
    expect(calls.log, ['camera', 'gallery']);
  });

  testWidgets('reference actions keep the e2e ids and are 48dp', (
    tester,
  ) async {
    final calls = _Calls();
    await tester.pumpWidget(_host(child: _view(calls)));
    for (final label in ['الدليل', 'الرصيد', 'الفواتير']) {
      final b = find.widgetWithText(FilledButton, label);
      expect(
        tester.getSize(b).height,
        greaterThanOrEqualTo(TashilSizes.minTouch),
      );
      await tester.tap(b);
    }
    expect(calls.log, [
      'e2e-promoter-brief',
      'e2e-promoter-gift-balance',
      'e2e-promoter-invoices',
    ]);
    for (final id in [
      'e2e-promoter-brief',
      'e2e-promoter-gift-balance',
      'e2e-promoter-invoices',
    ]) {
      expect(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.identifier == id,
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('customer fields: next/done, phone keyboard, clear button', (
    tester,
  ) async {
    final calls = _Calls();
    final name = TextEditingController(text: 'عميل');
    final phone = TextEditingController();
    await tester.pumpWidget(
      _host(
        child: _view(calls, name: name, phone: phone),
      ),
    );
    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(fields, hasLength(2));
    expect(fields[0].textInputAction, TextInputAction.next);
    expect(fields[1].textInputAction, TextInputAction.done);
    expect(fields[1].keyboardType, TextInputType.phone);
    // Only the filled field shows the clear button.
    expect(find.byIcon(Icons.cancel_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.cancel_outlined));
    expect(name.text, isEmpty);
    expect(calls.log, ['fields']);
  });

  testWidgets('campaign picker shows with 2+ offers and reports the choice', (
    tester,
  ) async {
    final calls = _Calls();
    await tester.pumpWidget(
      _host(
        child: _view(
          calls,
          campaigns: const [
            RepCampaignOption(id: 'auto', label: 'كل العروض', isAuto: true),
            RepCampaignOption(id: 'a', label: 'عرض أ'),
            RepCampaignOption(id: 'b', label: 'عرض ب', isWheel: true),
          ],
        ),
      ),
    );
    expect(find.byType(DropdownMenu<String>), findsOneWidget);
    await tester.tap(find.byType(DropdownMenu<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عرض ب').last);
    await tester.pumpAndSettle();
    expect(calls.log, contains('campaign:b'));
  });

  // TAG-143: auto mode names all offers and shows no single minimum.
  for (final lang in ['ar', 'en']) {
    testWidgets('auto mode card: all offers, no minimum, fits 375dp ($lang)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final label = AppStrings(lang).repAutoAllCampaigns;
      await tester.pumpWidget(
        _host(
          child: _view(
            _Calls(),
            campaignName: label,
            minSpendText: null,
            campaigns: [
              RepCampaignOption(
                id: 'auto',
                label: AppStrings(lang).repAutoAllCampaignsOption,
                isAuto: true,
              ),
              const RepCampaignOption(id: 'a', label: 'عرض أ'),
              const RepCampaignOption(id: 'b', label: 'عرض ب'),
            ],
          ),
          size: const Size(375, 812),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text(label), findsOneWidget);
      expect(find.text('عرض مهرجان الصيف'), findsNothing);
      expect(find.text(AppStrings('ar').minSpendPrefix), findsNothing);
      expect(find.byIcon(Icons.local_offer_rounded), findsNothing);
    });
  }

  testWidgets('photos: part label, remove, retake, strip, add, clear, scan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = _Calls();
    await tester.pumpWidget(
      _host(
        child: _view(calls, parts: 2, selected: 1),
        size: const Size(360, 1400),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings('ar').longReceiptTip), findsNothing);
    expect(find.text('جزء 2 من 2'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.tap(find.byIcon(Icons.cached_rounded));
    await tester.tap(find.text(AppStrings('ar').partIndexLabel(1)));
    await tester.tap(find.text(AppStrings('ar').addNextReceiptPartBtn));
    await tester.tap(find.text(AppStrings('ar').clearAllPartsBtn));
    final scan = find.widgetWithText(
      FilledButton,
      'فحص الفاتورة بالذكاء الاصطناعي',
    );
    expect(
      tester.getSize(scan).height,
      greaterThanOrEqualTo(TashilSizes.posButtonHeight),
    );
    await tester.tap(scan);
    expect(calls.log, [
      'remove:1',
      'retake',
      'select:0',
      'add',
      'clear',
      'scan',
    ]);
  });

  testWidgets('4 parts hide "add part"; scanning disables the scan button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = _Calls();
    await tester.pumpWidget(
      _host(
        child: _view(calls, parts: 4, scanning: true),
        size: const Size(360, 1400),
      ),
    );
    expect(find.text(AppStrings('ar').addNextReceiptPartBtn), findsNothing);
    final scan = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'جاري الفحص'),
    );
    expect(scan.onPressed, isNull);
  });

  // TAG-288: so back during a scan only ever meets the leave question.
  for (final scanning in [false, true]) {
    testWidgets('app: the offers menu is ${scanning ? 'gone' : 'there'} with scanning $scanning', (tester) async {
      tester.view.physicalSize = const Size(412, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          child: _view(
            _Calls(),
            parts: 1,
            fillScreen: true,
            scanning: scanning,
            campaigns: const [
              RepCampaignOption(id: 'a', label: 'عرض أول'),
              RepCampaignOption(id: 'b', label: 'عرض تاني'),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(DropdownMenu<String>), scanning ? findsNothing : findsOneWidget);
    });
  }

  testWidgets('two campaigns: brief and stock found by key, not by icon', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = _Calls();
    await tester.pumpWidget(
      _host(
        size: const Size(360, 1400),
        child: _view(
          calls,
          campaigns: const [
            RepCampaignOption(id: 'auto', label: 'كل العروض', isAuto: true),
            RepCampaignOption(id: 'a', label: 'عرض أ'),
            RepCampaignOption(id: 'b', label: 'عرض ب'),
          ],
        ),
      ),
    );
    // TAG-106: the same icons can show elsewhere on the page (the campaign
    // menu entries), so an icon finder is ambiguous.
    expect(find.byIcon(Icons.card_giftcard_rounded), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('e2e-promoter-brief')));
    await tester.tap(find.byKey(const ValueKey('e2e-promoter-gift-balance')));
    await tester.tap(find.text('الفواتير'));
    expect(calls.log, [
      'e2e-promoter-brief',
      'e2e-promoter-gift-balance',
      'e2e-promoter-invoices',
    ]);
  });
}
