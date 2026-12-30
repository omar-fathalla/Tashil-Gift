import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'live_data_freshness.dart';

/// The live queries behind one screen (TAG-194).
///
/// A screen that adds up receipts, gifts and campaigns is confirmed only when
/// the server confirmed every one of them, so [state] is the worst of all.
/// Each query keeps its own [LiveDataFreshness]; none cancels another.
class LiveQueries implements DataFreshnessView {
  LiveQueries({required this.onChanged, this.forgets = false});

  /// Leaves nothing of its documents in memory after [dispose]: in the app
  /// another person or company may open next (TAG-326).
  final bool forgets;

  /// Called when documents or [state] change.
  final void Function() onChanged;

  /// Last documents per cache key, so a tab opens again without a spinner.
  static final Map<String, List<QueryDocumentSnapshot>> _saved = {};

  final Map<String, _LiveQuery> _queries = {};
  bool _disposed = false;

  /// Follows [query] under [name]. Does nothing when [name] already follows
  /// [cacheKey], so it is safe to call from build. [cacheKey] must name the
  /// screen and every filter of the query.
  ///
  /// The device answers an empty list both for "none" and for "never loaded".
  /// So an empty copy counts as nothing to show until the server confirms it,
  /// except with [mayBeEmpty], for documents a company normally has none of.
  void open(
    String name,
    LiveQuerySource source,
    Query query, {
    required String cacheKey,
    bool mayBeEmpty = false,
  }) {
    final current = _queries[name];
    if (current?.cacheKey == cacheKey) return;
    current?.dispose();
    _start(_queries[name] = _LiveQuery(source, query, cacheKey, mayBeEmpty, _changed));
  }

  void close(String name) => _queries.remove(name)?.dispose();

  /// The documents to show for [name], or null when nothing arrived yet.
  List<QueryDocumentSnapshot>? docs(String name) =>
      _saved[_queries[name]?.cacheKey];

  /// Every open query has documents to show, or the server said it has none.
  bool get hasAll =>
      _queries.values.every((q) => _saved.containsKey(q.cacheKey));

  @override
  DataFreshness get state {
    const worstFirst = [
      DataFreshness.failed,
      DataFreshness.slow,
      DataFreshness.saved,
      DataFreshness.confirmed,
    ];
    for (final s in worstFirst) {
      if (_queries.values.any((q) => q.freshness.state == s)) return s;
    }
    return DataFreshness.idle;
  }

  @override
  Object? get error => _queries.values
      .where((q) => q.freshness.state == DataFreshness.failed)
      .firstOrNull
      ?.freshness
      .error;

  @override
  bool get isRefreshing => _queries.values.any((q) => q.freshness.isRefreshing);

  @override
  bool get blocksExport =>
      state != DataFreshness.idle && state != DataFreshness.confirmed;

  /// Everything a notice, an export or an edit lock depends on. A screen shows
  /// a change of it at once, and may wait with the numbers (TAG-261).
  Object get status => (state, error, isRefreshing, hasAll);

  /// Grows with every snapshot of any query, for memoized numbers.
  int get revision =>
      _queries.values.fold(0, (sum, q) => sum + q.freshness.revision);

  /// Asks the server for the queries it did not confirm, then follows the ones
  /// that answered again.
  Future<void> refresh() async {
    final waiting = _queries.values
        .where((q) => q.freshness.state != DataFreshness.confirmed)
        .toList();
    await Future.wait([
      for (final q in waiting)
        q.freshness.refresh().then((answered) {
          if (answered && !_disposed && _queries.containsValue(q)) _start(q);
        }),
    ]);
  }

  /// Opens the queries that are not confirmed again, for a screen that has
  /// nothing to show.
  void retry() {
    for (final q in _queries.values.toList()) {
      if (q.freshness.state != DataFreshness.confirmed) _start(q);
    }
    _changed();
  }

  void dispose() {
    _disposed = true;
    for (final q in _queries.values) {
      q.dispose();
      if (forgets) _saved.remove(q.cacheKey);
    }
    _queries.clear();
  }

  void _changed() {
    if (!_disposed) onChanged();
  }

  void _start(_LiveQuery q) {
    q.subscription?.cancel();
    q.subscription = q.freshness.watch(
      q.source,
      q.query,
      onData: (snapshot) {
        // An empty copy from the device never replaces saved documents, but an
        // empty answer from the server does.
        if (snapshot.docs.isNotEmpty ||
            !snapshot.metadata.isFromCache ||
            (q.mayBeEmpty && !_saved.containsKey(q.cacheKey))) {
          _saved[q.cacheKey] = snapshot.docs;
        }
      },
    ).listen(null, onError: (_) {});
  }
}

class _LiveQuery {
  _LiveQuery(this.source, this.query, this.cacheKey, this.mayBeEmpty, void Function() onChanged)
      : freshness = LiveDataFreshness(onChanged: onChanged);

  final LiveQuerySource source;
  final Query query;
  final String cacheKey;
  final bool mayBeEmpty;
  final LiveDataFreshness freshness;
  StreamSubscription<QuerySnapshot>? subscription;

  void dispose() {
    freshness.dispose();
    subscription?.cancel();
  }
}
