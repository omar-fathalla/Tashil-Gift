import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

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
