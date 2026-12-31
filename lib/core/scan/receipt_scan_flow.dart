import '../utils/receipt_date_window.dart';
import 'condition_kind.dart';
import 'price_sanity.dart';
import 'receipt_lines.dart';
import 'scan_offer.dart';
import 'second_read.dart';

/// What [ReceiptScanFlow] is doing now, for the page's progress text.
enum ScanFlowStep { prices, readAgain }

class ScanFlowAnswer {
  final AiReceiptAnalysisResult result;

  /// Saved on the receipt as `price_check` and `second_read`; empty when the
  /// step did not run.
  final Map<String, dynamic> priceCheck;
  final Map<String, dynamic> secondRead;
  const ScanFlowAnswer(this.result, this.priceCheck, this.secondRead);
}

/// One receipt from the first reading to the judged result: the reading, the
/// price check with its one re-read (2.0.171, TAG-107), the campaign's item
/// sets, and the one second read before a spend refusal (TAG-205). The rep
/// page and the server run this same code (TAG-273); each gives it its own way
/// to read and to load.
class ReceiptScanFlow {
  const ReceiptScanFlow({
    required this.read,
    required this.priceFlags,
    required this.hydrate,
    required this.offers,
    required this.primary,
    required this.catalogFailed,
    this.onStep,
  });

  /// Reads and judges the photo. [extraPrompt] is a re-read's note; [second]
  /// is the TAG-205 read, which has its own shorter limit.
  final Future<AiReceiptAnalysisResult> Function({String extraPrompt, bool second}) read;

  /// Lines priced far from the catalog, or null when that could not be asked.
  final Future<List<PriceSanityFlag>?> Function(List<ExtractedProductItem>) priceFlags;

  /// Loads the members of set-backed rules for these lines; [offers] answers
  /// with them from then on.
  final Future<void> Function(List<ExtractedProductItem>) hydrate;
  final List<ScanOffer> Function() offers;

  /// The campaign whose chain and dates the receipt must meet.
  final ScanOffer? primary;
  final bool Function() catalogFailed;
  final void Function(ScanFlowStep)? onStep;

  Future<ScanFlowAnswer> run() async {
    final firstWatch = Stopwatch()..start();
    var result = await read();
    firstWatch.stop();

    var askFailed = false;
    Future<List<PriceSanityFlag>> flagsOf(List<ExtractedProductItem> products) async {
      final flags = await priceFlags(products);
      if (flags == null) askFailed = true;
      return flags ?? const [];
    }

    var priceCheck = const <String, dynamic>{};
    final flags = await flagsOf(result.extractedProducts);
    if (flags.isEmpty && askFailed) priceCheck = const {'server_failed': true};
    // TAG-107: when the first read was already slow, a second full read would
    // double the rep's wait; keep the first result.
    if (flags.isNotEmpty && !SecondRead.shouldReadAgain(firstWatch.elapsed)) {
      priceCheck = {
        'flags': [for (final f in flags.take(5)) f.toJson()],
        'reread': false,
        'used': 'skipped_slow',
        'first_scan_ms': firstWatch.elapsedMilliseconds,
      };
    } else if (flags.isNotEmpty) {
      onStep?.call(ScanFlowStep.prices);
      final watch = Stopwatch()..start();
      var used = 'original';
      var after = const <PriceSanityFlag>[];
      var error = '';
      try {
        final again = await read(extraPrompt: PriceSanity.reReadPrompt(flags));
        after = await flagsOf(again.extractedProducts);
        if (PriceSanity.reReadIsBetter(before: flags, after: after, reRead: again)) {
          used = 'reread';
          result = again.copyWith(durationMs: result.durationMs + again.durationMs);
        }
      } catch (e) {
        final m = e.toString();
        error = m.length > 150 ? m.substring(0, 150) : m;
      }
      priceCheck = {
        'flags': [for (final f in flags.take(5)) f.toJson()],
        'reread': true,
        'used': used,
        'flags_after': after.length,
        'ms': watch.elapsedMilliseconds,
        if (error.isNotEmpty) 'error': error,
      };
    }

    await hydrate(result.extractedProducts);

    // TAG-205 (AIR-107): only the amount fails, so read the photo once more
    // before refusing. The second read is used whole or not at all.
    final reason = SecondRead.reasonFor(
      result: result,
      campaigns: offers(),
      otherConditionsMet: chainMet(result, primary) != false &&
          dateMet(result, primary) != false &&
          (result.isValid || onlySpendReasons(result.unfulfilledConditions)),
      catalogFailed: catalogFailed(),
      alreadyReadTwice: flags.isNotEmpty,
      firstRead: firstWatch.elapsed,
    );
    if (reason == null) return ScanFlowAnswer(result, priceCheck, const {});
    onStep?.call(ScanFlowStep.readAgain);
    final (kept, log) = await SecondRead.run(
      reason: reason,
      first: result,
      read: () => read(extraPrompt: SecondRead.prompt, second: true),
      hydrate: hydrate,
      hasPriceFlags: (products) async => (await flagsOf(products)).isNotEmpty,
      campaigns: offers,
    );
    return ScanFlowAnswer(kept, priceCheck, log);
  }

  /// Whether the receipt's chain is one of [offer]'s; null when it cannot be
  /// told.
  static bool? chainMet(AiReceiptAnalysisResult r, ScanOffer? offer) {
    final allowed = (offer?.retailChainName ?? '').trim();
    final got = r.storeChainDetected.trim();
    if (allowed.isEmpty || got.isEmpty) return null;
    String n(String x) => x
        .replaceAll(RegExp(r'[\sـ]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي');
    final g = n(got);
    return allowed
        .split('•')
        .map((c) => n(c))
        .where((c) => c.isNotEmpty)
        .any((c) => g.contains(c) || c.contains(g));
  }

  static bool? dateMet(AiReceiptAnalysisResult r, ScanOffer? offer) =>
      receiptDateWithinCampaign(r.receiptDate, offer?.startDate, offer?.endDate);
}
