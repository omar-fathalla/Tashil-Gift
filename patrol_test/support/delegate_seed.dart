// Seeding for the delegate (promoter) journey (TAG-90).
//
// Local Firebase emulators only (project demo-tashil-branch on 127.0.0.1),
// like support/emulator.dart. No Gemini, no WhatsApp, no tashil-gift or
// tashil-gift-dev.
//
// Own slugs and event ids, never `fixture-co` or `patrol-consuming-upload`:
// the synthetic receipt number is fixed (901/1/901/071126), the duplicate check
// runs per companySlug and the ledger doc id is built from the event id, so a
// shared slug would make one journey's receipt a duplicate in another.
// The Maestro seed (maestro/support/seed_delegate.mjs) uses its own ids too.
import 'dart:convert';

import 'package:al_mraay/core/services/firebase_emulator_config.dart';
import 'package:http/http.dart' as http;

import 'emulator.dart' show host, projectId;

/// The active campaign: open to reps (isActive + isPromoterActive).
const delegateSlug = 'patrol-delegate-co';
const delegateEventId = 'patrol-delegate-event';
const delegateEventName = 'حملة المندوب التجريبية Patrol';

/// A second company whose only campaign is paused for reps
/// (isActive=true, isPromoterActive=false). Seeded on its own, so the
/// active journey never flips a flag half way.
const pausedSlug = 'patrol-delegate-paused-co';
const pausedEventId = 'patrol-delegate-paused-event';
const pausedEventName = 'حملة المندوب الموقوفة Patrol';

const delegateGift200 = 'patrol-delegate-gift-200';
const delegateGift350 = 'patrol-delegate-gift-350';
const delegateGift500 = 'patrol-delegate-gift-500';

const customerName = 'عميل Patrol';
const customerPhone = '01000000090';

/// Gift pieces seeded per stock row; 3 rows.
const stockPerRow = 5;

/// The ledger document the upload creates for the synthetic receipt.
const delegateReceiptDocId = 'rcpt_${delegateEventId}_901_1_901_071126';

Map<String, Object?> _s(String v) => {'stringValue': v};
Map<String, Object?> _b(bool v) => {'booleanValue': v};
Map<String, Object?> _d(num v) => {'doubleValue': v};
Map<String, Object?> _i(int v) => {'integerValue': '$v'};
Map<String, Object?> _l(List<Object?> v) => {'arrayValue': {'values': v}};
Map<String, Object?> _m(Map<String, Object?> f) => {'mapValue': {'fields': f}};

Uri _doc(String collection, String id) =>
    Uri.parse('http://$host:8080/v1/projects/$projectId/databases/(default)/documents/$collection/$id');

const _owner = {'authorization': 'Bearer owner'};

Future<void> _put(String collection, String id, Map<String, Object?> fields) async {
  final res = await http.patch(_doc(collection, id),
      headers: {'content-type': 'application/json', ..._owner}, body: jsonEncode({'fields': fields}));
  if (res.statusCode >= 300) throw StateError('${res.statusCode} $collection/$id\n${res.body}');
}

Future<Map<String, dynamic>?> _get(String collection, String id) async {
  final res = await http.get(_doc(collection, id), headers: _owner);
  if (res.statusCode == 404) return null;
  if (res.statusCode >= 300) throw StateError('${res.statusCode} $collection/$id\n${res.body}');
  return jsonDecode(res.body) as Map<String, dynamic>;
}

Future<void> _delete(String collection, String id) async {
  await http.delete(_doc(collection, id), headers: _owner);
}

Map<String, Object?> _tier(String id, num min, String giftId, num amount) => _m({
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
      'remainingQuantity': _i(stockPerRow),
      'allocatedQuantity': _i(stockPerRow),
    });

Map<String, Object?> _campaign({
  required String name,
  required String slug,
  required bool promoterActive,
}) =>
    {
      'eventName': _s(name),
      'targetCompany': _s('كادبري'),
      'companySlug': _s(slug),
      'minimumSpend': _d(200),
      'isActive': _b(true),
      'isPromoterActive': _b(promoterActive),
      'gameType': _s('chooseGift'),
      'spendLadderMode': _s('consuming'),
      'allowMultipleChances': _b(true),
      'maxChancesPerReceipt': _i(3),
      'retailChainName': _s('سلسلة الاختبار'),
      'branchNames': _l([_s('فرع الاختبار')]),
      'isAllBranches': _b(true),
      'enableWhatsAppWinnerNotification': _b(false),
      'promotionalRules': _l([
        _tier('tier-200', 200, delegateGift200, 50),
        _tier('tier-350', 350, delegateGift350, 100),
        _tier('tier-500', 500, delegateGift500, 150),
      ]),
      'allocatedPrizes': _l([
        _stock(delegateGift500, 150),
        _stock(delegateGift500, 100),
        _stock(delegateGift350, 100),
      ]),
    };

/// Seeds the active delegate campaign and the paused one, and deletes only
/// the delegate journey's own ledger doc (never another journey's).
Future<void> seedDelegateCampaigns() async {
  await _put('events', delegateEventId,
      _campaign(name: delegateEventName, slug: delegateSlug, promoterActive: true));
  await _put('events', pausedEventId,
      _campaign(name: pausedEventName, slug: pausedSlug, promoterActive: false));
  await _delete('receipts_transactions', delegateReceiptDocId);
}

Map<String, dynamic> _fields(Map<String, dynamic>? doc) =>
    (doc?['fields'] as Map<String, dynamic>?) ?? const {};

List<dynamic> _array(Map<String, dynamic> fields, String key) =>
    ((fields[key] as Map<String, dynamic>?)?['arrayValue'] as Map<String, dynamic>?)?['values'] as List? ??
    const [];

/// The delegate's ledger doc as plain values (claimed_gifts count,
/// submittedByUid, companySlug, is_valid).
Future<({int claimed, String submittedByUid, String companySlug, bool? isValid})> delegateReceipt() async {
  final doc = await _get('receipts_transactions', delegateReceiptDocId);
  if (doc == null) throw StateError('receipt $delegateReceiptDocId was not saved');
  final f = _fields(doc);
  String str(String k) => ((f[k] as Map<String, dynamic>?)?['stringValue'] as String?) ?? '';
  return (
    claimed: _array(f, 'claimed_gifts').length,
    submittedByUid: str('submittedByUid'),
    companySlug: str('companySlug'),
    isValid: (f['is_valid'] as Map<String, dynamic>?)?['booleanValue'] as bool?,
  );
}

/// Sum of remainingQuantity over the delegate campaign's stock rows.
Future<int> delegateStockRemaining() async {
  final f = _fields(await _get('events', delegateEventId));
  var total = 0;
  for (final row in _array(f, 'allocatedPrizes')) {
    final r = (((row as Map<String, dynamic>)['mapValue'] as Map<String, dynamic>)['fields']
        as Map<String, dynamic>)['remainingQuantity'] as Map<String, dynamic>?;
    total += int.tryParse('${r?['integerValue'] ?? r?['doubleValue'] ?? 0}'.split('.').first) ?? 0;
  }
  return total;
}

/// Receipt images in the Storage emulator under `receipts/<delegateSlug>/`.
Future<List<String>> delegateReceiptImages() async {
  final bucket = kFirebaseEmulatorOptions.storageBucket;
  final prefix = Uri.encodeQueryComponent('receipts/$delegateSlug/');
  final url = Uri.parse('http://$host:9199/v0/b/$bucket/o?prefix=$prefix');
  final res = await http.get(url, headers: _owner);
  if (res.statusCode >= 300) throw StateError('${res.statusCode} $url\n${res.body}');
  final items = (jsonDecode(res.body) as Map<String, dynamic>)['items'] as List? ?? const [];
  return [for (final i in items) (i as Map<String, dynamic>)['name'] as String];
}
