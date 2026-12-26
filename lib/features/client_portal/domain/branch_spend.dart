import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/emulator_callable.dart';
import '../../../core/services/firebase_emulator_config.dart';
import '../../../core/services/firebase_scope.dart';
import '../../admin/domain/event_model.dart';
import '../../admin/domain/linked_gift_cleanup.dart';
import '../../company_portal/domain/receipt_gift.dart';

/// TAG-220: what one «سجل الصرف» view asks for. No [branchName] is every
/// branch, no [day] is the whole campaign.
class BranchSpendQuery {
  const BranchSpendQuery({required this.campaignId, this.branchName, this.day});

  final String campaignId;
  final String? branchName;
  final DateTime? day;

  Map<String, String> toMap() => {
        'campaignId': campaignId,
        'branchName': ?branchName,
        if (day case final d?)
          'day': '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      };

  @override
  bool operator ==(Object other) =>
      other is BranchSpendQuery &&
      other.campaignId == campaignId &&
      other.branchName == branchName &&
      other.day == day;

  @override
  int get hashCode => Object.hash(campaignId, branchName, day);
}

/// Gifts handed out, as the server counted them. The rep may not read other
/// phones' receipts, so the screen never counts receipts itself.
class BranchSpend {
  const BranchSpend({required this.invoices, required this.gifts});

  /// Throws on an answer without its numbers: that is a failure, not a zero.
  factory BranchSpend.fromMap(Map<dynamic, dynamic> map) => BranchSpend(
        invoices: (map['invoices'] as num).toInt(),
        gifts: [for (final g in map['gifts'] as List) ReceiptGift.fromMap(g as Map)],
      );

  final int invoices;
  final List<ReceiptGift> gifts;

  int get pieces => gifts.fold(0, (sum, g) => sum + g.quantity);

  double get vouchersValue => _value(gifts);

  static double _value(Iterable<ReceiptGift> gifts) =>
      gifts.where((g) => g.isVoucher).fold(0, (sum, g) => sum + g.unitValue * g.quantity);

  /// The pieces and voucher value of each of [rows], in the same order. Every
  /// gift goes to one row at most: by id and name, then id, then full name. An
  /// old voucher saved under another name goes to the only voucher row of its
  /// value.
  List<({int pieces, double value})> perRow(List<AllocatedPrize> rows) {
    final byRow = [for (final _ in rows) <ReceiptGift>[]];
    for (final g in gifts) {
      final i = _rowOf(g, rows);
      if (i != null) byRow[i].add(g);
    }
    return [
      for (final row in byRow) (pieces: row.fold(0, (sum, g) => sum + g.quantity), value: _value(row)),
    ];
  }

  static int? _rowOf(ReceiptGift gift, List<AllocatedPrize> rows) {
    final name = LinkedGiftCleanup.normalizeName(gift.name);
    bool sameId(AllocatedPrize p) => gift.id.isNotEmpty && p.giftId.trim() == gift.id;
    bool sameName(AllocatedPrize p) => name.isNotEmpty && LinkedGiftCleanup.normalizeName(p.name) == name;
    for (final test in [(AllocatedPrize p) => sameId(p) && sameName(p), sameId, sameName]) {
      final i = rows.indexWhere(test);
      if (i >= 0) return i;
    }
    if (!gift.isVoucher || gift.unitValue <= 0) return null;
    final sameValue = [
      for (var i = 0; i < rows.length; i++)
        if (rows[i].isVoucher && rows[i].unitValue == gift.unitValue) i,
    ];
    return sameValue.length == 1 ? sameValue.single : null;
  }
}

typedef BranchSpendLoader = Future<BranchSpend> Function(BranchSpendQuery query);

final branchSpendLoaderProvider = Provider<BranchSpendLoader>((ref) => (query) async {
      const name = 'branchGiftSpend';
      final data = kFirebaseEmulator
          ? await callEmulatorCallable(name, query.toMap())
          : (await scopedFunctions()
                  .httpsCallable(name, options: HttpsCallableOptions(timeout: const Duration(seconds: 20)))
                  .call<dynamic>(query.toMap()))
              .data;
      return BranchSpend.fromMap(data as Map);
    });
