import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/locale_provider.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../../core/utils/responsive.dart';

/// TAG-152: default low-stock threshold, the same as the server's
/// DEFAULT_LOW_STOCK_THRESHOLD in functions/branch_stock_alerts.js.
const int kDefaultLowBranchStockThreshold = 10;

/// The admin-wide threshold lives here; a campaign can override it with
/// `events/{id}.lowBranchStockThreshold`.
const String kStockAlertSettingsPath = 'system_settings/stock_alerts';

/// One open alert written by the `onEventWrittenBranchStockAlerts` trigger.
class BranchStockAlert {
  const BranchStockAlert({
    required this.id,
    required this.eventName,
    required this.branchName,
    required this.remaining,
    required this.threshold,
  });

  final String id;
  final String eventName;
  final String branchName;
  final int remaining;
  final int threshold;

  static int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  factory BranchStockAlert.fromMap(String id, Map<String, dynamic> d) {
    final branch = (d['branchName'] ?? d['branchId'] ?? d['branchKey'] ?? '').toString();
    return BranchStockAlert(
      id: id,
      eventName: (d['eventName'] ?? d['eventId'] ?? '').toString(),
      branchName: branch,
      remaining: _int(d['remaining']),
      threshold: _int(d['threshold']),
    );
  }

  /// Lowest stock first, so an empty branch is at the top.
  static List<BranchStockAlert> sorted(Iterable<BranchStockAlert> alerts) {
    final list = alerts.toList()
      ..sort((a, b) {
        final byLeft = a.remaining.compareTo(b.remaining);
        return byLeft != 0 ? byLeft : a.eventName.compareTo(b.eventName);
      });
    return list;
  }
}

/// Parses the threshold an admin typed; null when it is not a whole number >= 1.
int? parseLowStockThreshold(String raw) {
  final v = int.tryParse(raw.trim());
  if (v == null || v < 1 || v > 100000) return null;
  return v;
}

final openBranchStockAlertsProvider = StreamProvider.autoDispose<List<BranchStockAlert>>((ref) {
  final db = ref.watch(firestoreProvider);
  return db
      .collection('branch_stock_alerts')
      .where('status', isEqualTo: 'open')
      .limit(100)
      .snapshots()
      .map((s) => BranchStockAlert.sorted(s.docs.map((d) => BranchStockAlert.fromMap(d.id, d.data()))));
});

/// TAG-152: tells the admin which branches are running out of gifts.
/// Shows nothing while loading, on an error (e.g. a non-admin viewer, whom
/// the rules refuse) or when no alert is open.
class BranchStockAlertsBanner extends ConsumerWidget {
  const BranchStockAlertsBanner({super.key});

  static const int _maxLines = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(openBranchStockAlertsProvider).valueOrNull ?? const <BranchStockAlert>[];
    if (alerts.isEmpty) return const SizedBox.shrink();
    final isAr = ref.isArabic;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final shown = alerts.take(_maxLines).toList();
    final more = alerts.length - shown.length;

    String line(BranchStockAlert a) => isAr
        ? '${a.eventName} · فرع ${a.branchName}: باقي ${a.remaining} هدية'
        : '${a.eventName} · ${a.branchName}: ${a.remaining} gifts left';

    return Padding(
      padding: const EdgeInsets.only(bottom: M3Spacing.md),
      child: Card(
        key: const ValueKey('branch-stock-alerts-banner'),
        color: cs.errorContainer,
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(M3Spacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.inventory_2_rounded, color: cs.onErrorContainer),
                  const SizedBox(width: M3Spacing.xs),
                  Expanded(
                    child: Text(
                      isAr
                          ? '${alerts.length} فرع رصيد الهدايا فيه قليل'
                          : '${alerts.length} branches are low on gifts',
                      style: tt.titleMedium?.copyWith(color: cs.onErrorContainer),
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('branch-stock-threshold-button'),
                    style: TextButton.styleFrom(foregroundColor: cs.onErrorContainer),
                    onPressed: () => showLowStockThresholdDialog(context, ref, isAr: isAr),
                    child: Text(isAr ? 'تغيير الحد' : 'Change limit'),
                  ),
                ],
              ),
              const SizedBox(height: M3Spacing.xxs),
              for (final a in shown)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(line(a), style: tt.bodyMedium?.copyWith(color: cs.onErrorContainer)),
                ),
              if (more > 0)
                Text(
                  isAr ? 'و$more فرع تاني' : 'and $more more',
                  style: tt.bodySmall?.copyWith(color: cs.onErrorContainer),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lets an admin change the global threshold in system_settings/stock_alerts.
Future<void> showLowStockThresholdDialog(BuildContext context, WidgetRef ref, {required bool isAr}) async {
  final db = ref.read(firestoreProvider);
  final docRef = db.doc(kStockAlertSettingsPath);
  var current = kDefaultLowBranchStockThreshold;
  try {
    final snap = await docRef.get();
    final v = snap.data()?['lowBranchStockThreshold'];
    if (v is num && v >= 1) current = v.toInt();
  } catch (_) {
    // Keep the default when the setting can't be read.
  }
  if (!context.mounted) return;
  final saved = await showDialog<int>(
    context: context,
    builder: (_) => _LowStockThresholdDialog(initial: current, isAr: isAr),
  );
  if (saved == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await docRef.set({
      'lowBranchStockThreshold': saved,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    messenger.showSnackBar(SnackBar(
      content: Text(isAr
          ? 'الحد بقى $saved. التنبيهات بتتحدث مع أول حركة رصيد في كل فرع.'
          : 'Limit set to $saved. Alerts update with the next stock change in each branch.'),
    ));
  } catch (_) {
    messenger.showSnackBar(SnackBar(
      content: Text(isAr ? 'معرفتش أحفظ الحد، جرب تاني.' : 'Could not save the limit. Try again.'),
    ));
  }
}

class _LowStockThresholdDialog extends StatefulWidget {
  const _LowStockThresholdDialog({required this.initial, required this.isAr});

  final int initial;
  final bool isAr;

  @override
  State<_LowStockThresholdDialog> createState() => _LowStockThresholdDialogState();
}

class _LowStockThresholdDialogState extends State<_LowStockThresholdDialog> {
  late final TextEditingController _controller = TextEditingController(text: '${widget.initial}');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final v = parseLowStockThreshold(_controller.text);
    if (v == null) {
      setState(() => _error = widget.isAr ? 'اكتب رقم من 1 وطالع' : 'Enter a number of 1 or more');
      return;
    }
    Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    return AlertDialog(
      title: Text(isAr ? 'حد تنبيه رصيد الفرع' : 'Branch low-stock limit'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isAr
                ? 'هيظهر تنبيه لما رصيد هدايا الفرع يقل عن الرقم ده. الحملة اللي ليها حد خاص بيها بتمشي بيه.'
                : 'An alert shows when a branch has fewer gifts than this. A campaign with its own limit uses that.'),
            const SizedBox(height: M3Spacing.sm),
            TextField(
              key: const ValueKey('branch-stock-threshold-field'),
              controller: _controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(isAr ? 'إلغاء' : 'Cancel'),
        ),
        FilledButton(onPressed: _save, child: Text(isAr ? 'حفظ' : 'Save')),
      ],
    );
  }
}
