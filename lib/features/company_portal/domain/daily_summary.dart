import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firebase_service.dart';
import 'daily_branch_sales_model.dart';
import 'portal_branch_filter.dart';

typedef DailySummaryScope = ({String companySlug, String campaignId});

/// How long a screen waits to hear whether the summary is ready before it
/// loads the receipts instead.
const Duration _readyTimeout = Duration(seconds: 6);

/// TAG-263: may the screens read the server's ready totals of this campaign?
///
/// `state_{campaignId}` says so once the totals were compared with the
/// receipts; the server's daily check takes it back when they differ. No
/// answer, or an error, is a no: the screens then add up the receipts.
final dailySummaryReadyProvider =
    StreamProvider.autoDispose.family<bool, DailySummaryScope>((ref, scope) {
  final states = ref
      .watch(firestoreProvider)
      .collection(DailySummary.collection)
      .where('companySlug', isEqualTo: scope.companySlug)
      .where('campaignId', isEqualTo: scope.campaignId)
      .where('kind', isEqualTo: 'state');
  return _follow(ref, states, none: false, read: (docs) => docs.any((d) => d['ready'] == true)).distinct();
});

/// TAG-377: the campaigns of a company whose ready totals also hold the codes
/// of the customers, for pages that show several campaigns at once. Empty when
/// there is no answer.
final dailySummaryShoppersProvider = StreamProvider.autoDispose.family<Set<String>, String>((ref, companySlug) {
  final states = ref
      .watch(firestoreProvider)
      .collection(DailySummary.collection)
      .where('companySlug', isEqualTo: companySlug)
      .where('kind', isEqualTo: 'state');
  return _follow(ref, states, none: const <String>{}, read: (docs) => {
        for (final d in docs)
          // From rule 2 on (REV in functions/daily_summary.js).
          if (d['ready'] == true && ((d['rev'] as num?) ?? 0) >= 2) d['campaignId'].toString(),
      }).distinct(setEquals);
});

/// What [read] makes of the state documents, or [none] when they do not arrive.
Stream<T> _follow<T>(
  Ref ref,
  Query<Map<String, dynamic>> states, {
  required T none,
  required T Function(List<Map<String, dynamic>> docs) read,
}) {
  final out = StreamController<T>();
  final timeout = Timer(_readyTimeout, () => out.add(none));
  final sub = states.snapshots().listen(
    (snap) {
      // Nothing saved on the device yet is not an answer.
      if (snap.docs.isEmpty && snap.metadata.isFromCache) return;
      timeout.cancel();
      out.add(read([for (final d in snap.docs) d.data()]));
    },
    onError: (Object e) {
      debugPrint('Daily summary state not read: $e');
      timeout.cancel();
      out.add(none);
    },
  );
  ref.onDispose(() {
    timeout.cancel();
    sub.cancel();
    out.close();
  });
  return out.stream;
}

/// The server's totals of one campaign, one row per branch and printed day
/// (functions/daily_summary.js).
class DailySummary {
  const DailySummary._();

  static const collection = 'daily_campaign_branch_sales';

  /// The scope a screen can read the summary for: one campaign of one company.
  static DailySummaryScope? scope(String? companySlug, String? campaignId) {
    final slug = (companySlug ?? '').trim().toLowerCase();
    final id = (campaignId ?? '').trim();
    if (slug.isEmpty || id.isEmpty || id.toLowerCase() == 'all') return null;
    return (companySlug: slug, campaignId: id);
  }

  /// By the printed day, or with [byUploadDay] by the day of the upload.
  static Query<Map<String, dynamic>> query(
    FirebaseFirestore db,
    DailySummaryScope scope, {
    bool byUploadDay = false,
  }) =>
      db
          .collection(collection)
          .where('companySlug', isEqualTo: scope.companySlug)
          .where('campaignId', isEqualTo: scope.campaignId)
          .where('dayType', isEqualTo: byUploadDay ? 'upload' : 'receipt');

  /// The codes of the customers, one document per branch and printed day.
  static Query<Map<String, dynamic>> shoppersQuery(FirebaseFirestore db, DailySummaryScope scope) => db
      .collection(collection)
      .where('companySlug', isEqualTo: scope.companySlug)
      .where('campaignId', isEqualTo: scope.campaignId)
      .where('dayType', isEqualTo: 'shopper');

  static List<DailySummaryRow> rows(Iterable<DocumentSnapshot> docs) => [
        for (final d in docs)
          if (d.data() case final Map<String, dynamic> data when data['schema'] == 2) DailySummaryRow(d.id, data),
      ];

  /// The rows of the picked [branch], and how many receipts have no certain
  /// branch; as [PortalBranchFilter.split] does with the receipts.
  static PortalBranchSplit<DailySummaryRow> split(List<DailySummaryRow> rows, PortalBranchFilter branch) => (
        mine: [for (final r in rows) if (r.branch?.isSame(branch.branch) ?? false) r],
        unknown: rows.fold(0, (n, r) => r.branch == null ? n + r.receipts : n),
        unknownAccepted: rows.fold(0, (n, r) => r.branch == null ? n + r.accepted : n),
      );
}

typedef DailySummaryProduct = ({String name, String barcode, bool isTarget, int quantity, double sales});
typedef DailySummaryChain = ({String name, int accepted, double sales});

class DailySummaryRow {
  DailySummaryRow(this.id, this._data);

  final String id;
  final Map<String, dynamic> _data;

  int _int(String key) => (_data[key] as num?)?.toInt() ?? 0;
  double _double(String key) => (_data[key] as num?)?.toDouble() ?? 0;
  String _text(String key) => (_data[key] ?? '').toString();
  Iterable<Map<String, dynamic>> _list(String key) =>
      ((_data[key] as List?) ?? const []).whereType<Map>().map((m) => Map<String, dynamic>.from(m));

  /// `YYYY-MM-DD`, or `nodate`.
  String get day => _text('dateStr');

  int get receipts => _int('receiptsCount');
  int get accepted => _int('invoicesCount');
  int get rejected => _int('rejectedCount');
  double get sales => _double('totalSalesAmount');
  int get units => _int('totalUnits');

  /// Codes of the customers with an accepted receipt ([DailySummary.shoppersQuery]).
  Iterable<String> get shoppers => ((_data['shoppers'] as Map?) ?? const {}).keys.cast<String>();

  late final List<DailyGiftDisbursalItem> gifts = [
    for (final g in _list('gifts'))
      DailyGiftDisbursalItem(
        giftKey: (g['key'] ?? '').toString(),
        giftName: (g['name'] ?? '').toString(),
        quantity: (g['count'] as num?)?.toInt() ?? 0,
        isVoucher: g['type'] == 'voucher',
        unitValue: (g['unitValue'] as num?)?.toDouble() ?? 0,
        totalValue: (g['totalValue'] as num?)?.toDouble() ?? 0,
      ),
  ];

  /// The reading time of the accepted receipts that have one, in seconds.
  double get acceptedSeconds => _double('acceptedDurationSum');
  int get acceptedTimed => _int('acceptedDurationCount');

  /// Null when the receipts name no certain branch of the campaign.
  late final PortalBranchOption? branch =
      _text('branchKey') == 'unknown' ? null : PortalBranchOption(id: _text('branchId'), name: _text('branchName'));

  late final List<DailySummaryProduct> products = [
    for (final p in _list('products'))
      (
        name: (p['name'] ?? '').toString(),
        barcode: (p['barcode'] ?? '').toString(),
        isTarget: p['isTarget'] == true,
        quantity: (p['quantity'] as num?)?.toInt() ?? 0,
        sales: (p['totalSales'] as num?)?.toDouble() ?? 0,
      ),
  ];

  /// Accepted receipts by the chain printed on them. One without a printed
  /// chain is in none of them.
  late final List<DailySummaryChain> chains = [
    for (final c in _list('chains'))
      (
        name: (c['name'] ?? '').toString(),
        accepted: (c['invoicesCount'] as num?)?.toInt() ?? 0,
        sales: (c['totalSalesAmount'] as num?)?.toDouble() ?? 0,
      ),
  ];

  /// One receipt that gave every gift of this row, for the stock pages: their
  /// calculation reads receipts and adds up the gifts of a branch (TAG-326).
  /// The day and the time are not in it, so it cannot stand for the receipts of
  /// a campaign that was settled in between.
  late final Map<String, dynamic> asReceipt = {
    'companySlug': _text('companySlug'),
    'campaignId': _text('campaignId'),
    'status': 'accepted',
    'is_valid': true,
    if (branch case final b?) ...{'branch_id': b.id, 'canonical_branch': b.name},
    'claimed_gifts': [
      for (final g in _list('gifts'))
        {
          'giftId': g['giftId'],
          'giftName': g['name'],
          'giftType': g['type'],
          'unitValue': g['unitValue'],
          'quantity': g['count'],
        },
    ],
  };

  /// As DailySalesAggregationService gives it from the receipts, under
  /// [branchName].
  DailyBranchSalesModel toDailySales({required String campaignName, required String branchName}) {
    final byKey = <String, DailyGiftDisbursalItem>{};
    for (final g in gifts) {
      DailyGiftDisbursalItem.addTo(byKey, g);
    }
    final day = DateTime.tryParse(this.day) ?? DateTime.now();
    return DailyBranchSalesModel(
      id: id,
      companySlug: _text('companySlug'),
      campaignId: _text('campaignId'),
      campaignName: campaignName,
      dateStr: this.day,
      date: day,
      branchName: branchName,
      branchId: branch?.id ?? '',
      retailChain: chains.isEmpty ? '' : chains.reduce((a, b) => b.accepted > a.accepted ? b : a).name,
      invoicesCount: accepted,
      totalSalesAmount: sales,
      totalGiftsCount: _int('totalGiftsCount'),
      totalVouchersValue: _double('totalVouchersValue'),
      giftsDisbursed: byKey,
      topProducts: [
        for (final p in products)
          DailyTopProductItem(productName: p.name, quantity: p.quantity, totalSales: p.sales),
      ],
      lastUpdatedAt: DateTime.now(),
    );
  }
}
