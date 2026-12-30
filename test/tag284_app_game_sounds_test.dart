import 'dart:io';

import 'package:al_mraay/core/deferred/deferred_part.dart';
import 'package:al_mraay/core/services/game_audio_data.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-284: in the app the game sounds play from files. Android's low latency
/// player refuses bytes, so every game was silent.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const events = StandardMethodCodec();

  late Directory temp;
  late List<MethodCall> calls;
  late int players;
  late bool noSpace;
  late DateTime now;
  late GameAudioService audio;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('tag284');
    AudioCache.instance.loadedFiles.clear();
    calls = [];
    players = 0;
    noSpace = false;
    now = DateTime(2026, 12, 30, 12);
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => noSpace ? throw PlatformException(code: 'no space') : temp.path,
    );
    messenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (_) async => null);
    messenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (call) async {
      calls.add(call);
      final id = (call.arguments as Map)['playerId'];
      if (call.method == 'create') {
        players++;
        messenger.setMockMethodCallHandler(MethodChannel('xyz.luan/audioplayers/events/$id'), (_) async => null);
      }
      if (call.method == 'setSourceUrl') {
        Future(() => messenger.handlePlatformMessage(
              'xyz.luan/audioplayers/events/$id',
              events.encodeSuccessEnvelope({'event': 'audio.onPrepared', 'value': true}),
              (_) {},
            ));
      }
      return null;
    });
    final provider = Provider(
      (ref) => GameAudioService(ref, sounds: DeferredPart('tag284', () async {}), clock: () => now),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    audio = container.read(provider);
    await pumpEventQueue();
  });

  tearDown(() => temp.delete(recursive: true));

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 100));
  List<MethodCall> named(String method) => calls.where((c) => c.method == method).toList();

  /// Waits for the sound itself: writing its file takes longer on a busy
  /// machine than any fixed wait.
  Future<void> started([int times = 1]) async {
    final wait = Stopwatch()..start();
    while (named('resume').length < times && wait.elapsed < const Duration(seconds: 10)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await pumpEventQueue();
  }

  test('every sound plays from a file with the same bytes as the web', () async {
    final expected = {
      GameSoundEffect.wheelTick: GameAudioData.wheelTickBytes,
      GameSoundEffect.winFanfare: GameAudioData.winFanfareBytes,
      GameSoundEffect.scratchReveal: GameAudioData.scratchRevealBytes,
      GameSoundEffect.giftUnlock: GameAudioData.giftUnlockBytes,
      GameSoundEffect.buttonPop: GameAudioData.buttonPopBytes,
      GameSoundEffect.countdown: GameAudioData.countdownBytes,
    };
    expect(expected.keys, unorderedEquals(GameSoundEffect.values));
    for (final MapEntry(key: effect, value: bytes) in expected.entries) {
      calls.clear();
      await audio.play(effect, triggerHaptic: false);
      await started();
      final source = named('setSourceUrl').single.arguments as Map;
      expect(source['isLocal'], isTrue);
      expect(File(source['url'] as String).readAsBytesSync(), bytes, reason: '$effect');
      expect(named('setSourceBytes'), isEmpty);
      expect(named('resume'), hasLength(1), reason: '$effect is started');
    }
  });

  // TAG-295: like Android's low latency player, this one never says it ended.
  test('a sound that was played asks for no more frames', () async {
    await audio.playWheelTick();
    await started();
    expect(named('resume'), hasLength(1));
    expect(SchedulerBinding.instance.transientCallbackCount, 0);
  });

  test('a file Android cleaned away is written again', () async {
    await audio.playWheelTick();
    await started();
    final path = (named('setSourceUrl').single.arguments as Map)['url'] as String;
    File(path).deleteSync();
    await audio.playWheelTick();
    await started(2);
    expect(File(path).existsSync(), isTrue);
    expect(players, 1);
  });

  test('a file that cannot be written: quiet, and no new player on every tick', () async {
    noSpace = true;
    await audio.playWheelTick();
    await settle();
    for (var i = 0; i < 30; i++) {
      await audio.playWheelTick();
      await pumpEventQueue();
    }
    expect(players, 1);

    noSpace = false;
    now = now.add(const Duration(seconds: 11));
    await audio.playWheelTick();
    await started();
    expect(players, 2);
    expect(named('resume'), hasLength(1));
    expect(SchedulerBinding.instance.transientCallbackCount, 0, reason: 'the player made after a failure too');
  });
}
