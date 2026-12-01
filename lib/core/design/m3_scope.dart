import 'package:flutter/material.dart' as legacy;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_localizations.dart';
import 'app_theme.dart';

/// Lets a page of the existing app use the M3 kit (TAG-105).
///
/// The kit is built on `package:material_ui` (the decoupled Material
/// library), while the app's `MaterialApp`, theme and older screens still use
/// the deprecated `package:flutter/material.dart`. The two libraries have
/// separate `Theme`, `Material` and `MaterialLocalizations` types, so kit
/// widgets inside the old app would see no theme and no localizations.
///
/// This scope gives the subtree what kit widgets need:
/// * the kit [Theme] (`TashilTheme`), light or dark like the app around it;
/// * the kit's Material localizations, when the app has not added them;
/// * the bundled Cairo font, registered once on first use, as the
///   playground does.
///
/// The seed is the app theme's primary colour, so the page keeps the brand
/// colour the rest of the app shows (catalog F-02, store colour), while
/// every colour role, type style and component default comes from the kit.
///
/// Remove it once `main.dart` uses the kit theme for the whole app.
class M3Scope extends StatefulWidget {
  const M3Scope({super.key, required this.child});

  final Widget child;

  static Future<void>? _fontLoad;

  /// Registers the bundled Cairo font under the kit's family name. Safe to
  /// call many times. A missing asset (some tests) falls back to the
  /// platform font.
  static Future<void> ensureFont() => _fontLoad ??= () async {
    try {
      final loader = FontLoader(TashilTheme.fontFamily)
        ..addFont(rootBundle.load('assets/fonts/cairo/Cairo-Variable.ttf'));
      await loader.load();
    } catch (_) {
      // Keep the platform font.
    }
  }();

  /// Builds the kit theme for the app theme around [context]. Also used by
  /// `main.dart` so routes (sheets, menus) opened from a kit page get it.
  static ThemeData themeFor(legacy.ThemeData outer) {
    final key = (outer.brightness, outer.colorScheme.primary);
    final cached = _cache[key];
    if (cached != null) return cached;
    final seed = outer.colorScheme.primary;
    final theme = outer.brightness == Brightness.dark
        ? TashilTheme.dark(seed: seed)
        : TashilTheme.light(seed: seed);
    return _cache[key] = theme;
  }

  static final _cache = <(Brightness, Color), ThemeData>{};

  @override
  State<M3Scope> createState() => _M3ScopeState();
}

class _M3ScopeState extends State<M3Scope> {
  @override
  void initState() {
    super.initState();
    M3Scope.ensureFont().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget child = Theme(
      data: M3Scope.themeFor(legacy.Theme.of(context)),
      child: widget.child,
    );
    final hasKitLocalizations =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) !=
        null;
    if (!hasKitLocalizations) {
      child = Localizations.override(
        context: context,
        delegates: TashilLocale.delegates,
        child: child,
      );
    }
    return child;
  }
}
