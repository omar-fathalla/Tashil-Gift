// TAG-272: the rep app asks the customer before anything is read, and shows the
// terms in its own language. The web link does not change.
import 'dart:io';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/domain/rep_consent.dart';
import 'package:al_mraay/features/client_portal/domain/rep_gift_pick.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_consent_card.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_terms_page.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show FieldValue, Timestamp;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart' as m;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as kit;
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _campaign({String game = 'wheel', List<Map<String, dynamic>> rules = const []}) => {
  'eventName': 'Winter',
  'targetCompany': 'Acme',
  'companySlug': 'acme',
  'isActive': true,
  'isPromoterActive': true,
  'gameType': game,
  'minimumSpend': 250,
  'termsAndConditions': 'OWN-TERMS',
  'isAllBranches': false,
  'branchIds': ['b1'],
  'branchNames': ['Smouha'],
  'promotionalRules': rules,
  'allocatedPrizes': [
    {'giftId': 'g', 'name': 'Mug', 'branchId': 'b1', 'branchName': 'Smouha', 'allocatedQuantity': 5, 'remainingQuantity': 5},
    {'giftId': 'g', 'name': 'Mug', 'branchId': 'b2', 'branchName': 'Other', 'allocatedQuantity': 5, 'remainingQuantity': 5},
  ],
};

final _dated = {
  ..._campaign(),
  'startDate': Timestamp.fromDate(DateTime.utc(2026, 12, 20)),
  'endDate': Timestamp.fromDate(DateTime.utc(2027, 1, 9)),
};

EventModel _event([Map<String, dynamic>? data]) => EventModel.fromFirestoreMap('Ev1', data ?? _campaign());

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<ProviderContainer> _open(WidgetTester t, m.Widget home, {String lang = 'ar', bool app = true, Size size = const Size(360, 780), double text = 1}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final fs = FakeFirebaseFirestore();
  await fs.collection('events').doc('Ev1').set(_campaign());
  final container = ProviderContainer(
    overrides: [
      firestoreProvider.overrideWithValue(fs),
      firebaseAuthProvider.overrideWithValue(
        MockFirebaseAuth(signedIn: true, mockUser: MockUser(isAnonymous: true, uid: 'rep')),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.read(localeProvider.notifier).state = m.Locale(lang);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: app ? RepApp(home: home) : m.MaterialApp(home: home),
    ),
  );
  await _settle(t);
  return container;
}

m.Widget _screen({bool app = true}) => ClientReceiptUploadScreen(
  companySlug: 'acme',
  appHost: app ? RepAppHost(onLoadState: (_) {}, onChangeCompany: () {}) : null,
);

RepReceiptCaptureView _view(WidgetTester t) =>
    t.widget<RepReceiptCaptureView>(find.byType(RepReceiptCaptureView));

bool _ticked(WidgetTester t, m.Key key) => t.widget<kit.CheckboxListTile>(find.byKey(key)).value!;

/// Every text on the terms page, scrolled to the end.
Future<String> _allText(WidgetTester t) async {
  final seen = <String>{};
  for (var i = 0; i < 12; i++) {
    for (final e in find.byType(m.Text).evaluate()) {
      seen.add((e.widget as m.Text).data ?? '');
    }
    await t.drag(find.byType(m.ListView), const Offset(0, -400));
    await t.pump();
  }
  return seen.join('\n');
}

void main() {
  setUpAll(() async {
    final bytes = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
    for (final weight in ['regular', '500', '600', '700', '800', '900']) {
      await (FontLoader('Cairo_$weight')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (size, lang, text) in [
    (const Size(360, 640), 'ar', 1.0),
    (const Size(360, 780), 'en', 1.3),
    (const Size(412, 860), 'hi', 1.0),
  ]) {
    testWidgets('scan is closed until the customer agrees ($lang)', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var agreed = false, marketing = false, scans = 0;
      await _open(
        t,
        m.StatefulBuilder(
          builder: (context, set) => kit.Scaffold(
            body: _capture(
              AppStrings(lang),
              agreed: agreed,
              onScan: () => scans++,
              consent: RepConsentCard(
                strings: AppStrings(lang),
                company: 'Acme',
                agreed: agreed,
                marketing: marketing,
                onAgreed: (v) => set(() => agreed = v),
                onMarketing: (v) => set(() => marketing = v),
                onTerms: () {},
              ),
            ),
          ),
        ),
        lang: lang,
        size: size,
        text: text,
      );
      expect(t.takeException(), isNull);
      final scan = find.text('SCAN');
      expect(_ticked(t, RepConsentCard.agreeKey), isFalse);
      expect(_ticked(t, RepConsentCard.marketingKey), isFalse);
      await t.tap(scan);
      expect(scans, 0);
      // The offers box alone is not enough.
      await t.tap(find.byKey(RepConsentCard.marketingKey));
      await _settle(t);
      await t.tap(scan);
      expect(scans, 0);
      await t.tap(find.byKey(RepConsentCard.agreeKey));
      await _settle(t);
      await t.tap(scan);
      expect(scans, 1);
    });
  }

  testWidgets('the next customer is asked again', (t) async {
    await _open(t, _screen());
    expect(_view(t).canScan, isFalse);
    (_view(t).consent! as RepConsentCard).onAgreed(true);
    (_view(t).consent! as RepConsentCard).onMarketing(true);
    await t.pump();
    expect(_view(t).canScan, isTrue);
    (t.state(find.byType(ClientReceiptUploadScreen)) as dynamic).debugResetFormForNextCustomer();
    await t.pump();
    final card = _view(t).consent! as RepConsentCard;
    expect((card.agreed, card.marketing, _view(t).canScan), (false, false, false));
  });

  testWidgets('after a restart the name comes back, the yes does not', (t) async {
    await _open(t, _screen());
    _view(t).nameController.text = 'Mona';
    (_view(t).consent! as RepConsentCard).onAgreed(true);
    await t.pump(const Duration(seconds: 2));
    await t.pumpWidget(const m.SizedBox());
    await _open(t, _screen());
    expect(_view(t).nameController.text, 'Mona');
    expect(_view(t).canScan, isFalse);
  });

  testWidgets('the web link asks nothing and keeps its terms card', (t) async {
    await _open(t, _screen(app: false), app: false);
    expect(_view(t).consent, isNull);
    expect(_view(t).canScan, isTrue);
    expect(find.text('OWN-TERMS', skipOffstage: false), findsOneWidget);
  });

  testWidgets('the menu opens the terms', (t) async {
    await _open(t, _screen());
    expect(find.text('OWN-TERMS', skipOffstage: false), findsNothing);
    await t.tap(find.byKey(const m.ValueKey(E2eIds.repMenu)));
    await _settle(t);
    await t.tap(find.byKey(const m.ValueKey(E2eIds.repTerms)));
    await _settle(t);
    expect(find.byType(RepTermsPage), findsOneWidget);
  });

  for (final lang in ['ar', 'en', 'hi']) {
    testWidgets('the terms page in $lang', (t) async {
      await _open(t, RepTermsPage(events: [_event(_dated)], currency: 'EGP'), lang: lang, text: 1.3);
      expect(find.text(AppStrings(lang).repTermsDraft), findsOneWidget);
      final all = await _allText(t);
      expect(t.takeException(), isNull);
      for (final part in ['Acme', '20/12/2026', '9/1/2027', 'Smouha', '250', 'Mug', 'OWN-TERMS', '18', 'support@sw-point.com', 'Google', 'Apple', kRepTermsVersion]) {
        expect(all, contains(part));
      }
      expect('Mug'.allMatches(all).length, 1, reason: 'one gift, however many branches');
      expect(all, isNot(matches(RegExp('[٠-٩०-९]'))), reason: 'English digits');
      if (lang != 'ar') {
        expect(all, isNot(matches(RegExp('[\u0621-\u064A]'))));
      }
    });
  }

  test('each game says how its gift is picked', () {
    Map<String, dynamic> rule(String? game) => {'id': '$game', 'conditionType': 'by_spend', 'minSpend': 100, 'gameType': game};
    expect(repGiftPicks(_event(_campaign(game: 'directGift'))), {RepGiftPick.direct});
    expect(repGiftPicks(_event(_campaign(game: 'scratch', rules: [rule(null), rule('chooseGift')]))), {RepGiftPick.scratch, RepGiftPick.choose});
    expect(repGiftPicks(_event({..._campaign(), 'spendLadderMode': 'consuming'})), {RepGiftPick.choose});
    for (final lang in ['ar', 'en', 'hi']) {
      expect({for (final p in RepGiftPick.values) AppStrings(lang).repTermsPick(p)}, hasLength(4));
    }
  });

  test('the proof on the receipt, and what the phone keeps', () {
    const yes = RepConsent(termsVersion: 'v1', marketing: true);
    expect(yes.toReceipt().keys, unorderedEquals(['termsVersion', 'marketing', 'at']));
    expect(yes.toReceipt()['at'], isA<FieldValue>());
    expect(yes.toJson(), {'termsVersion': 'v1', 'marketing': true});
    final back = RepConsent.fromJson(yes.toJson())!;
    expect((back.termsVersion, back.marketing), ('v1', true));
    expect(RepConsent.fromJson(null), isNull);
    expect(const RepConsent().marketing, isFalse);
  });
}

m.Widget _capture(AppStrings strings, {required bool agreed, required m.VoidCallback onScan, required m.Widget consent}) =>
    RepReceiptCaptureView(
      strings: strings,
      title: '',
      campaignName: 'Winter',
      message: '',
      logoUrl: '',
      minSpendText: null,
      actions: const [],
      campaigns: const [],
      selectedCampaignId: null,
      onCampaignSelected: (_) {},
      nameController: m.TextEditingController(text: 'Mona'),
      phoneController: m.TextEditingController(text: '01000000077'),
      showWhatsappHint: false,
      phoneFormatters: const [],
      onFieldsChanged: () {},
      partCount: 1,
      selectedPart: 0,
      partImageBuilder: (_, {required thumbnail}) => const m.SizedBox.expand(),
      onCamera: () {},
      onGallery: () {},
      onSyntheticReceipt: null,
      onRemovePart: (_) {},
      onRetake: (_) {},
      onSelectPart: (_) {},
      onAddPart: (_) {},
      onClearAll: () {},
      isScanning: false,
      scanProgress: null,
      scanLabel: 'SCAN',
      onScan: onScan,
      canScan: agreed,
      consent: consent,
      terms: '',
      fillScreen: true,
    );
