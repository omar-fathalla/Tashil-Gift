import 'receipt_lines.dart';

class PriceSanityFlag {
  final String name;
  final double unitPrice;
  final double referencePrice;
  final String matchedBy; // 'barcode' | 'name'
  const PriceSanityFlag(this.name, this.unitPrice, this.referencePrice, this.matchedBy);

  double get ratio => referencePrice > 0 ? unitPrice / referencePrice : 1;

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': unitPrice,
        'ref': double.parse(referencePrice.toStringAsFixed(2)),
        'by': matchedBy,
      };
}

/// The part of the price check that needs no catalog: how names are compared,
/// and the one focused re-read (2.0.171).
abstract final class PriceSanity {
  static String normalize(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[ـ\u064B-\u0652]'), '')
      .replaceAll(RegExp(r'[^\p{L}\s]', unicode: true), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static Set<String> tokens(String s) =>
      normalize(s).split(' ').where((t) => t.length >= 2).toSet();

  /// Extra prompt for the single focused re-read.
  static String reReadPrompt(List<PriceSanityFlag> flags) {
    final lines = flags
        .map((f) => '- "${f.name}": قرأت السعر ${f.unitPrice}، والسعر المعتاد حوالي ${f.referencePrice.toStringAsFixed(1)}')
        .join('\n');
    return 'تنبيه تدقيق أسعار: الأصناف التالية أسعارها المقروءة بعيدة جداً عن السعر المعتاد، '
        'ربما أُخذ السعر من سطر مجاور. أعد قراءة كل صنف منها بدقة: خذ الكمية وسعر الوحدة '
        'والإجمالي من سطر أرقام الصنف نفسه فقط (نفس السطر الأفقي لاسم الصنف، أو السطر اللي تحت الاسم مباشرة '
        'لو البون بيطبع الاسم في سطر لوحده فوق الأرقام، زي جملة ماركت)، وتأكد أن الكمية × سعر الوحدة = إجمالي السطر. '
        'لا تغيّر السعر إلا لو كان المطبوع فعلاً مختلفاً، ولا تخترع أرقاماً:\n$lines';
  }

  /// The re-read is used only if it has target products and fewer suspicious
  /// lines than the original (i.e. it actually corrected something).
  static bool reReadIsBetter({
    required List<PriceSanityFlag> before,
    required List<PriceSanityFlag> after,
    required AiReceiptAnalysisResult reRead,
  }) {
    final hasTarget = reRead.extractedProducts.any((p) => p.isTargetCompany) ||
        reRead.targetCompanyTotal > 0;
    return hasTarget && after.length < before.length;
  }
}
