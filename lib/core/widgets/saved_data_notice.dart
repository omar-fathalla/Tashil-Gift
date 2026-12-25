import 'dart:async';

import 'package:flutter/material.dart';

import '../services/live_data_freshness.dart';
import 'portal_data_error_view.dart';

/// Says that the numbers below come from the copy saved on the device and not
/// from the server (TAG-192). Takes no space once the server confirmed them.
class SavedDataNotice extends StatelessWidget {
  const SavedDataNotice({
    super.key,
    required this.freshness,
    required this.isAr,
    required this.onRefresh,
    this.padding = const EdgeInsets.only(bottom: 16),
  });

  final DataFreshnessView freshness;
  final bool isAr;
  final VoidCallback onRefresh;
  final EdgeInsetsGeometry padding;

  static String exportBlockedText(bool isAr) => isAr
      ? 'التصدير هيفتح أول ما الأرقام الجديدة توصل من السيرفر.'
      : 'Export opens once the server confirms the numbers.';

  static String editBlockedText(bool isAr) => isAr
      ? 'التعديل هيفتح أول ما الأرصدة الجديدة توصل من السيرفر.'
      : 'Editing opens once the server confirms the balances.';

  /// Says why and returns true while the numbers are not confirmed.
  static bool blocks(
    BuildContext context,
    DataFreshnessView freshness, {
    required bool isAr,
    bool editing = false,
  }) {
    if (!freshness.blocksExport) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(editing ? editBlockedText(isAr) : exportBlockedText(isAr)),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return true;
  }

  String _failedText() {
    final error = freshness.error;
    if (PortalDataErrorView.isPermissionDenied(error)) {
      return isAr
          ? 'التحديث فشل والأرقام دي قديمة: مفيش صلاحية. سجّل خروج وادخل تاني.'
          : 'Update failed and these numbers are old: no permission. Sign out and in again.';
    }
    if (error is TimeoutException || '$error'.contains('unavailable')) {
      return isAr
          ? 'التحديث فشل والأرقام دي قديمة: السيرفر مش بيرد. راجع النت.'
          : 'Update failed and these numbers are old: the server is not answering. Check your internet.';
    }
    return isAr
        ? 'التحديث فشل والأرقام دي قديمة.'
        : 'Update failed and these numbers are old.';
  }

  @override
  Widget build(BuildContext context) {
    final state = freshness.state;
    if (state == DataFreshness.idle || state == DataFreshness.confirmed) {
      return const SizedBox.shrink();
    }

    final cs = Theme.of(context).colorScheme;
    final waiting = state == DataFreshness.saved || freshness.isRefreshing;
    final background = waiting ? cs.secondaryContainer : cs.errorContainer;
    final foreground = waiting ? cs.onSecondaryContainer : cs.onErrorContainer;
    final String text;
    if (waiting) {
      text = isAr
          ? 'أرقام محفوظة على الجهاز، بنحدّثها…'
          : 'Numbers saved on this device, updating…';
    } else if (state == DataFreshness.slow) {
      text = isAr
          ? 'الأرقام دي ممكن تكون قديمة، راجع النت.'
          : 'These numbers may be old. Check your internet.';
    } else {
      text = _failedText();
    }

    return Padding(
      padding: padding,
      child: Semantics(
        liveRegion: true,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
            child: Row(
              children: [
                if (waiting)
                  SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: foreground),
                  )
                else
                  Icon(Icons.cloud_off_rounded, size: 20, color: foreground),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      text,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: foreground),
                    ),
                  ),
                ),
                if (!waiting)
                  TextButton(
                    onPressed: onRefresh,
                    style: TextButton.styleFrom(foregroundColor: foreground),
                    child: Text(isAr ? 'حدّث' : 'Refresh'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
