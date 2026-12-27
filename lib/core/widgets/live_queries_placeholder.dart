import 'package:flutter/material.dart';

import '../services/live_data_freshness.dart';
import '../services/live_queries.dart';
import '../utils/browser_online.dart';
import 'portal_data_error_view.dart';

/// Takes the place of a screen's numbers while [queries] has nothing to show:
/// loading, or the error with a retry (TAG-194).
class LiveQueriesPlaceholder extends StatelessWidget {
  const LiveQueriesPlaceholder({super.key, required this.queries});

  final LiveQueries queries;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: browserOnline,
        builder: (context, online, _) => _build(context, online: online),
      );

  Widget _build(BuildContext context, {required bool online}) {
    final state = queries.state;
    if (state == DataFreshness.slow && online) return _StillLoading(onRetry: queries.retry);
    if (state == DataFreshness.failed || state == DataFreshness.slow) {
      return PortalDataErrorView(
        error: queries.error,
        message: state == DataFreshness.slow
            ? 'التحميل بياخد وقت أطول من المعتاد. راجع النت، أو استنى، أو حاول تاني.'
            : null,
        onRetry: queries.retry,
      );
    }
    return const Center(child: CircularProgressIndicator.adaptive());
  }
}

/// TAG-228: a large campaign on a working connection only needs time.
class _StillLoading extends StatelessWidget {
  const _StillLoading({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator.adaptive(),
            const SizedBox(height: 16),
            Text(
              'الأرقام لسه بتتحمّل من السيرفر. استنى شوية، أو حاول تاني.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onRetry, child: const Text('إعادة المحاولة')),
          ],
        ),
      ),
    );
  }
}
