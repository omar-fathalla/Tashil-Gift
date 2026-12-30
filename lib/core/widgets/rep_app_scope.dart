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
