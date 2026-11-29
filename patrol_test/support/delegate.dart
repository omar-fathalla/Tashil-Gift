// Seeding and server checks for the delegate (مندوب) journey (TAG-90).
// Local emulators only (demo-tashil-branch on 127.0.0.1, see emulator.dart).
// Keep in sync with maestro/support/seed_delegate.mjs, which seeds the same
// shape for Maestro under other ids.
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'emulator.dart';

const delegateSlug = 'patrol-delegate';
const delegatePausedSlug = 'patrol-delegate-paused';
const delegateEventId = 'patrol-delegate-ladder';
const delegatePausedEventId = 'patrol-delegate-paused';
const delegateEventName = 'حملة المندوب (Patrol)';

/// The ledger document the synthetic receipt creates on the delegate campaign.
const delegateReceiptDocId = 'rcpt_${delegateEventId}_901_1_901_071126';

/// Units of stock the campaign starts with (3 gifts x 5).
const delegateStockUnits = 15;

Map<String, Object?> _s(String v) => {'stringValue': v};
Map<String, Object?> _b(bool v) => {'booleanValue': v};
Map<String, Object?> _d(num v) => {'doubleValue': v};
Map<String, Object?> _i(int v) => {'integerValue': '$v'};
Map<String, Object?> _l(List<Object?> v) => {
  'arrayValue': {'values': v},
};
Map<String, Object?> _m(Map<String, Object?> f) => {
  'mapValue': {'fields': f},
};

Map<String, Object?> _tier(String id, num min, String giftId, num amount) =>
    _m({
      'id': _s(id),
      'ruleTitle': _s('شريحة $min'),
      'conditionType': _s('by_spend'),
      'minSpend': _d(min),
      'triggerProduct': _s('كادبري'),
      'requiredBrands': _l([_s('كادبري')]),
      'selectedBarcodes': _l([_s('6220000000011')]),
      'rewardType': _s('voucher'),
      'rewardValue': _s('قسيمة شراء $amount جنيه'),
      'rewardAmount': _d(amount),
      'allowMultipliers': _b(true),
      'rewardOptions': _l([
        _m({
          'id': _s('opt-$id'),
          'kind': _s('voucher'),
          'giftId': _s(giftId),
          'giftType': _s('voucher'),
          'voucherAmount': _d(amount),
          'label': _s('قسيمة شراء $amount جنيه'),
        }),
      ]),
    });

Map<String, Object?> _stock(String giftId, num unit) => _m({
  'giftId': _s(giftId),
  'name': _s('قسيمة شراء $unit جنيه'),
  'giftType': _s('voucher'),
  'unitValue': _d(unit),
  'remainingQuantity': _i(5),
  'allocatedQuantity': _i(5),
});

Map<String, Object?> _campaign(
  String slug,
  String name, {
  required bool promoterOpen,
}) => {
  'eventName': _s(name),
  'targetCompany': _s('كادبري'),
  'companySlug': _s(slug),
  'minimumSpend': _d(200),
  'isActive': _b(true),
  'isPromoterActive': _b(promoterOpen),
  'gameType': _s('chooseGift'),
  'spendLadderMode': _s('consuming'),
  'allowMultipleChances': _b(true),
  'maxChancesPerReceipt': _i(3),
  'retailChainName': _s('سلسلة الاختبار'),
  'branchNames': _l([_s('فرع الاختبار')]),
  'isAllBranches': _b(true),
  'enableWhatsAppWinnerNotification': _b(false),
  'promotionalRules': _l([
    _tier('tier-200', 200, 'patrol-delegate-gift-50', 50),
    _tier('tier-350', 350, 'patrol-delegate-gift-100', 100),
    _tier('tier-500', 500, 'patrol-delegate-gift-150', 150),
  ]),
  'allocatedPrizes': _l([
    _stock('patrol-delegate-gift-150', 150),
    _stock('patrol-delegate-gift-100', 100),
    _stock('patrol-delegate-gift-50', 50),
  ]),
};

Uri _doc(String path) => Uri.parse(
  'http://$host:8080/v1/projects/$projectId/databases/(default)/documents/$path',
);

const _owner = {
  'content-type': 'application/json',
  'authorization': 'Bearer owner',
};

Future<void> _put(String path, Map<String, Object?> fields) async {
  final res = await http.patch(
    _doc(path),
    headers: _owner,
    body: jsonEncode({'fields': fields}),
  );
  if (res.statusCode >= 300) {
    throw StateError('${res.statusCode} $path\n${res.body}');
  }
}

Future<Map<String, dynamic>?> _get(String path) async {
  final res = await http.get(_doc(path), headers: _owner);
  if (res.statusCode == 404) return null;
  if (res.statusCode >= 300) {
    throw StateError('${res.statusCode} $path\n${res.body}');
  }
  return jsonDecode(res.body) as Map<String, dynamic>;
}

/// One campaign open to delegates and one closed to them (isPromoterActive
/// false), each under its own company slug. Clears an earlier receipt.
Future<void> seedDelegateCampaigns() async {
  await _put(
    'events/$delegateEventId',
    _campaign(delegateSlug, delegateEventName, promoterOpen: true),
  );
  await _put(
    'events/$delegatePausedEventId',
    _campaign(
      delegatePausedSlug,
      'حملة موقوفة للمندوبين (Patrol)',
      promoterOpen: false,
    ),
  );
  await http.delete(
    _doc('receipts_transactions/$delegateReceiptDocId'),
    headers: _owner,
  );
}

List<dynamic> _array(Map<String, dynamic>? fields, String key) =>
    ((fields?[key] as Map<String, dynamic>?)?['arrayValue']
            as Map<String, dynamic>?)?['values']
        as List? ??
    const [];

/// The delegate's receipt as the server saved it: status and gifts claimed.
Future<({String status, int claimed, String customerName})>
delegateReceipt() async {
  final doc = await _get('receipts_transactions/$delegateReceiptDocId');
  if (doc == null) {
    throw StateError('receipt $delegateReceiptDocId was not saved');
  }
  final f = (doc['fields'] as Map<String, dynamic>?) ?? const {};
  String str(String k) =>
      ((f[k] as Map<String, dynamic>?)?['stringValue'] as String?) ?? '';
  return (
    status: str('status'),
    claimed: _array(f, 'claimed_gifts').length,
    customerName: str('customerName'),
  );
}

/// Stock left on the delegate campaign, summed over allocatedPrizes.
Future<int> delegateRemainingStock() async {
  final doc = await _get('events/$delegateEventId');
  final f = (doc?['fields'] as Map<String, dynamic>?) ?? const {};
  var total = 0;
  for (final p in _array(f, 'allocatedPrizes')) {
    final m =
        ((p as Map<String, dynamic>)['mapValue']
                as Map<String, dynamic>)['fields']
            as Map<String, dynamic>;
    final q = m['remainingQuantity'] as Map<String, dynamic>?;
    total +=
        int.tryParse(
          '${q?['integerValue'] ?? q?['doubleValue'] ?? 0}'.split('.').first,
        ) ??
        0;
  }
  return total;
}
