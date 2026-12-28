import 'dart:async';
import 'dart:io';

import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-251: the game sounds are their own file, downloaded when a game opens.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late int players;
  setUp(() {
    players = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.method == 'create') players++;
        return null;
      },
    );
  });

  GameAudioService service(
    Future<void> Function() load, {
    DateTime Function()? clock,
  }) {
    final provider = Provider(
      (ref) => GameAudioService(
        ref,
        loadSounds: load,
        clock: clock ?? DateTime.now,
      ),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container.read(provider);
  }

  test('the download starts with the service and is shared', () async {
    var loads = 0;
    final done = Completer<void>();
    final audio = service(() {
      loads++;
      return done.future;
    });
    expect(loads, 1);
    for (var i = 0; i < 5; i++) {
      await audio.playWheelTick();
    }
    expect(loads, 1);
    expect(audio.soundsReady, isFalse);
    done.complete();
    await pumpEventQueue();
    expect(audio.soundsReady, isTrue);
  });

  test('playing before the sounds arrive is silent and makes no player',
      () async {
    final audio = service(() => Completer<void>().future);
    await audio.playWinFanfare();
    await pumpEventQueue();
    expect(players, 0);
  });

  test('a failed download is quiet, then tried again after the gap', () async {
    var loads = 0;
    var now = DateTime(2026, 12, 28);
    final audio = service(() async {
      loads++;
      if (loads == 1) throw StateError('offline');
    }, clock: () => now);
    await pumpEventQueue();
    expect(audio.soundsReady, isFalse);

    for (var i = 0; i < 30; i++) {
      await audio.playWheelTick();
      await pumpEventQueue();
    }
    expect(loads, 1, reason: 'the ticks of one spin must not each ask again');

    now = now.add(const Duration(seconds: 11));
    await audio.playWheelTick();
    await pumpEventQueue();
    expect(loads, 2);
    expect(audio.soundsReady, isTrue);
  });

  test('nothing imports the sound data normally', () {
    final importers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .expand((f) => f
            .readAsLinesSync()
            .where((l) => l.startsWith('import') && l.contains('game_audio_data.dart')))
        .toList();
    expect(importers, hasLength(1));
    expect(importers.single, contains('deferred as'));
  });
}
