import 'dart:async';

import 'package:al_mraay/core/services/game_audio_service.dart';

/// Loads the game sounds before any test (TAG-251). In a widget test the
/// download would start inside the fake clock and leave a timer pending.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await gameSoundsPart.load();
  await testMain();
}
