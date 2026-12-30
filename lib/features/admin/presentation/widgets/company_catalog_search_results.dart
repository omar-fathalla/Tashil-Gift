import 'package:flutter/material.dart';

import '../../../../core/services/company_products_service.dart';
import '../../domain/company_catalog_search.dart';

/// TAG-316: what a search in a company's catalog found, out of all its
/// products. Long results are shown [pageSize] at a time.
class CompanyCatalogSearchResults extends StatefulWidget {
  const CompanyCatalogSearchResults({
    super.key,
    required this.search,
    required this.companySlug,
    required this.companyName,
    required this.query,
    required this.tileBuilder,
  });

  static const pageSize = 50;

  final CompanyCatalogSearch search;
  final String companySlug;
  final String companyName;
  final String query;
  final Widget Function(BuildContext context, CompanyProductItem item) tileBuilder;

  @override
  State<CompanyCatalogSearchResults> createState() => _CompanyCatalogSearchResultsState();
}

class _CompanyCatalogSearchResultsState extends State<CompanyCatalogSearchResults> {
  int _shown = CompanyCatalogSearchResults.pageSize;

  @override
  void initState() {
    super.initState();
    widget.search.open(widget.companySlug);
  }

  @override
  void didUpdateWidget(CompanyCatalogSearchResults old) {
    super.didUpdateWidget(old);
    if (old.companySlug != widget.companySlug) widget.search.open(widget.companySlug);
    if (old.query != widget.query || old.companySlug != widget.companySlug) {
      _shown = CompanyCatalogSearchResults.pageSize;
    }
  }

  @override
  void dispose() {
    widget.search.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.search,
      builder: (context, _) {
        final colors = Theme.of(context).colorScheme;
        final texts = Theme.of(context).textTheme;
        final search = widget.search;

        Widget message(String text, {Widget? leading, bool retry = false}) => Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  if (leading != null) ...[leading, const SizedBox(height: 16)],
                  Text(text, textAlign: TextAlign.center, style: texts.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                  if (retry) ...[
                    const SizedBox(height: 8),
                    TextButton(onPressed: search.retry, child: const Text('حاول تاني')),
                  ],
                ],
              ),
            );

        if (!search.ready) {
          return search.loading
              ? message('بنحمّل أصناف ${widget.companyName}…', leading: const CircularProgressIndicator())
              : message('الأصناف ما اتحمّلتش. راجع النت وحاول تاني.', retry: true);
        }

        final found = search.find(widget.query);
        final shown = found.take(_shown).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (search.old && !search.loading)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'دي نسخة قديمة من الأصناف، والتحديث ما وصلش.',
                      style: texts.bodySmall?.copyWith(color: colors.error),
                    ),
                  ),
                  TextButton(onPressed: search.retry, child: const Text('حدّث')),
                ],
              ),
            if (found.isEmpty)
              message(
                search.loading ? 'بنحدّث الأصناف…' : 'لا توجد نتائج مطابقة لبحثك في منتجات ${widget.companyName}.',
              )
            else ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  shown.length < found.length ? '${found.length} نتيجة، ظاهر منها ${shown.length}' : '${found.length} نتيجة',
                  style: texts.titleSmall,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) => widget.tileBuilder(context, shown[i]),
                ),
              ),
              if (shown.length < found.length) ...[
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: () => setState(() => _shown += CompanyCatalogSearchResults.pageSize),
                  child: const Text('اعرض نتايج أكتر'),
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}
