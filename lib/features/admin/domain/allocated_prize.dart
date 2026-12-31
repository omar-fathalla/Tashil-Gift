import '../../../core/utils/branch_names.dart';

/// Represents a single prize allocated to a campaign or specific branch from the company's master inventory.
class AllocatedPrize {
  final String giftId;
  final String name;
  final int allocatedQuantity;
  final int remainingQuantity;
  final String branchId;
  final String branchName;
  final String giftType; // 'product' | 'voucher'
  final double unitValue; // Denomination per card for vouchers (e.g. 25.0, 50.0, 100.0)
  final String? imageUrl;

  AllocatedPrize({
    required this.giftId,
    required this.name,
    required this.allocatedQuantity,
    required this.remainingQuantity,
    this.branchId = '',
    this.branchName = '',
    this.giftType = 'product',
    this.unitValue = 0.0,
    this.imageUrl,
  });

  /// A row with no branch id and no branch name ("all branches").
  bool get isGeneral => branchId.trim().isEmpty && branchName.trim().isEmpty;

  /// The stock row of a gift the customer won, for what the win message says
  /// about it (TAG-304): by id, else by the whole name as the game shows it.
  /// Null when no row matches, or when branches disagree on its type or value.
  static AllocatedPrize? rowOf(List<AllocatedPrize> rows, String prize, {String giftId = ''}) {
    final id = giftId.trim();
    final name = prize.trim();
    var found = id.isEmpty ? const <AllocatedPrize>[] : [for (final p in rows) if (p.giftId.trim() == id) p];
    if (found.isEmpty && name.isNotEmpty) {
      found = [
        for (final p in rows)
          if (p.name.trim() == name || wheelLabelOf(p).trim() == name) p,
      ];
    }
    if (found.isEmpty) return null;
    final row = found.first;
    return found.every((p) => p.isVoucher == row.isVoucher && p.unitValue == row.unitValue) ? row : null;
  }

  bool get isVoucher {
    if (giftType == 'voucher') return true;
    if (giftType == 'product') return false;
    final clean = name.toLowerCase();
    return unitValue > 0 &&
        (clean.contains('فواتشر') ||
            clean.contains('فوتشر') ||
            clean.contains('قسيمة') ||
            clean.contains('قسائم') ||
            clean.contains('كارت مشتريات') ||
            clean.contains('كوبون') ||
            clean.contains('voucher') ||
            clean.contains('coupon'));
  }

  /// Calculates how many physical voucher cards should be deducted/handed over for a given winning cash amount.
  /// Example: Winning 100 EGP with 50 EGP vouchers -> 2 cards.
  /// Example: Winning 100 EGP with 25 EGP vouchers -> 4 cards.
  int calculateVoucherUnitsForAmount(double targetAmount) {
    if (!isVoucher || unitValue <= 0) return 1;
    if (targetAmount <= 0) return 1;
    final units = (targetAmount / unitValue).ceil();
    return units > 0 ? units : 1;
  }

  AllocatedPrize copyWith({
    String? giftId,
    String? name,
    int? allocatedQuantity,
    int? remainingQuantity,
    String? branchId,
    String? branchName,
    String? giftType,
    double? unitValue,
    String? imageUrl,
  }) {
    return AllocatedPrize(
      giftId: giftId ?? this.giftId,
      name: name ?? this.name,
      allocatedQuantity: allocatedQuantity ?? this.allocatedQuantity,
      remainingQuantity: remainingQuantity ?? this.remainingQuantity,
      branchId: branchId ?? this.branchId,
      branchName: branchName ?? this.branchName,
      giftType: giftType ?? this.giftType,
      unitValue: unitValue ?? this.unitValue,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  factory AllocatedPrize.fromMap(Map<String, dynamic> data) {
    String rawName = (data['name'] as String? ?? '').trim();
    final cleanName = rawName.toLowerCase();
    final isExplicitVoucherName = cleanName.contains('فواتشر') ||
        cleanName.contains('فوتشر') ||
        cleanName.contains('قسيمة') ||
        cleanName.contains('قسائم') ||
        cleanName.contains('كارت مشتريات') ||
        cleanName.contains('كوبون') ||
        cleanName.contains('voucher') ||
        cleanName.contains('coupon');

    final declaredType = data['giftType'] as String?;
    final rawType = declaredType != null && declaredType.isNotEmpty
        ? declaredType
        : (isExplicitVoucherName ? 'voucher' : 'product');

    final rawUnitVal = (rawType == 'voucher' || isExplicitVoucherName)
        ? ((data['unitValue'] as num?)?.toDouble() ?? 0.0)
        : 0.0;
    final giftId = (data['giftId'] as String? ?? '').trim();

    // Self-healing: if name is empty, or is a raw Firestore ID (e.g. 20-character alphanumeric ID)
    final isRawId = rawName.isEmpty ||
        (rawName == giftId && RegExp(r'^[a-zA-Z0-9_-]{15,35}$').hasMatch(rawName)) ||
        RegExp(r'^[a-zA-Z0-9]{18,30}$').hasMatch(rawName);

    if (isRawId) {
      if (rawType == 'voucher' || rawUnitVal > 0) {
        final formattedVal = rawUnitVal == rawUnitVal.roundToDouble() ? rawUnitVal.toInt() : rawUnitVal;
        rawName = rawUnitVal > 0 ? 'فواتشر $formattedVal جنيه' : 'كارت فواتشر مشتريات';
      } else {
        rawName = 'هدية ترويجية مميزة';
      }
    }

    return AllocatedPrize(
      giftId: giftId,
      name: rawName,
      allocatedQuantity: (data['allocatedQuantity'] as num?)?.toInt() ?? 0,
      remainingQuantity: (data['remainingQuantity'] as num?)?.toInt() ?? 0,
      branchId: data['branchId'] ?? '',
      branchName: data['branchName'] ?? '',
      giftType: rawType,
      unitValue: rawUnitVal,
      imageUrl: (data['imageUrl'] as String?)?.isNotEmpty == true ? (data['imageUrl'] as String) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'giftId': giftId,
      'name': name,
      'allocatedQuantity': allocatedQuantity,
      'remainingQuantity': remainingQuantity,
      'giftType': giftType,
      'unitValue': unitValue,
      if (branchId.isNotEmpty) 'branchId': branchId,
      if (branchName.isNotEmpty) 'branchName': branchName,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
    };
  }

  /// Checks whether this allocated prize is assigned to or compatible with [branch].
  /// Matches against branchId, branchName, and fuzzy normalized branch tokens.
  bool matchesBranch(String branch) {
    final b = branch.trim();
    if (b.isEmpty) return true;
    if (branchId.trim().isEmpty && branchName.trim().isEmpty) return true;
    if (branchId.trim().toLowerCase() == b.toLowerCase()) return true;
    if (branchName.trim().toLowerCase() == b.toLowerCase()) return true;
    return BranchNames.matchesBranchName(branchName, b) ||
        BranchNames.matchesBranchName(branchId, b);
  }

  /// Slice text for an allocation row: the gift name, plus the value for a
  /// voucher whose name doesn't already carry it. The server builds the same
  /// text when it reports the picked gift (TAG-154).
  static String wheelLabelOf(AllocatedPrize p) {
    String name = p.name.trim();
    if (p.isVoucher && p.unitValue > 0) {
      final val = p.unitValue == p.unitValue.roundToDouble() ? p.unitValue.toInt() : p.unitValue;
      if (!name.contains('$val')) {
        name = '$name ($val ج.م)';
      }
    }
    return name;
  }
}
