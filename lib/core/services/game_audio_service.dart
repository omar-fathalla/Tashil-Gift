import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audioplayers/audioplayers.dart';
import '../deferred/deferred_part.dart';
import 'game_audio_data.dart' deferred as audio_data;

/// Provider for enabling/disabling game sound effects globally.
final soundEnabledProvider = StateProvider<bool>((ref) => true);

/// Provider for managing master game volume (0.0 to 1.0).
final soundVolumeProvider = StateProvider<double>((ref) => 0.85);

/// Provider for the singleton GameAudioService.
final gameAudioServiceProvider = Provider<GameAudioService>((ref) {
  final service = GameAudioService(ref);
  ref.onDispose(() => service.dispose());
  return service;
});

enum GameSoundEffect {
  wheelTick,
  winFanfare,
  scratchReveal,
  giftUnlock,
  buttonPop,
  countdown,
}

/// The embedded sounds, one download for the whole page (TAG-251).
final DeferredPart gameSoundsPart =
    DeferredPart('sounds', audio_data.loadLibrary);

/// Centralized Audio & Sound System for Material Design 3 and Interactive Games.
/// Fully freeze-proof and optimized for Web, Mobile, and Desktop.
///
/// The sounds are embedded in the code (0.3 MB) as their own file, outside
/// main.dart.js (TAG-251). They start downloading when the service is created,
/// which is when a game opens. Until they arrive the game is silent: nothing
/// waits for them and a failed download is not shown.
class GameAudioService {
  final Ref _ref;
  final Map<GameSoundEffect, AudioPlayer> _cachedPlayers = {};

  GameAudioService(
    this._ref, {
    @visibleForTesting DeferredPart? sounds,
    @visibleForTesting this.clock = DateTime.now,
  }) : _sounds = sounds ?? gameSoundsPart {
    unawaited(_load());
  }

  final DeferredPart _sounds;
  final DateTime Function() clock;
  DateTime? _failedAt;

  /// Off the web: the last time each sound failed to play.
  final Map<GameSoundEffect, DateTime> _playFailedAt = {};

  /// The wheel plays a tick every 150 ms: without a gap, a phone that lost its
  /// connection would ask for the file on every tick.
  static const Duration _retryGap = Duration(seconds: 10);

  /// After a failure a later [play] starts the download again.
  Future<void> _load() async {
    if (_sounds.isLoaded) return;
    final failedAt = _failedAt;
    if (failedAt != null && clock().difference(failedAt) < _retryGap) return;
    try {
      await _sounds.load();
    } catch (e) {
      debugPrint('Game sounds not downloaded: $e');
      _failedAt = clock();
    }
  }

  static const Map<GameSoundEffect, String> _assetNames = {
    GameSoundEffect.wheelTick: 'wheel_tick.wav',
    GameSoundEffect.winFanfare: 'win_fanfare.wav',
    GameSoundEffect.scratchReveal: 'scratch_reveal.wav',
    GameSoundEffect.giftUnlock: 'gift_unlock.wav',
    GameSoundEffect.buttonPop: 'button_pop.wav',
    GameSoundEffect.countdown: 'countdown.wav',
  };

  /// Returns the data URL (web) or the packed file (app) of an effect
  Source _getSourceForEffect(GameSoundEffect effect) {
    if (kIsWeb) {
      // On Web, Base64 Data URL is decoded directly by HTML5 Audio without network latency
      switch (effect) {
        case GameSoundEffect.wheelTick:
          return UrlSource(audio_data.GameAudioData.wheelTickDataUrl);
        case GameSoundEffect.winFanfare:
          return UrlSource(audio_data.GameAudioData.winFanfareDataUrl);
        case GameSoundEffect.scratchReveal:
          return UrlSource(audio_data.GameAudioData.scratchRevealDataUrl);
        case GameSoundEffect.giftUnlock:
          return UrlSource(audio_data.GameAudioData.giftUnlockDataUrl);
        case GameSoundEffect.buttonPop:
          return UrlSource(audio_data.GameAudioData.buttonPopDataUrl);
        case GameSoundEffect.countdown:
          return UrlSource(audio_data.GameAudioData.countdownDataUrl);
      }
    }
    // Off the web the same sounds are packed in the app (assets/audio). The
    // plugin copies each one to its cache once: Android's low latency player
    // reads files and URLs, never bytes (TAG-284).
    return AssetSource('audio/${_assetNames[effect]!}');
  }

  AudioPlayer? _getOrCreatePlayer(GameSoundEffect effect) {
    if (_cachedPlayers.containsKey(effect)) {
      return _cachedPlayers[effect];
    }
    try {
      final player = AudioPlayer();
      // TAG-295: the default updater asks for a frame on every frame until the
      // sound says it ended. Android's low latency player never says so, and
      // the idle page kept drawing. Nothing here reads the position.
      player.positionUpdater = null;
      player.setPlayerMode(PlayerMode.lowLatency);
      player.setReleaseMode(ReleaseMode.stop);
      _cachedPlayers[effect] = player;
      return player;
    } catch (e) {
      debugPrint('AudioPlayer initialization notice for $effect: $e');
      return null;
    }
  }

  /// Plays a specific game sound effect with current volume and enabled settings.
  /// Non-blocking and freeze-proof with timeout safety.
  Future<void> play(GameSoundEffect effect, {bool triggerHaptic = true}) async {
    final isEnabled = _ref.read(soundEnabledProvider);
    if (!isEnabled) return;

    final volume = _ref.read(soundVolumeProvider);

    // Coordinate subtle Material tactile haptic feedback
    if (triggerHaptic) {
      try {
        if (effect == GameSoundEffect.winFanfare || effect == GameSoundEffect.giftUnlock) {
          HapticFeedback.heavyImpact();
        } else if (effect == GameSoundEffect.wheelTick || effect == GameSoundEffect.buttonPop) {
          HapticFeedback.selectionClick();
        } else {
          HapticFeedback.mediumImpact();
        }
      } catch (_) {}
    }

    if (!_sounds.isLoaded) {
      unawaited(_load());
      return;
    }

    // Fire-and-forget execution so the UI NEVER blocks or freezes
    unawaited(_executeAudioPlay(effect, volume).catchError((e) {
      debugPrint('Audio playback handled notice for $effect: $e');
    }));
  }

  Future<void> _executeAudioPlay(GameSoundEffect effect, double volume) async {
    // A sound that failed stays silent for the gap: without it, every tick of
    // a spin would make a new player and fail again (TAG-284).
    final failedAt = _playFailedAt[effect];
    if (failedAt != null && clock().difference(failedAt) < _retryGap) return;
    try {
      final player = _getOrCreatePlayer(effect);
      if (player == null) return;

      await player.setVolume(volume);
      final source = _getSourceForEffect(effect);
      await player.stop();
      await player.play(source);
    } catch (e) {
      debugPrint('Error playing sound $effect: $e');
      if (!kIsWeb) _playFailedAt[effect] = clock();
      // If cached player got into an invalid state, clear and recreate on next play
      try {
        _cachedPlayers[effect]?.dispose();
      } catch (_) {}
      _cachedPlayers.remove(effect);
    }
  }

  /// Dedicated helper for wheel ticking during spin rotation
  Future<void> playWheelTick() => play(GameSoundEffect.wheelTick);

  /// Dedicated helper for grand prize win fanfare
  Future<void> playWinFanfare() => play(GameSoundEffect.winFanfare);

  /// Dedicated helper for scratch card prize reveal
  Future<void> playScratchReveal() => play(GameSoundEffect.scratchReveal);

  /// Dedicated helper for direct instant gift claim
  Future<void> playGiftUnlock() => play(GameSoundEffect.giftUnlock);

  /// Dedicated helper for Material 3 UI button click
  Future<void> playButtonPop() => play(GameSoundEffect.buttonPop);

  /// Dedicated helper for countdown beeps
  Future<void> playCountdown() => play(GameSoundEffect.countdown);

  void dispose() {
    for (final player in _cachedPlayers.values) {
      try {
        player.dispose();
      } catch (_) {}
    }
    _cachedPlayers.clear();
  }
}
