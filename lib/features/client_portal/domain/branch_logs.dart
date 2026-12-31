/// TAG-383: the rep app opens «سجل الفواتير» on the last list of the branch,
/// and updates it behind. The lists live as long as the app, and the newest
/// receipts are also kept on the phone for the next start. The web link has
/// none of this: [branchLogsProvider] is null there.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'branch_history.dart';

final branchLogsProvider = Provider<BranchLogs?>((_) => null);

/// Whose list it is. [uid] too: `same_session` in the rows is of that session.
typedef BranchLogKey = ({String uid, String companySlug, String campaignId, String branchName});

/// A list as it is kept on the phone: what listBranchReceipts answered (no
/// customer name, the last 3 digits of the phone), and never a receipt's items.
@immutable
class SavedBranchLog {
  const SavedBranchLog({required this.rows, required this.hasMore, required this.checkedAt});

  /// Throws on anything that is not a list saved by [toJson].
  factory SavedBranchLog.fromJson(Map<String, dynamic> json) => SavedBranchLog(
        hasMore: json['hasMore'] as bool,
        checkedAt: DateTime.parse(json['checkedAt'] as String).toLocal(),
        rows: [
          for (final r in json['rows'] as List)
            {
              ...(r as Map<String, dynamic>),
              'timestamp': DateTime.tryParse('${r['timestamp'] ?? ''}')?.toLocal(),
            },
        ],
      );

  final List<Map<String, dynamic>> rows;
  final bool hasMore;
  final DateTime checkedAt;

  Map<String, dynamic> toJson() => {
        'hasMore': hasMore,
        'checkedAt': checkedAt.toUtc().toIso8601String(),
        'rows': [
          for (final r in rows)
            {...r, 'timestamp': (r['timestamp'] as DateTime?)?.toUtc().toIso8601String()},
        ],
      };
}

/// The sealed files (features/client_portal/offline).
abstract interface class BranchLogFiles {
  /// Null when there is none, or it cannot be read.
  Future<SavedBranchLog?> read(BranchLogKey key);
  Future<void> write(BranchLogKey key, SavedBranchLog log);
  Future<void> remove(BranchLogKey key);

  /// Everything, also what is still being written.
  Future<void> clear();
}

class BranchLogs {
  BranchLogs({this.files, DateTime Function()? now}) : _now = now ?? DateTime.now;

  /// Null: in memory only.
  final BranchLogFiles? files;
  final DateTime Function() _now;

  /// Kept on the phone. A busy branch has about 200 receipts a day.
  static const int keptRows = 400;

  /// An older copy is never shown.
  static const Duration maxAge = Duration(days: 1);

  /// The page does not wait longer than this for the phone's own copy.
  static const Duration restoreLimit = Duration(seconds: 2);

  final _open = <BranchLogKey, BranchHistory>{};

  BranchHistory open(BranchLogKey key, BranchReceiptsCall call) {
    if (_open[key] case final known?) return known..reopened();
    return _open[key] = BranchHistory(
      campaignId: key.campaignId,
      branchName: key.branchName,
      call: call,
      now: _now,
      onRead: _save,
    );
  }

  /// Null once the list was forgotten: a late answer is not saved then.
  BranchLogKey? _keyOf(BranchHistory history) {
    for (final MapEntry(:key, :value) in _open.entries) {
      if (identical(value, history)) return key;
    }
    return null;
  }

  /// Shows the phone's copy in a list that has nothing yet. Never throws.
  Future<void> restore(BranchHistory history) async {
    final key = _keyOf(history);
    if (key == null || history.isLoaded) return;
    try {
      final saved = await files?.read(key).timeout(restoreLimit);
      if (saved == null || _keyOf(history) == null) return;
      final age = _now().difference(saved.checkedAt);
      // A clock that was turned back gives no age to trust.
      if (age.isNegative || age > maxAge) return;
      history.restore(rows: saved.rows, hasMore: saved.hasMore, checkedAt: saved.checkedAt);
    } catch (e) {
      debugPrint('[BranchLogs] saved list not read: ${e.runtimeType}');
    }
  }

  void _save(BranchHistory history) {
    final key = _keyOf(history), at = history.checkedAt;
    if (key == null || at == null) return;
    final rows = history.rows;
    _quietly(files?.write(
      key,
      SavedBranchLog(
        rows: rows.length > keptRows ? rows.sublist(0, keptRows) : rows,
        hasMore: history.hasMore || rows.length > keptRows,
        checkedAt: at,
      ),
    ));
  }

  /// The server refused this list to this phone.
  Future<void> drop(BranchHistory history) async {
    final key = _keyOf(history);
    history.drop();
    if (key != null) await _quietly(files?.remove(key));
  }

  /// Signed out, or another branch or company.
  Future<void> clear() async {
    _open.clear();
    await files?.clear();
  }

  Future<void> _quietly(Future<void>? change) async {
    try {
      await change;
    } catch (e) {
      debugPrint('[BranchLogs] list not saved: ${e.runtimeType}');
    }
  }
}
