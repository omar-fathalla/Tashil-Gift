/// TAG-271: what the offline queue needs from Android. Java on purpose: it
/// needs no Kotlin plugin of its own, and works in WorkManager's engine too.
library;

import 'package:flutter/services.dart';

class RepQueueNative {
  const RepQueueNative();

  static const MethodChannel channel = MethodChannel('tashil/rep_queue');

  /// AES-256-GCM. The key never leaves the phone and is wrapped by a key in
  /// the Android Keystore.
  Future<Uint8List> encrypt(Uint8List plain) async =>
      (await channel.invokeMethod<Uint8List>('encrypt', plain))!;

  /// Throws a [PlatformException]: `key_lost` when the bytes can never be
  /// read again, anything else may work later.
  Future<Uint8List> decrypt(Uint8List sealed) async =>
      (await channel.invokeMethod<Uint8List>('decrypt', sealed))!;

  /// Android checked that the network really reaches the internet.
  Future<bool> isOnline() async =>
      await channel.invokeMethod<bool>('isOnline') ?? true;

  /// Free bytes where the queue is kept.
  Future<int> freeBytes() async =>
      await channel.invokeMethod<int>('freeBytes') ?? 0;
}
