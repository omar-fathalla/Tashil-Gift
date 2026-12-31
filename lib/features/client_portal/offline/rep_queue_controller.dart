import 'dart:async';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter/foundation.dart' show compute, defaultTargetPlatform, visibleForTesting;
import 'package:material_ui/material_ui.dart';
import 'package:rep_queue_native/rep_queue_native.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../domain/rep_queue.dart';
import 'rep_queue_item.dart';
import 'rep_queue_lock.dart';
import 'rep_queue_pages.dart';
import 'rep_queue_sender.dart';
import 'rep_queue_store.dart';
import 'rep_queue_strings.dart';
import 'rep_queue_worker.dart';

/// What the queue asks of Firebase besides sending. Tests replace it.
abstract class RepQueueBack implements RepQueueServer {
  Future<String?> customerPhone(String captureId);
  Future<List<Uint8List>> photos(List<String> paths);
  Future<bool?> enabled();
}

/// TAG-271: the offline queue of the rep app while the app is open. The
/// receipts are in [RepQueueStore]; WorkManager sends them when the app is
/// closed (rep_queue_worker.dart).
class RepQueueController extends ChangeNotifier with WidgetsBindingObserver implements RepQueue {
  RepQueueController({
    required this.store,
    required this.server,
    RepQueueNative native = const RepQueueNative(),
    Future<void> Function({bool fresh})? schedule,
    Future<SharedPreferences> Function()? prefs,
    RepQueueLock? lock,
    this.lockedWait = const Duration(seconds: 3),
    this.sendEvery = const Duration(seconds: 60),
  }) : _native = native,
       _schedule = schedule ?? scheduleRepQueue,
       _prefs = prefs ?? SharedPreferences.getInstance,
       _lock = lock ?? RepQueueLock();

  final RepQueueStore store;
  final RepQueueBack server;
  final RepQueueNative _native;
  final Future<void> Function({bool fresh}) _schedule;
  final Future<SharedPreferences> Function() _prefs;
  final RepQueueLock _lock;

  /// How soon the list is read again while the background task is sending.
  final Duration lockedWait;

  /// How often the open app tries to send, and to read the switch until it
  /// was read once.
  final Duration sendEvery;

  static const String enabledKey = 'rep_queue_enabled';
  static const int maxReceipts = 50;

  /// Room for one receipt of 4 photos, and some left for the phone.
  static const int minFreeBytes = 50 * 1024 * 1024;

  @override
  final ValueNotifier<RepOpenedReceipt?> opened = ValueNotifier(null);
  @override
  final ValueNotifier<RepRetake?> retake = ValueNotifier(null);

  String? _company;
  @override
  set signedInCompany(String? slug) => _company = slug;

  /// TAG-374: on a shared phone, the list hides the customer of such a receipt.
  bool isOfAnotherCompany(RepQueueItem item) =>
      _company != null && item.slug.toLowerCase() != _company;

  /// Says why, and the receipt stays as it is.
  bool refuseOtherCompany(BuildContext context, RepQueueItem item) {
    if (!isOfAnotherCompany(item)) return false;
    sayOnQueue(context, stringsOf(context).otherCompany(item.campaignName));
    return true;
  }

  List<RepQueueItem> _items = const [];

  /// Oldest first.
  List<RepQueueItem> get items => _items;
  int get unreadable => store.unreadable;
  RepQueueItem? itemOf(String id) => _items.where((i) => i.id == id).firstOrNull;

  bool _enabled = false;
  bool _online = true;
  bool _bannerClosed = false;
  bool _paused = false;
  bool _sending = false;
  bool _again = false;
  bool _disposed = false;

  /// TAG-378: the server answered about the switch since the app was opened.
  bool _switchRead = false;
  bool _readingSwitch = false;

  /// Receipts of a finished campaign that were removed, told once.
  int purged = 0;
  Timer? _netTimer;
  Timer? _sendTimer;
  Timer? _lockedTimer;

  bool get online => _online;

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    try {
      _enabled = (await _prefs()).getBool(enabledKey) ?? false;
    } catch (_) {}
    await _reload();
    unawaited(_quietly('sweep', store.sweep));
    _startTimers();
    await _checkNet();
    unawaited(_quietly('switch', _readSwitch));
    unawaited(send());
  }

  void _startTimers() {
    _netTimer ??= Timer.periodic(const Duration(seconds: 5), (_) => _checkNet());
    _sendTimer ??= Timer.periodic(sendEvery, (_) {
      _readSwitchAgain();
      send();
    });
  }

  void _stopTimers() {
    _netTimer?.cancel();
    _sendTimer?.cancel();
    _lockedTimer?.cancel();
    _netTimer = _sendTimer = _lockedTimer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startTimers();
      unawaited(_reload());
      unawaited(_checkNet());
      _readSwitchAgain();
      unawaited(send());
    } else if (state == AppLifecycleState.paused) {
      _stopTimers();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _stopTimers();
    _lock.release();
    opened.dispose();
    retake.dispose();
    super.dispose();
  }

  Future<void> _quietly(String what, Future<void> Function() job) async {
    try {
      await job();
    } catch (e) {
      debugPrint('[RepQueue] $what failed: ${e.runtimeType}');
    }
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  int _loads = 0;
  Future<void> _newestLoad = Future.value();

  /// Loads can overlap: only the last one asked for is shown, and the earlier
  /// ones wait for it, so [items] is up to date after any of them.
  Future<void> _reload() {
    final load = ++_loads;
    return _newestLoad = _quietly('load', () async {
      final items = await store.load();
      if (load != _loads) return _newestLoad;
      _items = items;
      _changed();
    });
  }

  Future<void> _readSwitch() async {
    if (_readingSwitch) return;
    _readingSwitch = true;
    final bool? value;
    try {
      value = await server.enabled();
      _switchRead = true;
    } finally {
      _readingSwitch = false;
    }
    if (value == null) return;
    await (await _prefs()).setBool(enabledKey, value);
    if (value == _enabled) return;
    _enabled = value;
    _changed();
  }

  /// A read that failed is tried again, until the server answers once.
  void _readSwitchAgain() {
    if (_switchRead || !_online || _disposed) return;
    unawaited(_quietly('switch', _readSwitch));
  }

  // Network.

  @override
  bool get offline => _enabled && !_online;

  @override
  bool get offersToKeep => _enabled && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<bool> checkOffline() async {
    await _checkNet();
    return offline;
  }

  Future<void> _checkNet() async {
    bool now;
    try {
      now = await _native.isOnline();
    } catch (_) {
      now = true;
    }
    if (now == _online || _disposed) return;
    _online = now;
    _bannerClosed = false;
    _changed();
    if (now) {
      unawaited(_quietly('switch', _readSwitch));
      unawaited(send(force: true));
    }
  }

  // Sending.

  @override
  int get notSent => _items.where((i) => i.status.notSent).length;

  @override
  int get unfinished => _items.where((i) => !i.status.isFinal).length;

  /// Nothing is being sent: the server took none of the unsent ones yet (TAG-302).
  bool get allPaused =>
      notSent > 0 &&
      _items.every((i) => !i.status.notSent || i.status == RepQueueStatus.campaignPaused);

  /// One round while the app is open. The switch only stops new receipts:
  /// the ones already kept are always sent.
  Future<void> send({bool force = false}) async {
    if (_paused || !_online || _disposed) return;
    if (_sending) {
      _again = _again || force;
      return;
    }
    if (_items.isEmpty) return;
    _sending = true;
    try {
      if (!await _lock.take()) {
        await _reload();
        _sendAfterTask(force);
        return;
      }
      try {
        final sender = RepQueueSender(store: store, server: server, onChange: _reload);
        await sender.run(force: force, stopped: () => _paused || _disposed || _lock.stopAsked);
        if (!_paused) {
          purged += await sender.purge();
          await _reload();
        }
      } finally {
        _lock.release();
      }
    } catch (e) {
      debugPrint('[RepQueue] round failed: ${e.runtimeType}');
    } finally {
      _sending = false;
    }
    if (_again) {
      _again = false;
      return send(force: true);
    }
    if (notSent > 0) unawaited(_quietly('schedule', () => _schedule(fresh: false)));
  }

  /// TAG-347: the background task is sending and nothing tells this page what
  /// it did, so look again soon. One timer, set only after a try has ended.
  void _sendAfterTask(bool force) {
    // No send timer: the app is in the background.
    if (_paused || _disposed || _sendTimer == null) return;
    _lockedTimer ??= Timer(lockedWait, () {
      _lockedTimer = null;
      final again = force || _again;
      _again = false;
      unawaited(send(force: again));
    });
  }

  @override
  Future<bool> confirmLeave(BuildContext context) async =>
      notSent == 0 || await confirmLeaveCompany(context, stringsOf(context), notSent);

  @override
  void pause() {
    _paused = true;
    _lockedTimer?.cancel();
    _lockedTimer = null;
    _lock.askStop();
  }

  @override
  void resume() {
    _paused = false;
    unawaited(send());
  }

  @override
  void campaignsRunning(Map<String, DateTime?> cutoffs) {
    final stale = [
      for (final i in _items)
        if (cutoffs.containsKey(i.campaignId) &&
            i.status.notSent &&
            (i.status == RepQueueStatus.campaignPaused ||
                i.cutoffMs != cutoffs[i.campaignId]?.millisecondsSinceEpoch))
          i,
    ];
    if (stale.isEmpty) return;
    unawaited(
      _quietly('campaigns', () async {
        for (final item in stale) {
          await store.update(item.id, (i) {
            i.cutoffMs = cutoffs[item.campaignId]?.millisecondsSinceEpoch;
            if (i.status != RepQueueStatus.campaignPaused) return;
            i
              ..status = RepQueueStatus.waiting
              ..nextTryMs = 0;
          });
        }
        await _reload();
        await send();
      }),
    );
  }

  // Keeping a new receipt.

  RepQueueStrings stringsOf(BuildContext context) =>
      RepQueueStrings(Localizations.localeOf(context).languageCode);

  @override
  Future<bool> keep(BuildContext context, RepCapture capture) async {
    final s = stringsOf(context);
    bool refuse(String text) {
      if (context.mounted) sayOnQueue(context, text);
      return false;
    }

    if (capture.phone.length < 8) return refuse(s.phoneMissing);
    if (_items.length >= maxReceipts) return refuse(s.full);
    try {
      final free = await _native.freeBytes();
      if (free > 0 && free < minFreeBytes) return refuse(s.noSpace);
    } catch (_) {}
    final hashes = await compute(_hashesOf, capture.photos);
    if (_items.any((i) => i.sha256.any(hashes.contains))) return refuse(s.samePhoto);
    final uid = await server.uid();
    if (uid == null || !context.mounted) return refuse(s.notKept);
    final good = await pushQueuePage<bool>(
      context,
      (_) => RepQueueCheckPage(strings: s, photos: capture.photos),
    );
    if (good != true) return false;
    final item = RepQueueItem(
      id: const Uuid().v4(),
      uid: uid,
      slug: capture.companySlug,
      campaignId: capture.campaignId,
      campaignName: capture.campaignName,
      auto: capture.auto,
      cutoffMs: capture.cutoff?.millisecondsSinceEpoch,
      capturedAtMs: DateTime.now().millisecondsSinceEpoch,
      sha256: hashes,
      name: capture.name,
      phone: capture.phone,
    );
    try {
      await store.add(item, capture.photos);
    } catch (e) {
      debugPrint('[RepQueue] not kept: ${e.runtimeType}');
      return refuse(s.notKept);
    }
    await _reload();
    unawaited(_quietly('schedule', () => _schedule(fresh: true)));
    unawaited(send());
    if (context.mounted) {
      await pushQueuePage<void>(context, (_) => RepQueueKeptPage(strings: s, item: item));
    }
    return true;
  }

  static List<String> _hashesOf(List<Uint8List> photos) => [
    for (final photo in photos) '${sha256.convert(photo)}',
  ];

  // Opening a receipt that arrived.

  /// Null when the number is only on the server and there is no network.
  Future<String?> phoneOf(RepQueueItem item) async {
    if (item.phone != null) return item.phone;
    try {
      return await server.customerPhone(item.id);
    } catch (e) {
      debugPrint('[RepQueue] phone not read: ${e.runtimeType}');
      return null;
    }
  }

  /// Receipts kept by an older version have no number on the phone: one read
  /// each, then it is kept (TAG-314).
  Future<void> _fillPhones() async {
    if (!_online || _disposed) return;
    final read = await Future.wait([
      for (final item in _items)
        if (item.phone == null) phoneOf(item).then((phone) => (item.id, phone)),
    ]);
    if (_disposed) return;
    var any = false;
    for (final (id, phone) in read) {
      if (phone == null || phone.isEmpty) continue;
      any = true;
      await _quietly('phone', () => store.update(id, (i) => i.phone = phone));
    }
    if (any) await _reload();
  }

  /// Leaves every page above the rep screen and hands it the receipt.
  Future<void> open(BuildContext context, String id, {bool customerIsHere = false}) async {
    final s = stringsOf(context);
    final item = itemOf(id);
    if (item == null || item.status.notSent || item.status.isFinal) return;
    if (refuseOtherCompany(context, item)) return;
    await _checkNet();
    if (!context.mounted) return;
    if (!_online) return sayOnQueue(context, s.needsNet);
    final phone = await phoneOf(item);
    if (!context.mounted) return;
    if (phone == null) return sayOnQueue(context, s.openFailed);
    final paths = [
      for (var part = 0; part < item.parts; part++) repInboxPhotoPath(item.slug, id, part),
    ];
    Navigator.of(context).popUntil((route) => route.isFirst);
    opened.value = RepOpenedReceipt(
      captureId: id,
      companySlug: item.slug,
      campaignId: item.campaignId,
      auto: item.auto,
      name: item.name,
      phone: phone,
      photoPaths: paths,
      photos: () => server.photos(paths),
      receiptId: item.receiptId,
      customerIsHere: customerIsHere,
      consent: item.consent,
    );
  }

  @override
  Future<void> reopen(BuildContext context, String captureId) => open(context, captureId);

  @override
  Future<void> photographAgain(BuildContext context, String captureId) async {
    final item = itemOf(captureId);
    if (item == null || refuseOtherCompany(context, item)) return;
    final phone = await phoneOf(item) ?? '';
    if (!context.mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    // TAG-374: its photo is kept until the rep closes it.
    if (item.status != RepQueueStatus.wrongRep) await close(captureId);
    retake.value = RepRetake(companySlug: item.slug, name: item.name, phone: phone);
  }

  /// TAG-374: the photos still on this phone.
  Future<List<Uint8List>> keptPhotos(RepQueueItem item) async {
    final photos = <Uint8List>[];
    for (var part = 0; part < item.parts; part++) {
      await _quietly('photo', () async => photos.add(await store.photo(item.id, part)));
    }
    return photos;
  }

  /// The customer's data leaves the phone.
  Future<void> close(String id) async {
    await _quietly('close', () => store.remove(id));
    await _reload();
  }

  Future<void> closeUnreadable() async {
    await _quietly('close', store.removeUnreadable);
    await _reload();
  }

  Future<void> markSeen(String id) async {
    final item = itemOf(id);
    if (item == null || !item.status.isFinal || item.seenAtMs != null) return;
    await _update(id, (i) => i.seenAtMs = DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> _update(String id, void Function(RepQueueItem) change) async {
    await _quietly('update', () => store.update(id, change));
    await _reload();
  }

  @override
  Future<bool> askPlay(
    BuildContext context,
    RepOpenedReceipt receipt, {
    required int chances,
  }) async {
    final item = itemOf(receipt.captureId);
    if (receipt.customerIsHere || item == null) return true;
    final go = await pushQueuePage<bool>(
      context,
      (_) => RepQueueItemPage(queue: this, id: receipt.captureId, accepted: chances),
    );
    return go == true;
  }

  @override
  Future<void> report(String captureId, RepOpenedResult r) async {
    if (r.outcome == RepOpenedOutcome.played) return close(captureId);
    await _update(captureId, (i) {
      i
        ..status = switch (r.outcome) {
          RepOpenedOutcome.accepted || RepOpenedOutcome.played => RepQueueStatus.accepted,
          RepOpenedOutcome.refused => RepQueueStatus.refused,
          RepOpenedOutcome.duplicate => RepQueueStatus.duplicate,
          RepOpenedOutcome.waitingStock => RepQueueStatus.waitingStock,
        }
        ..reasonCode = r.reason == null ? i.reasonCode : r.reasonCode
        ..reasonTitles = r.reason == null ? i.reasonTitles : r.reasonTitles
        ..reason = r.reason ?? i.reason
        ..receiptId = r.receiptId ?? i.receiptId
        ..chances = r.chances ?? i.chances
        ..counted = r.counted
        ..required = r.required
        ..branch = r.branch ?? i.branch
        // The rep is looking at the result now.
        ..seenAtMs = i.status.isFinal ? DateTime.now().millisecondsSinceEpoch : null;
    });
  }

  // What the rep screen shows.

  @override
  Widget? banner(BuildContext context) {
    if (!offline || _bannerClosed) return null;
    final s = stringsOf(context);
    return MaterialBanner(
      leading: const Icon(Icons.cloud_off_outlined),
      content: Text(s.offlineBanner),
      actions: [
        TextButton(
          onPressed: () {
            _bannerClosed = true;
            _changed();
          },
          child: Text(s.ok),
        ),
      ],
    );
  }

  @override
  Widget? homeCard(BuildContext context, {required bool Function() formStarted}) {
    final s = stringsOf(context);
    final waiting = notSent;
    // What the rep can act on: another company's receipts need its own code.
    int count(bool Function(RepQueueItem) test) =>
        _items.where((i) => !isOfAnotherCompany(i) && test(i)).length;
    final ready = count(
      (i) => i.status == RepQueueStatus.arrived || i.status == RepQueueStatus.accepted,
    );
    final other = count(
      (i) => i.status == RepQueueStatus.waitingStock || (i.status.isFinal && i.seenAtMs == null),
    );
    final (IconData icon, String title, String body) = switch (0) {
      _ when !_online && waiting > 0 => (
        Icons.schedule,
        s.waitingTitle(waiting),
        s.waitingBody(waiting),
      ),
      _ when ready > 0 => (Icons.redeem, s.readyTitle(ready), s.readyBody),
      _ when allPaused => (Icons.pause_circle_outline, s.pausedTitle(waiting), s.pausedBody),
      _ when waiting > 0 => (Icons.sync, s.sendingTitle(waiting), s.sendingBody),
      _ when other + unreadable > 0 => (
        Icons.info_outline,
        s.resultTitle(other + unreadable),
        s.resultBody,
      ),
      _ => (Icons.check, '', ''),
    };
    if (title.isEmpty) return null;
    return RepQueueHomeCard(
      icon: icon,
      title: title,
      body: body,
      onTap: () => openList(context, formStarted: formStarted),
    );
  }

  @override
  String? menuLabel(BuildContext context) => !_enabled && _items.isEmpty && unreadable == 0
      ? null
      : stringsOf(context).menu(_items.length);

  @override
  void openList(BuildContext context, {required bool Function() formStarted}) {
    unawaited(_reload().then((_) => _fillPhones()));
    unawaited(send());
    unawaited(
      pushQueuePage<void>(context, (_) => RepQueueListPage(queue: this, formStarted: formStarted)),
    );
  }

  @visibleForTesting
  Future<void> debugEnable({bool online = true}) async {
    _enabled = true;
    _online = online;
    await _reload();
  }
}
