import 'dart:async';

import 'package:flutter/foundation.dart';

import 'branch_history.dart' show BranchReceiptsCall;

/// One campaign item read from a receipt.
class ReceiptItem {
  const ReceiptItem({required this.name, this.barcode = '', this.quantity = 1, this.price, this.total});

  static ReceiptItem? fromMap(Object? raw) {
    if (raw is! Map) return null;
    double? money(Object? v) => v is num && v.isFinite && v > 0 ? v.toDouble() : null;
    final q = raw['quantity'];
    final quantity = q is num && q.isFinite && q > 0 ? q : 1;
    final price = money(raw['price']);
    return ReceiptItem(
      name: '${raw['name'] ?? ''}'.trim(),
      barcode: '${raw['barcode'] ?? ''}'.trim(),
      quantity: quantity,
      price: price,
      total: money(raw['total']) ?? (price == null ? null : price * quantity),
    );
  }

  final String name;
  final String barcode;
  final num quantity;

  /// Null when the price could not be read.
  final double? price;
  final double? total;
}

enum ReceiptItemsStatus { loading, ready, failed }

/// TAG-382: the campaign's items on one receipt, asked for when its card is
/// opened and kept while the log is open. The server decides which lines are
/// the campaign's, as it does when the gift is given.
class ReceiptItems extends ChangeNotifier {
  ReceiptItems({
    required this.call,
    required this.campaignId,
    required this.branchName,
    required this.receiptId,
    required this.version,
    this.savedLines,
  });

  final BranchReceiptsCall call;
  final String campaignId;

  /// Null when no one branch is picked; the server answers for a branch only.
  final String? branchName;
  final String receiptId;

  /// Changes when the receipt was read again.
  final String version;

  /// The lines of a receipt this phone sent itself, for when the server does
  /// not answer.
  final Object? savedLines;

  ReceiptItemsStatus _status = ReceiptItemsStatus.loading;
  ReceiptItemsStatus get status => _status;

  /// Null when the receipt was saved without its lines.
  List<ReceiptItem>? get items => _items;
  List<ReceiptItem>? _items;

  /// The rest of a long receipt was asked for.
  bool get showsAll => _showsAll;
  bool _showsAll = false;
  void showAll() {
    _showsAll = true;
    notifyListeners();
  }

  Future<void>? _running;

  /// One request at a time.
  Future<void> load() => _running ??= _load().whenComplete(() => _running = null);

  void retry() {
    if (_running != null) return;
    _status = ReceiptItemsStatus.loading;
    notifyListeners();
    unawaited(load());
  }

  Future<void> _load() async {
    try {
      final branch = branchName;
      if (branch == null || branch.isEmpty) throw StateError('no branch');
      final answer = await call({'campaignId': campaignId, 'branchName': branch, 'receiptId': receiptId});
      // A server from before TAG-382 answers with its list.
      if (answer is! Map || !answer.containsKey('items')) throw const FormatException('no items in the answer');
      final list = answer['items'];
      _items = list is List ? _read(list) : null;
      _status = ReceiptItemsStatus.ready;
    } catch (e) {
      debugPrint('listBranchReceipts items unavailable: $e');
      final own = savedLines;
      if (own is List && own.isNotEmpty) {
        _items = _read(own.where((l) => l is Map && l['isTargetCompany'] == true));
        _status = ReceiptItemsStatus.ready;
      } else {
        _status = ReceiptItemsStatus.failed;
      }
    }
    notifyListeners();
  }

  static List<ReceiptItem> _read(Iterable<Object?> lines) =>
      [for (final l in lines) ?ReceiptItem.fromMap(l)];
}
