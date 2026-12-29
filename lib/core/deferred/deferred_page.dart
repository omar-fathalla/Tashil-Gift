import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../localization/app_strings.dart';
import 'deferred_part.dart';

/// Shows [builder] once [part] is downloaded (TAG-250). Until then a progress
/// bar, and a message with a retry when the download is slow or fails.
class DeferredPage extends ConsumerStatefulWidget {
  const DeferredPage({super.key, required this.part, required this.builder});

  final DeferredPart part;
  final WidgetBuilder builder;

  /// Same wait as the "taking longer" message of the first loading screen.
  static const Duration slowAfter = Duration(seconds: 20);

  @override
  ConsumerState<DeferredPage> createState() => _DeferredPageState();
}

enum _PartState { loading, slow, failed }

class _DeferredPageState extends ConsumerState<DeferredPage> {
  _PartState _state = _PartState.loading;
  Timer? _slowTimer;

  @override
  void initState() {
    super.initState();
    if (!widget.part.isLoaded) _load(automatic: true);
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({required bool automatic}) async {
    _slowTimer?.cancel();
    _slowTimer = Timer(DeferredPage.slowAfter, () {
      if (mounted) setState(() => _state = _PartState.slow);
    });
    var failed = false;
    try {
      await widget.part.load();
    } catch (e) {
      debugPrint('[DeferredPage] ${widget.part.name} did not load: $e');
      failed = !await widget.part.reloadForNewBuild(automatic: automatic);
      // Reloading: keep the progress bar until the browser leaves the page.
      if (!failed) return;
    }
    _slowTimer?.cancel();
    if (!mounted) return;
    setState(() => _state = failed ? _PartState.failed : _PartState.loading);
  }

  void _retry() {
    setState(() => _state = _PartState.loading);
    _load(automatic: false);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.part.isLoaded) return widget.builder(context);
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final failed = _state == _PartState.failed;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!failed) const SizedBox(width: 160, child: LinearProgressIndicator()),
              if (_state != _PartState.loading) ...[
                const SizedBox(height: 16),
                Text(
                  failed ? strings.pagePartFailedMsg : strings.pagePartSlowMsg,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
              if (failed) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _retry,
                  child: Text(strings.pagePartRetryBtn),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
