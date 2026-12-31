import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'company_products_service.dart';

/// TAG-99 (phase 1A): result of loading a company catalog for a receipt.
///
/// The receipt page used to swallow catalog failures (`catchError(() => [])`),
/// so a receipt could be completed without the catalog and nobody knew. The
/// status is now kept, saved on the receipt as `catalog_load` and shown on
/// screen when it is not `ok`.
class CatalogLoadResult {
  /// ok | empty | timeout | error | stale (TAG-149: an older in-memory copy
  /// after a timeout or error; [error] then holds `timeout` or `error`).
  final String status;
  final List<CompanyProductItem> items;
  final int ms;

  /// `slug@version` pairs the cache key was built from.
  final String version;
  final List<String> slugs;
  final bool fromCache;
  final String error;

  const CatalogLoadResult({
    required this.status,
    required this.items,
    required this.ms,
    required this.version,
    required this.slugs,
    required this.fromCache,
    this.error = '',
  });

  bool get isOk => status == 'ok';

  /// TAG-149: the result has products to work with (ok or stale).
  bool get hasItems => items.isNotEmpty;

  /// What is saved on the receipt (`receipts_transactions.catalog_load`).
  Map<String, dynamic> toDiagnostics() => {
        'status': status,
        'count': items.length,
        'ms': ms,
        'version': version,
        'slugs': slugs,
        'from_cache': fromCache,
        if (error.isNotEmpty) 'error': error,
      };
}

/// Reads `company_products_meta/{slug}.version`; null when there is no meta doc.
typedef CatalogVersionReader = Future<int?> Function(String slug);

/// Loads the whole catalog of a company (all of its slugs).
typedef CatalogFetcher = Future<List<CompanyProductItem>> Function(String companySlug);

/// TAG-99 (phase 1A): company catalog cache keyed by catalog version.
///
/// The server bumps `company_products_meta/{slug}.version` on every write to
/// `company_products` (functions/catalog_meta.js). One small meta read per
/// receipt tells whether the cached catalog is still current, so the full
/// catalog is read once per version instead of once per receipt.
///
/// A missing meta doc counts as version 0 (the next catalog write creates it
/// and changes the key). [maxAge] bounds how long an entry is trusted even
/// when the version did not move, in case a version bump was lost.
class CompanyCatalogCache {
  CompanyCatalogCache({
    required CatalogVersionReader readVersion,
    required CatalogFetcher fetch,
    this.timeout = const Duration(seconds: 8),
    this.maxAge = const Duration(minutes: 30),
    this.permissionRetryDelay = const Duration(seconds: 3),
    DateTime Function()? now,
  })  : _readVersion = readVersion,
        _fetch = fetch,
        _now = now ?? DateTime.now;

  factory CompanyCatalogCache.firestore(
    FirebaseFirestore firestore,
    CompanyProductsService products, {
    Duration timeout = const Duration(seconds: 8),
  }) {
    return CompanyCatalogCache(
      readVersion: (slug) async {
        final snap = await firestore.collection('company_products_meta').doc(slug).get();
        if (!snap.exists) return null;
        final v = snap.data()?['version'];
        return v is num ? v.toInt() : null;
      },
      fetch: products.getProductsForCompany,
      timeout: timeout,
    );
  }

  final CatalogVersionReader _readVersion;
  final CatalogFetcher _fetch;
  final Duration timeout;
  final Duration maxAge;

  /// TAG-71: anonymous sessions read a company's catalog only once the
  /// server marked it public (public_company_slugs, written by a trigger right
  /// after a campaign is activated). A permission-denied read is retried once
  /// after this delay, like a slow read, before it is reported as `error`.
  final Duration permissionRetryDelay;
  final DateTime Function() _now;

  static bool _isPermissionDenied(Object e) {
    if (e is FirebaseException) return e.code == 'permission-denied';
    return e.toString().contains('permission-denied');
  }

  static final Map<String, _Entry> _shared = {};

  /// TAG-316: forgets [companySlug]'s catalog after a write to it from this
  /// session. The version only moves once the server trigger has run, so
  /// loading again right away would return the copy from before the write.
  static void invalidate(String companySlug) {
    final slugs = catalogSlugs(companySlug);
    if (slugs.isEmpty) return;
    final probe = [for (final s in slugs) '$s@0'].join(',');
    _shared.removeWhere((k, _) => _sameSlugs(k, probe));
  }

  /// Tests only.
  static void clearForTest() => _shared.clear();

  /// TAG-149: the newest copy of [companySlug]'s catalog already in memory,
  /// or empty. Never reads Firestore (used for the price check when the scan
  /// matches against the offer rule lists).
  static List<CompanyProductItem> peek(String companySlug) {
    final slugs = catalogSlugs(companySlug);
    if (slugs.isEmpty) return const [];
    return _latestFor(slugs)?.value.items ?? const [];
  }

  /// Slugs whose `company_products` docs make up the catalog of [companySlug].
  /// Same as [CompanyProductsService.getProductsForCompany] (Unilever is on 2).
  static List<String> catalogSlugs(String companySlug) {
    final clean = companySlug.trim().toLowerCase();
    if (clean == '512' || clean == 'unilever' || clean == 'يونيليفر') {
      return const ['512', 'unilever'];
    }
    return clean.isEmpty ? const [] : [clean];
  }

  /// Loads the catalog of [companySlug].
  ///
  /// TAG-149: [timeout] is ONE budget for the whole load (meta read, catalog
  /// read and the permission retry together), not a timeout per step (that
  /// used to add up to 27 s). When the meta or catalog read fails or runs out
  /// of time and an earlier copy of the same slugs is in memory, that copy is
  /// returned as `stale` instead of nothing.
  Future<CatalogLoadResult> load(String companySlug) async {
    final watch = Stopwatch()..start();
    final slugs = catalogSlugs(companySlug);
    if (slugs.isEmpty) {
      return CatalogLoadResult(
        status: 'empty', items: const [], ms: 0, version: '', slugs: slugs, fromCache: false);
    }
    Duration left() {
      final rest = timeout - watch.elapsed;
      return rest.isNegative ? Duration.zero : rest;
    }

    String? key;
    try {
      final versions = await Future.wait(slugs.map(_readVersion)).timeout(left());
      key = [for (var i = 0; i < slugs.length; i++) '${slugs[i]}@${versions[i] ?? 0}'].join(',');
    } catch (_) {
      // Meta unreadable: no cache decision is possible, read the catalog.
      key = null;
    }

    if (key != null) {
      final hit = _shared[key];
      if (hit != null && _now().difference(hit.at) < maxAge) {
        watch.stop();
        return CatalogLoadResult(
          status: hit.items.isEmpty ? 'empty' : 'ok',
          items: hit.items,
          ms: watch.elapsedMilliseconds,
          version: key,
          slugs: slugs,
          fromCache: true,
        );
      }
    }

    CatalogLoadResult failed(String status, String error) {
      watch.stop();
      final stale = _latestFor(slugs);
      if (stale != null) {
        return CatalogLoadResult(
          status: 'stale',
          items: stale.value.items,
          ms: watch.elapsedMilliseconds,
          version: stale.key,
          slugs: slugs,
          fromCache: true,
          error: status,
        );
      }
      return CatalogLoadResult(
        status: status,
        items: const [],
        ms: watch.elapsedMilliseconds,
        version: key ?? '',
        slugs: slugs,
        fromCache: false,
        error: error,
      );
    }

    try {
      if (left() == Duration.zero) throw TimeoutException('catalog budget used');
      List<CompanyProductItem> items;
      try {
        items = await _fetch(companySlug).timeout(left());
      } catch (e) {
        if (!_isPermissionDenied(e)) rethrow;
        if (left() <= permissionRetryDelay) rethrow;
        await Future<void>.delayed(permissionRetryDelay);
        items = await _fetch(companySlug).timeout(left());
      }
      watch.stop();
      if (key != null && items.isNotEmpty) {
        _shared.removeWhere((k, _) => _sameSlugs(k, key!));
        _shared[key] = _Entry(List.unmodifiable(items), _now());
      }
      return CatalogLoadResult(
        status: items.isEmpty ? 'empty' : 'ok',
        items: items,
        ms: watch.elapsedMilliseconds,
        version: key ?? '',
        slugs: slugs,
        fromCache: false,
      );
    } on TimeoutException {
      return failed('timeout', '');
    } catch (e) {
      final msg = e.toString();
      return failed('error', msg.length > 200 ? msg.substring(0, 200) : msg);
    }
  }

  /// The newest in-memory copy of [slugs], whatever its version or age.
  static MapEntry<String, _Entry>? _latestFor(List<String> slugs) {
    final probe = [for (final s in slugs) '$s@0'].join(',');
    MapEntry<String, _Entry>? best;
    for (final e in _shared.entries) {
      if (!_sameSlugs(e.key, probe) || e.value.items.isEmpty) continue;
      if (best == null || e.value.at.isAfter(best.value.at)) best = e;
    }
    return best;
  }

  static bool _sameSlugs(String a, String b) {
    String strip(String k) => k.split(',').map((p) => p.split('@').first).join(',');
    return strip(a) == strip(b);
  }
}

class _Entry {
  final List<CompanyProductItem> items;
  final DateTime at;
  _Entry(this.items, this.at);
}
