import 'package:flutter/material.dart' as legacy;
import 'package:google_fonts/google_fonts.dart';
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
/// * the app's own Cairo font (`GoogleFonts.cairo`, the same files every
///   other screen already loads), not the playground's 600KB variable font
///   asset, so the delegate page costs no extra download.
///
/// The seed is the app theme's primary colour, so the page keeps the brand
/// colour the rest of the app shows (catalog F-02, store colour), while
/// every colour role, type style and component default comes from the kit.
///
/// Remove it once `main.dart` uses the kit theme for the whole app.
class M3Scope extends StatelessWidget {
  const M3Scope({super.key, required this.child});

  final Widget child;

  /// Builds the kit theme for the app theme around the scope. Dialogs, sheets
  /// and menus opened from inside carry it; a pushed page needs its own scope.
  static ThemeData themeFor(legacy.ThemeData outer) {
    final key = (outer.brightness, outer.colorScheme.primary);
    final cached = _cache[key];
    if (cached != null) return cached;
    final seed = outer.colorScheme.primary;
    final kit = outer.brightness == Brightness.dark
        ? TashilTheme.dark(seed: seed)
        : TashilTheme.light(seed: seed);
    return _cache[key] = _withAppFont(kit);
  }

  /// Swaps the kit's 'Cairo' family (the playground's bundled asset) for
  /// google_fonts' Cairo, keeping every size, weight and height. Only the
  /// places the kit theme puts a text style are touched: the two text themes,
  /// the button label style and the date picker headline.
  static ThemeData _withAppFont(ThemeData kit) {
    final text = _cairo(kit.textTheme);
    final label = WidgetStatePropertyAll(text.labelLarge);
    ButtonStyle? button(ButtonStyle? s) => s?.copyWith(textStyle: label);
    return kit.copyWith(
      textTheme: text,
      primaryTextTheme: _cairo(kit.primaryTextTheme),
      filledButtonTheme: FilledButtonThemeData(
        style: button(kit.filledButtonTheme.style),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: button(kit.elevatedButtonTheme.style),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button(kit.outlinedButtonTheme.style),
      ),
      textButtonTheme: TextButtonThemeData(
        style: button(kit.textButtonTheme.style),
      ),
      datePickerTheme: kit.datePickerTheme.copyWith(
        headerHeadlineStyle: text.headlineSmall,
        rangePickerHeaderHeadlineStyle: text.headlineSmall,
      ),
    );
  }

  static TextTheme _cairo(TextTheme t) {
    TextStyle? f(TextStyle? s) =>
        s == null ? null : GoogleFonts.cairo(textStyle: s);
    return t.copyWith(
      displayLarge: f(t.displayLarge),
      displayMedium: f(t.displayMedium),
      displaySmall: f(t.displaySmall),
      headlineLarge: f(t.headlineLarge),
      headlineMedium: f(t.headlineMedium),
      headlineSmall: f(t.headlineSmall),
      titleLarge: f(t.titleLarge),
      titleMedium: f(t.titleMedium),
      titleSmall: f(t.titleSmall),
      bodyLarge: f(t.bodyLarge),
      bodyMedium: f(t.bodyMedium),
      bodySmall: f(t.bodySmall),
      labelLarge: f(t.labelLarge),
      labelMedium: f(t.labelMedium),
      labelSmall: f(t.labelSmall),
    );
  }

  static final _cache = <(Brightness, Color), ThemeData>{};

  @override
  Widget build(BuildContext context) {
    Widget scoped = Theme(
      data: M3Scope.themeFor(legacy.Theme.of(context)),
      child: child,
    );
    final hasKitLocalizations =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) !=
        null;
    if (!hasKitLocalizations) {
      scoped = Localizations.override(
        context: context,
        delegates: TashilLocale.delegates,
        child: scoped,
      );
    }
    return scoped;
  }
}
