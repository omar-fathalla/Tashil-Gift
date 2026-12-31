import 'package:flutter/foundation.dart';

import '../../../core/services/company_catalog_cache.dart';
import '../../../core/services/company_products_service.dart';

/// TAG-316: search over ALL products of a company in the catalog page.
///
/// The page lists 20 products at a time and used to search those only, so a
/// product further down looked as if it did not exist. The catalog is loaded
/// once (through [CompanyCatalogCache]) when a search starts, and searched in
/// memory.
class CompanyCatalogSearch extends ChangeNotifier {
  CompanyCatalogSearch(this._load);

  final Future<CatalogLoadResult> Function(String companySlug) _load;

  String _slug = '';
  List<CompanyProductItem>? _items;
  bool _loading = false;
  bool _old = false;
  bool _open = false;
  bool _disposed = false;
  int _run = 0;

  /// Products deleted here, so a copy read before the delete cannot bring
  /// them back.
  final Set<String> _removed = {};

  bool get loading => _loading;

  /// Something to search in, even an older copy.
  bool get ready => _items != null;

  /// The last load failed and the products shown are from before it.
  bool get old => _old;

  static String _clean(String slug) => slug.trim().toLowerCase();

  /// A search starts, or moves to another company. What is in memory is shown
  /// while the catalog version is checked.
  void open(String companySlug) {
    _open = true;
    final slug = _clean(companySlug);
    if (slug != _slug) {
      _slug = slug;
      _items = null;
      _old = false;
    }
    _start();
  }

  void close() => _open = false;

  void retry() {
    _start();
    notifyListeners();
  }

  /// Products of [companySlug] were added, or many were deleted, on this page.
  void changed(String companySlug) {
    CompanyCatalogCache.invalidate(companySlug);
    if (_disposed || !_open || _clean(companySlug) != _slug) return;
    retry();
  }

  /// One product was deleted on this page.
  void removed(String companySlug, String productId) {
    CompanyCatalogCache.invalidate(companySlug);
    _removed.add(productId);
    _items = _items?.where((p) => p.id != productId).toList();
    if (!_disposed) notifyListeners();
  }

  Future<void> _start() async {
    final run = ++_run;
    _loading = true;
    CatalogLoadResult? result;
    try {
      result = await _load(_slug);
    } catch (_) {
      result = null;
    }
    if (_disposed || run != _run) return;
    _loading = false;
    if (result != null && (result.isOk || result.status == 'empty' || result.status == 'stale')) {
      // Unilever's two codes load together; this page shows one of them.
      _items = [
        for (final p in result.items)
          if (_clean(p.companySlug) == _slug && !_removed.contains(p.id)) p,
      ]..sort((a, b) => a.productName.compareTo(b.productName));
      _old = result.status == 'stale';
    } else {
      _old = _items != null;
    }
    notifyListeners();
  }

  /// Products whose name or barcode contains [query], by name.
  List<CompanyProductItem> find(String query) {
    final q = query.trim().toLowerCase();
    return [
      for (final p in _items ?? const <CompanyProductItem>[])
        if (p.productName.toLowerCase().contains(q) || p.barcode.toLowerCase().contains(q)) p,
    ];
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
