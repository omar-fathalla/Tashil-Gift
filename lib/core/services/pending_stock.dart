import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../features/admin/domain/event_model.dart';

/// TAG-266: gifts handed out and not yet taken off the campaign document.
///
/// A claim writes only its branch's small doc `events/{id}/stock_used/{branch}`
/// (`functions/stock_used.js`), and the server brings `allocatedPrizes` up to
/// date later. So what a stock row really has left is its `remainingQuantity`
/// minus the count waiting there. This follows those docs for the campaigns on
/// screen and gives back each campaign with the real numbers.
///
/// For display and for the checks on the device only: a campaign that went
/// through [apply] must never be written back, the counts would be taken off
/// twice. When the docs can't be read the campaign's own numbers are shown;
/// they are at most about 10 minutes old and the server decides every claim.
class PendingStock {
  PendingStock({required this.onChanged});

  /// Called when a count changed.
  final VoidCallback onChanged;

  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> _following = {};
  final Map<String, List<Map<String, dynamic>>> _used = {};
  final Map<String, List<AllocatedPrize>> _rows = {};

  /// The counts that were taken off [_rows] last, and those the server has
  /// moved onto the campaign since ([_markMoved]).
  final Map<String, Set<String>> _taken = {};
  final Map<String, Set<String>> _moved = {};
  final Map<String, Timer> _timers = {};

  /// The two halves of a move come together or milliseconds apart. After this
  /// long the change of the campaign was something else, and the counts are
  /// taken off again.
  static const moveGap = Duration(seconds: 5);

  /// How long after a refused or broken read the counts are asked for again.
  static const retryAfter = Duration(seconds: 10);
  FirebaseFirestore? _db;
  int _revision = 0;

  /// Changes with every change of the counts. A screen that keeps its computed
  /// numbers (`Memo`) must have it among the inputs, or it keeps old stock.
  int get revision => _revision;

  /// Campaigns whose first counts arrived: those show at once (`liveStatus`),
  /// later ones at the pace of the screen.
  int get counted => _used.length;

  /// Follows the campaigns of [events] that track stock, and no other. Safe to
  /// call from build.
  void follow(FirebaseFirestore db, Iterable<EventModel> events) {
    if (!identical(_db, db)) {
      dispose();
      _db = db;
    }
    final ids = {
      for (final e in events)
        // A campaign from its small copy has the counts off already (TAG-277).
        if (e.id.isNotEmpty && e.allocatedPrizes.isNotEmpty && e.repStock == null) e.id,
    };
    for (final id in _following.keys.where((id) => !ids.contains(id)).toList()) {
      _following.remove(id)?.cancel();
      _timers.remove(id)?.cancel();
      _timers.remove('retry:$id')?.cancel();
      if (_used.remove(id) != null) _revision++;
      _rows.remove(id);
      _taken.remove(id);
      _moved.remove(id);
    }
    for (final id in ids) {
      if (_following.containsKey(id)) continue;
      _listen(db, id);
    }
  }

  void _listen(FirebaseFirestore db, String id) {
    _following[id] = db
        .collection('events/$id/stock_used')
        .where('units', isGreaterThan: 0)
        // The device's own copy is skipped below, so the answer of the server
        // must arrive even when it is the same.
        .snapshots(includeMetadataChanges: true)
        .listen((snapshot) => _onSnapshot(id, snapshot), onError: (Object e) {
      debugPrint('[PendingStock] $id: $e');
      // An error ends the stream, for example while the campaign is stopped.
      _timers['retry:$id']?.cancel();
      _timers['retry:$id'] = Timer(retryAfter, () {
        if (_following.containsKey(id)) _listen(db, id);
      });
    });
  }

  void _onSnapshot(String id, QuerySnapshot<Map<String, dynamic>> snapshot) {
    // A saved copy next to a newer campaign would take old counts off twice.
    if (snapshot.metadata.isFromCache || !_following.containsKey(id)) return;
    final docs = [for (final d in snapshot.docs) d.data()];
    if (docs.isEmpty && (_used[id] ?? const []).isEmpty) return;
    _used[id] = docs;
    _revision++;
    onChanged();
  }

  /// [event], as read from its document, with the waiting counts taken off.
  EventModel apply(EventModel event) {
    if (event.repStock != null) return event;
    final before = _rows[event.id];
    _rows[event.id] = event.allocatedPrizes;
    if (before != null) _markMoved(event.id, before, event.allocatedPrizes);
    return again(event);
  }

  /// Every server write of the balances moves the waiting counts in the same
  /// commit, but the campaign may reach the page before the emptied counts do.
  /// A count already taken off the older rows is then in the new rows, and
  /// taking it off again would show too little, even zero, for a moment.
  void _markMoved(String id, List<AllocatedPrize> before, List<AllocatedPrize> after) {
    final taken = _taken[id];
    if (identical(before, after) || taken == null || taken.isEmpty) return;
    final was = _balancesByBranch(before);
    final now = _balancesByBranch(after);
    for (final doc in _used[id] ?? const <Map<String, dynamic>>[]) {
      final key = _countKey(doc);
      final used = doc['used'];
      if (used is! Map || !taken.contains(key)) continue;
      final changed = used.values.whereType<Map<dynamic, dynamic>>().any((entry) {
        final branch = _bucket(_s(entry['branchId']), _s(entry['branchName']));
        return was[branch] != now[branch];
      });
      if (!changed || !_moved.putIfAbsent(id, () => {}).add(key)) continue;
      _timers[id]?.cancel();
      _timers[id] = Timer(moveGap, () {
        _moved.remove(id);
        _taken.remove(id);
        _revision++;
        onChanged();
      });
    }
  }

  static Map<String, String> _balancesByBranch(List<AllocatedPrize> rows) {
    final out = <String, StringBuffer>{};
    for (final p in rows) {
      out
          .putIfAbsent(_bucket(p.branchId, p.branchName), StringBuffer.new)
          .write('${_gift(p.giftId, p.name)}:${p.allocatedQuantity}:${p.remainingQuantity};');
    }
    return {for (final MapEntry(:key, :value) in out.entries) key: value.toString()};
  }

  /// One state of one branch's count: a later claim gives another key.
  static String _countKey(Map<String, dynamic> doc) =>
      '${doc['bucket']}|${doc['units']}|${doc['sinceMs']}|${doc['updatedAt']}';

  /// A campaign that already went through [apply], with the counts of now.
  EventModel again(EventModel event) {
    final rows = _rows[event.id];
    if (rows == null || event.repStock != null) return event;
    final moved = _moved[event.id] ?? const <String>{};
    final waiting = [
      for (final doc in _used[event.id] ?? const <Map<String, dynamic>>[])
        if (!moved.contains(_countKey(doc))) doc,
    ];
    _taken[event.id] = {for (final doc in waiting) _countKey(doc), ...moved};
    final left = takeOff(rows, waiting);
    return identical(left, event.allocatedPrizes) ? event : event.copyWith(allocatedPrizes: left);
  }

  void dispose() {
    for (final s in _following.values) {
      s.cancel();
    }
    for (final t in _timers.values) {
      t.cancel();
    }
    _following.clear();
    _timers.clear();
    _taken.clear();
    _moved.clear();
    _used.clear();
    _rows.clear();
  }

  static String _s(Object? v) => (v ?? '').toString().trim();
  static int _n(Object? v) => (v is num ? v : num.tryParse(_s(v)) ?? 0).toInt();

  static final _marks = RegExp('[\u064B-\u065F\u0670\u0640]');
  static final _alef = RegExp('[أإآ]');
  static final _brackets = RegExp(r'\s*\([^)]*\)|\s*\[[^\]]*\]');
  static final _branchWord = RegExp(r'^\s*فرع\s+');
  static final _spaces = RegExp(r'\s+');

  /// Same as `normBranch` in functions/stock_used.js.
  static String _normBranch(Object? v) => _s(v)
      .toLowerCase()
      .replaceAll(_marks, '')
      .replaceAll(_alef, 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(_brackets, ' ')
      .replaceFirst(_branchWord, '')
      .replaceAll(_spaces, ' ')
      .trim();

  static String _gift(String giftId, String name) => _s(giftId.isNotEmpty ? giftId : name).toLowerCase();

  /// The doc of a branch: `bucketOf` in functions/stock_used.js.
  static String docIdOf(String branchId, String branchName) {
    String hash(String text) => 'h_${sha256.convert(utf8.encode(text)).toString().substring(0, 32)}';
    final id = _s(branchId);
    if (id.isNotEmpty) return _plainId.hasMatch(id) ? 'b_$id' : hash('id:$id');
    final name = _normBranch(branchName);
    return name.isEmpty ? 'general' : hash('name:$name');
  }

  static final _plainId = RegExp(r'^[A-Za-z0-9_-]{1,200}$');

  /// Which branch doc a row is counted in: `bucketOf` without the hashing.
  static String _bucket(String branchId, String branchName) {
    final id = _s(branchId);
    return id.isNotEmpty ? 'id:$id' : 'name:${_normBranch(branchName)}';
  }

  /// `takeUsedOff` of functions/stock_used.js; both run the cases in
  /// test/fixtures/pending_stock_parity.json. Returns [rows] itself when
  /// nothing waits.
  static List<AllocatedPrize> takeOff(
    List<AllocatedPrize> rows,
    Iterable<Map<String, dynamic>> stockUsedDocs,
  ) {
    List<AllocatedPrize>? out;
    Map<String, int>? at;
    for (final doc in stockUsedDocs) {
      final used = doc['used'];
      if (used is! Map) continue;
      for (final MapEntry(:key, value: entry) in used.entries) {
        if (entry is! Map) continue;
        final n = _n(entry['n']);
        if (n <= 0) continue;
        out ??= List.of(rows);
        at ??= _slots(rows);
        final branch = _bucket(_s(entry['branchId']), _s(entry['branchName']));
        var i = at['$branch|$key'] ?? -1;
        if (i == -1) i = _movedRow(rows, entry);
        if (i == -1) continue;
        final left = out[i].remainingQuantity - n;
        out[i] = out[i].copyWith(remainingQuantity: left < 0 ? 0 : left);
      }
    }
    return out ?? rows;
  }

  /// Row index per branch and row key (`rowSlots`): old data may hold two rows
  /// of one gift in one branch.
  static Map<String, int> _slots(List<AllocatedPrize> rows) {
    final seen = <String, int>{};
    final at = <String, int>{};
    for (var i = 0; i < rows.length; i++) {
      final base = '${_bucket(rows[i].branchId, rows[i].branchName)}|g:${_gift(rows[i].giftId, rows[i].name)}';
      final nth = seen.update(base, (v) => v + 1, ifAbsent: () => 0);
      at['$base#$nth'] = i;
    }
    return at;
  }

  /// `findMovedRow`: the row got its branch id after the gift was counted.
  static int _movedRow(List<AllocatedPrize> rows, Map<dynamic, dynamic> entry) {
    final gift = _gift(_s(entry['giftId']), _s(entry['name']));
    final id = _s(entry['branchId']).toLowerCase();
    var hit = -1;
    for (var i = 0; i < rows.length; i++) {
      if (_gift(rows[i].giftId, rows[i].name) != gift) continue;
      final rowId = _s(rows[i].branchId).toLowerCase();
      final same = rowId.isNotEmpty && id.isNotEmpty
          ? rowId == id
          : _normBranch(rows[i].branchName) == _normBranch(entry['branchName']);
      if (!same) continue;
      if (hit != -1) return -1;
      hit = i;
    }
    return hit;
  }
}
