// TAG-304 (rep app): the win message keeps its buttons in view and says what
// the stock row says; gift names keep their own direction; the scratch card
// does not tell the gift to a screen reader early. The web link is as before.
import 'dart:io';

import 'package:al_mraay/core/design/bidi.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/localization/rep_label.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/games/presentation/choose_gift_screen.dart';
import 'package:al_mraay/features/games/presentation/scratch_card_screen.dart';
import 'package:al_mraay/features/games/presentation/winner_celebration_dialog.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scratcher/scratcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Silent extends GameAudioService {
  _Silent(super.ref);
  @override
  Future<void> play(GameSoundEffect effect, {bool triggerHaptic = true}) async {}
}

/// The demo banner, which no real receipt shows, needs more than 411.
const wide = Size(500, 900);

const _long = 'طقم هدايا مهرجان السعادة الكبير فيه مج حراري وكوباية وشنطة ومفكرة وقلم معدن 25 سم';

Future<void> _show(
  WidgetTester t,
  Widget page, {
  String lang = 'ar',
  bool app = true,
  Size size = const Size(411, 891),
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
        gameAudioServiceProvider.overrideWith(_Silent.new),
        localeProvider.overrideWith((ref) => Locale(lang)),
      ],
      child: MaterialApp(
        locale: Locale(lang),
        supportedLocales: const [Locale('ar'), Locale('en'), Locale('hi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (_, c) => app ? RepAppScope(child: c!) : c!,
        home: page,
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 700));
}

Widget _win(String name, {int left = 0, AllocatedPrize? row}) => Scaffold(
  body: WinnerCelebrationDialog(
    prizeName: name,
    onNextCustomer: () {},
    remainingChances: left,
    wonPrizes: [name],
    onNextChance: () {},
    whatsappEnabled: true,
    recipientPhone: '01000000000',
    stockRow: row,
  ),
);

AllocatedPrize _row(String name, {String id = 'g', String type = 'product', double value = 0}) => AllocatedPrize(
  giftId: id,
  name: name,
  allocatedQuantity: 9,
  remainingQuantity: 9,
  giftType: type,
  unitValue: value,
);

void main() {
  setUpAll(() async {
    final loader = FontLoader('Cairo');
    for (final f in Directory('assets/fonts/cairo_static').listSync().whereType<File>()) {
      if (f.path.endsWith('.ttf')) loader.addFont(f.readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await loader.load();
  });

  for (final size in const [Size(411, 891), Size(360, 640)]) {
    for (final lang in ['ar', 'en', 'hi']) {
      testWidgets('both buttons are in view at $size in $lang', (t) async {
        await _show(t, _win(_long, left: 1), lang: lang, size: size);
        expect(t.takeException(), isNull);
        final context = t.element(find.byType(WinnerCelebrationDialog));
        expect(find.text(RepLabel.nextChance.or(context, '-')).hitTestable(), findsOneWidget);
        expect(find.byKey(const ValueKey('leave_chances')).hitTestable(), findsOneWidget);

        await _show(t, _win(_long), lang: lang, size: size);
        expect(t.takeException(), isNull);
        final done = RepLabel.done.or(t.element(find.byType(WinnerCelebrationDialog)), '-');
        expect(find.text(done).hitTestable(), findsOneWidget);
      });
    }
  }

  for (final app in [true, false]) {
    testWidgets('TAG-387: the paper ${app ? 'stops in the app' : 'keeps falling on the web'}', (t) async {
      Finder paper() => find.byWidgetPredicate(
        (w) => w is CustomPaint && '${w.painter.runtimeType}' == '_ConfettiPainter',
      );
      await _show(t, _win('مج'), app: app);
      expect(paper(), findsOneWidget);
      await t.pump(const Duration(seconds: 9));
      await t.pump();
      expect(paper(), app ? findsNothing : findsOneWidget);
      expect(t.binding.transientCallbackCount, app ? 0 : greaterThan(0));
    });
  }

  testWidgets('the web keeps one scrolling column', (t) async {
    await _show(t, _win(_long, left: 1), app: false);
    expect(
      find.descendant(of: find.byType(SingleChildScrollView), matching: find.byKey(const ValueKey('leave_chances'))),
      findsOneWidget,
    );
  });

  group('type and value from the stock row', () {
    final ar = AppStrings.fromLocale('ar');
    testWidgets('a voucher whose name says nothing', (t) async {
      await _show(t, _win('كارت 100', row: _row('كارت 100', type: 'voucher', value: 100)));
      expect(find.text(ar.gameWorth('100')), findsOneWidget);
      expect(find.text(ar.winnerVoucherApproved), findsOneWidget);
      expect(find.text(ar.winnerTakeFromRep), findsNothing);
    });
    testWidgets('a product with a voucher word in its name', (t) async {
      await _show(t, _win('علبة قسيمة 50', row: _row('علبة قسيمة 50')));
      expect(find.text(ar.gameWorth('50')), findsNothing);
      expect(find.text(ar.winnerTakeFromRep), findsOneWidget);
    });
    testWidgets('no row, or the web: the words decide as before', (t) async {
      await _show(t, _win('قسيمة 50'));
      expect(find.text(ar.gameWorth('50')), findsOneWidget);
      await _show(t, _win('قسيمة 50', row: _row('قسيمة 50')), app: false);
      expect(find.text(ar.gameWorth('50')), findsOneWidget);
    });
    test('found by id, then by the whole name as shown', () {
      final card = _row('كارت', id: 'c', type: 'voucher', value: 100);
      final rows = [_row('مج'), card];
      expect(AllocatedPrize.rowOf(rows, 'مج', giftId: 'c'), card);
      expect(AllocatedPrize.rowOf(rows, 'كارت'), card);
      expect(AllocatedPrize.rowOf(rows, EventModel.wheelLabelOf(card)), card);
      expect(AllocatedPrize.rowOf(rows, 'كار'), isNull);
      expect(AllocatedPrize.rowOf(rows, ''), isNull);
      expect(AllocatedPrize.rowOf(const [], 'مج'), isNull);
    });
    test('two branches: one answer, or none when they disagree', () {
      final card = _row('كارت 100', id: 'c', type: 'voucher', value: 100);
      expect(AllocatedPrize.rowOf([card, card.copyWith(branchId: 'b2')], 'كارت 100'), card);
      expect(AllocatedPrize.rowOf([card, card.copyWith(giftType: 'product')], 'كارت 100'), isNull);
      expect(AllocatedPrize.rowOf([card, card.copyWith(unitValue: 50)], '', giftId: 'c'), isNull);
    });
  });

  group('gift name direction', () {
    test('first letter decides', () {
      expect(Bidi.directionOf('25 مج Mug'), TextDirection.rtl);
      expect(Bidi.directionOf('(2) Mug مج'), TextDirection.ltr);
      expect(Bidi.directionOf('मग'), TextDirection.ltr);
      expect(Bidi.directionOf('100'), isNull);
    });
    for (final (lang, name, own) in [
      ('en', _long, TextDirection.rtl),
      ('ar', 'Big insulated steel travel mug with lid 500 ml', TextDirection.ltr),
    ]) {
      testWidgets('choose gift in $lang: two lines, its own direction', (t) async {
        await _show(t, ChooseGiftScreen(eventId: 'e', prizes: [name, 'Pen'], isDemo: true), lang: lang, size: wide);
        final card = t.widget<Text>(find.text(name).first);
        expect((card.maxLines, card.textDirection), (2, own));
        await t.tap(find.text(name).first);
        await t.pump(const Duration(milliseconds: 700));
        expect(t.takeException(), isNull);
        final bar = t.widget<Text>(find.text(name).last);
        expect((bar.maxLines, bar.textDirection), (2, own));
        expect(bar.textAlign, lang == 'ar' ? TextAlign.right : TextAlign.left);
      });
    }
    testWidgets('the web choose page is as before', (t) async {
      await _show(t, const ChooseGiftScreen(eventId: 'e', prizes: [_long, 'Pen'], isDemo: true), app: false, size: wide);
      final card = t.widget<Text>(find.text(_long).first);
      expect((card.maxLines, card.textDirection), (1, null));
    });
  });

  testWidgets('scratch: the gift is read out only after it is scratched', (t) async {
    final handle = t.ensureSemantics();
    const page = ScratchCardScreen(eventId: 'e', prizes: ['مج'], isDemo: true);
    await _show(t, page, size: wide);
    expect(find.text('مج'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('مج')), findsNothing);
    t.widget<Scratcher>(find.byType(Scratcher)).onThreshold!();
    await t.pump(const Duration(milliseconds: 700));
    Navigator.of(t.element(find.byType(WinnerCelebrationDialog))).pop();
    await t.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel(RegExp('مج')), findsOneWidget);
    await _show(t, page, app: false, size: wide);
    expect(find.bySemanticsLabel(RegExp('مج')), findsOneWidget);
    handle.dispose();
  });
}
