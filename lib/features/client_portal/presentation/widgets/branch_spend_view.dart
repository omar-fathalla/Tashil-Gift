import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/loading_indicator.dart';
import '../../../../core/design/widgets/pos_widgets.dart' show EmptyState;
import '../../../../core/localization/app_strings.dart';
import '../../../../core/widgets/report_scope_line.dart';
import '../../domain/branch_spend.dart';

/// Asks the server for one view of the log and shows it (TAG-220). The last
/// numbers of the same campaign, branch and day show at once, with their time
/// and whether they are being updated (TAG-237).
class BranchSpendView extends ConsumerStatefulWidget {
  const BranchSpendView({
    super.key,
    required this.load,
    required this.query,
    required this.refreshOn,
    required this.failedText,
    required this.retryText,
    required this.builder,
    this.quiet = false,
  });

  final BranchSpendLoader load;
  final BranchSpendQuery query;

  /// Asks again when it changes; changes close together ask once.
  final Object? refreshOn;
  final String failedText;
  final String retryText;
  final List<Widget> Function(BranchSpend spend) builder;

  /// The rep app: a small line under the numbers instead of a bar above them.
  final bool quiet;

  @override
  ConsumerState<BranchSpendView> createState() => _BranchSpendViewState();
}

class _BranchSpendViewState extends ConsumerState<BranchSpendView> {
  static const _refreshDelay = Duration(milliseconds: 1500);

  ({BranchSpend spend, DateTime at})? _shown;
  bool _loading = false;
  bool _failed = false;
  Timer? _refresh;

  /// Only the last request may change the screen.
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(BranchSpendView old) {
    super.didUpdateWidget(old);
    if (old.query != widget.query) {
      _load();
    } else if (old.refreshOn != widget.refreshOn) {
      _refresh?.cancel();
      _refresh = Timer(_refreshDelay, () {
        setState(() {
          _load(afterRunning: true);
        });
      });
    }
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  Future<void> _load({bool afterRunning = false}) async {
    _refresh?.cancel();
    final request = ++_request;
    final cache = ref.read(branchSpendCacheProvider);
    final query = widget.query;
    _shown = cache.last(query);
    _loading = true;
    var failed = false;
    try {
      await cache.load(widget.load, query, afterRunning: afterRunning);
    } catch (e) {
      failed = true;
      debugPrint('branchGiftSpend failed: $e');
    }
    if (!mounted || request != _request) return;
    setState(() {
      _failed = failed;
      _shown = cache.last(query);
      _loading = false;
    });
  }

  void _retry() => setState(() {
        _load();
      });

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    if (shown == null) {
      if (_loading) return const BranchSpendLoading();
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: widget.failedText,
        action: FilledButton.tonalIcon(
          onPressed: _retry,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(widget.retryText),
        ),
      );
    }
    final strings = AppStrings.of(ref);
    final time = MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(shown.at));
    final failed = _failed && !_loading;
    final text = _loading
        ? strings.repBalanceUpdating(time)
        : (failed ? strings.repBalanceNotUpdated(time) : strings.repBalanceUpdatedAt(time));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.quiet) ...[
          ReportScopeLine(
            icon: _loading
                ? Icons.sync_rounded
                : (failed ? Icons.cloud_off_rounded : Icons.check_circle_outline_rounded),
            text: text,
            actionLabel: failed ? widget.retryText : null,
            onAction: failed ? _retry : null,
          ),
          const SizedBox(height: TashilSpacing.md),
        ],
        ...widget.builder(shown.spend),
        if (widget.quiet) ...[
          QuietLine(text),
          if (failed) Center(child: TextButton(onPressed: _retry, child: Text(widget.retryText))),
        ],
      ],
    );
  }
}

/// How fresh the numbers are, small and centred.
class QuietLine extends StatelessWidget {
  const QuietLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: TashilSpacing.md),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      );
}

class BranchSpendLoading extends StatelessWidget {
  const BranchSpendLoading({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(TashilSpacing.xl),
        child: Center(child: DelayedLoadingIndicator()),
      );
}
