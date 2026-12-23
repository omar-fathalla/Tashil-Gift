import 'package:flutter/widgets.dart';

/// TAG-169: optional look of a campaign's wheel page. Both values belong to
/// the campaign, so another campaign of the same company is not affected.
abstract final class CampaignBranding {
  /// Same limit as `MAX_WHEEL_LOGOS` in functions/campaign_edit_save.js.
  static const int maxWheelLogos = 8;

  static final RegExp _hex = RegExp(r'^#?([0-9a-fA-F]{6})$');

  /// `#RRGGBB`, or '' when [raw] is missing or is not a colour.
  static String normalizeColor(dynamic raw) {
    if (raw is! String) return '';
    final match = _hex.firstMatch(raw.trim());
    return match == null ? '' : '#${match.group(1)!.toUpperCase()}';
  }

  /// The colour behind [raw], or null for the app colour.
  static Color? parseColor(String raw) {
    final hex = normalizeColor(raw);
    return hex.isEmpty ? null : Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
  }

  static String toHex(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// The https links of [raw] without repeats, at most [maxWheelLogos].
  static List<String> normalizeLogos(dynamic raw) {
    if (raw is! List) return const [];
    final out = <String>{};
    for (final item in raw) {
      if (item is! String) continue;
      final uri = Uri.tryParse(item.trim());
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) continue;
      out.add(item.trim());
      if (out.length == maxWheelLogos) break;
    }
    return List.unmodifiable(out);
  }
}
