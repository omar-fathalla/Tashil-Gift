import 'package:flutter/foundation.dart';

import '../../../core/utils/cairo_day.dart';
import '../../company_portal/domain/receipt_gift.dart';

/// TAG-325: what `marketingView` (functions/marketing_view.js) answers.

String _text(Object? v) => (v ?? '').toString().trim();
DateTime? _date(Object? v) => DateTime.tryParse(_text(v));

/// An answer without its numbers is a failure, never a zero.
int _count(Object? v) => (v as num).toInt();

@immutable
class MarketingBranch {
  const MarketingBranch({
    required this.id,
    required this.name,
    this.chainName = '',
  });

  factory MarketingBranch.fromJson(Map<dynamic, dynamic> json) =>
      MarketingBranch(
        id: _text(json['id']),
        name: _text(json['name']),
        chainName: _text(json['chainName']),
      );

  final String id;
  final String name;
  final String chainName;
}

enum MarketingState { running, stopped, ended }

/// One gift of the branch in a campaign.
@immutable
class MarketingStockRow {
  const MarketingStockRow({
    required this.giftId,
    required this.name,
    required this.isVoucher,
    required this.left,
  });

  factory MarketingStockRow.fromJson(Map<dynamic, dynamic> json) =>
      MarketingStockRow(
        giftId: _text(json['giftId']),
        name: _text(json['name']),
        isVoucher: json['isVoucher'] == true,
        left: _count(json['left']),
      );

  final String giftId;
  final String name;
  final bool isVoucher;
  final int left;
}

@immutable
class MarketingBalance {
  const MarketingBalance({required this.shared, required this.rows});

  /// One stock for every branch of the campaign.
  final bool shared;
  final List<MarketingStockRow> rows;

  int get left => rows.fold(0, (sum, r) => sum + r.left);
}

@immutable
class MarketingCampaign {
  const MarketingCampaign({
    required this.id,
    required this.name,
    required this.companyName,
    required this.agencyName,
    required this.state,
    this.balance,
  });

  factory MarketingCampaign.fromJson(Map<dynamic, dynamic> json) {
    final balance = json['balance'];
    return MarketingCampaign(
      id: _text(json['id']),
      name: _text(json['name']),
      companyName: _text(json['companyName']),
      agencyName: _text(json['agencyName']),
      state: switch (json['state']) {
        'running' => MarketingState.running,
        'stopped' => MarketingState.stopped,
        _ => MarketingState.ended,
      },
      balance: balance == null
          ? null
          : MarketingBalance(
              shared: (balance as Map)['shared'] == true,
              rows: [
                for (final g in balance['gifts'] as List)
                  MarketingStockRow.fromJson(g as Map),
              ],
            ),
    );
  }

  final String id;
  final String name;
  final String companyName;
  final String agencyName;
  final MarketingState state;

  /// Null: the campaign keeps no stock.
  final MarketingBalance? balance;

  bool get isRunning => state == MarketingState.running;
}

/// Gifts given in the branch since the campaign began.
@immutable
class MarketingSpend {
  const MarketingSpend({required this.invoices, required this.gifts});

  factory MarketingSpend.fromJson(Map<dynamic, dynamic> json) => MarketingSpend(
    invoices: _count(json['invoices']),
    gifts: [
      for (final g in json['gifts'] as List) ReceiptGift.fromMap(g as Map),
    ],
  );

  /// Accepted receipts.
  final int invoices;
  final List<ReceiptGift> gifts;
}

/// A line of the balances page. [left] is null for a gift that has no stock
/// row any more, [given] while the server has not said.
typedef MarketingGiftLine = ({
  String name,
  bool isVoucher,
  int? left,
  int? given,
});

/// The stock rows with what was given of each. Every given gift is on one
/// line: by id, then by its whole name, else on a line of its own.
List<MarketingGiftLine> marketingGiftLines(
  MarketingBalance? balance,
  MarketingSpend? spend,
) {
  final rows = <String, MarketingStockRow>{};
  for (final r in balance?.rows ?? const <MarketingStockRow>[]) {
    final key = r.giftId.isEmpty ? 'n:${r.name}' : 'i:${r.giftId}';
    final same = rows[key];
    rows[key] = MarketingStockRow(
      giftId: r.giftId,
      name: r.name,
      isVoucher: r.isVoucher,
      left: r.left + (same?.left ?? 0),
    );
  }
  final given = <String, int>{};
  final others = <String, ({bool isVoucher, int given})>{};
  for (final g in spend?.gifts ?? const <ReceiptGift>[]) {
    final name = g.name.trim();
    final key = rows.containsKey('i:${g.id}')
        ? 'i:${g.id}'
        : rows.entries.where((r) => r.value.name == name).firstOrNull?.key;
    if (key != null) {
      given[key] = (given[key] ?? 0) + g.quantity;
    } else {
      others[name] = (
        isVoucher: g.isVoucher,
        given: (others[name]?.given ?? 0) + g.quantity,
      );
    }
  }
  return [
    for (final MapEntry(:key, value: r) in rows.entries)
      (
        name: r.name,
        isVoucher: r.isVoucher,
        left: r.left,
        given: spend == null ? null : given[key] ?? 0,
      ),
    for (final MapEntry(key: name, value: g) in others.entries)
      (name: name, isVoucher: g.isVoucher, left: null, given: g.given),
  ];
}

@immutable
class MarketingItem {
  const MarketingItem({
    required this.name,
    this.quantity,
    this.price,
    required this.isCounted,
  });

  factory MarketingItem.fromJson(Map<dynamic, dynamic> json) => MarketingItem(
    name: _text(json['name']),
    quantity: json['quantity'] as num?,
    price: json['price'] as num?,
    isCounted: json['isTargetCompany'] == true,
  );

  final String name;
  final num? quantity;

  /// Of one piece.
  final num? price;

  /// An item of the campaign's company.
  final bool isCounted;
}

enum MarketingStatus { accepted, rejected, waiting }

@immutable
class MarketingReceipt {
  const MarketingReceipt({
    required this.id,
    required this.campaignId,
    required this.number,
    required this.receiptDate,
    required this.receiptTime,
    this.sentAt,
    required this.status,
    this.companyTotal,
    this.total,
    required this.prize,
    required this.reasons,
    required this.phone,
    this.items = const [],
    this.gifts = const [],
  });

  factory MarketingReceipt.fromJson(Map<dynamic, dynamic> json) {
    final unmet = json['unfulfilled_conditions'];
    final reasons = [
      if (unmet is List)
        for (final r in unmet)
          if (_text(r).isNotEmpty) _text(r),
    ];
    final status = _text(json['status']);
    final items = json['items'], gifts = json['gifts'];
    return MarketingReceipt(
      id: _text(json['id']),
      campaignId: _text(json['campaignId']),
      number: _text(json['receipt_number']),
      receiptDate: _text(json['receipt_date']),
      receiptTime: _text(json['receipt_time']),
      sentAt: _date(json['timestamp']),
      status: status == 'pending_review'
          ? MarketingStatus.waiting
          : status == 'rejected' || json['is_valid'] == false
          ? MarketingStatus.rejected
          : MarketingStatus.accepted,
      companyTotal: json['target_company_total'] as num?,
      total: json['total_value'] as num?,
      prize: _text(json['prize_won']),
      reasons: reasons.isEmpty
          ? [
              for (final r in _text(json['rejection_reason']).split(' • '))
                if (r.trim().isNotEmpty) r.trim(),
            ]
          : reasons,
      phone: _text(json['customer_phone_masked']),
      items: [
        if (items is List)
          for (final i in items) MarketingItem.fromJson(i as Map),
      ],
      gifts: [
        if (gifts is List)
          for (final g in gifts) ReceiptGift.fromMap(g as Map),
      ],
    );
  }

  final String id;
  final String campaignId;
  final String number;
  final String receiptDate;
  final String receiptTime;
  final DateTime? sentAt;
  final MarketingStatus status;

  /// Of the campaign's company only.
  final num? companyTotal;
  final num? total;
  final String prize;
  final List<String> reasons;

  /// Already masked by the server.
  final String phone;

  // The details page only.
  final List<MarketingItem> items;
  final List<ReceiptGift> gifts;
}

/// [instant] as a clock in Cairo shows it: the server's days are Cairo's.
DateTime cairoClock(DateTime instant) {
  final utc = instant.toUtc();
  final c = utc.add(Duration(hours: cairoUtcOffsetHours(utc)));
  return DateTime(c.year, c.month, c.day, c.hour, c.minute, c.second);
}
