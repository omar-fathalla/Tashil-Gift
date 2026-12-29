// TAG-282: in the rep app the customer's fields fold once there is a photo, and
// the scan card is short, whole and lists the counted items. The web link keeps
// its card and its texts.
import 'dart:io';

import 'package:al_mraay/core/design/m3_scope.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/rep_scan_step.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_scan_card.dart';
import 'package:flutter/material.dart' as m;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _line = ValueKey('rep-customer-line');
final _fields = find.byWidgetPredicate((w) => w is TextField && w.key is ValueKey<String>);

class _Page extends StatefulWidget {
  const _Page({required this.strings, this.phone = ''});
  final AppStrings strings;
  final String phone;
  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  late final phone = TextEditingController(text: widget.phone);
  final name = TextEditingController(text: 'منى');
  int parts = 0;
  bool scanning = false;
  RepScanStep step = RepScanStep.read;
  List<String> items = const [];
  void set(void Function() f) => setState(f);

  @override
  Widget build(BuildContext context) => RepReceiptCaptureView(
    strings: widget.strings,
    title: 'أهلاً',
    campaignName: 'مهرجان',
    message: '',
    logoUrl: '',
    minSpendText: null,
    actions: const [],
    campaigns: const [
      RepCampaignOption(id: 'a', label: 'أ'),
      RepCampaignOption(id: 'b', label: 'ب'),
    ],
    selectedCampaignId: 'a',
    onCampaignSelected: (_) {},
    nameController: name,
    phoneController: phone,
    showWhatsappHint: false,
    phoneFormatters: const [],
    onFieldsChanged: () => set(() {}),
    partCount: parts,
    selectedPart: 0,
    partImageBuilder: (_, {required thumbnail}) => const SizedBox.expand(),
    onCamera: () {},
    onGallery: () {},
    onSyntheticReceipt: null,
    onRemovePart: (_) {},
    onRetake: (_) {},
    onSelectPart: (_) {},
    onAddPart: (_) {},
    onClearAll: () {},
    isScanning: scanning,
    scanProgress: scanning ? RepScanCard(strings: widget.strings, step: step, items: items) : null,
    scanLabel: 'افحص',
    onScan: () {},
    terms: '',
    fillScreen: true,
  );
}

Future<_PageState> _open(
  WidgetTester t, {
  String phone = '',
  String lang = 'ar',
  Size size = const Size(360, 800),
  double text = 1,
  bool still = false,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      child: m.MaterialApp(
        home: m.MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(text),
            disableAnimations: still,
          ),
          child: Directionality(
            textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: M3Scope(
              child: _Page(strings: AppStrings(lang), phone: phone),
            ),
          ),
        ),
      ),
    ),
  );
  await _run(t);
  return t.state<_PageState>(find.byType(_Page));
}

Future<void> _run(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('a photo folds the written customer into one line, a tap opens it', (t) async {
    final page = await _open(t, phone: '01000000077');
    expect(_fields, findsNWidgets(2));
    page.set(() => page.parts = 1);
    await _run(t);
    expect(_fields, findsNothing);
    expect(find.byKey(_line), findsOneWidget);
    expect(find.textContaining('01000000077'), findsOneWidget);
    await t.tap(find.byKey(_line));
    await _run(t);
    expect(_fields, findsNWidgets(2));
    // The photo is taken away: back to the fields.
    page.set(() => page.parts = 0);
    await _run(t);
    expect(_fields, findsNWidgets(2));
  });

  testWidgets('a short number stays open, and folds only when the rep leaves the field', (t) async {
    final page = await _open(t, phone: '0100');
    page.set(() => page.parts = 1);
    await _run(t);
    expect(find.byKey(_line), findsNothing);
    await t.enterText(_fields.last, '01000000077');
    await _run(t);
    expect(find.byKey(_line), findsNothing, reason: 'still typing');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await _run(t);
    expect(find.byKey(_line), findsOneWidget);
  });

  testWidgets('while it is read: no picker, no photo buttons, no scan button', (t) async {
    final page = await _open(t, phone: '01000000077');
    page.set(() => page.parts = 1);
    await _run(t);
    expect(find.text('افحص'), findsOneWidget);
    page.set(() => page.scanning = true);
    await _run(t);
    expect(find.text('افحص'), findsNothing);
    expect(find.text('الجزء اللي بعده'), findsNothing);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    expect(find.byType(RepScanLine), findsOneWidget);
    expect(find.text('بنقرا الفاتورة'), findsOneWidget);
    await t.tap(find.byKey(_line), warnIfMissed: false);
    await _run(t);
    expect(find.byKey(_line), findsOneWidget, reason: 'read only during the scan');
  });

  testWidgets('no moving line with "remove animations" on', (t) async {
    final page = await _open(t, phone: '01000000077', still: true);
    page.set(() {
      page.parts = 1;
      page.scanning = true;
    });
    await _run(t);
    expect(
      find.descendant(of: find.byType(RepScanLine), matching: find.byType(SlideTransition)),
      findsNothing,
    );
  });

  for (final lang in ['ar', 'en', 'hi']) {
    for (final step in RepScanStep.values) {
      testWidgets('every word is whole: $lang $step at 360 wide and large text', (t) async {
        final page = await _open(
          t,
          phone: '01000000077',
          lang: lang,
          size: const Size(360, 640),
          text: 1.3,
        );
        page.set(() {
          page.parts = 1;
          page.scanning = true;
          page.step = step;
          page.items = const ['سي دي ام شوكولاتة اكياس بابلى 156جم', 'ب', 'ج', 'د', 'هـ'];
        });
        await _run(t);
        expect(t.takeException(), isNull);
        for (final p in t.renderObjectList<RenderParagraph>(
          find.descendant(of: find.byType(RepScanCard), matching: find.byType(RichText)),
        )) {
          expect(p.didExceedMaxLines, isFalse);
        }
        expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(3));
        expect(find.text(AppStrings(lang).repScanMoreItems(2)), findsOneWidget);
      });
    }
  }

  test('only the lines a rule counts are listed, once, by their short name', () {
    ExtractedProductItem line(String name, String barcode) => ExtractedProductItem(
      name: name,
      price: 95,
      quantity: 1,
      barcode: barcode,
      isTargetCompany: true,
    );
    final rule = PromotionalRuleItem.fromMap({
      'id': 'r',
      'conditionType': 'by_spend',
      'minSpend': 150,
      'matchBrandWords': false,
      'selectedProductNames': ['بابلى 156جم'],
      'selectedBarcodes': ['7622202296147'],
    });
    final twice = 'سي دي ام بابلى 15 سي دي ام شوكولاتة بابلى 156جم';
    expect(
      countedItemNames(
        [line(twice, '7622202296147'), line(twice, '7622202296147'), line('أرز', '9990000009991')],
        [
          [rule],
        ],
      ),
      ['سي دي ام شوكولاتة بابلى 156جم'],
    );
    expect(shortItemName('ام اند ام شوكو'), 'ام اند ام شوكو');
    expect(shortItemName(' أرز  1 كجم '), 'أرز 1 كجم');
  });

  test('the web link keeps its card and texts', () {
    final screen = File(
      'lib/features/client_portal/presentation/client_receipt_upload_screen.dart',
    ).readAsStringSync();
    expect(screen, contains('OptimisticReceiptScannerCard('));
    expect(RepScanStep.read.webText, '2/3 جاري قراءة وتدقيق الفاتورة بالذكاء الاصطناعي...');
    expect(RepScanStep.gift.webText, '3/3 جاري حفظ المعاملة وتجهيز الجائزة...');
  });
}
