// TAG-290: in the app the wheel ticks for each slice that passes the pointer,
// until it stops. The web link keeps its fixed 30 ticks.
import 'dart:io';
import 'dart:math' as math;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_fortune_wheel/flutter_fortune_wheel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/features/games/presentation/widgets/prize_wheel.dart';

const _names = ['Mug', 'Pen', 'Bag', 'Cap', 'Cup', 'Box'];

class _Ticks extends GameAudioService {
  _Ticks(super.ref, DateTime Function() now) : super(clock: now);
  final List<DateTime> at = [];

  @override
  Future<void> play(GameSoundEffect effect, {bool triggerHaptic = true}) async {
    if (effect == GameSoundEffect.wheelTick) at.add(clock());
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final font = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
    for (final family in ['Cairo_regular', 'Cairo_500', 'Cairo_600', 'Cairo_700', 'Cairo']) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(font)))).load();
    }
  });

  late _Ticks audio;

  Future<void> open(WidgetTester t, {required bool app}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(412, 915);
    addTearDown(t.view.reset);
    const page = SpinTheWheelScreen(
      eventId: 'e1',
      transactionId: 'r1',
      prizes: _names,
      totalChances: 2,
      isDemo: true,
      enableWhatsAppWinnerNotification: false,
    );
    await t.pumpWidget(ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
        gameAudioServiceProvider.overrideWith((ref) => audio = _Ticks(ref, t.binding.clock.now)),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: app ? const RepAppScope(child: page) : page,
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
  }

  const frame = Duration(milliseconds: 16);

  /// The angle the wheel is really drawn at.
  double drawnAngle(WidgetTester t) {
    final m = t
        .widgetList<Transform>(find.descendant(of: find.byType(FortuneWheel), matching: find.byType(Transform)))
        .firstWhere((w) => w.alignment == Alignment.topLeft)
        .transform;
    return math.atan2(m.entry(1, 0), m.entry(0, 0));
  }

  testWidgets('app: ticks follow the slices, slow down and end with the wheel', (t) async {
    await open(t, app: true);
    final rest = drawnAngle(t);
    int slice() => ((drawnAngle(t) - rest) / (2 * math.pi / _names.length)).round() % _names.length;

    /// 2 when the first two changes are only the wheel being redrawn, else 0.
    var redrawn = 0;

    /// Times at which another slice came under the pointer.
    Future<List<DateTime>> run(Duration time) async {
      final changes = <DateTime>[];
      redrawn = 0;
      final start = slice();
      var last = start;
      for (var d = Duration.zero; d < time; d += frame) {
        await t.pump(frame);
        final now = slice();
        if (now != last) changes.add(t.binding.clock.now());
        last = now;
        // A new spin draws the wheel at slice 0 for one frame. Back on the slice
        // it rested on, no slice has passed yet, so no tick is due.
        if (changes.length == 2 && now == start && changes.last.difference(changes.first) == frame) redrawn = 2;
      }
      return changes;
    }

    for (var spin = 0; spin < 2; spin++) {
      if (spin == 1) audio.at.clear();
      expect(await run(const Duration(seconds: 3)), isEmpty);
      expect(audio.at, isEmpty, reason: 'nobody pressed yet');

      await t.tap(find.byType(M3ActionButton).first);
      final changes = await run(const Duration(milliseconds: 14200));
      final ticks = [...audio.at];
      expect(changes.length, greaterThan(20));
      // An angle exactly on the border rounds either way for a frame or two.
      bool same(DateTime a, DateTime b) => a.difference(b).abs() <= frame * 2;
      final odd = [for (final x in ticks) if (!changes.any((c) => same(c, x))) x];
      expect(odd, isEmpty, reason: 'every tick is a slice that passed');
      expect(same(ticks.last, changes.last), isTrue, reason: 'the sound ends when the last slice passes');
      // Slices that came less than 90 ms after a tick are the only silent ones.
      for (final c in changes.skip(redrawn).where((c) => !ticks.any((x) => same(c, x)))) {
        final before = ticks.lastWhere((x) => x.isBefore(c));
        expect(c.difference(before), lessThan(const Duration(milliseconds: 90)));
      }
      final gaps = [for (var i = 1; i < ticks.length; i++) ticks[i].difference(ticks[i - 1]).inMilliseconds];
      expect(gaps.every((g) => g >= 90), isTrue);
      final tail = gaps.sublist(gaps.length - 5);
      expect(tail, orderedEquals([...tail]..sort()), reason: 'slower and slower');
      expect(tail.last, greaterThan(tail.first * 2));

      // Stopped: a rebuild of the still wheel makes no sound.
      t.element(find.byType(FortuneWheel)).markNeedsBuild();
      await run(const Duration(milliseconds: 500));
      expect(audio.at, ticks);
      if (spin == 0) {
        await run(const Duration(seconds: 2));
        await t.tap(find.textContaining('سحب الفرصة التالية'));
        await run(const Duration(seconds: 1));
        expect(audio.at, ticks);
      }
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('web link: the same 30 ticks, 150 ms apart', (t) async {
    await open(t, app: false);
    expect(t.widget<PrizeWheel>(find.byType(PrizeWheel)).onSliceFocused, isNull);
    await t.tap(find.byType(M3ActionButton).first);
    for (var i = 0; i < 160; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(audio.at, hasLength(30));
    for (var i = 1; i < 30; i++) {
      expect(audio.at[i].difference(audio.at[i - 1]), const Duration(milliseconds: 150));
    }
    await t.pumpWidget(const SizedBox());
  });
}
