// TAG-173: the wheel claims a gift only for a spin somebody asked for. The
// package used to spin once by itself when the page opened, and its end gave
// away the first slice.
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/games/presentation/game_demo_banner.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/features/games/presentation/winner_celebration_dialog.dart';

const _names = ['كادبوري', 'أوريو', 'كيت كات', 'نوتيلا', 'أولكر', 'جلاكسي'];
const _won = 'تم استلام الجائزة بنجاح';

class _FakeGifts extends CompanyGiftsService {
  _FakeGifts(super.firestore, {this.answerAfter = Duration.zero});
  final Duration answerAfter;
  final List<String> serverPicks = [];
  final List<String> deviceClaims = [];

  @override
  Future<WheelSpinResult> claimWheelSpin({
    required String eventId,
    required String receiptId,
    required List<String> candidates,
    required int spinIndex,
    String? branchId,
    Map<String, dynamic>? receiptPatch,
  }) async {
    final prize = _names[4 - serverPicks.length];
    serverPicks.add(prize);
    if (answerAfter > Duration.zero) await Future<void>.delayed(answerAfter);
    return WheelSpinResult(giftId: 'g', giftName: prize, label: prize);
  }

  @override
  Future<void> decrementCampaignPrize(
    String eventId,
    String prizeIdentifier, {
    String? branchId,
    int count = 1,
    double? unitValue,
    bool? isVoucher,
    String gameType = 'claim',
    String? receiptId,
    Map<String, dynamic>? receiptPatch,
    int? claimSlot,
  }) async {
    deviceClaims.add(prizeIdentifier);
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // The real font: the test font is much wider and overflows the demo banner.
    final font = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
    for (final family in ['Cairo_regular', 'Cairo_500', 'Cairo_600', 'Cairo_700', 'Cairo']) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(font)))).load();
    }
  });

  Future<_FakeGifts> open(
    WidgetTester tester, {
    bool stock = true,
    bool demo = false,
    int chances = 1,
    Duration answerAfter = Duration.zero,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final db = FakeFirebaseFirestore();
    await db.collection('events').doc('e1').set({
      'eventName': 'مهرجان',
      'isAllBranches': false,
      'branchIds': ['b1'],
      'branchNames': ['فرع 1'],
      if (stock)
        'allocatedPrizes': [
          for (final (i, name) in _names.indexed)
            {
              'giftId': 'g$i',
              'name': name,
              'allocatedQuantity': 5,
              'remainingQuantity': 5,
              'branchId': 'b1',
              'branchName': 'فرع 1',
            },
        ],
    });
    final gifts = _FakeGifts(db, answerAfter: answerAfter);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        soundEnabledProvider.overrideWith((ref) => false),
        firestoreProvider.overrideWithValue(db),
        companyGiftsServiceProvider.overrideWithValue(gifts),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: SpinTheWheelScreen(
          eventId: 'e1',
          transactionId: 'r1',
          branchId: 'b1',
          prizes: _names,
          totalChances: chances,
          isDemo: demo,
          enableWhatsAppWinnerNotification: false,
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    return gifts;
  }

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 2; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> press(WidgetTester tester) async {
    await tester.tap(find.byType(M3ActionButton).first);
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> close(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  for (final stock in [true, false]) {
    testWidgets('left open for 30 seconds: nothing is claimed (stock rows: $stock)', (tester) async {
      final gifts = await open(tester, stock: stock);
      await wait(tester, 30);
      expect(gifts.serverPicks, isEmpty);
      expect(gifts.deviceClaims, isEmpty);
      expect(find.text(_won), findsNothing);

      // The chance is still there.
      await press(tester);
      await wait(tester, 16);
      expect(gifts.serverPicks.length + gifts.deviceClaims.length, 1);
      expect(find.text(_won), findsOneWidget);
      await close(tester);
    });
  }

  testWidgets('pressed after 1 second: a full spin, not a jump', (tester) async {
    final gifts = await open(tester);
    await wait(tester, 1);
    await press(tester);
    await wait(tester, 14);
    expect(find.text(_won), findsNothing, reason: 'the spin was cut short');
    await wait(tester, 2);
    expect(find.text(_won), findsOneWidget);
    expect(gifts.serverPicks, [_names[4]]);
    expect(gifts.deviceClaims, isEmpty);
    await close(tester);
  });

  testWidgets('pressed at 13 seconds with a slow server: one claim, the server gift', (tester) async {
    final gifts = await open(tester, answerAfter: const Duration(seconds: 4));
    await wait(tester, 13);
    await press(tester);
    await wait(tester, 3);
    expect(find.text(_won), findsNothing);
    await wait(tester, 17);
    expect(gifts.serverPicks, [_names[4]]);
    expect(gifts.deviceClaims, isEmpty);
    expect(find.text(_won), findsOneWidget);
    expect(find.textContaining(_names[4]), findsWidgets);
    await close(tester);
  });

  testWidgets('two chances: each press is one full spin and one claim', (tester) async {
    final gifts = await open(tester, chances: 2);
    await press(tester);
    await wait(tester, 16);
    expect(gifts.serverPicks, [_names[4]]);
    await tester.tap(find.textContaining('سحب الفرصة التالية'));
    await wait(tester, 20);
    expect(gifts.serverPicks, hasLength(1));
    expect(find.byType(WinnerCelebrationDialog), findsNothing);
    await press(tester);
    await wait(tester, 16);
    expect(gifts.serverPicks, [_names[4], _names[3]]);
    expect(gifts.deviceClaims, isEmpty);
    expect(find.byType(WinnerCelebrationDialog), findsOneWidget);
    await close(tester);
  });

  testWidgets('leaving during the 600ms after the stop: no error', (tester) async {
    final gifts = await open(tester, stock: false);
    await press(tester);
    await tester.pump(const Duration(seconds: 14));
    await tester.pump(const Duration(milliseconds: 100));
    await close(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(gifts.deviceClaims, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo: left alone nothing happens, and a reset cancels the running spin', (tester) async {
    await open(tester, demo: true);
    await wait(tester, 20);
    expect(find.byType(WinnerCelebrationDialog), findsNothing);
    await press(tester);
    await wait(tester, 3);
    tester.widget<GameDemoBanner>(find.byType(GameDemoBanner)).onReset!();
    await wait(tester, 16);
    expect(find.byType(WinnerCelebrationDialog), findsNothing);
    await press(tester);
    await wait(tester, 16);
    expect(find.byType(WinnerCelebrationDialog), findsOneWidget);
    await close(tester);
  });
}
