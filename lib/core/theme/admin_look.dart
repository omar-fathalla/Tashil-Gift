import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../widgets/admin_scope.dart';

// The look of screens the admin side shares with the portals (TAG-332). Every
// helper here gives the M3 look under [AdminScope] and exactly the old values
// elsewhere, so the portals stay as they are. A page only the admin opens
// needs none of this: it reads `Theme.of(context)`.

/// [old] outside the admin side; the nearest M3 type role on it.
///
/// The colour stays the caller's, and stays unset when unset, so a label
/// inside a button keeps the button's foreground.
TextStyle adminStyle(BuildContext context, TextStyle old) {
  final size = old.fontSize;
  if (size == null || !AdminScope.of(context)) return old;
  final text = Theme.of(context).textTheme;
  final strong = (old.fontWeight ?? FontWeight.w400).value >= 500;
  final role = strong
      ? switch (size) {
          < 11.5 => text.labelSmall!,
          < 13 => text.labelMedium!,
          < 15 => text.titleSmall!,
          < 18 => text.titleMedium!,
          < 23 => text.titleLarge!,
          _ => text.headlineSmall!,
        }
      : switch (size) {
          < 13 => text.bodySmall!,
          < 15 => text.bodyMedium!,
          < 19 => text.bodyLarge!,
          _ => text.titleLarge!,
        };
  return old.copyWith(
    fontFamily: old.fontFamily ?? role.fontFamily,
    fontFamilyFallback: old.fontFamilyFallback ?? role.fontFamilyFallback,
    fontSize: role.fontSize,
    fontWeight: role.fontWeight,
    letterSpacing: role.letterSpacing,
    height: role.height,
  );
}

/// [adminStyle] for text that was written with [GoogleFonts.cairo].
TextStyle adminText(
  BuildContext context, {
  double? fontSize,
  FontWeight? fontWeight,
  FontStyle? fontStyle,
  Color? color,
  double? letterSpacing,
  double? height,
  TextDecoration? decoration,
  List<FontFeature>? fontFeatures,
}) {
  if (!AdminScope.of(context)) {
    return GoogleFonts.cairo(
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      decoration: decoration,
      fontFeatures: fontFeatures,
    );
  }
  return adminStyle(
    context,
    TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      color: color,
      decoration: decoration,
      fontFeatures: fontFeatures,
    ),
  );
}

/// The colours of a shared screen.
///
/// These screens say «accepted» and «active» with the tertiary roles, which is
/// green-grey in the portals and pink in the admin purple. On the admin side
/// they take the primary roles instead; errors keep the error roles.
ColorScheme adminColors(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  if (!AdminScope.of(context)) return scheme;
  return scheme.copyWith(
    tertiary: scheme.primary,
    onTertiary: scheme.onPrimary,
    tertiaryContainer: scheme.primaryContainer,
    onTertiaryContainer: scheme.onPrimaryContainer,
    tertiaryFixedDim: scheme.outlineVariant,
    onPrimaryFixedVariant: scheme.primary,
    onTertiaryFixedVariant: scheme.primary,
    onSecondaryFixedVariant: scheme.secondary,
  );
}
