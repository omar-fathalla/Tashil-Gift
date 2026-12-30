part of 'event_model.dart';

/// A branch as a stock row or the campaign names it.
typedef StockBranch = ({String id, String name});

/// TAG-277: what a campaign read from its small copy (`rep_view`, see
/// `functions/rep_view.js`) still knows about the stock it did not load.
///
/// The rep app loads the stock rows of its own branch, so
/// [EventModel.allocatedPrizes] holds those only. Everything that asked the
/// rows a question about the whole campaign asks this instead. Null on every
/// campaign read from its own document: web, admin, portals and the fallback.
class RepStock {
  const RepStock({
    this.tracksStock = false,
    this.strict = false,
    this.anyStockLeft = false,
    this.giftUnits,
    this.gifts = const [],
    this.stockBranches = const [],
    this.loaded = const [],
  });

  /// The version of the docs this app can read (`SCHEMA` in rep_view.js).
  static const schemaVersion = 1;

  /// The key of the base doc that carries this.
  static const key = 'repView';

  /// The source adds the branches whose rows it put into the campaign here.
  static const loadedKey = 'loadedBranches';

  final bool tracksStock;
  final bool strict;

  /// Some branch still has a gift.
  final bool anyStockLeft;

  /// How many gifts the campaign was given in all its branches (TAG-365). Null
  /// when the server that wrote the copy did not count them.
  final int? giftUnits;

  /// Every gift of every branch once, in the order of the stock rows. Their
  /// quantities are not known and read as 0.
  final List<AllocatedPrize> gifts;

  /// Every branch that has a stock row.
  final List<StockBranch> stockBranches;

  /// The branches whose rows are in the campaign.
  final List<StockBranch> loaded;

  static RepStock? fromEventData(Map<String, dynamic> data) {
    final raw = data[key];
    if (raw is! Map) return null;
    List<StockBranch> branches(Object? list) => [
          if (list is List)
            for (final b in list.whereType<Map<dynamic, dynamic>>())
              (id: '${b['id'] ?? ''}'.trim(), name: '${b['name'] ?? ''}'.trim()),
        ];
    final gifts = raw['gifts'];
    return RepStock(
      tracksStock: raw['tracksStock'] == true,
      strict: raw['strictBranchStock'] == true,
      anyStockLeft: raw['anyStockLeft'] == true,
      giftUnits: (raw['giftUnits'] as num?)?.toInt(),
      gifts: [
        if (gifts is List)
          for (final g in gifts.whereType<Map<dynamic, dynamic>>())
            AllocatedPrize.fromMap(Map<String, dynamic>.from(g)),
      ],
      stockBranches: branches(raw['stockBranches']),
      loaded: branches(raw[loadedKey]),
    );
  }
}
