import 'package:flutter/material.dart';

import '../design/color_schemes.dart' show baselineSeed;
import '../design/m3_scope.dart';
import '../widgets/admin_scope.dart';
import '../widgets/tashil_gift_logo.dart';
import 'app_theme.dart';

/// The admin side's own look (TAG-331): the M3 kit's shapes in the rep app's
/// purple and logo, light or dark like the app around it. The portals and the
/// rep link stay on the app theme.
///
/// Here and not in features/admin because the admin sign-in is in
/// main.dart.js, which must not import admin screens (TAG-250).
class AdminTheme extends StatelessWidget {
  const AdminTheme({super.key, required this.child});

  final Widget child;

  static final ThemeData light =
      _build(AppTheme.getLightTheme(seedColor: baselineSeed));
  static final ThemeData dark =
      _build(AppTheme.getDarkTheme(seedColor: baselineSeed));

  static ThemeData _build(ThemeData base) {
    final cs = base.colorScheme;
    // The kit's own type scale. The app theme's has no sizes until Theme.of
    // adds them, so component styles built from it would have none.
    final kit = M3Scope.themeFor(base).textTheme;
    final text = TextTheme(
      displayLarge: kit.displayLarge,
      displayMedium: kit.displayMedium,
      displaySmall: kit.displaySmall,
      headlineLarge: kit.headlineLarge,
      headlineMedium: kit.headlineMedium,
      headlineSmall: kit.headlineSmall,
      titleLarge: kit.titleLarge,
      titleMedium: kit.titleMedium,
      titleSmall: kit.titleSmall,
      bodyLarge: kit.bodyLarge,
      bodyMedium: kit.bodyMedium,
      bodySmall: kit.bodySmall,
      labelLarge: kit.labelLarge,
      labelMedium: kit.labelMedium,
      labelSmall: kit.labelSmall,
    ).apply(bodyColor: cs.onSurface, displayColor: cs.onSurface);
    // No colours on the buttons: AppTheme forces primary, which also paints
    // tonal buttons as filled ones.
    final button = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 24)),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      textStyle: WidgetStatePropertyAll(text.labelLarge),
    );
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(borderSide: BorderSide(color: color, width: width));
    final fieldText = text.bodyLarge?.copyWith(color: cs.onSurfaceVariant);
    final navLabel = text.labelMedium;

    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(style: button),
      elevatedButtonTheme: ElevatedButtonThemeData(style: button),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button.copyWith(
          side: WidgetStateProperty.resolveWith((states) => BorderSide(
              color: states.contains(WidgetState.disabled)
                  ? cs.outlineVariant
                  : cs.outline)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(textStyle: WidgetStatePropertyAll(text.labelLarge)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        contentPadding: const EdgeInsets.all(16),
        border: border(cs.outline),
        enabledBorder: border(cs.outline),
        focusedBorder: border(cs.primary, 2),
        errorBorder: border(cs.error),
        focusedErrorBorder: border(cs.error, 2),
        labelStyle: fieldText,
        hintStyle: fieldText,
      ),
      checkboxTheme: const CheckboxThemeData(),
      radioTheme: const RadioThemeData(),
      switchTheme: const SwitchThemeData(),
      dialogTheme: base.dialogTheme.copyWith(
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
      ),
      navigationRailTheme: base.navigationRailTheme.copyWith(
        selectedLabelTextStyle: navLabel?.copyWith(color: cs.onSurface),
        unselectedLabelTextStyle:
            navLabel?.copyWith(color: cs.onSurfaceVariant),
      ),
      navigationBarTheme: base.navigationBarTheme.copyWith(
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) =>
            navLabel?.copyWith(
                color: states.contains(WidgetState.selected)
                    ? cs.onSurface
                    : cs.onSurfaceVariant)),
      ),
      tabBarTheme: base.tabBarTheme.copyWith(
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.titleSmall,
      ),
      snackBarTheme:
          const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).brightness == Brightness.dark ? dark : light,
        child: AdminScope(
          child: AppLogoScope(
            asset: 'assets/branding/rep_app_logo.png',
            child: M3Scope(child: child),
          ),
        ),
      );
}

/// A page of the admin side. A plain [MaterialPageRoute] opens above
/// [AdminTheme] and would show the old look.
MaterialPageRoute<T> adminRoute<T>(
  WidgetBuilder builder, {
  RouteSettings? settings,
}) =>
    MaterialPageRoute<T>(
      settings: settings,
      builder: (_) => AdminTheme(child: Builder(builder: builder)),
    );
