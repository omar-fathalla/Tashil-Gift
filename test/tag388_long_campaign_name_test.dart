// TAG-388: a long Arabic campaign name keeps its first word in the closed
// picker of the rep app. One line of right-to-left text shows its end.
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _long = 'تجربة APK عجلة بهديتين من أول الشهر لآخره';

Widget _view() {
  final strings = AppStrings('ar');
  return RepReceiptCaptureView(
    strings: strings,
    actions: const [],
    title: strings.repWelcomeTitle,
    campaignName: 'x',
    message: strings.repUploadPrompt,
    logoUrl: '',
    minSpendText: null,
    campaigns: [
      RepCampaignOption(id: 'auto', isAuto: true, label: strings.repAutoAllCampaigns),
      const RepCampaignOption(id: 'a', label: _long),
      const RepCampaignOption(id: 'b', label: 'B'),
    ],
    selectedCampaignId: 'a',
    onCampaignSelected: (_) {},
    nameController: TextEditingController(),
    phoneController: TextEditingController(),
    showWhatsappHint: true,
    phoneFormatters: const [],
    onFieldsChanged: () {},
    partCount: 0,
    selectedPart: 0,
    partImageBuilder: (i, {required thumbnail}) => const SizedBox(),
    onCamera: () {},
    onGallery: () {},
    onSyntheticReceipt: null,
    onRemovePart: (_) {},
    onRetake: (_) {},
    onSelectPart: (_) {},
    onAddPart: null,
    onClearAll: () {},
    isScanning: false,
    scanProgress: null,
    scanLabel: 'scan',
    onScan: () {},
    terms: '',
  );
}

void main() {
  for (final app in [true, false]) {
    testWidgets(app ? 'the app shows the first word' : 'the web keeps one line', (t) async {
      t.view.physicalSize = const Size(360, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final page = Scaffold(body: _view());
      await t.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: app ? RepAppScope(child: page) : page,
          ),
        ),
      );
      await t.pump(const Duration(seconds: 1));
      expect(t.takeException(), isNull);
      final field = t
          .stateList<EditableTextState>(find.byType(EditableText))
          .firstWhere((e) => e.widget.controller.text == _long)
          .renderEditable;
      final start = field.getLocalRectForCaret(const TextPosition(offset: 0));
      expect(start.left <= field.size.width + 2 && start.top < field.size.height, app);
      expect(field.maxLines, app ? isNull : 1);
    });
  }
}
