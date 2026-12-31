import 'dart:async';

import 'server_receipt_catalog.dart';

/// TAG-301: the catalog size of a campaign's company, asked when the rep app
/// opens the campaign instead of with every scan. One call per campaign is
/// shared, and only a good answer is kept, for [ttl].
class ServerCatalogSummaryCache {
  ServerCatalogSummaryCache._();

  static const Duration ttl = Duration(minutes: 30);

  /// Overridable clock for tests.
  static DateTime Function() now = DateTime.now;

  static final Map<String, ({ServerCatalogResult result, DateTime at})> _done =
      {};
  static final Map<String, Future<ServerCatalogResult>> _inflight = {};

  static Future<ServerCatalogResult> load(
    String eventId,
    Future<ServerCatalogResult> Function() ask,
  ) {
    final kept = _done[eventId];
    if (kept != null && now().difference(kept.at) <= ttl) {
      return Future.value(kept.result);
    }
    return _inflight[eventId] ??= _ask(eventId, ask);
  }

  static Future<ServerCatalogResult> _ask(
    String eventId,
    Future<ServerCatalogResult> Function() ask,
  ) async {
    // Never finishes before the caller has stored this future.
    await null;
    try {
      final result = await ask();
      if (result.isOk) _done[eventId] = (result: result, at: now());
      return result;
    } finally {
      unawaited(_inflight.remove(eventId));
    }
  }

  static void clear() {
    _done.clear();
    _inflight.clear();
  }
}
