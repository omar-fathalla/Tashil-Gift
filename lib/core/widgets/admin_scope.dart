import 'package:flutter/widgets.dart';

/// Marks the admin side (TAG-331). Widgets and screens shared with the portals
/// or the rep link ask it before they change their look; without it they keep
/// the old one. Set only by `AdminTheme`.
///
/// An [InheritedTheme], so dialogs, sheets and menus opened from an admin page
/// carry it. A plain page route does not: use `adminRoute`.
class AdminScope extends InheritedTheme {
  const AdminScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdminScope>() != null;

  @override
  Widget wrap(BuildContext context, Widget child) => AdminScope(child: child);

  @override
  bool updateShouldNotify(AdminScope oldWidget) => false;
}
