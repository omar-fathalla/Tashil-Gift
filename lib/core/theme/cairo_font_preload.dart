import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// TAG-133: Cairo weights the first screens draw with (`bold` is `w700`).
const List<FontWeight> kCairoPreloadWeights = <FontWeight>[
  FontWeight.w400,
  FontWeight.w500,
  FontWeight.w600,
  FontWeight.w700,
];

/// How long [awaitCairoFonts] may hold the first frame.
const Duration kCairoPreloadTimeout = Duration(seconds: 3);

/// Starts fetching the Cairo weights now, so they download while Firebase
/// and auth start up. Calling `GoogleFonts.cairo` registers the font load;
/// the returned style itself is not needed.
void startCairoPreload() {
  try {
    for (final weight in kCairoPreloadWeights) {
      GoogleFonts.cairo(fontWeight: weight);
    }
  } catch (e) {
    debugPrint('[Fonts] Cairo preload failed to start: $e');
  }
}

/// Waits for the fonts started by [startCairoPreload] before `runApp`, so
/// the first frame is never drawn with missing Arabic glyphs (tofu). The
/// HTML splash stays up until `flutter-first-frame` (TAG-132). Fail-open: a
/// slow or blocked font host costs at most [timeout], then the app starts.
Future<void> awaitCairoFonts({
  Future<List<void>> Function()? pending,
  Duration timeout = kCairoPreloadTimeout,
}) async {
  try {
    await (pending ?? GoogleFonts.pendingFonts)().timeout(timeout);
  } catch (e) {
    debugPrint('[Fonts] continuing without Cairo preload: $e');
  }
}
