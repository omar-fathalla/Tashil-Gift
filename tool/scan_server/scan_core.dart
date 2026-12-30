/// The scan rules as the server calls them: JSON in, JSON out (TAG-273).
/// The same function runs natively in test/tag273_scan_server_parity_test.dart
/// and, compiled, in functions/test/tag273_scan_server_parity.test.js.
library;

import 'dart:convert';

import 'package:al_mraay/core/scan/product_set_membership.dart';
import 'package:al_mraay/core/scan/promotional_rule_matcher.dart';
import 'package:al_mraay/core/scan/receipt_branch.dart';
import 'package:al_mraay/core/scan/receipt_instructions.dart';
import 'package:al_mraay/core/scan/receipt_lines.dart';
import 'package:al_mraay/core/scan/receipt_reading.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/promotional_rule.dart';

Map<String, dynamic> _map(Object? v) => Map<String, dynamic>.from(v as Map);
List<Object?> _list(Object? v) => (v as List?) ?? const [];
List<String> _texts(Object? v) => [for (final x in _list(v)) '$x'];
DateTime? _day(Object? ms) => ms == null ? null : DateTime.fromMillisecondsSinceEpoch((ms as num).toInt());

class _Branch implements ReceiptBranch, ReceiptBranchSignature {
  final Map<String, dynamic> _b;
  _Branch(this._b);
  String _t(String key) => '${_b[key] ?? ''}'.trim();
  @override
  String get id => _t('id');
  @override
  String get retailChainId => _t('retailChainId');
  @override
  String get retailChainName => _t('retailChainName');
  @override
  String get branchName => _t('branchName');
  @override
  String get city => _t('city');
  @override
  String get branchCode => _t('branchCode');
  @override
  String get address => _t('address');
  @override
  ReceiptBranchSignature? get receiptSignature =>
      _b['receiptSignature'] == null ? null : _Branch(_map(_b['receiptSignature']));
  @override
  String get storeId => _t('storeId');
  @override
  String get posNumberPattern => _t('posNumberPattern');
  @override
  String get receiptPattern => _t('receiptPattern');
  @override
  List<String> get headerKeywords => _texts(_b['headerKeywords']);
  @override
  String get taxNumber => _t('taxNumber');
  @override
  String get hotline => _t('hotline');
  @override
  bool get hasSignature => storeId.isNotEmpty || receiptPattern.isNotEmpty || headerKeywords.isNotEmpty;
}

/// The campaign as [buildInstructions] and [judgeReading] take it. The names
/// are those of `AiReceiptService.analyzeReceiptImage`; dates are `startMs`
/// and `endMs`.
class _Campaign {
  final Map<String, dynamic> c;
  _Campaign(this.c);
  String text(String key, [String or = '']) => '${c[key] ?? or}';
  int whole(String key) => (c[key] as num?)?.toInt() ?? 0;
  double get minimumSpend => (c['minimumSpend'] as num?)?.toDouble() ?? 0;
  bool get isAllBranches => c['isAllBranches'] != false;
  late final rules = [for (final r in _list(c['promotionalRules'])) PromotionalRuleItem.fromMap(_map(r))];
  late final branches = [for (final b in _list(c['registeredBranches'])) _Branch(_map(b))];
}

/// `{campaign, imageCount}` to the text the reading is given.
String buildInstructions(String input) {
  final i = _map(jsonDecode(input));
  final e = _Campaign(_map(i['campaign']));
  return ReceiptInstructions.build(
    imageCount: (i['imageCount'] as num?)?.toInt() ?? 1,
    targetCompany: e.text('targetCompany'),
    minimumSpend: e.minimumSpend,
    requiredProducts: _texts(e.c['requiredProducts']),
    registeredBarcodes: _texts(e.c['registeredBarcodes']),
    registeredProductCount: e.whole('registeredProductCount'),
    retailChainName: e.text('retailChainName'),
    allowedBranches: _texts(e.c['allowedBranches']),
    isAllBranches: e.isAllBranches,
    registeredBranches: e.branches,
    customPrompt: e.text('customPrompt'),
    allowMultipleChances: e.c['allowMultipleChances'] == true,
    multiplierBasis: e.text('multiplierBasis', 'both'),
    maxChancesPerReceipt: e.whole('maxChancesPerReceipt'),
    promotionalRules: e.rules,
    allowComplementaryReceipts: e.c['allowComplementaryReceipts'] == true,
  );
}

/// `{campaign, imageCount, catalog?, reading}` to the judged receipt, or
/// `{error}`. `reading` is the answer's own text. Dates are read in the
/// process's time zone: run the function with TZ=Africa/Cairo.
Future<String> judgeReading(String input) async {
  final i = _map(jsonDecode(input));
  final e = _Campaign(_map(i['campaign']));
  if (ProductSetRules.needsMembers(e.rules)) {
    return jsonEncode({'error': 'product_set_unavailable'});
  }
  final catalog = [
    for (final p in _list(i['catalog']).map(_map))
      CatalogProductRef(name: '${p['name'] ?? ''}', barcode: '${p['barcode'] ?? ''}'),
  ];
  final result = await PromotionalMatchScope.run(() => ReceiptReading.judge(
        '${i['reading']}',
        imageCount: (i['imageCount'] as num?)?.toInt() ?? 1,
        stopwatch: Stopwatch()..start(),
        aiDurationMs: 0,
        pipelineTier: 'server',
        targetCompany: e.text('targetCompany'),
        minimumSpend: e.minimumSpend,
        requiredProducts: _texts(e.c['requiredProducts']),
        catalogProducts: catalog,
        catalogBarcodeMap: {for (final p in catalog) p.name: p.barcode},
        retailChainName: e.text('retailChainName'),
        allowedBranches: _texts(e.c['allowedBranches']),
        isAllBranches: e.isAllBranches,
        registeredBranches: e.branches,
        campaignBranchIds: _texts(e.c['campaignBranchIds']),
        campaignBranchNames: _texts(e.c['campaignBranchNames']),
        startDate: _day(e.c['startMs']),
        endDate: _day(e.c['endMs']),
        allowMultipleChances: e.c['allowMultipleChances'] == true,
        multiplierBasis: e.text('multiplierBasis', 'both'),
        maxChancesPerReceipt: e.whole('maxChancesPerReceipt'),
        promotionalRules: e.rules,
        spendLadderMode: e.text('spendLadderMode', 'exclusive'),
        allowComplementaryReceipts: e.c['allowComplementaryReceipts'] == true,
      ));
  return jsonEncode(result.toJson());
}

/// `{rules, lines, catalog?, companyTotal?, allowMultipleChances, spendLadderMode}`
/// to `{eligible, units, value, rules, lines}`, or `{error}`. Set-backed rules
/// are refused for now: their members need a loader on the server (step 2).
Future<String> judgeReceipt(String input) async {
  final c = _map(jsonDecode(input));
  final rules = [for (final r in _list(c['rules'])) PromotionalRuleItem.fromMap(_map(r))];
  if (ProductSetRules.needsMembers(rules)) {
    return jsonEncode({'error': 'product_set_unavailable'});
  }
  var lines = [for (final l in _list(c['lines'])) ExtractedProductItem.fromJson(_map(l))];
  final catalog = [
    for (final p in _list(c['catalog']).map(_map))
      CatalogProductRef(name: '${p['name'] ?? ''}', barcode: '${p['barcode'] ?? ''}'),
  ];
  if (catalog.isNotEmpty) {
    lines = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, rules: rules, catalog: catalog);
  }
  final matches = PromotionalRuleMatcher.matchAllWithMultipliers(
    extractedProducts: lines,
    promotionalRules: rules,
    allowCampaignMultipliers: c['allowMultipleChances'] == true,
    capSpendToAiTotal: false,
    spendLadderMode: normalizeSpendLadderMode(c['spendLadderMode']),
  );
  return jsonEncode({
    'eligible': matches.isNotEmpty,
    'units': matches.fold<int>(0, (s, m) => s + m.multiplier),
    'value': PromotionalRuleMatcher.matchedValue(matches),
    'rules': [for (final m in matches) {'id': m.rule.id, 'times': m.multiplier}],
    'lines': [for (final l in lines) l.toJson()],
  });
}
