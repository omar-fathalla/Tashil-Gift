import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How far the numbers on screen can be trusted (TAG-192).
enum DataFreshness {
  /// Nothing is being loaded yet.
  idle,

  /// Shown from the copy saved on the device; the server has not answered.
  saved,

  /// Still the saved copy after [LiveDataFreshness.slowAfter], or a manual
  /// refresh got no answer in time while the live query is still loading.
  slow,

  /// The live update or a manual refresh failed; the saved copy stays.
  failed,

  /// The server confirmed this data.
  confirmed,
}

/// Opens a live query and reads it from the server. Tests replace it to
/// control `isFromCache`, which fake_cloud_firestore cannot do.
class LiveQuerySource {
  const LiveQuerySource();

  /// Metadata changes are needed: when the server confirms data equal to the
  /// saved copy, only `isFromCache` changes.
  Stream<QuerySnapshot> watch(Query query) =>
      query.snapshots(includeMetadataChanges: true);

  /// The same for the few newest documents, which open before the whole query
  /// (TAG-264).
  Stream<QuerySnapshot> watchNewest(Query query) => watch(query);

  Future<QuerySnapshot> fetchFromServer(Query query) =>
      query.get(const GetOptions(source: Source.server));

  Future<QuerySnapshot> fetchFromCache(Query query) =>
      query.get(const GetOptions(source: Source.cache));

  /// Drops the shared connection with everything still queued on it, then opens
  /// it again. Cancelling a large live query does not stop the answer that is
  /// already on its way, and the next small query waits behind it (TAG-235).
  Future<void> reconnect(FirebaseFirestore firestore) async {
    try {
      await firestore.disableNetwork();
    } catch (e) {
      debugPrint('Connection not dropped: $e');
    } finally {
      try {
        await firestore.enableNetwork();
      } catch (e) {
        debugPrint('Connection not reopened: $e');
      }
    }
  }
}

final liveQuerySourceProvider =
    Provider<LiveQuerySource>((ref) => const LiveQuerySource());

/// What the notice above the numbers needs to know, for one query
/// ([LiveDataFreshness]) or a whole screen (`LiveQueries`).
abstract interface class DataFreshnessView {
  DataFreshness get state;
  Object? get error;
  bool get isRefreshing;

  /// Exports must not leave the screen with numbers the server did not confirm.
  bool get blocksExport;
}

/// Follows one live query at a time and says whether its data is confirmed by
/// the server or is only the copy saved on the device.
class LiveDataFreshness implements DataFreshnessView {
  LiveDataFreshness({required this.onChanged});

  static const Duration slowAfter = Duration(seconds: 10);
  static const Duration refreshTimeout = Duration(seconds: 15);

  /// Called when the state changes outside of [watch].
  final void Function() onChanged;

  DataFreshness _state = DataFreshness.idle;
  Object? _error;

  /// The live query itself ended with an error, so nothing more will arrive.
  bool _liveFailed = false;
  bool _refreshing = false;
  int _revision = 0;
  int _generation = 0;
  Timer? _slowTimer;
  Query? _query;
  LiveQuerySource? _source;
  void Function(QuerySnapshot)? _onData;

  @override
  DataFreshness get state => _state;
  @override
  Object? get error => _error;
  @override
  bool get isRefreshing => _refreshing;

  /// Grows with every snapshot, so memoized numbers are computed again even if
  /// the receipts have the same ids and count.
  int get revision => _revision;

  @override
  bool get blocksExport =>
      _state != DataFreshness.idle && _state != DataFreshness.confirmed;

  /// Starts following [query]. Safe to call during build. Events of the query
  /// followed before are ignored from here on.
  Stream<QuerySnapshot> watch(
    LiveQuerySource source,
    Query query, {
    required void Function(QuerySnapshot snapshot) onData,
  }) {
    final generation = ++_generation;
    _source = source;
    _query = query;
    _onData = onData;
    _refreshing = false;
    _state = DataFreshness.saved;
    _error = null;
    _liveFailed = false;
    _startSlowTimer();

    // A real query emits QuerySnapshot<Map<String, dynamic>>, and transform()
    // needs the exact type.
    return source.watch(query).cast<QuerySnapshot>().transform(
          StreamTransformer<QuerySnapshot, QuerySnapshot>.fromHandlers(
            handleData: (snapshot, sink) {
              if (generation == _generation) _accept(snapshot);
              sink.add(snapshot);
            },
            handleError: (error, stackTrace, sink) {
              if (generation == _generation) {
                _liveFailed = true;
                _fail(error);
              }
              sink.addError(error, stackTrace);
            },
          ),
        );
  }

  /// Asks the server directly. True when it answered, and the caller then
  /// opens the live query again.
  Future<bool> refresh() async {
    final source = _source;
    final query = _query;
    if (source == null || query == null || _refreshing) return false;
    final generation = _generation;
    _refreshing = true;
    _slowTimer?.cancel();
    onChanged();
    try {
      final snapshot =
          await source.fetchFromServer(query).timeout(refreshTimeout);
      if (generation != _generation) return false;
      _refreshing = false;
      _accept(snapshot);
      return true;
    } catch (error) {
      if (generation != _generation) return false;
      _refreshing = false;
      // The live query may have delivered while this request was failing.
      if (_state == DataFreshness.confirmed) {
        onChanged();
      } else if (error is TimeoutException && !_liveFailed) {
        // TAG-228: the live query is still downloading a large campaign.
        // That is slow, not a failed update.
        _state = DataFreshness.slow;
        _error = null;
        onChanged();
      } else {
        _fail(error);
      }
      return false;
    }
  }

  void dispose() {
    _generation++;
    _slowTimer?.cancel();
  }

  void _accept(QuerySnapshot snapshot) {
    _revision++;
    _onData?.call(snapshot);
    if (!snapshot.metadata.isFromCache) {
      _slowTimer?.cancel();
      _state = DataFreshness.confirmed;
      _error = null;
    } else if (_state == DataFreshness.confirmed) {
      // The connection dropped after the numbers were confirmed.
      _state = DataFreshness.saved;
      _startSlowTimer();
    }
    onChanged();
  }

  void _fail(Object error) {
    _slowTimer?.cancel();
    _state = DataFreshness.failed;
    _error = error;
    onChanged();
  }

  void _startSlowTimer() {
    _slowTimer?.cancel();
    _slowTimer = Timer(slowAfter, () {
      if (_state != DataFreshness.saved) return;
      _state = DataFreshness.slow;
      onChanged();
    });
  }
}
