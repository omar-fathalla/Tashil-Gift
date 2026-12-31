import 'package:flutter/widgets.dart';

/// TAG-278: set only by the rep app (lib/main_rep.dart). The games and dialogs
/// are shared with the web link, which has no scope and keeps its look.
class RepAppScope extends InheritedWidget {
  const RepAppScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RepAppScope>() != null;

  @override
  bool updateShouldNotify(RepAppScope oldWidget) => false;
}

extension RepAppAnimation on AnimationController {
  /// TAG-387: in the rep app an endless effect stops after [count] runs, so a
  /// page left open draws nothing. The web keeps it running. Call it from
  /// `didChangeDependencies`; an effect that has started is left alone.
  void repeatInApp(BuildContext context, {required int count, bool reverse = false}) {
    if (isAnimating || value != lowerBound) return;
    repeat(reverse: reverse, count: RepAppScope.of(context) ? count : null);
  }
}
