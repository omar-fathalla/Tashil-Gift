import '../../features/admin/domain/promotional_rule.dart';

/// What the scan needs of a campaign, without Firestore (TAG-273). The app's
/// EventModel is one; the server uses [ScanOfferDoc].
abstract interface class ScanOffer {
  String get id;
  String get targetCompany;
  double get minimumSpend;
  List<String> get requiredProducts;
  String get customPrompt;
  DateTime? get startDate;
  DateTime? get endDate;
  List<PromotionalRuleItem> get promotionalRules;
  String get retailChainName;
  List<String> get branchIds;
  List<String> get branchNames;
  bool get isAllBranches;
  bool get allowMultipleChances;
  String get multiplierBasis;
  int get maxChancesPerReceipt;
  String get spendLadderMode;
  bool get allowComplementaryReceipts;
}

/// A campaign document as JSON, dates in milliseconds. The defaults are those
/// of EventModel.fromFirestoreMap (test/tag273_server_scan_model_test.dart compares).
class ScanOfferDoc implements ScanOffer {
  ScanOfferDoc(this.id, this._data)
      : promotionalRules = [
          for (final r in (_data['promotionalRules'] as List?) ?? const [])
            PromotionalRuleItem.fromMap(Map<String, dynamic>.from(r as Map), eventId: id),
        ];

  ScanOfferDoc._(this.id, this._data, this.promotionalRules);

  @override
  final String id;
  final Map<String, dynamic> _data;
  @override
  final List<PromotionalRuleItem> promotionalRules;

  ScanOfferDoc withRules(List<PromotionalRuleItem> rules) => ScanOfferDoc._(id, _data, rules);

  static DateTime? _date(Object? ms) =>
      ms is num ? DateTime.fromMillisecondsSinceEpoch(ms.toInt()) : null;
  static List<String> _texts(Object? v) => List<String>.from((v as List?) ?? const []);
  static List<String> _unique(Object? v) =>
      {for (final t in _texts(v)) if (t.trim().isNotEmpty) t.trim()}.toList();

  @override
  String get targetCompany => _data['targetCompany'] ?? '';
  @override
  double get minimumSpend => (_data['minimumSpend'] as num?)?.toDouble() ?? 0;
  @override
  List<String> get requiredProducts => _texts(_data['requiredProducts']);
  @override
  String get customPrompt => _data['customPrompt'] ?? '';
  @override
  DateTime? get startDate => _date(_data['startDate']);
  @override
  DateTime? get endDate => _date(_data['endDate']);
  @override
  String get retailChainName => '${_data['retailChainName'] ?? ''}';
  @override
  late final List<String> branchIds = _unique(_data['branchIds']);
  @override
  late final List<String> branchNames = _unique(_data['branchNames']);
  @override
  bool get isAllBranches => _data['isAllBranches'] ?? true;
  @override
  bool get allowMultipleChances => _data['allowMultipleChances'] == true;
  @override
  String get multiplierBasis => '${_data['multiplierBasis'] ?? 'both'}';
  @override
  int get maxChancesPerReceipt => (_data['maxChancesPerReceipt'] as num?)?.toInt() ?? 0;
  @override
  String get spendLadderMode =>
      normalizeSpendLadderMode(_data['spendLadderMode'] ?? _data['spend_ladder_mode']);
  @override
  bool get allowComplementaryReceipts =>
      _data['allowComplementaryReceipts'] == true || _data['allow_complementary_receipts'] == true;
}
