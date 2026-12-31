/// TAG-383: the last receipts lists, one sealed file each, with the same key
/// as the waiting receipts (TAG-271): Android Keystore, iPhone Keychain, and
/// out of any backup.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:rep_queue_native/rep_queue_native.dart';

import '../domain/branch_logs.dart';
import 'rep_queue_store.dart' show NativeRepQueueCipher, RepQueueCipher, RepQueueUnreadable;

BranchLogFiles phoneBranchLogFiles() => SealedBranchLogFiles(
      folder: () async => Directory(p.join((await getApplicationSupportDirectory()).path, 'rep_log')),
      cipher: const NativeRepQueueCipher(),
      onCreated: (dir) async {
        if (defaultTargetPlatform == TargetPlatform.iOS) await const RepQueueNative().keepOutOfBackup(dir.path);
      },
    );

class SealedBranchLogFiles implements BranchLogFiles {
  SealedBranchLogFiles({required this.folder, required this.cipher, this.onCreated});

  final Future<Directory> Function() folder;
  final RepQueueCipher cipher;
  final Future<void> Function(Directory dir)? onCreated;

  Future<void> _last = Future.value();

  /// One at a time, in the order asked: a list still being written when the
  /// rep signs out is removed after it.
  Future<T> _inTurn<T>(Future<T> Function(Directory dir) job) {
    final result = _last.then((_) async => job(await folder()));
    _last = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// The name says nothing about the company or the branch.
  static File _file(Directory dir, BranchLogKey key) {
    final id = jsonEncode([key.uid, key.companySlug, key.campaignId, key.branchName]);
    return File(p.join(dir.path, '${sha256.convert(utf8.encode(id))}.log'));
  }

  @override
  Future<SavedBranchLog?> read(BranchLogKey key) => _inTurn((dir) async {
        final file = _file(dir, key);
        final Uint8List sealed;
        try {
          sealed = await file.readAsBytes();
        } on PathNotFoundException {
          return null;
        }
        try {
          final plain = await cipher.open(sealed);
          return SavedBranchLog.fromJson(jsonDecode(utf8.decode(plain)) as Map<String, dynamic>);
        } on RepQueueUnreadable {
          await _delete(file);
        } on FormatException {
          await _delete(file);
        } on TypeError {
          await _delete(file);
        }
        return null;
      });

  @override
  Future<void> write(BranchLogKey key, SavedBranchLog log) => _inTurn((dir) async {
        if (!await dir.exists()) {
          await dir.create(recursive: true);
          await onCreated?.call(dir);
        }
        final file = _file(dir, key);
        final temp = File('${file.path}.tmp');
        await temp.writeAsBytes(await cipher.seal(utf8.encode(jsonEncode(log.toJson()))), flush: true);
        await temp.rename(file.path);
        // Lists of campaigns no longer opened are not left behind.
        final before = DateTime.now().subtract(BranchLogs.maxAge);
        await for (final old in dir.list()) {
          if (old is File && (await old.stat()).modified.isBefore(before)) await _delete(old);
        }
      });

  @override
  Future<void> remove(BranchLogKey key) => _inTurn((dir) => _delete(_file(dir, key)));

  @override
  Future<void> clear() => _inTurn(_delete);

  static Future<void> _delete(FileSystemEntity entity) async {
    try {
      await entity.delete(recursive: true);
    } on PathNotFoundException catch (_) {}
  }
}
