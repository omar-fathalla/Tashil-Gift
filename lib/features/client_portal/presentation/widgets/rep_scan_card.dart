import 'package:material_ui/material_ui.dart';

import '../../../../core/design/bidi.dart';
import '../../../../core/design/motion.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/widgets/enter_motion.dart';
import '../../domain/rep_scan_step.dart';

/// TAG-282, the rep app: what the scan is doing, in one short line, three
/// one-word stages, and the counted items as soon as they are read.
class RepScanCard extends StatelessWidget {
  const RepScanCard({super.key, required this.strings, required this.step, this.items = const []});

  final AppStrings strings;
  final RepScanStep step;
  final List<String> items;

  static const maxItems = 3;
  static const _progress = [0.25, 0.65, 0.95];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = strings.repScanStep(step);
    return Card.filled(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TashilSpacing.md,
          children: [
            Semantics(liveRegion: true, child: Text(title, style: theme.textTheme.titleMedium)),
            TweenAnimationBuilder<double>(
              tween: Tween(end: _progress[step.stage]),
              duration: TashilMotion.scaled(context, TashilEasing.emphasized.duration),
              curve: TashilEasing.emphasized.curve,
              builder: (_, v, _) => LinearProgressIndicator(value: v),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, name) in strings.repScanStages.indexed)
                  Expanded(
                    child: _Stage(number: i + 1, name: name, at: step.stage.compareTo(i)),
                  ),
              ],
            ),
            if (items.isNotEmpty) _items(theme),
          ],
        ),
      ),
    );
  }

  Widget _items(ThemeData theme) {
    final more = items.length - maxItems;
    return Column(
      key: const ValueKey('rep-scan-items'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TashilSpacing.xs,
      children: [
        for (final (i, name) in items.take(maxItems).indexed)
          EnterMotion(
            key: ValueKey(name),
            order: i * 4,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TashilSpacing.sm,
              children: [
                Icon(Icons.check_circle_rounded, size: 20, color: theme.colorScheme.primary),
                Expanded(child: Text(Bidi.auto(name), style: theme.textTheme.bodyMedium)),
              ],
            ),
          ),
        if (more > 0)
          EnterMotion(
            order: maxItems * 4,
            child: Text(
              strings.repScanMoreItems(more),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({required this.number, required this.name, required this.at});

  final int number;
  final String name;

  /// Above 0: finished; 0: running; below 0: still to come.
  final int at;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (back, front) = at > 0
        ? (cs.primary, cs.onPrimary)
        : at == 0
        ? (cs.primaryContainer, cs.onPrimaryContainer)
        : (cs.surface, cs.onSurfaceVariant);
    return Column(
      spacing: TashilSpacing.xs,
      children: [
        SizedBox.square(
          dimension: TashilSpacing.xxl,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(color: back, shape: BoxShape.circle),
                child: Center(
                  child: at > 0
                      ? Icon(Icons.check_rounded, size: 20, color: front)
                      : Text(
                          '$number',
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(color: front),
                        ),
                ),
              ),
              if (at == 0) const RepaintBoundary(child: CircularProgressIndicator(strokeWidth: 3)),
            ],
          ),
        ),
        Text(
          name,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(color: at < 0 ? cs.onSurfaceVariant : cs.onSurface),
        ),
      ],
    );
  }
}

/// The line that moves over the photo while it is read. It only moves a layer
/// (no layout, no repaint of the photo), and is not there with "remove
/// animations" on.
class RepScanLine extends StatefulWidget {
  const RepScanLine({super.key});

  @override
  State<RepScanLine> createState() => _RepScanLineState();
}

class _RepScanLineState extends State<RepScanLine> with SingleTickerProviderStateMixin {
  late final _move = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _move.stop();
    } else if (!_move.isAnimating) {
      _move.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    final color = Theme.of(context).colorScheme.primary;
    return IgnorePointer(
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, -1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _move, curve: Curves.easeInOut)),
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [color.withValues(alpha: 0), color.withValues(alpha: 0.3)],
                stops: const [0.8, 1],
              ),
              border: Border(bottom: BorderSide(color: color, width: 3)),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

/// TAG-282, the rep app: the customer's [fields], folded into one line once
/// there is a photo and the number is written. A tap opens them again.
class RepCustomerSection extends StatefulWidget {
  const RepCustomerSection({
    super.key,
    required this.strings,
    required this.name,
    required this.phone,
    required this.hasPhoto,
    required this.isScanning,
    required this.fields,
  });

  final AppStrings strings;
  final String name;
  final String phone;
  final bool hasPhoto;
  final bool isScanning;
  final Widget fields;

  bool get _written => phone.trim().length >= 10;
  bool get _folds => hasPhoto && _written;

  @override
  State<RepCustomerSection> createState() => _RepCustomerSectionState();
}

class _RepCustomerSectionState extends State<RepCustomerSection> {
  late bool _folded = widget._folds;
  bool _typing = false;

  @override
  void didUpdateWidget(RepCustomerSection old) {
    super.didUpdateWidget(old);
    if (!widget._folds) {
      // A number cut short while the rep edits it keeps the fields open.
      _folded = false;
    } else if (!old.hasPhoto || (!old._written && !_typing)) {
      _folded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final folded = widget.isScanning || _folded;
    final child = folded
        ? _line(context)
        : Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: (inside) {
              _typing = inside;
              if (!inside && mounted && widget._folds) setState(() => _folded = true);
            },
            child: widget.fields,
          );
    // AnimatedSize cannot take a zero duration (it dirties its own layout).
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      duration: TashilEasing.emphasized.duration,
      curve: TashilEasing.emphasized.curve,
      alignment: Alignment.topCenter,
      child: child,
    );
  }

  Widget _line(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final parts = [
      if (widget.name.trim().isNotEmpty) Bidi.auto(widget.name.trim()),
      if (widget.phone.trim().isNotEmpty) Bidi.ltr(widget.phone.trim()),
    ];
    // Nothing written: nothing to show while the receipt is read.
    if (parts.isEmpty) return const SizedBox(width: double.infinity);
    return Card.filled(
      key: const ValueKey('rep-customer-line'),
      margin: EdgeInsets.zero,
      color: cs.secondaryContainer,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        textColor: cs.onSecondaryContainer,
        iconColor: cs.onSecondaryContainer,
        leading: const Icon(Icons.person_outline_rounded),
        title: Text(widget.strings.repCustomerData),
        subtitle: Text(parts.join(' · ')),
        trailing: widget.isScanning ? null : const Icon(Icons.expand_more_rounded),
        onTap: widget.isScanning
            ? null
            : () => setState(() {
                _typing = false;
                _folded = false;
              }),
      ),
    );
  }
}
