import 'package:flutter/material.dart';

import '../services/live_data_freshness.dart';
import '../services/live_queries.dart';
import 'portal_data_error_view.dart';

/// Takes the place of a screen's numbers while [queries] has nothing to show:
/// loading, or the error with a retry (TAG-194).
class LiveQueriesPlaceholder extends StatelessWidget {
  const LiveQueriesPlaceholder({super.key, required this.queries});

  final LiveQueries queries;

  @override
  Widget build(BuildContext context) {
    final state = queries.state;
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
