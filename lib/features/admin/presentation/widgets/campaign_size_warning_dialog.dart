import 'package:flutter/material.dart';

import '../../domain/campaign_doc_size.dart';
import '../../../../core/theme/admin_look.dart';

/// TAG-99 (1A): asks before saving a campaign whose doc is near Firestore's
/// 1 MiB limit. True = go on with the save.
class CampaignSizeWarningDialog extends StatelessWidget {
  const CampaignSizeWarningDialog({super.key, required this.size});

  final CampaignDocSize size;

  static Future<bool> show(BuildContext context, CampaignDocSize size) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (_) => CampaignSizeWarningDialog(size: size),
    );
    return go == true;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: scheme.error),
      title: Text('حجم الحملة كبير', style: adminText(context, fontWeight: FontWeight.bold)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(size.message, style: adminText(context)),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (size.bytes / CampaignDocSize.firestoreLimitBytes).clamp(0.0, 1.0),
              minHeight: 8,
              color: scheme.error,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${size.kib} من 1024 كيلوبايت',
            style: adminText(context, fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('رجوع', style: adminText(context)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text('كمّل الحفظ', style: adminText(context)),
        ),
      ],
    );
  }
}
