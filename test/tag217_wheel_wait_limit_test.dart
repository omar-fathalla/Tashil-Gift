// TAG-217: the server records a spin but never answers. The button must come
// back with a message, and the next press must show the same recorded gift.
import 'dart:async';

import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Records the gift like the server does. The first answer comes only when
/// [late] completes, long after the screen gave up.
class _Server extends CompanyGiftsService {
  _Server(FakeFirebaseFirestore super.db, this.chances);
  final int chances;
  final late = Completer<void>();
  final won = <String>[];
  final indexes = <int>[];

  @override
  Future<WheelSpinResult> claimWheelSpin({
    required String eventId,
    required String receiptId,
    required List<String> candidates,
    required int spinIndex,
    String? branchId,
    Map<String, dynamic>? receiptPatch,
  }) async {
    indexes.add(spinIndex);
    if (won.length <= spinIndex) won.add(won.isEmpty ? 'هدية gold' : 'هدية cup');
    final label = won[spinIndex];
    if (indexes.length == 1) await late.future;
    return WheelSpinResult(label: label, giftName: label, giftId: '', remainingChances: chances - spinIndex - 1);
  }
}

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<_Server> open(WidgetTester tester, {required int chances}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 780);
    addTearDown(tester.view.reset);
    final db = FakeFirebaseFirestore();
    final event = EventModel(
      id: 'e1',
      eventName: 'مهرجان',
      targetCompany: 'شركة',
      minimumSpend: 0,
      requiredProducts: const [],
      gameType: 'wheel',
      branchIds: const ['b1'],
      branchNames: const ['فرع b1'],
      allocatedPrizes: [
        for (final g in ['gold', 'cup'])
          AllocatedPrize(
              giftId: g, name: 'هدية $g', allocatedQuantity: 5, remainingQuantity: 5, branchId: 'b1', branchName: 'فرع b1'),
      ],
    );
    await db.collection('events').doc('e1').set(event.toFirestore());
    final server = _Server(db, chances);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        soundEnabledProvider.overrideWith((ref) => false),
        firestoreProvider.overrideWithValue(db),
        companyGiftsServiceProvider.overrideWithValue(server),
      ],
      child: MaterialApp(
        home: SpinTheWheelScreen(
          eventId: 'e1',
          transactionId: 'r1',
          branchId: 'b1',
          prizes: const ['هدية gold', 'هدية cup'],
          totalChances: chances,
          enableWhatsAppWinnerNotification: false,
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    return server;
  }

  Future<void> seconds(WidgetTester tester, int n) async {
    for (var i = 0; i < n * 2; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  final lost = find.textContaining('النت فصل وقت اللفة');
  final loading = find.byWidgetPredicate((w) => w is M3ActionButton && w.isLoading);

  for (final chances in [1, 2]) {
    testWidgets('an answer that never comes gives the button back ($chances chances)', (tester) async {
      final server = await open(tester, chances: chances);
      await tester.tap(find.byType(M3ActionButton).first);
      await seconds(tester, 3);
      expect(loading, findsOneWidget);
      await seconds(tester, 5);
      expect(loading, findsOneWidget, reason: 'still inside the limit');
      await seconds(tester, 14);
      expect(lost, findsOneWidget);
      expect(loading, findsNothing);
      expect(server.indexes, [0], reason: 'a timeout is not retried behind the rep');

      await tester.tap(find.text('لف تاني'));
      await seconds(tester, 3);
      // The first answer lands now: it must not change anything.
      server.late.complete();
      await seconds(tester, 16);
      expect(server.indexes, [0, 0]);
      expect(server.won, ['هدية gold'], reason: 'one press, one gift');
      expect(find.textContaining('هدية gold'), findsWidgets);
      expect(find.byKey(const ValueKey('chances_cancelled_ok')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
