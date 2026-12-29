// TAG-259: the line under the customer's phone follows the campaign's
// WhatsApp switch.
import 'package:al_mraay/core/design/m3_scope.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/campaign_picker_mode.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('showsWhatsappHint', () {
    test('one campaign follows its own switch only', () {
      for (final on in [true, false]) {
        expect(
          showsWhatsappHint(
            autoAll: false,
            selectedEnabled: on,
            offeredEnabled: [on, !on],
          ),
          on,
        );
      }
    });

    test('a campaign saved without the switch counts as on', () {
      expect(
        EventModel.fromFirestoreMap(
          'e1',
          const {},
        ).enableWhatsAppWinnerNotification,
        isTrue,
      );
    });

    test('auto mode shows it when any offered campaign sends', () {
      bool auto(List<bool> offered, {required bool selected}) =>
          showsWhatsappHint(
            autoAll: true,
            selectedEnabled: selected,
            offeredEnabled: offered,
          );
      expect(auto([false, true], selected: false), isTrue);
      expect(auto([false, false], selected: false), isFalse);
    });
  });

  for (final lang in ['ar', 'en']) {
    for (final on in [true, false]) {
      testWidgets('phone field, $lang, switch ${on ? 'on' : 'off'}', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final strings = AppStrings(lang);
        final phone = TextEditingController();
        addTearDown(phone.dispose);
        final name = TextEditingController();
        addTearDown(name.dispose);
        await tester.pumpWidget(
          legacy.MaterialApp(
            home: legacy.Scaffold(
              body: M3Scope(
                child: RepReceiptCaptureView(
                  strings: strings,
                  showWhatsappHint: on,
                  actions: const [],
                  title: 't',
                  campaignName: 'c',
                  message: 'm',
                  logoUrl: '',
                  minSpendText: null,
                  campaigns: const [],
                  selectedCampaignId: null,
                  onCampaignSelected: (_) {},
                  nameController: name,
                  phoneController: phone,
                  phoneFormatters: const [],
                  onFieldsChanged: () {},
                  partCount: 0,
                  selectedPart: 0,
                  partImageBuilder: (_, {required thumbnail}) =>
                      const SizedBox(),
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
                  scanLabel: 's',
                  onScan: () {},
                  terms: '',
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(
          find.text(strings.repPhoneWhatsappHelper),
          on ? findsOneWidget : findsNothing,
        );
        final field = find.byKey(const ValueKey(E2eIds.promoterCustomerPhone));
        await tester.enterText(field, '010');
        expect(phone.text, '010');
        expect(tester.takeException(), isNull);
      });
    }
  }
}
