import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/services/live_data_freshness.dart';
import '../../../core/services/newest_first_source.dart';

/// Which receipts of a campaign the staff's invoices log asks for (TAG-236).
@immutable
class StaffReceiptsView {
  const StaffReceiptsView({required this.campaignId, this.branchIds = const [], this.from, this.until});

  /// Every status a receipt is saved with; the same list as RECEIPT_STATUSES
  /// in functions/list_branch_receipts.js.
  static const List<String> statuses = ['accepted', 'rejected', 'pending_review'];

  final String campaignId;

  /// The ids of the picked branch; empty for all branches.
  final List<String> branchIds;

  /// First moment of the period, and the first moment after it.
  final DateTime? from;
  final DateTime? until;

  bool get _isOneDay {
    final f = from, u = until;
    return f != null && u != null && !u.isAfter(DateTime(f.year, f.month, f.day + 1));
  }

  /// All branches over more than a day can be the whole campaign, so it loads
  /// page by page. A branch, or one day, loads completely.
  bool get isPaged => branchIds.isEmpty && !_isOneDay;

  /// Newest first. Needs (campaignId, branch_id, timestamp desc) for a branch
  /// and (campaignId, status, timestamp desc) for all of them. The status list
  /// is there only because (campaignId, timestamp) is not on production.
  Query<Map<String, dynamic>> query(FirebaseFirestore firestore) {
    var q = firestore.collection('receipts_transactions').where('campaignId', isEqualTo: campaignId);
    if (branchIds.isEmpty) {
      q = q.where('status', whereIn: statuses);
    } else if (branchIds.length == 1) {
      q = q.where('branch_id', isEqualTo: branchIds.single);
    } else {
      q = q.where('branch_id', whereIn: branchIds);
    }
    if (from case final f?) q = q.where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(f));
    if (until case final u?) q = q.where('timestamp', isLessThan: Timestamp.fromDate(u));
    return q.orderBy('timestamp', descending: true);
  }

  @override
  bool operator ==(Object other) =>
      other is StaffReceiptsView &&
      other.campaignId == campaignId &&
      listEquals(other.branchIds, branchIds) &&
      other.from == from &&
      other.until == until;

  @override
  int get hashCode => Object.hash(campaignId, Object.hashAll(branchIds), from, until);
}

/// The receipts of one [StaffReceiptsView], kept live (TAG-236).
class StaffReceipts {
  StaffReceipts({required this.firestore, required this.source, required this.view, required this.onChanged}) {
    _open();
  }

  static const int pageSize = 100;

  final FirebaseFirestore firestore;
  final LiveQuerySource source;
  final StaffReceiptsView view;
  final void Function() onChanged;

  late final LiveDataFreshness freshness = LiveDataFreshness(onChanged: _changed);

  StreamSubscription<QuerySnapshot>? _subscription;
  int _opened = 0;
  bool _closed = false;

  List<DocumentSnapshot> _live = const [];

  /// Paged view only: receipts older than the live page. They are read once.
  List<DocumentSnapshot> _older = const [];
  bool _answered = false;
  bool _hasMore = false;
  bool _loadingOlder = false;
  bool _olderFailed = false;

  List<DocumentSnapshot>? _docs;

  /// Newest first. The same list object until something changes.
  List<DocumentSnapshot> get docs => _docs ??= _join();

  /// The server answered the whole query, or its newest page.
  bool get isAnswered => _answered;

  /// There are older receipts in this period than [docs].
  bool get hasMore => _hasMore;
  bool get isLoadingOlder => _loadingOlder;
  bool get olderFailed => _olderFailed;

  void _open() {
    final opened = ++_opened;
    unawaited(_subscription?.cancel());
    final query = view.query(firestore);
    _subscription = freshness
        .watch(
          view.isPaged
              ? source
              : NewestFirstSource(
                  source,
                  orderField: 'timestamp',
                  isOrdered: true,
                  onEarly: (docs) {
                    if (_closed || opened != _opened || _answered) return;
                    _live = _merged(docs, _live);
                    _changed();
                  },
                ),
          view.isPaged ? query.limit(pageSize) : query,
          onData: _accept,
        )
        // freshness keeps the error.
        .listen((_) {}, onError: (_) {});
  }

  void _accept(QuerySnapshot snapshot) {
    if (_closed) return;
    final fresh = snapshot.docs;
    if (snapshot.metadata.isFromCache && !_answered) {
      // The copy on the device may be missing what already arrived.
      _live = _merged(fresh, _live);
    } else {
      if (view.isPaged) _keepPushedOut(fresh);
      _live = fresh;
    }
    if (!snapshot.metadata.isFromCache && !_answered) {
      _answered = true;
      _hasMore = view.isPaged && fresh.length >= pageSize;
    }
    _docs = null;
  }

  /// New receipts push the oldest ones out of the live page; they stay listed.
  /// A receipt that left from the middle of the page was deleted or moved.
  void _keepPushedOut(List<DocumentSnapshot> fresh) {
    if (!_answered || fresh.length < pageSize) return;
    final ids = {for (final d in fresh) d.id};
    final end = _time(fresh.last);
    final pushed = [
      for (final d in _live)
        if (!ids.contains(d.id) && !_time(d).isAfter(end)) d,
    ];
    if (pushed.isEmpty) return;
    _older = _merged(pushed, _older);
  }

  Future<void> loadOlder() async {
    if (_loadingOlder || !_hasMore || docs.isEmpty) return;
    _loadingOlder = true;
    _olderFailed = false;
    _changed();
    try {
      final page = await source
          .fetchFromServer(view.query(firestore).startAfterDocument(docs.last).limit(pageSize))
          .timeout(LiveDataFreshness.refreshTimeout);
      _older = _merged(_older, page.docs);
      _hasMore = page.docs.length >= pageSize;
    } catch (e) {
      debugPrint('Older receipts not loaded: $e');
      _olderFailed = true;
    } finally {
      _loadingOlder = false;
      _changed();
    }
  }

  /// Reads one receipt again after it was changed here. Only an older page
  /// needs it; the rest is live.
  Future<void> reload(String id) async {
    if (!_older.any((d) => d.id == id)) return;
    try {
      final doc = await firestore.collection('receipts_transactions').doc(id).get();
      final keep = doc.exists && doc.data()?['campaignId'] == view.campaignId;
      _older = [
        for (final d in _older)
          if (d.id != id) d else if (keep) doc,
      ];
      _changed();
    } catch (e) {
      debugPrint('Receipt not read again: $e');
    }
  }

  /// Asks the server again, and follows it again when it answers.
  Future<void> refresh() async {
    if (await freshness.refresh() && !_closed) _open();
  }

  void close() {
    _closed = true;
    final unfinished = !_answered && freshness.state != DataFreshness.failed;
    final cancelled = _subscription?.cancel();
    freshness.dispose();
    // TAG-235: what is still on its way for a large query would hold up the
    // next small one on the shared connection.
    if (unfinished && view.branchIds.isEmpty) {
      unawaited(Future.value(cancelled).whenComplete(() => source.reconnect(firestore)));
    }
  }

  void _changed() {
    if (_closed) return;
    _docs = null;
    onChanged();
  }

  List<DocumentSnapshot> _join() =>
      _merged(_live, _older)..sort((a, b) => _time(b).compareTo(_time(a)));

  static List<DocumentSnapshot> _merged(List<DocumentSnapshot> first, List<DocumentSnapshot> then) {
    final ids = <String>{};
    return [
      for (final d in [...first, ...then])
        if (ids.add(d.id)) d,
    ];
  }

  static DateTime _time(DocumentSnapshot d) {
    final t = (d.data() as Map<String, dynamic>?)?['timestamp'];
    // A receipt being saved right now has no server time yet.
    return t is Timestamp ? t.toDate() : DateTime.now();
  }
}
