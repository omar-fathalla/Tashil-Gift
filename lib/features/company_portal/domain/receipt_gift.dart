/// One gift entry of a receipt (`claimed_gifts` / `linkedGifts`), read the
/// same way by every screen that counts gifts (TAG-199).
///
/// Receipts claimed for several campaigns before TAG-130 were saved with
/// snake case keys (`gift_id`, `gift_name`...), and some of them hold the
/// campaign's id in `gift_id`. Each screen used to read other keys, so the same
/// receipt counted in one screen and not in the next.
class ReceiptGift {
  /// True when the gifts of this receipt were handed out: it is not refused,
  /// and it was played, accepted or handed over.
  static bool wasGiven(Map<String, dynamic> data) {
    if (data['status'] == 'rejected' || data['is_valid'] == false) return false;
    return data['game_played'] == true ||
        const ['accepted', 'approved', 'completed'].contains(data['status']) ||
        data['claim_status'] == 'handed_over';
  }

  const ReceiptGift({
    this.id = '',
    this.name = '',
    this.quantity = 1,
    this.isVoucher = false,
    this.unitValue = 0,
  });

  factory ReceiptGift.fromMap(Map<dynamic, dynamic> map) {
    String text(List<String> keys) {
      for (final k in keys) {
        final v = (map[k] ?? '').toString().trim();
        if (v.isNotEmpty) return v;
      }
      return '';
    }

    num? number(List<String> keys) {
      for (final k in keys) {
        final v = map[k];
        if (v is num) return v;
      }
      return null;
    }

    return ReceiptGift(
      id: text(const ['giftId', 'gift_id']),
      name: text(const ['giftName', 'gift_name', 'name']),
      quantity: number(const ['quantity', 'count'])?.toInt() ?? 1,
      isVoucher: map['isVoucher'] == true ||
          map['is_voucher'] == true ||
          text(const ['giftType', 'gift_type']).toLowerCase() == 'voucher',
      unitValue: number(const ['unitValue', 'unit_value'])?.toDouble() ?? 0,
    );
  }

  final String id;
  final String name;
  final int quantity;

  /// Saved as a voucher. An entry can also be one by its name only.
  final bool isVoucher;
  final double unitValue;
}
