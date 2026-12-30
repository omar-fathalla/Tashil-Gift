// TAG-281: a button in the rep app is one word, two at most. The web link keeps
// its own texts.
import 'dart:io';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/rep_label.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_strings.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:al_mraay/features/games/presentation/choose_gift_screen.dart';
import 'package:al_mraay/features/games/presentation/direct_gift_claim_screen.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/features/games/presentation/winner_celebration_dialog.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/services/multi_campaign_receipt_evaluator.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/unified_multi_campaign_claim_screen.dart';
import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/design/widgets/button_group.dart' as kit;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as kit show ButtonStyleButton;
import 'package:shared_preferences/shared_preferences.dart';

const _langs = ['ar', 'en', 'hi'];

/// The demo's own button; only an admin sees the demo.
const _demoExit = 'إنهاء الديمو والعودة';

/// Words with a letter in them; numbers, arrows and marks are not words.
int _words(String s) =>
    s.split(RegExp(r'\s+')).where((w) => RegExp(r'\p{L}', unicode: true).hasMatch(w)).length;

Future<void> _show(WidgetTester t, String lang, Widget child, {bool app = true}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(412, 915);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [firestoreProvider.overrideWithValue(FakeFirebaseFirestore())],
      child: MaterialApp(
        locale: Locale(lang),
        supportedLocales: [for (final l in _langs) Locale(l)],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (_, c) => app ? RepAppScope(child: c!) : c!,
        home: child,
      ),
    ),
  );
  await _run(t);
}

Future<void> _run(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

List<String> _buttons(WidgetTester t) => [
  for (final e in find
      .descendant(
        of: find.byWidgetPredicate(
          (w) =>
              w is ButtonStyleButton ||
              w is kit.ButtonStyleButton ||
              w is M3ActionButton ||
              w is kit.ButtonGroup,
        ),
        matching: find.byType(Text),
      )
      .evaluate())
    (e.widget as Text).data ?? '',
];

void _expectShort(WidgetTester t) {
  final all = _buttons(t);
  expect(all, isNotEmpty);
  expect([for (final b in all) if (_words(b) > 2 && b != _demoExit) b], isEmpty);
}

final _win = Builder(
  builder: (c) => GestureDetector(
    onTap: () => showWinnerCelebrationDialog(
      context: c,
      prizeName: 'مج',
      remainingChances: 1,
      wonPrizes: const ['مج'],
      onNextCustomer: () {},
      onNextChance: () {},
    ),
    child: const SizedBox.expand(child: ColoredBox(color: Colors.white)),
  ),
);

class _SilentAudio extends GameAudioService {
  _SilentAudio(super.ref);
  @override
  Future<void> playWinFanfare() async {}
}

/// «All offers» with one offer that fails to be given.
Widget _allOffers() => ProviderScope(
  overrides: [gameAudioServiceProvider.overrideWith((ref) => _SilentAudio(ref))],
  child: UnifiedMultiCampaignClaimScreen(
    bundleGroupId: 'bundle',
    receiptNumber: '123',
    customerPhone: '',
    customerName: '',
    qualifiedCampaigns: [
      for (final id in ['a', 'b'])
        CampaignQualificationResult(
          campaign: EventModel(id: id, eventName: id, targetCompany: 'Co', companySlug: 'co', minimumSpend: 0),
          isQualified: true,
          designatedPrize: 'مج',
        ),
    ],
    debugClaimOps: MultiCampaignClaimOps(
      duplicateMessage: () async => null,
      createReceipt: (_) async {},
      claim: (e) async => e.campaignId == 'b' ? throw Exception('no answer') : null,
    ),
  ),
);

void main() {
  // The test font is about twice as wide as Cairo.
  setUpAll(() async {
    final bytes = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
    for (final weight in ['regular', '500', '600', '700', '800', '900']) {
      await (FontLoader('Cairo_$weight')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  test('every label is two words at most', () {
    for (final l in RepLabel.values) {
      for (final s in [l.ar, l.en, l.hi]) {
        expect(_words(s), inInclusiveRange(1, 2), reason: s);
      }
    }
    for (final lang in _langs) {
      final s = AppStrings(lang);
      final q = RepQueueStrings(lang == 'ar');
      for (final b in [
        s.repAppGallery, s.repAppNextPart, s.repAppClear, s.repSignInByLink, s.repSignInRetry,
        s.repEntrySubmit, s.repCompaniesRefresh, s.repChangeBranch, s.repChangeCompany, s.repSwitchCompany,
        s.repOpenLinkStay, s.repOpenLinkGo, s.repLeaveScanLeave, s.repLeaveScanStay,
        s.repChancesCancelledOk, s.branchFirstChange, s.branchPinOfferNo, s.branchPinOfferYes,
        s.repBranchClear, s.repBranchContinue, s.repGuidePrizesBtn, s.repGuideInvoicesBtn,
        q.checkYes, q.photographAgain, q.told, q.unreadableOk, q.customerHere, q.call, q.close,
        q.actionOpen, q.actionCheck, q.actionWhy, q.tryAgain, q.goOn, q.cancel, q.ok,
      ]) {
        expect(_words(b), inInclusiveRange(1, 2), reason: b);
      }
    }
  });

  for (final lang in _langs) {
    testWidgets('receipt messages ($lang)', (t) async {
      for (final kind in ReceiptIssueKind.values) {
        await _show(t, lang, ReceiptIssueDialog(kind: kind, isArabic: lang == 'ar'));
        _expectShort(t);
        // A message never names a button that is not there.
        expect(find.textContaining('حاول مرة أخرى'), findsNothing);
        expect(find.textContaining('العب الفرصة الباقية'), findsNothing);
      }
    });

    testWidgets('games and win message ($lang)', (t) async {
      for (final game in <Widget>[
        const SpinTheWheelScreen(prizes: ['مج', 'قلم']),
        const ChooseGiftScreen(totalChances: 2, isDemo: true),
        const DirectGiftClaimScreen(prizeName: 'مج'),
      ]) {
        await _show(t, lang, game);
        expect(t.takeException(), isNull);
        _expectShort(t);
      }
      await _show(t, lang, _win);
      await t.tapAt(const Offset(200, 400));
      await _run(t);
      _expectShort(t);
    });

    testWidgets('all offers, first try and retry ($lang)', (t) async {
      await _show(t, lang, _allOffers());
      _expectShort(t);
      expect(find.text(RepLabel.giveAll.or(t.element(find.byType(Scaffold)), '')), findsOneWidget);
      await t.tap(find.byType(FilledButton));
      await _run(t);
      _expectShort(t);
      expect(find.text(RepLabel.retry.or(t.element(find.byType(Scaffold)), '')), findsOneWidget);
      await t.tap(find.byType(TextButton).first);
      await _run(t);
      expect(find.byKey(const Key('multi-claim-leave-confirm')), findsOneWidget);
      _expectShort(t);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('old balance window ($lang)', (t) async {
      final event = EventModel.fromFirestoreMap('Ev1', {
        'eventName': 'مهرجان',
        'targetCompany': 'acme',
        'companySlug': 'acme',
        'branchNames': ['سموحة'],
      });
      await _show(t, lang, CampaignGiftBalanceDialog(event: event));
      _expectShort(t);
    });
  }

  testWidgets('a Hindi phone: the button follows the English message', (t) async {
    await _show(t, 'hi', const ReceiptIssueDialog(kind: ReceiptIssueKind.resumePartial, isArabic: false));
    expect(find.text(RepLabel.playOn.en), findsOneWidget);
    expect(find.textContaining('"${RepLabel.playOn.en}"'), findsOneWidget);
    expect(find.text(RepLabel.playOn.hi), findsNothing);
  });

  testWidgets('the web link keeps its texts', (t) async {
    await _show(
      t,
      'ar',
      const ReceiptIssueDialog(kind: ReceiptIssueKind.resumePartial, isArabic: true),
      app: false,
    );
    expect(find.text('العب الفرصة الباقية'), findsOneWidget);
    expect(find.textContaining('دوس "العب الفرصة الباقية"'), findsOneWidget);
    await _show(t, 'ar', const SpinTheWheelScreen(prizes: ['مج', 'قلم']), app: false);
    expect(find.text('لف العجلة واربح!'), findsOneWidget);
    await _show(t, 'ar', _win, app: false);
    await t.tapAt(const Offset(200, 400));
    await _run(t);
    expect(find.text('سحب الفرصة التالية (متبقي 1)'), findsOneWidget);
    expect(find.text('خروج من غير لعب الفرصة الباقية'), findsOneWidget);
  });
}
