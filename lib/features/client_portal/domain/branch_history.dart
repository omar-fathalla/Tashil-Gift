import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/emulator_callable.dart';
import '../../../core/services/firebase_emulator_config.dart';
import '../../../core/services/firebase_scope.dart';

typedef BranchReceiptsCall = Future<Object?> Function(Map<String, Object?> payload);

/// The `listBranchReceipts` callable.
final branchReceiptsCallProvider = Provider<BranchReceiptsCall>((ref) => (payload) async {
      const name = 'listBranchReceipts';
      return kFirebaseEmulator
          ? await callEmulatorCallable(name, payload)
          : (await scopedFunctions()
                  .httpsCallable(name, options: HttpsCallableOptions(timeout: const Duration(seconds: 20)))
                  .call<dynamic>(payload))
              .data;
    });

/// The receipts of one branch as the server lists them, newest first (TAG-219):
/// the newest page, older pages on request, and refreshes that read only what
/// is new.
class BranchHistory {
  BranchHistory({
    required this.campaignId,
    required this.branchName,
    required this.call,
    this.onRead,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const int firstPage = 100;
  static const int olderPage = 300;

  /// A refresh also reads this much of the past again, for receipts whose
  /// gift was given after they were listed.
  static const Duration overlap = Duration(minutes: 30);

  final String campaignId;
  final String branchName;
  final BranchReceiptsCall call;

  /// Called after each answer of the server (TAG-383: the copy is saved).
  final void Function(BranchHistory history)? onRead;
  final DateTime Function() _now;

  /// TAG-383: a list opened again this long after its last whole page is read
  /// whole, so a receipt deleted, moved or refused since then is corrected.
  static const Duration wholeAgainAfter = Duration(minutes: 5);

  /// An open page asks once a minute; past this, the list is not of now.
  static const Duration currentFor = Duration(seconds: 90);

  List<Map<String, dynamic>> _rows = const [];
  bool _hasMore = false;
  bool _loaded = false;
  Future<void>? _running;
  bool _whole = false;
  DateTime? _wholeAt;
  DateTime? _checkedAt;

  /// Newest first; `timestamp` is a local [DateTime].
  List<Map<String, dynamic>> get rows => _rows;

  /// The branch has older receipts than these.
  bool get hasMore => _hasMore;
  bool get isLoaded => _loaded;
  bool get isLoading => _running != null;

  /// When the server last gave the newest receipts.
  DateTime? get checkedAt => _checkedAt;

  /// The next refresh replaces the list: nothing may be added to it before.
  bool get isUnconfirmed => _whole;

  /// The list is what the server has now, not a saved one (TAG-383).
  bool get isCurrent {
    final at = _checkedAt;
    return _loaded && !_whole && at != null && _now().difference(at).abs() < currentFor;
  }

  /// TAG-383: shows a list saved on the phone until the first refresh, which
  /// replaces it.
  void restore({
    required List<Map<String, dynamic>> rows,
    required bool hasMore,
    required DateTime checkedAt,
  }) {
    if (_loaded) return;
    _rows = rows;
    _hasMore = hasMore;
    _checkedAt = checkedAt;
    _loaded = true;
    _whole = true;
  }

  /// TAG-383: the page was opened again, or the phone was.
  void reopened() {
    final at = _wholeAt;
    if (_loaded && (at == null || _now().difference(at).abs() >= wholeAgainAfter)) _whole = true;
  }

  /// The server no longer shows this list to this phone.
  void drop() {
    _rows = const [];
    _hasMore = _loaded = _whole = false;
    _wholeAt = _checkedAt = null;
  }

  /// The oldest listed receipt, or null.
  DateTime? get oldest => _rows.isEmpty ? null : _rows.last['timestamp'] as DateTime?;

  int get otherSessionCount => _rows.where((m) => m['same_session'] != true).length;

  /// The first page, then only what is new. One request at a time.
  Future<void> refresh() => _alone(() async {
        final asked = _now();
        final newest = _loaded && !_whole && _rows.isNotEmpty ? _rows.first['timestamp'] as DateTime? : null;
        final since = newest?.subtract(overlap);
        final page = _Page(await call({
          'campaignId': campaignId,
          'branchName': branchName,
          'limit': _whole && _listedOn(asked) > firstPage ? olderPage : firstPage,
          if (since != null) 'since': since.toUtc().toIso8601String(),
        }));
        // An older server ignores the page and sends its whole list. And when
        // more than a page is new, what is listed no longer joins up with it.
        if (since == null || page.hasMore != false) {
          _rows = page.rows;
          _hasMore = page.hasMore ?? false;
        } else {
          // A receipt deleted since then goes away with its time range.
          _rows = _merge(page.rows, _rows.where((r) => (r['timestamp'] as DateTime?)?.isBefore(since) ?? false));
        }
        if (since == null) {
          _whole = false;
          _wholeAt = asked;
        }
        _loaded = true;
        _checkedAt = asked;
        onRead?.call(this);
      });

  /// A busy day is replaced in one page, so its numbers do not drop and grow.
  int _listedOn(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    return _rows.where((r) => (r['timestamp'] as DateTime?)?.isBefore(day) == false).length;
  }

  Future<void> loadOlder() => _alone(() async {
        final before = oldest;
        if (!_hasMore || before == null) return;
        final page = _Page(await call({
          'campaignId': campaignId,
          'branchName': branchName,
          'limit': olderPage,
          'before': before.toUtc().toIso8601String(),
        }));
        final merged = _merge(_rows, page.rows);
        // A page that brings nothing new must not be asked for again and again.
        _hasMore = page.hasMore == true && merged.length > _rows.length;
        _rows = merged;
        onRead?.call(this);
      });

  Future<void> _alone(Future<void> Function() work) =>
      _running ??= work().whenComplete(() => _running = null);

  static List<Map<String, dynamic>> _merge(
    Iterable<Map<String, dynamic>> first,
    Iterable<Map<String, dynamic>> then,
  ) {
    final ids = <String>{};
    return [
      for (final r in first.followedBy(then))
        if (ids.add('${r['id']}')) r,
    ];
  }
}

class _Page {
  factory _Page(Object? answer) {
    final list = answer is Map ? answer['receipts'] : null;
    // A failure, not an empty branch.
    if (list is! List) throw const FormatException('listBranchReceipts: no receipts');
    final more = (answer as Map)['hasMore'];
    return _Page._([
      for (final r in list)
        if (r is Map)
          {
            for (final e in r.entries) '${e.key}': e.value,
            'timestamp': DateTime.tryParse('${r['timestamp'] ?? ''}')?.toLocal(),
            'from_branch_history': true,
          },
    ], more is bool ? more : null);
  }

  _Page._(this.rows, this.hasMore);

  final List<Map<String, dynamic>> rows;

  /// Null from a server older than TAG-219.
  final bool? hasMore;
}
