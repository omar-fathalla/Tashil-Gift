/// TAG-271: sends the waiting receipts, oldest first. "Arrived" means the
/// server holds `receipt_inbox/{captureId}`; the server's clock and rules
/// decide, never the phone's.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/services/receipt_save_failure.dart' show receiptErrorCode;
import 'rep_queue_item.dart';
import 'rep_queue_store.dart';

abstract class RepQueueServer {
  /// The session on this phone, or null. Never signs in: a new session could
  /// not own a receipt photographed by the old one.
  Future<String?> uid();

  /// Makes the session ready to send, so the first photo does not wait for it.
  /// False without a session.
  Future<bool> signIn();

  /// Safe to repeat for the same photo.
  Future<void> uploadPhoto(RepQueueItem item, int part, Uint8List bytes);

  /// Safe to repeat. A refusal by the rules is `permission-denied`.
  Future<void> createRecord(RepQueueItem item);

  /// The server's clock, or null when it did not answer.
  Future<DateTime?> now();
}

/// The photo's place in Storage (functions/receipt_inbox.js reads it).
String repInboxPhotoPath(String slug, String captureId, int part) =>
    'receipts/$slug/inbox/${captureId}_part${part + 1}.jpg';

/// Kept after the campaign's last day; the server deletes its copy then too.
const Duration kRepQueueKeepAfterEnd = Duration(days: 7);
const Duration kRepQueueKeepNoEnd = Duration(days: 60);

/// A finished receipt leaves the phone this long after the rep saw it.
const Duration kRepQueueKeepSeen = Duration(hours: 24);

/// TAG-344: how long each step takes, in the phone's log. The step's name and
/// the time only: this log is also there in the store app.
Future<T> repQueueStep<T>(String step, Future<T> Function() run) async {
  final time = Stopwatch()..start();
  try {
    return await run();
  } finally {
    debugPrint('[RepQueue] $step: ${time.elapsedMilliseconds} ms');
  }
}

class RepQueueSender {
  RepQueueSender({
    required this.store,
    required this.server,
    this.onChange,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final RepQueueStore store;
  final RepQueueServer server;

  /// An item changed on the phone.
  final Future<void> Function()? onChange;
  final DateTime Function() _clock;

  static const Duration _firstWait = Duration(seconds: 30);
  static const Duration _longestWait = Duration(hours: 1);
  static const Duration _pausedWait = Duration(hours: 6);

  /// One round. True when no receipt waits any more. [force] skips the
  /// waiting times: the network is back, or the rep asked.
  Future<bool> run({bool force = false, bool Function()? stopped}) async {
    bool stop() => stopped?.call() ?? false;
    final items = [
      for (final i in await store.load())
        if (i.status.notSent) i,
    ];
    if (items.isEmpty) return true;
    final uid = await server.uid();
    if (uid == null) return false;
    var left = false;
    for (final item in items) {
      if (stop()) return false;
      if (item.uid != uid) {
        // TAG-374: the photo may be all that is left of the receipt.
        await _change(item.id, (i) => i.status = RepQueueStatus.wrongRep);
        continue;
      }
      if (!force && item.nextTryMs > _clock().millisecondsSinceEpoch) {
        left = true;
        continue;
      }
      try {
        final sent = await _send(item, stop);
        if (!sent) return false;
      } catch (e) {
        final code = receiptErrorCode(e);
        debugPrint('[RepQueue] ${item.id} not sent: $code');
        if (e is RepQueueUnreadable) {
          await _finish(item.id, RepQueueStatus.photoLost);
          continue;
        }
        if (code == 'permission-denied') {
          if (!await _endedByRules(item)) left = true;
          continue;
        }
        left = true;
        await _retryLater(item.id, null);
        // The next ones would fail the same way.
        if (_isNetwork(e, code)) return false;
      }
    }
    return !left;
  }

  /// False when it was stopped half way.
  Future<bool> _send(RepQueueItem item, bool Function() stop) async {
    await _change(item.id, (i) => i.status = RepQueueStatus.sending);
    for (var part = item.sentParts; part < item.parts; part++) {
      if (stop()) {
        await _change(item.id, (i) => i.status = RepQueueStatus.waiting);
        return false;
      }
      final photo = await store.photo(item.id, part);
      await repQueueStep('photo', () => server.uploadPhoto(item, part, photo));
      await _change(item.id, (i) => i.sentParts = part + 1);
    }
    await repQueueStep('record', () => server.createRecord(item));
    // From here the server has the photos. The customer's name and phone stay
    // for the list, until the receipt is closed (TAG-314).
    await _change(item.id, (i) {
      i
        ..status = RepQueueStatus.arrived
        ..arrivedAtMs = _clock().millisecondsSinceEpoch;
    });
    await store.removePhotos(item.id);
    return true;
  }

  /// The rules let a receipt in only while its campaign runs. A campaign that
  /// is only switched off may come back, so that is never final. True when the
  /// campaign is over.
  Future<bool> _endedByRules(RepQueueItem item) async {
    final cutoff = item.cutoffMs;
    final now = cutoff == null ? null : await server.now();
    if (cutoff != null && now == null) {
      await _retryLater(item.id, null);
      return false;
    }
    if (cutoff != null && now!.millisecondsSinceEpoch >= cutoff) {
      await _finish(item.id, RepQueueStatus.campaignEnded, at: now);
      return true;
    }
    await _change(item.id, (i) => i.status = RepQueueStatus.campaignPaused);
    await _retryLater(item.id, _pausedWait);
    return false;
  }

  Future<void> _finish(String id, RepQueueStatus status, {DateTime? at}) async {
    await _change(id, (i) {
      i
        ..status = status
        ..arrivedAtMs = at?.millisecondsSinceEpoch;
    });
    await store.removePhotos(id);
  }

  Future<void> _retryLater(String id, Duration? wait) => _change(id, (i) {
    final next =
        wait ??
        Duration(
          seconds: math.min(
            _longestWait.inSeconds,
            _firstWait.inSeconds * math.pow(2, math.min(i.attempts, 12)).toInt(),
          ),
        );
    if (i.status == RepQueueStatus.sending) i.status = RepQueueStatus.waiting;
    i
      ..attempts += 1
      ..nextTryMs = _clock().add(next).millisecondsSinceEpoch;
  });

  Future<void> _change(String id, void Function(RepQueueItem) change) async {
    await store.update(id, change);
    await onChange?.call();
  }

  static bool _isNetwork(Object e, String code) =>
      e is TimeoutException ||
      const {
        'timeout',
        'unavailable',
        'deadline-exceeded',
        'retry-limit-exceeded',
        'network-request-failed',
        'canceled',
      }.contains(code);

  /// Removes what nobody can use any more. Returns how many receipts that
  /// were not closed by the rep went, so they are told. The campaign's end is
  /// only ever compared with the server's clock: a phone with a wrong date
  /// must not lose receipts.
  Future<int> purge() async {
    final items = await store.load();
    if (items.isEmpty) return 0;
    final phoneNow = _clock();
    for (final i in items) {
      final seen = i.seenAtMs;
      if (!i.status.isFinal || i.status == RepQueueStatus.wrongRep || seen == null) continue;
      if (phoneNow.millisecondsSinceEpoch - seen < kRepQueueKeepSeen.inMilliseconds) continue;
      await store.remove(i.id);
    }
    bool over(RepQueueItem i, DateTime now) => i.cutoffMs == null
        ? now.millisecondsSinceEpoch - i.capturedAtMs > kRepQueueKeepNoEnd.inMilliseconds
        : now.millisecondsSinceEpoch - i.cutoffMs! > kRepQueueKeepAfterEnd.inMilliseconds;
    // Asked only when the phone's own date says there may be something to do.
    if (!items.any((i) => over(i, phoneNow))) return 0;
    final now = await server.now();
    if (now == null) return 0;
    var removed = 0;
    for (final i in await store.load()) {
      if (!over(i, now)) continue;
      await store.remove(i.id);
      removed++;
    }
    return removed;
  }
}
