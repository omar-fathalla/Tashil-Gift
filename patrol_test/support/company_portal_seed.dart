// Seeding for the brand (company) portal journey (TAG-89).
//
// Local Firebase emulators only (project demo-tashil-branch on 127.0.0.1),
// like support/emulator.dart. The usernames and passwords are fixtures that
// exist only inside the emulator; they are not secrets and are not the
// tashil-gift-dev portal accounts.
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'emulator.dart' show host, projectId;

/// Own slug and ids, so this seed never collides with the customer or agency
/// journeys that run against the same emulators.
const brandSlug = 'patrol-brand-co';
const brandCompanyName = 'شركة باترول للبراند';
const brandEventId = 'patrol-brand-event';
const brandEventName = 'حملة اختبار بوابة البراند';
const brandBranch = 'فرع البراند الرئيسي';
const brandGiftId = 'patrol-brand-gift';

const brandUser = 'brand_patrol_fixture';
const brandPass = 'fixture-brand-pass-1';
const agencyUser = 'ops_patrol_fixture';
const agencyPass = 'fixture-ops-pass-1';

/// Two accepted receipts the invoices tab must list.
const brandReceipts = ['PB-1001', 'PB-1002'];

Map<String, Object?> _s(String v) => {'stringValue': v};
Map<String, Object?> _b(bool v) => {'booleanValue': v};
Map<String, Object?> _d(num v) => {'doubleValue': v};
Map<String, Object?> _i(int v) => {'integerValue': '$v'};
Map<String, Object?> _t(DateTime v) => {'timestampValue': v.toUtc().toIso8601String()};
Map<String, Object?> _l(List<Object?> v) => {'arrayValue': {'values': v}};
Map<String, Object?> _m(Map<String, Object?> f) => {'mapValue': {'fields': f}};

/// Every write and delete here goes to the local emulator only.
void _assertLocal() {
  if (!projectId.startsWith('demo-') || (host != '127.0.0.1' && host != 'localhost')) {
    throw StateError('Refusing to seed $projectId on $host: emulator only.');
  }
}

Uri _doc(String collection, String id) =>
    Uri.parse('http://$host:8080/v1/projects/$projectId/databases/(default)/documents/$collection/$id');

Future<void> _put(String collection, String id, Map<String, Object?> fields) async {
  final res = await http.patch(_doc(collection, id),
      headers: {'content-type': 'application/json', 'authorization': 'Bearer owner'},
      body: jsonEncode({'fields': fields}));
  if (res.statusCode >= 300) throw StateError('${res.statusCode} $collection/$id\n${res.body}');
}

/// Clears the login throttle counters, so a rerun on the same emulator does
/// not start locked out by the previous run's wrong-password attempts.
Future<void> _clearThrottle() async {
  _assertLocal();
  const auth = {'authorization': 'Bearer owner'};
  for (final c in ['loginThrottle', 'rateLimits']) {
    final list = await http.get(
      Uri.parse('http://$host:8080/v1/projects/$projectId/databases/(default)/documents/$c?pageSize=300'),
      headers: auth,
    );
    if (list.statusCode >= 300) continue;
    final docs = (jsonDecode(list.body) as Map<String, dynamic>)['documents'] as List? ?? const [];
    for (final d in docs) {
      final name = (d as Map<String, dynamic>)['name'] as String;
      await http.delete(Uri.parse('http://$host:8080/v1/$name'), headers: auth);
    }
  }
}

/// Company with explicit brand and agency portal users, one campaign open to
/// the brand portal with stock in one branch, and two accepted receipts.
Future<void> seedBrandPortal() async {
  _assertLocal();
  await _clearThrottle();
  final now = DateTime.now();
  await _put('companies', brandSlug, {
    'name': _s(brandCompanyName),
    'slug': _s(brandSlug),
    'brandManagerUsername': _s(brandUser),
    'brandManagerPassword': _s(brandPass),
    'brandCredentialVersion': _i(1),
    'agencyOpsUsername': _s(agencyUser),
    'agencyOpsPassword': _s(agencyPass),
    'agencyCredentialVersion': _i(1),
  });
  await _put('events', brandEventId, {
    'eventName': _s(brandEventName),
    'targetCompany': _s(brandCompanyName),
    'companySlug': _s(brandSlug),
    'minimumSpend': _d(100),
    'isActive': _b(true),
    'isManagerActive': _b(true),
    'isAgencyActive': _b(true),
    'isPromoterActive': _b(true),
    'gameType': _s('directGift'),
    'retailChainName': _s('سلسلة الاختبار'),
    'branchNames': _l([_s(brandBranch)]),
    'isAllBranches': _b(false),
    'enableWhatsAppWinnerNotification': _b(false),
    'startDate': _t(now.subtract(const Duration(days: 7))),
    'endDate': _t(now.add(const Duration(days: 30))),
    'createdAt': _t(now.subtract(const Duration(days: 7))),
    'allocatedPrizes': _l([
      _m({
        'giftId': _s(brandGiftId),
        'name': _s('قسيمة شراء 50 جنيه'),
        'giftType': _s('voucher'),
        'unitValue': _d(50),
        'branchName': _s(brandBranch),
        'remainingQuantity': _i(8),
        'allocatedQuantity': _i(10),
      }),
    ]),
  });
  for (var n = 0; n < brandReceipts.length; n++) {
    final number = brandReceipts[n];
    await _put('receipts_transactions', 'rcpt_${brandEventId}_$number', {
      'receipt_number': _s(number),
      'receipt_date': _s('${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}'),
      'status': _s('accepted'),
      'is_valid': _b(true),
      'total_value': _d(250 + n * 100),
      'target_company_total': _d(200 + n * 100),
      'campaignId': _s(brandEventId),
      'companySlug': _s(brandSlug),
      'targetCompany': _s(brandCompanyName),
      'store_chain_detected': _s('سلسلة الاختبار'),
      'canonical_branch': _s(brandBranch),
      'is_branch_matched': _b(true),
      'customerName': _s('عميل اختبار ${n + 1}'),
      'customerPhone': _s('0100000000${n + 1}'),
      'game_played': _b(true),
      'prize_won': _s('قسيمة شراء 50 جنيه'),
      'extracted_products': _l([
        _m({'name': _s('منتج البراند'), 'quantity': _i(2), 'price': _d(100 + n * 50)}),
      ]),
      // Seconds ago, not minutes: the invoices tab opens on "today", and a
      // timestamp before midnight would drop out of it on a run just after.
      'timestamp': _t(now.subtract(Duration(seconds: 10 - n))),
    });
  }
}
