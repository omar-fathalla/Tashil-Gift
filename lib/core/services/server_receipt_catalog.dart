import 'dart:async';

import 'package:al_mraay/core/services/ai_receipt_service.dart' show ExtractedProductItem;
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/core/services/company_products_service.dart';
import 'package:al_mraay/core/services/firebase_scope.dart';
import 'package:al_mraay/core/utils/receipt_scan_checks.dart';

/// `catalog_load.source` when the products came from the server (TAG-157).
const String kCatalogSourceServer = 'server_catalog';

/// TAG-157: what the server sent for one receipt (see
/// functions/receipt_catalog.js `resolveReceiptCatalog`).
class ServerCatalogResult {
  /// ok | empty | timeout | error.
  final String status;

  /// The products the receipt's lines can name ("lines"), or the whole
  /// catalog when it has 25 products or fewer ("summary").
  final List<CompanyProductItem> items;

  /// Size of the whole catalog.
  final int count;

  /// Brands and common words of the WHOLE catalog ("lines" only).
  final CatalogVocabulary vocabulary;
  final String version;
  final int ms;
  final int attempts;
  final String error;

  const ServerCatalogResult({
    required this.status,
    this.items = const [],
    this.count = 0,
    this.vocabulary = CatalogVocabulary.empty,
    this.version = '',
    this.ms = 0,
    this.attempts = 1,
    this.error = '',
  });

  bool get isOk => status == 'ok' || status == 'empty';

  /// The fill catalog the app's matcher uses. TAG-158 (AIR-95 أ): products
  /// with no barcode are kept (barcode empty), so a line can be matched to
  /// one by name.
  List<CatalogProductRef> get refs => [
        for (final p in items)
          if (p.productName.isNotEmpty)
            CatalogProductRef(name: p.productName, barcode: p.barcode),
      ];

  /// Same shape as before: name -> barcode, in catalog order.
  Map<String, String> get barcodeMap => {
        for (final p in items)
          if (p.productName.isNotEmpty && p.barcode.isNotEmpty) p.productName: p.barcode,
      };

  /// Saved on the receipt (`catalog_load`).
  Map<String, dynamic> toDiagnostics() => {
        'status': status,
        'count': items.length,
        'catalog_count': count,
        'ms': ms,
        'attempts': attempts,
        'version': version,
        'source': kCatalogSourceServer,
        if (error.isNotEmpty) 'error': error,
      };
}

/// Calls the callable with [data] and returns its result map.
typedef ServerCatalogCaller = Future<Map<String, dynamic>> Function(Map<String, dynamic> data);

/// TAG-157: the receipt page asks the server for the catalog products a
/// receipt's lines can name, instead of reading the whole `company_products`
/// catalog on the phone. The app's own fill rules (CatalogBarcodeFill) then
/// run on that short list with the vocabulary of the whole catalog, so a line
/// gets the same barcode it got with the whole catalog.
class ServerReceiptCatalog {
  ServerReceiptCatalog({
    required ServerCatalogCaller call,
    this.timeout = const Duration(seconds: 10),
    this.attempts = 2,
  }) : _call = call;

  factory ServerReceiptCatalog.firebase() => ServerReceiptCatalog(
        call: (data) async {
          final res = await scopedFunctions().httpsCallable('resolveReceiptCatalog').call<dynamic>(data);
          return Map<String, dynamic>.from(res.data as Map);
        },
      );

  final ServerCatalogCaller _call;

  /// Wait for one call.
  final Duration timeout;

  /// Calls tried before giving up (a slow or failed call is tried again).
  final int attempts;

  /// Size of the campaign company's catalog, and its products when there are
  /// 25 or fewer (the scan prompt lists a small catalog). Before the AI read.
  Future<ServerCatalogResult> summary(String eventId) =>
      _run({'mode': 'summary', 'eventId': eventId});

  /// The catalog products [lines] can name, plus the whole catalog's
  /// vocabulary. After the AI read.
  Future<ServerCatalogResult> forLines(String eventId, List<Map<String, String>> lines) =>
      _run({'mode': 'lines', 'eventId': eventId, 'lines': lines.take(120).toList()});

  /// Lines as sent: the name and barcode the AI read. TAG-212: the cut size
  /// and the price are no barcode, so such a line is looked up by its name.
  /// TAG-223: a line whose name ends with the till's price is looked up
  /// without it too, and one whose short code may be the price also without
  /// the code (a catalog may hold a real short code). These come last, so the
  /// server's line limit never drops a line as read for them.
  static List<Map<String, String>> linesOf(Iterable<dynamic> products) {
    final asRead = <Map<String, String>>[];
    final unglued = <Map<String, String>>[];
    for (final p in products) {
      final name = (p.name as String?)?.trim() ?? '';
      final code = (p.barcode as String?)?.trim() ?? '';
      final item = p is ExtractedProductItem ? p : null;
      final codeIsPrice = item?.sizeGluedToPrice != null;
      final surely = codeIsPrice && code.contains(RegExp('[.,]'));
      asRead.add({'name': name, 'barcode': surely ? '' : code});
      if (codeIsPrice && !surely) unglued.add({'name': name, 'barcode': ''});
      final cleaned = item?.nameWithoutPrice;
      if (cleaned != null && (code.isEmpty || codeIsPrice)) {
        unglued.add({'name': cleaned.name, 'barcode': ''});
      }
    }
    return [...asRead, ...unglued];
  }

  /// TAG-157: the price check (ReceiptPriceSanity) of the receipt's target
  /// lines against the WHOLE catalog's reference prices, done on the server
  /// because the phone no longer has the catalog. Same flags, same order.
  /// Null when the server could not answer (no price re-read then).
  Future<List<PriceSanityFlag>?> priceFlags(String eventId, Iterable<dynamic> products) async {
    final lines = <Map<String, dynamic>>[
      for (final p in products)
        if (p.isTargetCompany == true && (p.price as num) > 0)
          {
            'name': p.name as String,
            'barcode': (p.barcode as String).trim(),
            'price': (p.price as num).toDouble(),
          },
    ];
    if (lines.isEmpty) return const [];
    final out = await _attempt({'mode': 'prices', 'eventId': eventId, 'lines': lines.take(120).toList()});
    final res = out.res;
    if (res == null) return null;
    return [
      for (final raw in (res['flags'] as List?) ?? const [])
        if (raw is Map)
          PriceSanityFlag(
            raw['name']?.toString() ?? '',
            (raw['price'] as num?)?.toDouble() ?? 0,
            (raw['ref'] as num?)?.toDouble() ?? 0,
            raw['by']?.toString() ?? 'name',
          ),
    ];
  }

  Future<ServerCatalogResult> _run(Map<String, dynamic> data) async {
    final out = await _attempt(data);
    if (out.res != null) return _parse(out.res!, out.ms, out.tried);
    return ServerCatalogResult(status: out.status, ms: out.ms, attempts: out.tried, error: out.error);
  }

  /// One call, tried again when slow or failed (not when refused).
  Future<({Map<String, dynamic>? res, String status, String error, int ms, int tried})> _attempt(
    Map<String, dynamic> data,
  ) async {
    final watch = Stopwatch()..start();
    var status = 'error';
    var error = '';
    var tried = 0;
    for (var i = 0; i < attempts; i++) {
      tried++;
      try {
        final res = await _call(data).timeout(timeout);
        watch.stop();
        return (res: res, status: 'ok', error: '', ms: watch.elapsedMilliseconds, tried: tried);
      } on TimeoutException {
        status = 'timeout';
        error = '';
      } catch (e) {
        status = 'error';
        final msg = e.toString();
        error = msg.length > 200 ? msg.substring(0, 200) : msg;
        // A refused call (not active, bad input) does not get better on retry.
        if (msg.contains('invalid-argument') || msg.contains('failed-precondition') ||
            msg.contains('not-found') || msg.contains('permission-denied')) {
          break;
        }
      }
    }
    watch.stop();
    return (res: null, status: status, error: error, ms: watch.elapsedMilliseconds, tried: tried);
  }

  static ServerCatalogResult _parse(Map<String, dynamic> res, int ms, int attempts) {
    final rawItems = (res['items'] as List?) ?? const [];
    final items = <CompanyProductItem>[
      for (final raw in rawItems)
        if (raw is Map)
          CompanyProductItem.fromMap(Map<String, dynamic>.from(raw), raw['id']?.toString() ?? ''),
    ];
    final vocab = res['vocabulary'];
    List<String> strings(Object? v) => (v as List?)?.map((e) => e.toString()).toList() ?? const [];
    final count = (res['count'] as num?)?.toInt() ?? items.length;
    return ServerCatalogResult(
      status: count == 0 ? 'empty' : 'ok',
      items: items,
      count: count,
      vocabulary: vocab is Map
          ? CatalogVocabulary.fromSets(strings(vocab['brands']), strings(vocab['common']))
          : CatalogVocabulary.empty,
      version: res['version']?.toString() ?? '',
      ms: ms,
      attempts: attempts,
    );
  }
}
