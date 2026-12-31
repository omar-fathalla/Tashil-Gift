// TAG-302: while every unsent receipt waits for its campaign, the list page and
// the home card do not say that they are being sent.
import 'dart:io';

import 'package:al_mraay/core/design/m3_scope.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_controller.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_item.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_lock.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_pages.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_store.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rep_queue_native/rep_queue_native.dart';

class _Cipher implements RepQueueCipher {
  @override
  Future<Uint8List> seal(Uint8List plain) async => plain;
  @override
  Future<Uint8List> open(Uint8List sealed) async => sealed;
}

class _Back implements RepQueueBack {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('nothing is sent here');
}

class _Queue extends RepQueueController {
  _Queue(this.strings, RepQueueStore store)
    : super(
        store: store,
        server: _Back(),
        native: RepQueueNative(),
        schedule: ({bool fresh = false}) async {},
        lock: RepQueueLock(name: 'tag302-${_n++}'),
      );
  static int _n = 0;
  final RepQueueStrings strings;
  @override
  RepQueueStrings stringsOf(BuildContext context) => strings;
}

void main() {
  late Directory dir;
  setUpAll(() async {
    final bytes = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
    for (final family in ['Cairo', 'Cairo_regular', 'Cairo_500', 'Cairo_600', 'Cairo_700']) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  setUp(() => dir = Directory.systemTemp.createTempSync('tag302'));
  tearDown(() => dir.deleteSync(recursive: true));

  const paused = RepQueueStatus.campaignPaused;
  const waiting = RepQueueStatus.waiting;
  for (final lang in ['ar', 'en', 'hi']) {
    final s = RepQueueStrings(lang);
    for (final (name, online, statuses, note, title) in [
      ('all paused', true, [paused, paused], s.listPaused, s.pausedTitle(2)),
      ('paused, and one in turn', true, [paused, waiting], s.listSending, s.sendingTitle(2)),
      ('one arrived, the rest paused', true, [paused, RepQueueStatus.arrived], s.listPaused, s.readyTitle(1)),
      ('no internet', false, [paused, paused], s.listOffline, s.waitingTitle(2)),
    ]) {
      testWidgets('$name, $lang', (t) async {
        t.view.physicalSize = const Size(360, 780);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final queue = _Queue(s, RepQueueStore(dir, _Cipher()));
        await t.runAsync(() async {
          for (final (i, status) in statuses.indexed) {
            final item = RepQueueItem(
              id: 'cap-$i',
              uid: 'rep-anon',
              slug: 'acme',
              campaignId: 'acme-1',
              campaignName: 'acme',
              auto: false,
              cutoffMs: null,
              capturedAtMs: DateTime.utc(2026, 12, 30, 8, i).millisecondsSinceEpoch,
              sha256: ['$i'],
              name: 'منى',
              phone: '01000000482',
            )..status = status;
            await queue.store.add(item, [Uint8List(1)]);
          }
          await queue.debugEnable(online: online);
        });

        Widget page(Widget child) => MaterialApp(
          theme: ThemeData(fontFamily: 'Cairo'),
          home: Directionality(
            textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: M3Scope(child: child),
          ),
        );
        await t.pumpWidget(page(RepQueueListPage(queue: queue, formStarted: () => false)));
        await t.pump();
        for (final text in [s.listPaused, s.listSending, s.listOffline]) {
          expect(find.text(text), text == note ? findsOneWidget : findsNothing, reason: text);
        }
        expect(t.takeException(), isNull);

        await t.pumpWidget(
          page(Scaffold(body: Builder(builder: (c) => queue.homeCard(c, formStarted: () => false)!))),
        );
        await t.pump();
        expect(find.text(title), findsOneWidget);
        expect(t.takeException(), isNull);
        // Signing out still counts the paused ones.
        expect(queue.notSent, statuses.where((x) => x != RepQueueStatus.arrived).length);
      });
    }
  }
}
