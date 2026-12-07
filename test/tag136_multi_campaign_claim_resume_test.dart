// TAG-136: multi-campaign claim — resume the claim when the create reached the
// server and its answer was lost, and confirm before leaving after a partial
// failure.

import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/services/multi_campaign_receipt_evaluator.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/multi_campaign_claim_runner.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/unified_multi_campaign_claim_screen.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

MultiCampaignClaimEntry _entry(String id, {bool consuming = false}) => MultiCampaignClaimEntry(
      campaignId: id,
      campaignName: 'name-$id',
      receiptId: 'rcpt_${id}_123',
      consuming: consuming,
      prizeSummary: 'name-$id: gift',
    );

FirebaseException _denied() =>
    FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied', message: 'denied');

FirebaseFunctionsException _notFound() =>
    FirebaseFunctionsException(code: 'not-found', message: 'Receipt not found');

FirebaseFunctionsException _alreadyClaimed() => FirebaseFunctionsException(
      code: 'failed-precondition',
      message: 'This receipt was already claimed.',
      details: {'reason': 'already_claimed'},
    );

FirebaseFunctionsException _noStock() => FirebaseFunctionsException(
      code: 'failed-precondition',
      message: 'insufficient',
      details: {'reason': 'insufficient_stock'},
    );

class _Backend {
  final creates = <String>[];
  final claims = <String>[];
  final createErrors = <String, Object>{};
  final claimErrors = <String, Object>{};
  int dupChecks = 0;
  String? dupMessage;

  Future<void> create(MultiCampaignClaimEntry e) async {
    creates.add(e.campaignId);
    final err = createErrors[e.campaignId];
    if (err != null) throw err;
  }

  Future<void> claim(MultiCampaignClaimEntry e) async {
    claims.add(e.campaignId);
    final err = claimErrors[e.campaignId];
    if (err != null) throw err;
  }

  MultiCampaignClaimRunner runner() => MultiCampaignClaimRunner(createReceipt: create, claim: claim);

  MultiCampaignClaimOps ops() => MultiCampaignClaimOps(
        duplicateMessage: () async {
          dupChecks++;
          return dupMessage;
        },
        createReceipt: create,
        claim: claim,
      );
}

class _SilentAudio extends GameAudioService {
  _SilentAudio(super.ref);
  @override
  Future<void> playWinFanfare() async {}
}

CampaignQualificationResult _qualified(String id) => CampaignQualificationResult(
      campaign: EventModel(
        id: id,
        eventName: 'name-$id',
        targetCompany: 'Co',
        companySlug: 'co',
        minimumSpend: 0,
      ),
      isQualified: true,
      designatedPrize: 'gift-$id',
    );

void main() {
  group('runner', () {
    test('create permission-denied then a successful claim counts as claimed', () async {
      final b = _Backend()..createErrors['a'] = _denied();
      final entries = [_entry('a')];
      expect(await b.runner().run(entries), isTrue);
      expect(b.claims, ['a']);
      expect(entries[0].stage, MultiCampaignClaimStage.claimed);
      expect(entries[0].error, isNull);
    });

    test('create permission-denied and claim not-found keeps the create error', () async {
      final createErr = _denied();
      final b = _Backend()
        ..createErrors['a'] = createErr
        ..claimErrors['a'] = _notFound();
      final entries = [_entry('a')];
      expect(await b.runner().run(entries), isFalse);
      expect(entries[0].stage, MultiCampaignClaimStage.pending);
      expect(entries[0].error, same(createErr));
    });

    test('create permission-denied and claim already_claimed counts as claimed', () async {
      final b = _Backend()
        ..createErrors['a'] = _denied()
        ..claimErrors['a'] = _alreadyClaimed();
      final entries = [_entry('a')];
      expect(await b.runner().run(entries), isTrue);
      expect(entries[0].stage, MultiCampaignClaimStage.claimed);
    });

    test('create permission-denied and a stock failure shows the claim error', () async {
      final stock = _noStock();
      final b = _Backend()
        ..createErrors['a'] = _denied()
        ..claimErrors['a'] = stock;
      final entries = [_entry('a')];
      expect(await b.runner().run(entries), isFalse);
      expect(entries[0].error, same(stock));
    });

    test('any other create error does not call the claim', () async {
      final b = _Backend()..createErrors['a'] = FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
      final entries = [_entry('a')];
      expect(await b.runner().run(entries), isFalse);
      expect(b.claims, isEmpty);
      expect(MultiCampaignClaimRunner.started(entries), isTrue);
    });

    test('a consuming campaign never claims after permission-denied', () async {
      final b = _Backend()..createErrors['a'] = _denied();
      final entries = [_entry('a', consuming: true)];
      expect(await b.runner().run(entries), isFalse);
      expect(b.claims, isEmpty);
    });

    test('leaveNeedsConfirm: not before any attempt, yes after a partial failure, not when all done', () async {
      expect(MultiCampaignClaimRunner.leaveNeedsConfirm(null), isFalse);
      final b = _Backend()..claimErrors['b'] = _noStock();
      final entries = [_entry('a'), _entry('b')];
      expect(MultiCampaignClaimRunner.leaveNeedsConfirm(entries), isFalse);
      await b.runner().run(entries);
      expect(MultiCampaignClaimRunner.leaveNeedsConfirm(entries), isTrue);
      b.claimErrors.clear();
      await b.runner().run(entries);
      expect(MultiCampaignClaimRunner.leaveNeedsConfirm(entries), isFalse);
    });
  });

  group('screen', () {
    late _Backend backend;
    late List<String> popped;

    Future<void> pumpScreen(WidgetTester tester) async {
      popped = [];
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [gameAudioServiceProvider.overrideWith((ref) => _SilentAudio(ref))],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () async {
                      await Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => UnifiedMultiCampaignClaimScreen(
                          bundleGroupId: 'bundle',
                          receiptNumber: '123',
                          customerPhone: '',
                          customerName: '',
                          qualifiedCampaigns: [_qualified('a'), _qualified('b')],
                          debugClaimOps: backend.ops(),
                        ),
                      ));
                      popped.add('popped');
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Finder confirmButton() => find.byType(FilledButton);

    Future<void> claimOnce(WidgetTester tester) async {
      await tester.tap(confirmButton());
      await tester.pumpAndSettle();
      // Dismiss the partial-failure snackbar.
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    }

    final exits = <String, Future<void> Function(WidgetTester)>{
      'app bar back': (t) => t.tap(find.byTooltip('الرجوع لرفع الفاتورة')),
      'cancel': (t) => t.tap(find.text('إلغاء')),
      'back to upload': (t) => t.tap(find.text('الرجوع وتصوير / رفع فاتورة أخرى')),
      'system back': (t) async {
        final dynamic state = t.state(find.byType(Navigator).last);
        await (state as NavigatorState).maybePop();
      },
    };

    for (final exit in exits.entries) {
      testWidgets('${exit.key}: confirms after a partial failure, stay is the default', (tester) async {
        backend = _Backend()..claimErrors['b'] = _noStock();
        await pumpScreen(tester);
        await claimOnce(tester);

        await exit.value(tester);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('multi-claim-leave-confirm')), findsOneWidget);
        expect(find.textContaining('«name-b»'), findsOneWidget);
        final stay = tester.widget<FilledButton>(find.byKey(const Key('multi-claim-leave-stay')));
        expect(stay.autofocus, isTrue);

        await tester.tap(find.byKey(const Key('multi-claim-leave-stay')));
        await tester.pumpAndSettle();
        expect(popped, isEmpty);
        expect(find.byType(UnifiedMultiCampaignClaimScreen), findsOneWidget);

        await exit.value(tester);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('multi-claim-leave-anyway')));
        await tester.pumpAndSettle();
        expect(popped, ['popped']);
      });

      testWidgets('${exit.key}: leaves without confirm before any attempt', (tester) async {
        backend = _Backend();
        await pumpScreen(tester);
        await exit.value(tester);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('multi-claim-leave-confirm')), findsNothing);
        expect(popped, ['popped']);
      });
    }

    testWidgets('lost create answer: the retry skips the duplicate check and claims', (tester) async {
      backend = _Backend()
        ..createErrors['a'] = FirebaseException(plugin: 'cloud_firestore', code: 'unavailable')
        ..createErrors['b'] = FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
      await pumpScreen(tester);
      await claimOnce(tester);
      expect(backend.dupChecks, 1);
      expect(backend.claims, isEmpty);

      // The creates did reach the server: a second create is refused, and the
      // duplicate check would now find this bundle's own receipts.
      backend
        ..dupMessage = 'duplicate'
        ..createErrors['a'] = _denied()
        ..createErrors['b'] = _denied();
      expect(find.text('إعادة المحاولة للعروض اللي ماتصرفتش'), findsOneWidget);
      await tester.tap(confirmButton());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(backend.dupChecks, 1);
      expect(backend.claims, ['a', 'b']);
    });
  });
}
