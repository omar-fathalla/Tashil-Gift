import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// TAG-239: the picture every [TashilGiftLogo] below shows instead of the web's
/// «G». Set by the rep app (lib/main_rep.dart) and the admin side (AdminTheme).
/// An [InheritedTheme], so dialogs opened inside it show the same logo.
class AppLogoScope extends InheritedTheme {
  const AppLogoScope({super.key, required this.asset, required super.child});

  final String asset;

  static String? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLogoScope>()?.asset;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      AppLogoScope(asset: asset, child: child);

  @override
  bool updateShouldNotify(AppLogoScope oldWidget) => asset != oldWidget.asset;
}

/// Official Material Design 3 Brand Logo for Tashil Gift ('G' Monogram).
/// Matches the Switch Point Enterprise Identity (M3 Default Blue squircle + bold white 'G').
class TashilGiftLogo extends StatelessWidget {
  final double size;
  final double? borderRadius;
  final bool showShadow;

  const TashilGiftLogo({
    super.key,
    this.size = 40,
    this.borderRadius,
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveRadius = borderRadius ?? (size * 0.28);
    final asset = AppLogoScope.maybeOf(context);
    if (asset != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(effectiveRadius),
        child: Image.asset(asset, width: size, height: size, excludeFromSemantics: true),
      );
    }
    final olivePrimary = colorScheme.primary;
    final oliveDeep = colorScheme.onPrimaryFixedVariant;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            olivePrimary,
            oliveDeep,
          ],
        ),
        borderRadius: BorderRadius.circular(effectiveRadius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: olivePrimary.withValues(alpha: 0.28),
                  blurRadius: size * 0.22,
                  offset: Offset(0, size * 0.06),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        'G',
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          color: colorScheme.onPrimary,
          fontSize: size * 0.62,
          fontWeight: FontWeight.w900,
          height: 1.0,
          letterSpacing: -0.5,
        ),
      ),
    );
  }
}
