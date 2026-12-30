import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show VoidCallback, debugPrint, visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/browser_online.dart';
import 'live_data_freshness.dart';

/// Opens a large live query in steps, so a slow connection shows something
/// early (TAG-235): the copy saved on the device, then the newest [headCount]
/// documents from the server, and only then the whole query.
///
/// The whole query waits for the newest documents on purpose. All live queries
/// share one connection, and a small query opened next to a large one may not
/// be answered before the large one is complete.
class NewestFirstSource extends LiveQuerySource {
  const NewestFirstSource(
    this.base, {
    required this.orderField,
    required this.onEarly,
    this.headCount = 25,
    this.headTimeout = const Duration(seconds: 20),
    this.isOrdered = false,
  });

  final LiveQuerySource base;

  /// The date field that [headCount] is counted by. The query may only have a
  /// range on this same field, otherwise it needs a composite index.
  final String orderField;

  /// Documents known before the whole query answered. Never complete.
  final void Function(List<QueryDocumentSnapshot> docs) onEarly;

  final int headCount;
  final Duration headTimeout;

  /// The query already lists the newest [orderField] first.
  final bool isOrdered;

  @override
  Stream<QuerySnapshot> watch(Query query) async* {
    await _early(() => base.fetchFromCache(query));
    await _early(
      () => base.fetchFromServer(
        (isOrdered ? query : query.orderBy(orderField, descending: true)).limit(headCount),
      ),
    );
    yield* base.watch(query);
  }

  /// These steps are only a head start: when one fails, the whole query still
  /// opens and reports its own errors.
  Future<void> _early(Future<QuerySnapshot> Function() read) async {
    try {
      final docs = (await read().timeout(headTimeout)).docs;
      if (docs.isNotEmpty) onEarly(docs);
    } catch (e) {
      debugPrint('Early documents not available: $e');
    }
  }

  @override
  Future<QuerySnapshot> fetchFromServer(Query query) =>
      base.fetchFromServer(query);

  @override
  Future<QuerySnapshot> fetchFromCache(Query query) =>
      base.fetchFromCache(query);
}

/// The newest documents of a query, kept live, and older ones a step at a time
/// (TAG-264).
///
/// Growing raises the limit of the one live query instead of adding pages after
/// it, so a new document never pushes another one out between two pages, and a
/// change or a delete shows in the older ones too.
class NewestWindow {
  NewestWindow(this._source, this._newest, {required this.onDocs, this.onFailed});

  static const int step = 50;

  /// How long the whole query waits for the window: less when the window
  /// already shows a saved copy.
  static const Duration headStart = Duration(seconds: 8);
  static const Duration savedHeadStart = Duration(seconds: 3);
  static const Duration growTimeout = Duration(seconds: 30);

  final LiveQuerySource _source;

  /// Ordered, newest first, without a limit.
  final Query _newest;
  final void Function(List<QueryDocumentSnapshot> docs) onDocs;

  /// The first documents could not be read, for example without their index.
  final VoidCallback? onFailed;

  int _limit = step;
  List<QueryDocumentSnapshot> _docs = const [];
  StreamSubscription<QuerySnapshot>? _subscription;

  /// A larger step that did not answer yet.
  StreamSubscription<QuerySnapshot>? _growing;
  final Completer<void> _started = Completer<void>();
  Timer? _startTimer;
  bool _closed = false;

  /// There may be older documents than the ones listed.
  bool get isFull => _docs.length >= _limit;

  int get length => _docs.length;

  /// The server answered: an empty list means that there are no documents.
  bool get isAnswered => _answered;
  bool _answered = false;

  /// Completes when the server answered, the query failed or waiting longer
  /// would hold the whole query back.
  Future<void> get started => _started.future;

  void open() {
    if (!browserOnline.value) _start();
    if (!_started.isCompleted) _startTimer = Timer(headStart, _start);
    _listen(_limit).then((_) => _start(), onError: (Object e) {
      debugPrint('Newest documents not available: $e');
      _start();
      if (!_closed) onFailed?.call();
    });
  }

  /// Lists [step] more. The current list stays when this fails.
  Future<void> grow() async {
    try {
      await _listen(_limit + step).timeout(growTimeout);
    } catch (_) {
      _growing?.cancel();
      _growing = null;
      rethrow;
    }
  }

  void close() {
    _closed = true;
    _startTimer?.cancel();
    _subscription?.cancel();
    _growing?.cancel();
    _start();
  }

  void _start() {
    _startTimer?.cancel();
    if (!_started.isCompleted) _started.complete();
  }

  /// Completes with the first answer from the server.
  Future<void> _listen(int limit) {
    final answered = Completer<void>();
    final before = _subscription;
    late final StreamSubscription<QuerySnapshot> next;
    next = _source.watchNewest(_newest.limit(limit)).listen((snapshot) {
      if (_closed) return;
      final saved = snapshot.metadata.isFromCache;
      // An empty or shorter copy from the device says nothing about the server.
      if (saved && snapshot.docs.length <= _docs.length) return;
      if (_subscription != next) {
        before?.cancel();
        _subscription = next;
        _growing = null;
      }
      _limit = limit;
      _docs = snapshot.docs;
      if (saved && !_started.isCompleted) {
        _startTimer?.cancel();
        _startTimer = Timer(savedHeadStart, _start);
      }
      if (!saved) _answered = true;
      onDocs(_docs);
      if (!saved && !answered.isCompleted) answered.complete();
    }, onError: (Object e, StackTrace s) {
      if (!answered.isCompleted) answered.completeError(e, s);
    });
    if (_subscription == null) {
      _subscription = next;
    } else if (_subscription != next) {
      _growing = next;
    }
    return answered.future;
  }
}

/// Opens the whole query after the newest documents of [window] arrived.
class AfterNewestSource extends LiveQuerySource {
  const AfterNewestSource(this.base, this.window);

  final LiveQuerySource base;
  final NewestWindow window;

  @override
  Stream<QuerySnapshot> watch(Query query) async* {
    await window.started;
    yield* base.watch(query);
  }

  @override
  Future<QuerySnapshot> fetchFromServer(Query query) =>
      base.fetchFromServer(query);

  @override
  Future<QuerySnapshot> fetchFromCache(Query query) =>
      base.fetchFromCache(query);
}

/// [current] with [fresh] added; the fresh copy of a document wins.
List<QueryDocumentSnapshot> mergeDocs(
  List<QueryDocumentSnapshot> current,
  List<QueryDocumentSnapshot> fresh,
) =>
    {
      for (final d in current) d.id: d,
      for (final d in fresh) d.id: d,
    }.values.toList();

/// Receipts whose printed number is [trans] or starts with trans/pos, asked
/// from the server without loading the day they were uploaded on. One field
/// only, so no composite index is needed.
List<Query> receiptNumberQueries(
  Query receipts, {
  required String trans,
  String pos = '',
  int limit = 60,
}) {
  final prefix = pos.isEmpty ? '$trans/' : '$trans/$pos/';
  // '0' is the character after '/', so this is everything that starts with
  // the prefix.
  final end = '${prefix.substring(0, prefix.length - 1)}0';
  return [
    receipts
        .where('receipt_number', isGreaterThanOrEqualTo: prefix)
        .where('receipt_number', isLessThan: end)
        .limit(limit),
    if (pos.isEmpty)
      receipts.where('receipt_number', isEqualTo: trans).limit(limit),
  ];
}

/// How many documents each whole list had when the server last confirmed it on
/// this device (TAG-264). A copy from the device is every matching document
/// that any query left there, so without this a few leftovers look like the
/// whole list.
class WholeListSizes {
  static const String _prefix = 'portal_whole_list_';
  static final Map<String, int> _sizes = {};

  static Future<void>? _loading;
  static bool _loaded = false;
  static bool get isLoaded => _loaded;

  static Future<void> load() => _loading ??= _read();

  static Future<void> _read() async {
    try {
      // The receipts never wait long for this.
      final prefs = await SharedPreferences.getInstance().timeout(const Duration(seconds: 1));
      for (final key in prefs.getKeys()) {
        if (!key.startsWith(_prefix)) continue;
        final size = prefs.getInt(key);
        if (size != null) _sizes.putIfAbsent(key.substring(_prefix.length), () => size);
      }
    } catch (e) {
      debugPrint('Sizes of the saved lists not read: $e');
    }
    _loaded = true;
  }

  static bool isKnown(String key) => _sizes.containsKey(key);

  /// Whether a copy of [length] documents is the whole list saved before.
  static bool covers(String key, int length) {
    final size = _sizes[key];
    return size != null && length >= size;
  }

  static Future<void> save(String key, int length) async {
    if (_sizes[key] == length) return;
    _sizes[key] = length;
    try {
      await (await SharedPreferences.getInstance()).setInt('$_prefix$key', length);
    } catch (e) {
      debugPrint('Size of the saved list not kept: $e');
    }
  }

  @visibleForTesting
  static void clear() {
    _sizes.clear();
    _loading = null;
    _loaded = false;
  }
}
