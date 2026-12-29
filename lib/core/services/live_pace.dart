import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' show QuerySnapshot;
import 'package:flutter/widgets.dart';

/// Decides when a screen that follows live data computes its numbers (TAG-261).
///
/// - Hidden (`TickerMode` off, as for the portal's other tabs): not at all. It
///   computes once when it is shown again.
/// - Visible: updates that only bring new documents share one computation at
///   most [every]. A change of [liveStatus] and anything the user does compute
///   at once.
mixin LivePace<W extends StatefulWidget> on State<W> {
  static const Duration every = Duration(seconds: 10);

  /// Called in debug builds for every computation, for tests that count them.
  @visibleForTesting
  static void Function(StatefulWidget screen)? debugOnCompute;

  Timer? _paceTimer;
  Widget? _shown;
  Object? _shownStatus;

  /// False where the user writes over the numbers on screen: those always
  /// follow the last update.
  bool get pacesUpdates => true;

  /// What must never wait: saved, slow, failed or confirmed.
  Object? get liveStatus;

  /// Call instead of `setState` when live data or its status changed.
  void liveDataChanged() {
    if (!mounted) return;
    if (!pacesUpdates || _shown == null || liveStatus != _shownStatus) {
      setState(() {});
      return;
    }
    _paceTimer ??= Timer(every, () {
      _paceTimer = null;
      if (mounted) setState(() {});
    });
  }

  /// Wraps the screen's build.
  Widget paced(BuildContext context, Widget Function() compute) {
    // Being shown again changes TickerMode, which rebuilds this widget.
    final visible = TickerMode.valuesOf(context).enabled;
    final shown = _shown;
    if (!visible && shown != null) return shown;
    _paceTimer?.cancel();
    _paceTimer = null;
    assert(() {
      debugOnCompute?.call(widget);
      return true;
    }());
    final result = compute();
    // After computing: that may have opened the queries.
    _shownStatus = liveStatus;
    return _shown = result;
  }

  final Map<String, VoidCallback> _latest = {};

  /// A callback, such as an export, that carries numbers computed by the build.
  /// When pressed, waiting updates are computed first, and [run] is the one of
  /// that last build.
  VoidCallback withLatest(String name, VoidCallback run) {
    _latest[name] = run;
    return () async {
      if (_paceTimer != null) {
        setState(() {});
        await WidgetsBinding.instance.endOfFrame;
      }
      if (mounted) _latest[name]?.call();
    };
  }

  @override
  void dispose() {
    _paceTimer?.cancel();
    super.dispose();
  }
}

/// A [StreamBuilder] that computes at the pace of [LivePace].
class PacedStreamBuilder<T> extends StatefulWidget {
  const PacedStreamBuilder({super.key, required this.stream, required this.builder, this.pacesUpdates = true});

  final Stream<T>? stream;
  final AsyncWidgetBuilder<T> builder;

  /// See [LivePace.pacesUpdates].
  final bool pacesUpdates;

  @override
  State<PacedStreamBuilder<T>> createState() => _PacedStreamBuilderState<T>();
}

class _PacedStreamBuilderState<T> extends State<PacedStreamBuilder<T>> with LivePace {
  StreamSubscription<T>? _subscription;
  late AsyncSnapshot<T> _snapshot;

  @override
  bool get pacesUpdates => widget.pacesUpdates;

  @override
  Object get liveStatus {
    final data = _snapshot.data;
    return (
      _snapshot.connectionState,
      _snapshot.error,
      _snapshot.hasData,
      // What this device just wrote shows at once.
      data is QuerySnapshot && data.metadata.hasPendingWrites,
    );
  }

  @override
  void initState() {
    super.initState();
    _snapshot = AsyncSnapshot<T>.nothing();
    _subscribe();
  }

  @override
  void didUpdateWidget(PacedStreamBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stream == widget.stream) return;
    _subscription?.cancel();
    _subscription = null;
    // Like StreamBuilder: the last data stays until the new stream answers.
    _snapshot = _snapshot.inState(ConnectionState.none);
    _subscribe();
  }

  void _subscribe() {
    final stream = widget.stream;
    if (stream == null) return;
    _snapshot = _snapshot.inState(ConnectionState.waiting);
    _subscription = stream.listen(
      (data) => _update(AsyncSnapshot<T>.withData(ConnectionState.active, data)),
      onError: (Object error, StackTrace stackTrace) =>
          _update(AsyncSnapshot<T>.withError(ConnectionState.active, error, stackTrace)),
      onDone: () => _update(_snapshot.inState(ConnectionState.done)),
    );
  }

  void _update(AsyncSnapshot<T> snapshot) {
    _snapshot = snapshot;
    liveDataChanged();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => paced(context, () => widget.builder(context, _snapshot));
}
