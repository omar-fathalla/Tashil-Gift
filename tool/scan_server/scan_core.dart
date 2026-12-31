/// The scan rules as the server calls them: JSON in, JSON out (TAG-273).
/// The same function runs natively in test/tag273_scan_server_parity_test.dart
/// and, compiled, in functions/test/tag273_scan_server_parity.test.js.
library;

import 'dart:convert';

import 'package:al_mraay/core/scan/product_set_membership.dart';
import 'package:al_mraay/core/scan/promotional_rule_matcher.dart';
import 'package:al_mraay/core/scan/catalog_lines.dart';
import 'package:al_mraay/core/scan/receipt_branch.dart';
import 'package:al_mraay/core/scan/refusal.dart';
import 'package:al_mraay/core/scan/receipt_instructions.dart';
import 'package:al_mraay/core/scan/receipt_lines.dart';
import 'package:al_mraay/core/scan/price_sanity.dart';
import 'package:al_mraay/core/scan/receipt_reading.dart';
import 'package:al_mraay/core/scan/receipt_scan_flow.dart';
import 'package:al_mraay/core/scan/scan_inputs.dart';
import 'package:al_mraay/core/scan/scan_offer.dart';
import 'package:al_mraay/core/services/campaign_rule_catalog.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/promotional_rule.dart';

import 'original_lines.dart';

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

List<PromotionalRuleItem> _rules(Map<String, dynamic> c) =>
    [for (final r in _list(c['rules'])) PromotionalRuleItem.fromMap(_map(r), eventId: '${c['eventId'] ?? ''}')];

List<CatalogProductRef> _catalog(Object? items) => [
      for (final p in _list(items).map(_map))
        CatalogProductRef(name: '${p['name'] ?? ''}', barcode: '${p['barcode'] ?? ''}'),
    ];

CatalogVocabulary? _vocabulary(Object? v) => v == null
    ? null
    : CatalogVocabulary.fromSets(_texts(_map(v)['brands']), _texts(_map(v)['common']));

/// `{lines}` to `{lines}`: what the company catalog is asked for them.
String linesForCatalog(String input) => jsonEncode({
      'lines': catalogLines([
        for (final l in _list(_map(jsonDecode(input))['lines'])) ExtractedProductItem.fromJson(_map(l)),
      ]),
    });

/// `{rules}`, or `{campaigns: [rules]}` for «كل العروض», to `{items}`: the scan's catalog when the rules' own lists are
/// enough, as the rep page decides it (TAG-149), or `{items: null, reason}`
/// when the company catalog is needed.
String ruleCatalog(String input) {
  final c = _map(jsonDecode(input));
  final own = c['campaigns'] == null
      ? CampaignRuleCatalog.fromRules(_rules(c))
      : CampaignRuleCatalog.fromCampaigns([for (final r in _list(c['campaigns'])) _rules({'rules': r})]);
  return jsonEncode({
    'items': own.items?.map((p) => {'name': p.name, 'barcode': p.barcode}).toList(),
    'reason': own.reason,
    'ruleId': own.ruleId,
  });
}

/// `{lines, catalog}` of a stored receipt to `{lines}` as they were read. A
/// line that can no longer be told is null.
String originalLines(String input) {
  final c = _map(jsonDecode(input));
  final names = {for (final p in _catalog(c['catalog'])) p.name: p.barcode};
  return jsonEncode({
    'lines': [
      for (final l in _list(c['lines'])) originalLine(ExtractedProductItem.fromJson(_map(l)), names)?.toJson(),
    ],
  });
}

/// `{eventId?, rules, lines, catalog?, vocabulary?, allowMultipleChances, maxChancesPerReceipt?, spendLadderMode, setLookupLines?}`
/// to `{eligible, units, chances, value, rules, lines}`, or `{error}` when the members
/// of a set-backed rule cannot be loaded ([ProductSetRules.loader]).
Future<String> judgeReceipt(String input) async {
  final c = _map(jsonDecode(input));
  var rules = _rules(c);
  var lines = [for (final l in _list(c['lines'])) ExtractedProductItem.fromJson(_map(l))];
  final catalog = _catalog(c['catalog']);
  try {
    if (catalog.isNotEmpty) {
      lines = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: lines,
        rules: rules,
        catalog: catalog,
        vocabulary: _vocabulary(c['vocabulary']),
        setLookupLines: (c['setLookupLines'] as num?)?.toInt() ?? kSetLookupLines,
      );
    }
    rules = await ProductSetRules.hydrate(rules, lines);
  } on ProductSetUnavailableException {
    return jsonEncode({'error': 'product_set_unavailable'});
  }
  final matches = PromotionalRuleMatcher.matchAllWithMultipliers(
    extractedProducts: lines,
    promotionalRules: rules,
    allowCampaignMultipliers: c['allowMultipleChances'] == true,
    capSpendToAiTotal: false,
    spendLadderMode: normalizeSpendLadderMode(c['spendLadderMode']),
  );
  final units = matches.fold<int>(0, (s, m) => s + m.multiplier);
  return jsonEncode({
    'eligible': matches.isNotEmpty,
    'units': units,
    // As the rep page saves them, before the branch's stock.
    'chances': settleCampaignChances(
      units,
      allowMultipleChances: c['allowMultipleChances'] == true,
      maxChancesPerReceipt: (c['maxChancesPerReceipt'] as num?)?.toInt() ?? 0,
      exclusiveLadder: PromotionalRuleMatcher.hasExclusiveSpendLadder(rules) && c['spendLadderMode'] != 'consuming',
    ),
    'value': PromotionalRuleMatcher.matchedValue(matches),
    'rules': [for (final m in matches) {'id': m.rule.id, 'times': m.multiplier}],
    'lines': [for (final l in lines) l.toJson()],
  });
}

/// What [scanReceipt] asks the server for: a name and JSON to JSON.
typedef ScanHost = Future<String> Function(String what, String input);

/// One receipt from its photo to the judged result, with the page's own
/// [ReceiptScanFlow].
///
/// Input `{campaigns: [event with id, dates in ms], primaryId, isMulti,
/// imageCount, branches, summary?: {items, count}}`; `summary` is the size of
/// the company catalog and is left out when the rules' own lists are enough.
///
/// [host] answers:
/// * `read` `{instructions, second}` to `{text, ms}`
/// * `catalog` `{lines}` to `{items, vocabulary, setLookupLines?}`, or null
/// * `prices` `{lines}` to `{flags}`, or null
///
/// Output `{result, issue?, price_check, second_read, reading_names,
/// catalog_failed, set_lines}`, or `{error}`. `issue` is the refusal's message
/// (refusal.dart).
Future<String> scanReceipt(String input, ScanHost host) async {
  final i = _map(jsonDecode(input));
  final offers = [for (final e in _list(i['campaigns']).map(_map)) ScanOfferDoc('${e['id']}', e)];
  final primary = offers.firstWhere((o) => o.id == '${i['primaryId']}');
  final isMulti = i['isMulti'] == true;
  final imageCount = (i['imageCount'] as num?)?.toInt() ?? 1;
  final branches = [for (final b in _list(i['branches'])) _Branch(_map(b))];
  final scope = ScanInputs.branches(offers);
  final inputs = ScanInputs.of(offers, primary: primary, isMulti: isMulti);
  final own = isMulti
      ? CampaignRuleCatalog.fromCampaigns([for (final o in offers) o.promotionalRules])
      : CampaignRuleCatalog.fromRules(primary.promotionalRules);
  final summary = own.usesRules || i['summary'] == null ? null : _map(i['summary']);
  final ownItems = own.items ?? const <CatalogProductRef>[];
  final named = own.usesRules ? ownItems : _catalog(summary?['items']);
  var catalogFailed = !own.usesRules && summary == null;

  Future<Map<String, dynamic>?> ask(String what, Object? data) async {
    final answer = jsonDecode(await host(what, jsonEncode(data)));
    return answer == null ? null : _map(answer);
  }

  Future<CatalogForLinesResult?> catalogForLines(List<ExtractedProductItem> lines) async {
    final found = await ask('catalog', {'lines': catalogLines(lines)});
    ProductSetRules.lookupLines = found?['setLookupLines'];
    catalogFailed = found == null;
    if (found == null) return null;
    final products = [for (final p in _catalog(found['items'])) if (p.name.isNotEmpty) p];
    return CatalogForLinesResult(
      products: products,
      barcodeMap: {for (final p in products) if (p.barcode.isNotEmpty) p.name: p.barcode},
      vocabulary: _vocabulary(found['vocabulary']) ?? CatalogVocabulary.empty,
    );
  }

  Future<AiReceiptAnalysisResult> read({String extraPrompt = '', bool second = false}) async {
    final watch = Stopwatch()..start();
    final answer = await ask('read', {
      'second': second,
      'instructions': ReceiptInstructions.build(
        imageCount: imageCount,
        targetCompany: inputs.targetCompany,
        minimumSpend: inputs.minimumSpend,
        requiredProducts: inputs.requiredProducts,
        registeredBarcodes: [for (final p in named) '${p.name} (${p.barcode})'],
        registeredProductCount: (summary?['count'] as num?)?.toInt() ?? 0,
        retailChainName: inputs.retailChainName,
        allowedBranches: inputs.allowedBranches,
        isAllBranches: inputs.isAllBranches,
        registeredBranches: branches,
        customPrompt: inputs.prompt(primary.customPrompt, extraPrompt),
        allowMultipleChances: inputs.allowMultipleChances,
        multiplierBasis: inputs.multiplierBasis,
        maxChancesPerReceipt: inputs.maxChancesPerReceipt,
        promotionalRules: inputs.rules,
        allowComplementaryReceipts: inputs.allowComplementaryReceipts,
      ),
    });
    return PromotionalMatchScope.run(() => ReceiptReading.judge(
          '${answer!['text']}',
          imageCount: imageCount,
          stopwatch: watch,
          aiDurationMs: (answer['ms'] as num?)?.toInt() ?? 0,
          pipelineTier: 'fast_tier',
          targetCompany: inputs.targetCompany,
          minimumSpend: inputs.minimumSpend,
          requiredProducts: inputs.requiredProducts,
          catalogProducts: ownItems,
          catalogBarcodeMap: {for (final p in ownItems) p.name: p.barcode},
          catalogForLines: own.usesRules ? null : catalogForLines,
          retailChainName: inputs.retailChainName,
          allowedBranches: inputs.allowedBranches,
          isAllBranches: inputs.isAllBranches,
          registeredBranches: branches,
          campaignBranchIds: scope.ids,
          campaignBranchNames: scope.names,
          startDate: inputs.startDate,
          endDate: inputs.endDate,
          allowMultipleChances: inputs.allowMultipleChances,
          multiplierBasis: inputs.multiplierBasis,
          maxChancesPerReceipt: inputs.maxChancesPerReceipt,
          promotionalRules: inputs.rules,
          spendLadderMode: inputs.spendLadderMode,
          allowComplementaryReceipts: inputs.allowComplementaryReceipts,
        ));
  }

  var judged = offers;
  try {
    final answer = await ReceiptScanFlow(
      read: read,
      // As the rep page, which has no company catalog when the rules' own
      // lists are enough (TAG-149).
      priceFlags: (products) async {
        if (own.usesRules) return const [];
        final lines = [
          for (final p in products)
            if (p.isTargetCompany && p.price > 0) {'name': p.name, 'barcode': p.barcode.trim(), 'price': p.price},
        ];
        if (lines.isEmpty) return const [];
        final found = await ask('prices', {'lines': lines});
        if (found == null) return null;
        return [
          for (final f in _list(found['flags']).map(_map))
            PriceSanityFlag(
              '${f['name'] ?? ''}',
              (f['price'] as num?)?.toDouble() ?? 0,
              (f['ref'] as num?)?.toDouble() ?? 0,
              '${f['by'] ?? 'name'}',
            ),
        ];
      },
      hydrate: (products) async {
        if (products.isEmpty) return;
        judged = [
          for (final o in offers) o.withRules(await ProductSetRules.hydrate(o.promotionalRules, products)),
        ];
      },
      offers: () => judged,
      primary: primary,
      catalogFailed: () => catalogFailed,
    ).run();
    final judgedPrimary = judged.firstWhere((o) => o.id == primary.id);
    final issue = refusalIssue(
      answer.result,
      rules: judgedPrimary.promotionalRules,
      ruleGroups: isMulti
          ? [for (final o in judged) o.promotionalRules]
          : [judgedPrimary.promotionalRules],
      chainMet: ReceiptScanFlow.chainMet(answer.result, primary),
      dateMet: ReceiptScanFlow.dateMet(answer.result, primary),
      minimumSpend: inputs.minimumSpend,
    );
    return jsonEncode({
      'result': answer.result.toJson(),
      if (issue != null) 'issue': issue,
      'price_check': answer.priceCheck,
      'second_read': answer.secondRead,
      'reading_names': inputs.readingNames,
      'catalog_failed': catalogFailed,
      'set_lines': ProductSetRules.linesOf(answer.result.extractedProducts),
    });
  } on ProductSetUnavailableException {
    return jsonEncode({'error': 'product_set_unavailable'});
  } catch (e) {
    return jsonEncode({'error': 'scan_failed', 'message': '$e'});
  }
}
