/// TAG-271: the receipts waiting on the phone, one sealed file each, with
/// their sealed photos. The app and WorkManager's isolate both use it, so
/// nothing is cached here and every write replaces a whole file.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:path/path.dart' as p;
import 'package:rep_queue_native/rep_queue_native.dart';

import 'rep_queue_item.dart';

abstract class RepQueueCipher {
  Future<Uint8List> seal(Uint8List plain);

  /// Throws [RepQueueUnreadable] when the bytes can never be read again.
  Future<Uint8List> open(Uint8List sealed);
}

class RepQueueUnreadable implements Exception {
  const RepQueueUnreadable();
}

class NativeRepQueueCipher implements RepQueueCipher {
  const NativeRepQueueCipher([this._native = const RepQueueNative()]);

  final RepQueueNative _native;

  @override
  Future<Uint8List> seal(Uint8List plain) => _native.encrypt(plain);

  @override
  Future<Uint8List> open(Uint8List sealed) async {
    try {
      return await _native.decrypt(sealed);
    } on PlatformException catch (e) {
      if (e.code == 'key_lost') throw const RepQueueUnreadable();
      rethrow;
    }
  }
}

class RepQueueStore {
  RepQueueStore(this.dir, this.cipher);

  final Directory dir;
  final RepQueueCipher cipher;

  /// Receipts that could not be read at the last [load], for a line on the
  /// list: a receipt never disappears without a word.
  int unreadable = 0;

  File _itemFile(String id) => File(p.join(dir.path, '$id.item'));
  File _photoFile(String id, int part) => File(p.join(dir.path, '${id}_$part.photo'));

  static final _lastWrite = <String, Future<void>>{};

  /// TAG-294: one change to the files at a time, in the order asked, so an
  /// [update] still running cannot bring back what [remove] deleted. Shared by
  /// every store of this folder in the isolate. A failed change does not stop
  /// the next. [job] must not call a method that waits here: it would wait for
  /// itself.
  Future<T> _inTurn<T>(Future<T> Function() job) {
    final before = _lastWrite[dir.path] ?? Future<void>.value();
    final result = before.then((_) => job());
    _lastWrite[dir.path] = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Oldest first.
  Future<List<RepQueueItem>> load() async {
    if (!await dir.exists()) return [];
    final items = <RepQueueItem>[];
    var lost = 0;
    await for (final file in dir.list()) {
      if (file is! File || !file.path.endsWith('.item')) continue;
      try {
        final item = await _read(file);
        if (item != null) items.add(item);
      } on RepQueueUnreadable {
        lost++;
      }
    }
    unreadable = lost;
    items.sort((a, b) => a.capturedAtMs.compareTo(b.capturedAtMs));
    return items;
  }

  Future<RepQueueItem?> _read(File file) async {
    final Uint8List sealed;
    try {
      sealed = await file.readAsBytes();
    } on FileSystemException {
      return null; // removed meanwhile
    }
    final plain = await cipher.open(sealed);
    try {
      return RepQueueItem.fromJson(jsonDecode(utf8.decode(plain)) as Map<String, dynamic>);
    } catch (_) {
      throw const RepQueueUnreadable();
    }
  }

  /// The photos first: an item on the list always has them.
  Future<void> add(RepQueueItem item, List<Uint8List> photos) => _inTurn(() async {
    await dir.create(recursive: true);
    try {
      for (final (i, photo) in photos.indexed) {
        await _write(_photoFile(item.id, i), await cipher.seal(photo));
      }
      await _save(item);
    } catch (_) {
      await _remove(item.id);
      rethrow;
    }
  });

  Future<void> _save(RepQueueItem item) async =>
      _write(_itemFile(item.id), await cipher.seal(utf8.encode(jsonEncode(item.toJson()))));

  Future<void> _write(File file, Uint8List bytes) async {
    final temp = File('${file.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    await temp.rename(file.path);
  }

  /// Reads the item again before the change. Null when it is gone: a removed
  /// receipt is never written back.
  Future<RepQueueItem?> update(String id, void Function(RepQueueItem) change) => _inTurn(() async {
    final file = _itemFile(id);
    if (!await file.exists()) return null;
    final item = await _read(file);
    if (item == null) return null;
    change(item);
    await _save(item);
    return item;
  });

  /// Throws [RepQueueUnreadable] when the photo is gone for good.
  Future<Uint8List> photo(String id, int part) async {
    final Uint8List sealed;
    try {
      sealed = await _photoFile(id, part).readAsBytes();
    } on PathNotFoundException {
      throw const RepQueueUnreadable();
    }
    return cipher.open(sealed);
  }

  Future<void> removePhotos(String id) => _inTurn(() => _removePhotos(id));

  Future<void> _removePhotos(String id) async {
    if (!await dir.exists()) return;
    await for (final file in dir.list()) {
      final name = p.basename(file.path);
      if (name.startsWith('${id}_')) await _delete(file);
    }
  }

  Future<void> remove(String id) => _inTurn(() => _remove(id));

  Future<void> _remove(String id) async {
    await _delete(_itemFile(id));
    await _removePhotos(id);
  }

  /// Drops the files that can never be read, after the rep was told.
  Future<void> removeUnreadable() => _inTurn(() async {
    if (!await dir.exists()) return;
    await for (final file in dir.list()) {
      if (file is! File || !file.path.endsWith('.item')) continue;
      try {
        await _read(file);
      } on RepQueueUnreadable {
        await _remove(p.basenameWithoutExtension(file.path));
      }
    }
    unreadable = 0;
  });

  /// What an app closed in the middle leaves behind: photos with no item and
  /// half-written files. [age] protects a receipt being added right now.
  Future<void> sweep({Duration age = const Duration(hours: 1)}) async {
    if (!await dir.exists()) return;
    final files = await dir.list().where((f) => f is File).toList();
    final ids = {
      for (final f in files)
        if (f.path.endsWith('.item')) p.basenameWithoutExtension(f.path),
    };
    final before = DateTime.now().subtract(age);
    for (final f in files) {
      final name = p.basename(f.path);
      final orphan = name.endsWith('.photo') && !ids.contains(name.split('_').first);
      if (!orphan && !name.endsWith('.tmp')) continue;
      try {
        if ((await f.stat()).modified.isBefore(before)) await _delete(f);
      } on FileSystemException catch (_) {}
    }
  }

  Future<void> _delete(FileSystemEntity file) async {
    try {
      await file.delete();
    } on PathNotFoundException catch (_) {}
  }
}
