/// TAG-271: what the offline queue needs from the phone. Java on Android on
/// purpose: it needs no Kotlin plugin of its own, and works in WorkManager's
/// engine too. The iPhone side (TAG-350) seals the bytes in the same format.
library;

import 'package:flutter/services.dart';

class RepQueueNative {
  const RepQueueNative();

  static const MethodChannel channel = MethodChannel('tashil/rep_queue');

  /// AES-256-GCM. The key never leaves the phone: wrapped by a key in the
  /// Android Keystore, or kept in the iPhone's Keychain.
  Future<Uint8List> encrypt(Uint8List plain) async =>
      (await channel.invokeMethod<Uint8List>('encrypt', plain))!;

  /// Throws a [PlatformException]: `key_lost` when the bytes can never be
  /// read again, anything else may work later.
  Future<Uint8List> decrypt(Uint8List sealed) async =>
      (await channel.invokeMethod<Uint8List>('decrypt', sealed))!;

  /// Android checked that the network really reaches the internet. The iPhone
  /// only knows that there is a network.
  Future<bool> isOnline() async =>
      await channel.invokeMethod<bool>('isOnline') ?? true;

  /// iPhone only: [folder] must exist, and is never copied to iCloud.
  Future<void> keepOutOfBackup(String folder) =>
      channel.invokeMethod<void>('keepOutOfBackup', folder);

  /// Free bytes where the queue is kept.
  Future<int> freeBytes() async =>
      await channel.invokeMethod<int>('freeBytes') ?? 0;
}
