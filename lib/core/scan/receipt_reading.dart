/// What a receipt reading means: the answer's JSON text in, the judged receipt
/// out (TAG-273: moved out of AiReceiptService unchanged, so the server can
/// judge the same answer the same way).
library;

import 'dart:convert';
import 'dart:math' as math;

import '../../features/admin/domain/promotional_rule.dart';
import '../services/catalog_barcode_fill.dart';
import '../services/reading_product_names.dart';
import '../utils/arabic_digits.dart';
import '../utils/branch_names.dart';
import '../utils/canonical_branch_resolver.dart';
import '../utils/receipt_date_text.dart';
import '../utils/receipt_date_window.dart';
import '../utils/store_code_branch_resolver.dart';
import 'product_set_membership.dart';
import 'promotional_rule_matcher.dart';
import 'receipt_branch.dart';
import 'receipt_lines.dart';

/// TAG-157: catalog products a receipt's lines can name, from the server.
class CatalogForLinesResult {
  final List<CatalogProductRef> products;
  final Map<String, String> barcodeMap;
  final CatalogVocabulary vocabulary;
  const CatalogForLinesResult({required this.products, required this.barcodeMap, required this.vocabulary});
}

/// TAG-157: asked once the AI read the lines; null when the server could not
/// answer (the scan then goes on without catalog, as a failed catalog load).
typedef CatalogForLines = Future<CatalogForLinesResult?> Function(List<ExtractedProductItem> lines);

abstract final class ReceiptReading {
  /// Run it inside [PromotionalMatchScope.run].
  static Future<AiReceiptAnalysisResult> judge(
    String modelText, {
    required int imageCount,
    required Stopwatch stopwatch,
    required int aiDurationMs,
    required String pipelineTier,
    required String targetCompany,
    required double minimumSpend,
    List<String> requiredProducts = const [],
    Map<String, String> catalogBarcodeMap = const {},
    List<CatalogProductRef> catalogProducts = const [],
    CatalogForLines? catalogForLines,
    String retailChainName = '',
    List<String> allowedBranches = const [],
    bool isAllBranches = true,
    List<ReceiptBranch> registeredBranches = const [],
    List<String> campaignBranchIds = const [],
    List<String> campaignBranchNames = const [],
    DateTime? startDate,
    DateTime? endDate,
    bool allowMultipleChances = false,
    String multiplierBasis = 'both',
    int maxChancesPerReceipt = 0,
    List<PromotionalRuleItem> promotionalRules = const [],
    String spendLadderMode = 'exclusive',
    bool allowComplementaryReceipts = false,
  }) async {
        final resolvedRequiredProducts = ReadingProductNames.of(requiredProducts, promotionalRules).all;
        final dartStopwatch = Stopwatch()..start();
        final Map<String, dynamic> jsonMap = _cleanAndParseJson(modelText);
        var result = AiReceiptAnalysisResult.fromJson(
          jsonMap,
          durationMs: stopwatch.elapsedMilliseconds,
          targetCompany: targetCompany,
          targetBrands: resolvedRequiredProducts,
        );

        // 🛑 Strict Dart Anti-Fraud Gatekeeper
        if (result.isHandwritten ||
            !result.isThermalPosReceipt ||
            result.isTampered ||
            result.isScreenCapture) {
          final List<String> reasons = List<String>.from(
            result.unfulfilledConditions,
          );
          String fraudMsg = '';
          if (result.isHandwritten) {
            fraudMsg =
                'عذراً، تم رفض الفاتورة لأنها محررة بخط اليد. العرض يشترط حصراً بون كاشير مطبوع إلكترونياً من ماكينة السوبرماركت.';
            if (!reasons.contains(
              'فاتورة محررة يدوياً وغير مطبوعة إلكترونياً من الكاشير',
            )) {
              reasons.insert(
                0,
                'فاتورة محررة يدوياً وغير مطبوعة إلكترونياً من الكاشير',
              );
            }
          } else if (result.isTampered) {
            fraudMsg =
                'عذراً، تم رفض الفاتورة لوجود اشتباه في تلاعب أو شطب وتعديل يدوي في الأرقام والأسعار.';
            if (!reasons.contains('اشتباه في تلاعب أو تعديل يدوي للأرقام')) {
              reasons.insert(0, 'اشتباه في تلاعب أو تعديل يدوي للأرقام');
            }
          } else if (result.isScreenCapture) {
            fraudMsg =
                'عذراً، تم رفض الصورة لأنها ملتقطة من شاشة إلكترونية. يرجى تصوير أصل الفاتورة الورقية المطبوعة مباشرة.';
            if (!reasons.contains('صورة ملتقطة من شاشة إلكترونية')) {
              reasons.insert(0, 'صورة ملتقطة من شاشة إلكترونية');
            }
          } else if (!result.isThermalPosReceipt) {
            fraudMsg =
                'عذراً، المستند المرفق ليس بون كاشير إلكتروني مطبوع معتمد.';
            if (!reasons.contains(
              'المستند المرفق ليس بون كاشير إلكتروني معتمد',
            )) {
              reasons.insert(0, 'المستند المرفق ليس بون كاشير إلكتروني معتمد');
            }
          }

          result = result.copyWith(
            isValid: false,
            chancesEarned: 0,
            message: fraudMsg.isNotEmpty ? fraudMsg : result.message,
            unfulfilledConditions: reasons,
          );
        }

        // 🛑 Strict Dart Anti-Fraud & Single-Receipt Integrity Gatekeeper (AIR-61)
        if (!allowComplementaryReceipts) {
          final rawReceiptNum = result.receiptNumber.trim();
          final hasMultiReceiptDelimiter = rawReceiptNum.contains('+') ||
              rawReceiptNum.contains(' + ') ||
              rawReceiptNum.contains(' و ') ||
              rawReceiptNum.contains(' AND ') ||
              rawReceiptNum.contains(' and ');

          final hasMultiReceiptInMessage = result.message.contains('بونين') ||
              result.message.contains('بونات مدمجة') ||
              result.message.contains('فاتورتين') ||
              result.message.contains('بون تكميلي') ||
              result.message.contains('تكملة الفاتورة');

          final hasMultiReceiptViolation = result.unfulfilledConditions.any(
            (c) => c.contains('دمج بونات') || c.contains('بونات شراء منفصلة') || c.contains('فاتورة واحدة مستقلة'),
          );

          if (hasMultiReceiptDelimiter || (hasMultiReceiptInMessage && result.isValid) || hasMultiReceiptViolation) {
            final List<String> reasons = List<String>.from(result.unfulfilledConditions);
            const violationReason = 'مخالفة معايير الأهلية: تم رصد محاولة دمج بونات شراء منفصلة ذات أرقام أو توقيتات مختلفة في معاملة واحدة. يشترط النظام استيفاء شروط العرض في فاتورة شراء واحدة مستقلة.';
            if (!reasons.contains(violationReason)) {
              reasons.insert(0, violationReason);
            }

            result = result.copyWith(
              isValid: false,
              chancesEarned: 0,
              message: 'عذراً، تم رفض العملية: غير مسموح بدمج أو تجميع أكثر من بون شراء منفصل لاستيفاء قيمة العرض. يشترط النظام استيفاء شروط العرض في فاتورة شراء واحدة مستقلة.',
              unfulfilledConditions: reasons,
            );
          }
        }

        // TAG-179: the message was written for an accepted receipt, so it is
        // wrong if the final amount turns out to be short.
        var acceptedText = result.isValid;

        // Cross-seam line deduplication for genuine multi-part long receipts (AIR-39 & AIR-61)
        // When allowComplementaryReceipts is enabled, separate receipts legitimately contain repeated purchases
        // of the same product (e.g. buying another CDM chocolate to complete the required spend).
        if (!allowComplementaryReceipts && imageCount > 1 && result.extractedProducts.isNotEmpty) {
          result = result.copyWith(
            extractedProducts: deduplicateCrossSeamProducts(result.extractedProducts),
          );
        }

        // TAG-157: the catalog products these lines can name come from the
        // server (the phone no longer reads the whole catalog), with the
        // whole catalog's vocabulary. Everything below runs on them as it did
        // on the whole catalog.
        CatalogVocabulary? serverVocabulary;
        if (catalogForLines != null &&
            catalogProducts.isEmpty &&
            catalogBarcodeMap.isEmpty &&
            result.extractedProducts.isNotEmpty) {
          final fromServer = await catalogForLines(result.extractedProducts);
          if (fromServer != null) {
            catalogProducts = fromServer.products;
            catalogBarcodeMap = fromServer.barcodeMap;
            serverVocabulary = fromServer.vocabulary;
          }
        }

        // AIR-71: Generic Multipack Brand Isolation Guard
        // If target company is Cadbury / Mondelez, generic multipacks (like "مالتي باك شوكولات")
        // without an explicit brand token must be disqualified (isTargetCompany = false).
        final isMondelezTenant = isMondelezTargetCompany(targetCompany);
        final Set<String> catalogBarcodeSet = catalogBarcodeMap.values
            .map((b) => b.trim())
            .where((b) => b.isNotEmpty)
            .toSet();

        if (isMondelezTenant && result.extractedProducts.isNotEmpty) {
          const mondelezTokens = [
            'كادبوري', 'كدبوري', 'cadbury',
            'ديري ميلك', 'ديرى ميلك', 'dairy milk',
            'مورو', 'moro',
            'بابلي', 'بابلى', 'bubbly',
            'اوريو', 'أوريو', 'oreo',
            'بوريو',
            'ماندولين', 'مندولين', 'mandolin',
            'فليك', 'flake',
            'سي دي ام', 'سى دى ام', 'cdm',
            'توك', 'tuc',
            'ترايدنت', 'trident',
            'كلورتس', 'clorets',
            'هولز', 'halls',
            'تانج', 'tang',
          ];

          final sanitizedProducts = result.extractedProducts.map((p) {
            final nameLower = p.name.toLowerCase();
            final isGenericMultipack = (nameLower.contains('مالتي باك') || nameLower.contains('مالتى باك')) &&
                (nameLower.contains('شوكول') || nameLower.contains('شكول') || nameLower.contains('choc'));

            if (isGenericMultipack && p.isTargetCompany &&
                !catalogBarcodeSet.contains(p.barcode.trim())) {
              final hasExplicitBrand = mondelezTokens.any((token) => nameLower.contains(token));
              if (!hasExplicitBrand) {
                return p.copyWith(isTargetCompany: false);
              }
            }
            return p;
          }).toList();

          result = result.copyWith(extractedProducts: sanitizedProducts);
        }

        // AIR-79: ADCO Tenant Guard - Strictly exclude Clorox items (Clorox is not ADCO; ADCO brand is Clorel)
        final isAdcoTenant = targetCompany.contains('ادكو') ||
            targetCompany.contains('إدكو') ||
            targetCompany.toLowerCase().contains('adco');

        if (isAdcoTenant && result.extractedProducts.isNotEmpty) {
          final sanitizedProducts = result.extractedProducts.map((p) {
            final nameLower = p.name.toLowerCase();
            final isClorox = nameLower.contains('كلوركس') || nameLower.contains('clorox');

            if (isClorox && p.isTargetCompany) {
              return p.copyWith(isTargetCompany: false);
            }
            return p;
          }).toList();

          result = result.copyWith(extractedProducts: sanitizedProducts);
        }

        // AIR-80: Shoman & Al-Dorra Umbrella Brand Governance and Competitor Sauce Isolation Guard
        final isShomanTenant = targetCompany.contains('شومان') ||
            targetCompany.toLowerCase().contains('shoman') ||
            targetCompany.toLowerCase().contains('shouman');
        final isDorraTenant = targetCompany.contains('الدرة') ||
            targetCompany.contains('الدره') ||
            targetCompany.contains('درة') ||
            targetCompany.contains('دره') ||
            targetCompany.toLowerCase().contains('dorra') ||
            targetCompany.toLowerCase().contains('durra');

        if ((isShomanTenant || isDorraTenant) && result.extractedProducts.isNotEmpty) {
          final sanitizedProducts = result.extractedProducts.map((p) {
            final nameLower = p.name.toLowerCase();
            final hasDorra = RegExp(
              r'(^|\s)(الدرة|الدره|درة|دره|د\s*ر\s*[هة]|dorra|durra)(\s|$)',
              caseSensitive: false,
            ).hasMatch(nameLower);
            final hasSeyidoglu = nameLower.contains('سيد اوغلو') ||
                nameLower.contains('سيد أوغلو') ||
                nameLower.contains('اوغلو') ||
                nameLower.contains('seyidoglu');
            final hasShoman = nameLower.contains('شومان') ||
                nameLower.contains('shoman') ||
                nameLower.contains('shouman');
            final hasAuthorizedBrand = hasShoman || hasDorra || hasSeyidoglu;

            final hasOtherCompetitor = nameLower.contains('هاينز') ||
                nameLower.contains('heinz') ||
                nameLower.contains('قودي') ||
                nameLower.contains('goody') ||
                nameLower.contains('هارفست') ||
                nameLower.contains('harvest') ||
                nameLower.contains('فاين فودز') ||
                nameLower.contains('كنور') ||
                nameLower.contains('امريكانا') ||
                nameLower.contains('أمريكانا');

            final isAgriculturalCornOrSpice = nameLower.contains('شوشة') ||
                nameLower.contains('شوشه') ||
                nameLower.contains('فشار') ||
                nameLower.contains('حبوب') ||
                nameLower.contains('عطارة') ||
                nameLower.contains('عطاره') ||
                nameLower.contains('بهارات') ||
                nameLower.contains('بذور') ||
                nameLower.contains('فلفل ص') ||
                nameLower.contains('باودر') ||
                nameLower.contains('كمون') ||
                nameLower.contains('فانيليا') ||
                nameLower.contains('دريم') ||
                nameLower.contains('شوكولاتة') ||
                nameLower.contains('شوكولاته') ||
                nameLower.contains('كاكاو') ||
                (nameLower.contains('ذرة') &&
                    !nameLower.contains('صلصة') &&
                    !nameLower.contains('كاتشب') &&
                    !nameLower.contains('صوص') &&
                    !nameLower.contains('مربى') &&
                    !nameLower.contains('معجون') &&
                    !nameLower.contains('خل') &&
                    !nameLower.contains('مايونيز') &&
                    !nameLower.contains('طحينة') &&
                    !nameLower.contains('حلاوة'));

            final isIndependentGrainOrRice = nameLower.contains('فراعنة') ||
                nameLower.contains('الفراعنة') ||
                nameLower.contains('الساعة') ||
                nameLower.contains('الساعه') ||
                nameLower.contains('ريحانة') ||
                nameLower.contains('ريحانه') ||
                nameLower.contains('ارز') ||
                nameLower.contains('أرز');

            if (hasOtherCompetitor || isAgriculturalCornOrSpice || isIndependentGrainOrRice) {
              return p.copyWith(isTargetCompany: false);
            }
            if (hasAuthorizedBrand) {
              return p.copyWith(isTargetCompany: true);
            }
            return p;
          }).toList();

          result = result.copyWith(extractedProducts: sanitizedProducts);
          if (!result.extractedProducts.any((p) => p.isTargetCompany)) {
            result = result.copyWith(
              targetCompanyTotal: 0.0,
              matchedRuleId: '',
              matchedRuleIds: const [],
              matchedRuleTitle: '',
              matchedRewardValue: '',
              matchedRewardAmount: 0.0,
            );
          }
        }

        // TAG-126 (AIR-91): a line read with no barcode gets its catalog
        // barcode before the rules judge it (strict TAG-102 matching).
        final List<CatalogProductRef> fillCatalog = catalogProducts.isNotEmpty
            ? catalogProducts
            : [
                for (final e in catalogBarcodeMap.entries)
                  CatalogProductRef(name: e.key, barcode: e.value),
              ];
        // TAG-153 (AIR-94): the catalog's own words, built once for all lines.
        late final fillVocabulary = serverVocabulary ??
            CatalogVocabulary.of([
              for (final c in fillCatalog)
                if (c.barcode.trim().isNotEmpty) c.name,
            ]);
        if (promotionalRules.isNotEmpty && result.extractedProducts.isNotEmpty) {
          final catalog = fillCatalog;
          final filled = await PromotionalRuleMatcher.fillMissingBarcodes(
            products: result.extractedProducts,
            catalog: catalog,
            rules: promotionalRules,
            vocabulary: serverVocabulary,
          );
          if (!identical(filled, result.extractedProducts)) {
            result = result.copyWith(extractedProducts: filled);
          }
        }

        // TAG-101: set-backed rules (products in events/{id}/products) get the
        // members these lines hit, as the claim does on the server.
        if (ProductSetRules.needsMembers(promotionalRules) && result.extractedProducts.isNotEmpty) {
          promotionalRules = await ProductSetRules.hydrate(promotionalRules, result.extractedProducts);
        }

        if (spendLadderMode == 'consuming') {
          final hasSpendRules = promotionalRules.any(PromotionalRuleMatcher.isConsumingSpendRule);
          if (!hasSpendRules) {
            result = result.copyWith(
              extractedProducts: [
                for (final product in result.extractedProducts)
                  if (product.isTargetCompany) product.copyWith(isTargetCompany: false) else product,
              ],
              targetCompanyTotal: 0,
              chancesEarned: 0,
              isValid: false,
              unfulfilledConditions: [
                ...result.unfulfilledConditions,
                PromotionalRuleMatcher.missingSpendRulesMessage,
              ],
            );
          } else {
            final cleared = PromotionalRuleMatcher.clearUnprovenCompanyFlags(
              products: result.extractedProducts,
              rules: promotionalRules,
            );
            final totals = PromotionalRuleMatcher.spendTotals(
              products: cleared,
              rules: promotionalRules,
              spendLadderMode: spendLadderMode,
            );
            result = result.copyWith(
              extractedProducts: cleared,
              targetCompanyTotal: totals.eligibleNet,
            );
          }
        }

        // Auto-heal targetCompanyTotal if sum of extracted target products exceeds it (AIR-58).
        // A consuming ladder already stored the net of explicit members. This gross
        // sum stays on the exclusive path.
        // TAG-177 (AIR-99): a total read higher than its own lines is lowered too.
        if (spendLadderMode != 'consuming') {
          result = result.copyWith(
            targetCompanyTotal: companyTotalFromLines(
              products: result.extractedProducts,
              readTotal: result.targetCompanyTotal,
              alwaysFromLines: isMondelezTenant || isAdcoTenant || isShomanTenant || isDorraTenant,
            ),
          );
        }

        // Calculate / enforce chances & rewards earned based on quantity and spend multipliers (AIR-83)
        int calculatedChances = result.chancesEarned;
        // Exclusive ladders keep the remainder tier even when Smart Multipliers
        // is off, so the final chance clamp must not fold that award back to 1.
        final bool exclusiveLadder = normalizeSpendLadderMode(spendLadderMode) != 'consuming' &&
            PromotionalRuleMatcher.hasExclusiveSpendLadder(promotionalRules);
        if (result.isValid) {
          // Pre-resolve deterministic rule matches from Dart engine (AIR-83)
          final dartMatchedRules = promotionalRules.isNotEmpty
              ? PromotionalRuleMatcher.matchAllWithMultipliers(
                  result: result,
                  promotionalRules: promotionalRules,
                  allowCampaignMultipliers: allowMultipleChances,
                  maxUnitsPerReceipt: maxChancesPerReceipt,
                  spendLadderMode: spendLadderMode,
                )
              : <MatchedPromotionalRuleResult>[];

          final hasSpendRuleMatch = dartMatchedRules.any((r) => r.rule.isSpendBased);
          final hasAnyRuleMatch = dartMatchedRules.isNotEmpty;

          if (hasSpendRuleMatch) {
            // Spend-rule quantity isolation (AIR-83): When a rule is spend-based
            // (e.g. 150 EGP with Halawa prerequisite), chances MUST strictly depend on spend.
            // Piece counts (quantity) in the basket must NEVER inflate chances!
            final ruleTotalChances = dartMatchedRules.fold<int>(0, (sum, r) => sum + PromotionalRuleMatcher.matchedRuleUnits(r));
            calculatedChances = ruleTotalChances > 0 ? ruleTotalChances : 1;
            // A cap of 1 is the old "multipliers off" clamp and must not drop
            // the remainder tier. A cap the campaign set above 1 still binds.
            final bool keepRemainder = exclusiveLadder && maxChancesPerReceipt <= 1;
            if (!keepRemainder && maxChancesPerReceipt > 0 && calculatedChances > maxChancesPerReceipt) {
              calculatedChances = maxChancesPerReceipt;
            }
          } else if (hasAnyRuleMatch) {
            // Pure quantity-based rules (e.g. buy 2 get 1)
            final ruleTotalChances = dartMatchedRules.fold<int>(0, (sum, r) => sum + PromotionalRuleMatcher.matchedRuleUnits(r));
            calculatedChances = ruleTotalChances > 0 ? ruleTotalChances : 1;
            if (maxChancesPerReceipt > 0 && calculatedChances > maxChancesPerReceipt) {
              calculatedChances = maxChancesPerReceipt;
            }
          } else if (promotionalRules.isNotEmpty) {
            // Campaign has promotional rules, but none matched -> zero fallback prize (Rule 10)
            calculatedChances = 0;
          } else {
            // Campaign without promotional rules: evaluate based on general campaign spend & quantity settings
            int spendChances = 1;
            if (minimumSpend > 0 && result.targetCompanyTotal >= minimumSpend) {
              if (allowMultipleChances &&
                  (multiplierBasis == 'spend' || multiplierBasis == 'both')) {
                final computed = (result.targetCompanyTotal / minimumSpend).floor();
                spendChances = computed > 0 ? computed : 1;
                if (maxChancesPerReceipt > 0 && spendChances > maxChancesPerReceipt) {
                  spendChances = maxChancesPerReceipt;
                }
              }
            }

            int quantityMultiplier = 1;
            if (allowMultipleChances &&
                (multiplierBasis == 'quantity' || multiplierBasis == 'both')) {
              final targetItems = result.extractedProducts
                  .where((p) => p.isTargetCompany)
                  .toList();
              final totalTargetQty = targetItems.fold<int>(
                0,
                (sum, p) => sum + PromotionalRuleMatcher.getEffectiveProductQuantity(p),
              );
              if (totalTargetQty > 1) {
                quantityMultiplier = totalTargetQty;
                if (maxChancesPerReceipt > 0 &&
                    quantityMultiplier > maxChancesPerReceipt) {
                  quantityMultiplier = maxChancesPerReceipt;
                }
              }
            }

            if (multiplierBasis == 'quantity') {
              calculatedChances = quantityMultiplier;
            } else if (multiplierBasis == 'spend') {
              calculatedChances = spendChances;
            } else {
              calculatedChances = math.max(quantityMultiplier, spendChances);
            }

            if (calculatedChances <= 0) {
              calculatedChances = result.chancesEarned > 0
                  ? result.chancesEarned
                  : 1;
            }
            if (maxChancesPerReceipt > 0 &&
                calculatedChances > maxChancesPerReceipt) {
              calculatedChances = maxChancesPerReceipt;
            }
          }
        } else {
          calculatedChances = 0;
        }
        // Smart Multipliers OFF => at most 1 chance, except an exclusive ladder,
        // which keeps its top tier plus one remainder tier. ON => the cap.
        calculatedChances = settleCampaignChances(
          calculatedChances,
          allowMultipleChances: allowMultipleChances,
          maxChancesPerReceipt: maxChancesPerReceipt,
          exclusiveLadder: exclusiveLadder,
        );
        result = result.copyWith(chancesEarned: calculatedChances);

        // Enrich extractedProducts with matched barcodes and canonical names from catalog bidirectionally
        if (catalogBarcodeMap.isNotEmpty &&
            result.extractedProducts.isNotEmpty) {
          final enrichedProducts = result.extractedProducts.map((item) {
            final itemBarcode = item.barcode.trim();

            // 1. If barcode is present from receipt OCR, resolve canonical catalog name
            if (itemBarcode.isNotEmpty) {
              final canonicalName = PromotionalRuleMatcher.catalogNameOfBarcode(itemBarcode, catalogBarcodeMap);
              if (canonicalName == null) return item;
              return item.copyWith(
                name: PromotionalRuleMatcher.catalogEnrichedName(item.name, canonicalName),
                isTargetCompany: true,
              );
            }

            // TAG-126: a line with no barcode was already filled (or left
            // empty on purpose) by fillMissingBarcodes before the rules ran.
            // The old name->barcode `contains` fill is gone; a line whose name
            // safely names a catalog product keeps the company flag it used
            // to get, without a barcode.
            if (!item.isTargetCompany &&
                CatalogBarcodeFill.candidates(item.name, fillCatalog, vocabulary: fillVocabulary).isNotEmpty) {
              return item.copyWith(isTargetCompany: true);
            }
            return item;
          }).toList();
          result = result.copyWith(extractedProducts: enrichedProducts);
          // Catalog enrichment can flag registered-barcode lines as company
          // products after the AIR-58 auto-heal ran; raise the total again so
          // those lines count (only raises).
          final double enrichedTargetSum = result.extractedProducts
              .where((p) => p.isTargetCompany)
              .fold<double>(0.0, (sum, p) => sum + (p.price * p.quantity));
          if (enrichedTargetSum > result.targetCompanyTotal) {
            result = result.copyWith(targetCompanyTotal: enrichedTargetSum);
          }
        }

        // 2.0.153: branch from the store code printed in the receipt number.
        // Overrides the AI branch (e.g. footer ads "تم افتتاح فرع ..."); no
        // match keeps the AI's branch.
        //
        // TAG-225: a number with no store code («116») leaves the one printed
        // on its own line («Store:245») to name the branch, before the branch
        // name: «كفر الدوار» is also the start of «كفر الدوار مول».
        final storeLine =
            StoreCodeBranchResolver.defaultStoreCode(result.receiptNumber).isEmpty ? result.storeId : '';
        String? campaignBranchByCode() => campaignBranchIds.isEmpty
            ? null
            : StoreCodeBranchResolver.campaignBranchName(
                    result.receiptNumber, campaignBranchIds, campaignBranchNames) ??
                StoreCodeBranchResolver.campaignBranchNameOfStoreId(
                    storeLine, campaignBranchIds, campaignBranchNames);
        ReceiptBranch? storeCodeBranch;
        if (registeredBranches.isNotEmpty) {
          final byCode = storeCodeBranch = StoreCodeBranchResolver.resolve(
                result.receiptNumber,
                registeredBranches,
              ) ??
              StoreCodeBranchResolver.resolveStoreId(storeLine, registeredBranches);
          if (byCode != null && byCode.branchName.trim().isNotEmpty) {
            final prev = result.branchDetected;
            result = result.copyWith(
              branchDetected: byCode.branchName,
              message: prev.trim().isNotEmpty && prev != byCode.branchName
                  ? result.message.replaceAll(prev, byCode.branchName)
                  : result.message,
            );
          }
        }

        // Deterministic POS & Store Code Reconciler in Dart
        if (registeredBranches.isNotEmpty) {
          final combinedReceiptText =
              '${result.receiptNumber} ${result.branchDetected} ${result.message} ${result.storeChainDetected}'
                  .toEnglishDigits();

          ReceiptBranch? matchedBranchByCode = storeCodeBranch;

          for (final branch in registeredBranches) {
            if (matchedBranchByCode != null) break;
            final storeId = (branch.receiptSignature?.storeId ?? '')
                .trim()
                .toEnglishDigits();
            final branchCode = branch.branchCode.trim().toEnglishDigits();

            bool matches = false;

            if (storeId.isNotEmpty && storeId != '0') {
              final storeRegex = RegExp(
                r'(?:Store|المتجر|فرع|POS|Pos|pos)[\s:]*' +
                    RegExp.escape(storeId) +
                    r'\b|' +
                    r'[\/\-_]' +
                    RegExp.escape(storeId) +
                    r'[\/\-_]',
                caseSensitive: false,
              );
              if (storeRegex.hasMatch(combinedReceiptText) ||
                  combinedReceiptText.contains('/$storeId/')) {
                matches = true;
              }
            }

            if (!matches &&
                branchCode.isNotEmpty &&
                branchCode != '0' &&
                branchCode != 'DEF') {
              final codeRegex = RegExp(
                r'(?:Store|كود|فرع|POS|Pos|pos)[\s:]*' +
                    RegExp.escape(branchCode) +
                    r'\b|' +
                    r'[\/\-_]' +
                    RegExp.escape(branchCode) +
                    r'[\/\-_]',
                caseSensitive: false,
              );
              if (codeRegex.hasMatch(combinedReceiptText) ||
                  combinedReceiptText.contains('/$branchCode/')) {
                matches = true;
              }
            }

            if (matches) {
              matchedBranchByCode = branch;
              break;
            }
          }

          if (matchedBranchByCode != null) {
            // Exact or longest campaign name. A shorter sibling that merely
            // shares a token (طنطا inside طنطا اوت ليت) is not a match.
            final String? matchedCanonicalAllowedBranch =
                CanonicalBranchResolver.pickCampaignName(
              matchedBranchByCode.branchName,
              allowedBranches,
            );

            final isAllowed =
                isAllBranches ||
                allowedBranches.isEmpty ||
                matchedCanonicalAllowedBranch != null;

            final fixedBranchName =
                matchedCanonicalAllowedBranch ?? matchedBranchByCode.branchName;
            final prevBranchName = result.branchDetected;

            if (isAllowed) {
              final wasBranchFailure = !result.isBranchMatched;
              if (wasBranchFailure && result.message.contains('فرع')) {
                acceptedText = true;
              }

              result = result.copyWith(
                isBranchMatched: true,
                branchDetected: fixedBranchName,
                storeChainDetected:
                    matchedBranchByCode.retailChainName.isNotEmpty
                    ? matchedBranchByCode.retailChainName
                    : result.storeChainDetected,
                isValid: wasBranchFailure
                    ? (result.targetCompanyTotal >=
                              (minimumSpend > 0 ? minimumSpend : 0) &&
                          (promotionalRules.isEmpty ||
                              result.extractedProducts.isNotEmpty ||
                              result.matchedRuleId.isNotEmpty))
                    : result.isValid,
                message: wasBranchFailure
                    ? (result.message.contains('فرع')
                          ? 'تم التحقق من الفاتورة ومطابقة الفرع بنجاح بناءً على كود المتجر المعتمد ($fixedBranchName).'
                          : result.message)
                    : (prevBranchName.isNotEmpty
                          ? result.message.replaceAll(
                              prevBranchName,
                              fixedBranchName,
                            )
                          : result.message),
              );
            } else {
              // The branch doc is not one of this campaign's names. The receipt
              // number is checked next and rejects only when that is not a
              // unique campaign branch either.
              result = result.copyWith(
                isBranchMatched: false,
                branchDetected: fixedBranchName,
                storeChainDetected:
                    matchedBranchByCode.retailChainName.isNotEmpty
                    ? matchedBranchByCode.retailChainName
                    : result.storeChainDetected,
              );
            }
          }
        }

        // A unique store code wins over the detected name. Name picking is
        // exact, then one longest contained name, never the first short sibling.
        if (allowedBranches.isNotEmpty) {
          final detectedRaw = result.branchDetected.trim();
          final detectedClean = BranchNames.normalizeBranchToken(detectedRaw);
          final picked = CanonicalBranchResolver.pickCampaignName(detectedRaw, allowedBranches);
          final codeName = campaignBranchByCode();
          if (codeName != null) {
            result = result.copyWith(
              isBranchMatched: true,
              branchDetected: codeName,
              unfulfilledConditions: result.unfulfilledConditions
                  .where((c) => !c.contains('فرع') && !c.contains('الفروع'))
                  .toList(),
            );
          } else if (picked != null) {
            result = result.copyWith(
              isBranchMatched: true,
              branchDetected: picked,
            );
          } else if (!isAllBranches && detectedClean.isNotEmpty) {
            result = result.copyWith(
              isBranchMatched: false,
              isValid: false,
            );
          }
        }

        // Sanitize any nested or outer wrapper parentheses on branchDetected (e.g. ((المنصورة (المنصورة))) -> المنصورة (المنصورة))
        if (result.branchDetected.contains('(') || result.branchDetected.contains(')')) {
          var bNorm = result.branchDetected.trim();
          while (bNorm.startsWith('(') && bNorm.endsWith(')') && '('.allMatches(bNorm).length > 1) {
            bNorm = bNorm.substring(1, bNorm.length - 1).trim();
          }
          while (bNorm.startsWith('(') && '('.allMatches(bNorm).length > ')'.allMatches(bNorm).length) {
            bNorm = bNorm.substring(1).trim();
          }
          while (bNorm.endsWith(')') && ')'.allMatches(bNorm).length > '('.allMatches(bNorm).length) {
            bNorm = bNorm.substring(0, bNorm.length - 1).trim();
          }
          result = result.copyWith(branchDetected: bNorm);
        }

        // Store code again after parenthesis cleanup, still ahead of any name.
        if (campaignBranchIds.isNotEmpty) {
          final codeName = campaignBranchByCode();
          if (codeName != null && result.branchDetected != codeName) {
            result = result.copyWith(
              isBranchMatched: true,
              branchDetected: codeName,
              unfulfilledConditions: result.unfulfilledConditions
                  .where((c) => !c.contains('فرع') && !c.contains('الفروع'))
                  .toList(),
            );
          }
        }

        // Multi-chain matching reconciliation
        final allowedChains = retailChainName
            .split(RegExp(r'[\•\,\،\/\-\|\+]'))
            .map((s) => s.trim().toLowerCase())
            .where((s) => s.isNotEmpty)
            .toList();
        final detChainNorm = result.storeChainDetected.trim().toLowerCase();
        final isChainMatched = allowedChains.isEmpty || allowedChains.any((ac) {
          return detChainNorm.contains(ac) ||
              ac.contains(detChainNorm) ||
              (detChainNorm.contains('جملة') && ac.contains('جملة')) ||
              (detChainNorm.contains('فتح') && ac.contains('فتح')) ||
              (detChainNorm.contains('كارفور') && ac.contains('كارفور')) ||
              (detChainNorm.contains('سبينس') && ac.contains('سبينس')) ||
              (detChainNorm.contains('خير') && ac.contains('خير')) ||
              (detChainNorm.contains('بيت') && ac.contains('بيت'));
        });

        // If the branch and chain are matched, strip any spurious chain/branch rejection errors from AI unfulfilledConditions
        if (result.isBranchMatched && isChainMatched) {
          final cleanedUnfulfilled = result.unfulfilledConditions.where((c) {
            final lower = c.toLowerCase();
            final isSpuriousChainError = lower.contains('سلسلة غير مشمولة') ||
                lower.contains('سلسله غير مشموله') ||
                lower.contains('غير مشمولة بالعرض') ||
                lower.contains('غير مشموله بالعرض') ||
                (lower.contains('فرع غير مشمول') && !lower.contains('أقل من')) ||
                lower.contains('فرع غير معتمد');
            return !isSpuriousChainError;
          }).toList();
          // The refusal was only about the branch, and the branch is right.
          if (cleanedUnfulfilled.isEmpty && result.unfulfilledConditions.isNotEmpty) {
            acceptedText = true;
          }

          final isStillFailed = cleanedUnfulfilled.isNotEmpty ||
              (minimumSpend > 0 && result.targetCompanyTotal < minimumSpend);

          result = result.copyWith(
            unfulfilledConditions: cleanedUnfulfilled,
            isValid: !isStillFailed,
            message: !isStillFailed && (result.message.contains('فرع غير مشمول') || result.message.contains('سلسلة غير مشمولة'))
                ? 'تم التحقق من الفاتورة ومطابقة الفرع بنجاح.'
                : result.message,
          );
        }

        // TAG-101: reload the set-backed members for the final lines (the
        // barcodes were filled before the first match, TAG-126).
        if (ProductSetRules.needsMembers(promotionalRules) && result.extractedProducts.isNotEmpty) {
          promotionalRules = await ProductSetRules.hydrate(promotionalRules, result.extractedProducts);
        }

        // Promotional rules deterministic reconciliation in Dart
        if (promotionalRules.isNotEmpty && result.extractedProducts.isNotEmpty) {
          // Spend comes from the item totals, not capped by the AI's own
          // targetCompanyTotal (AIR-37 cap), so an AI under-count can't hide a
          // qualifying tier. The total below is only ever raised.
          final dartMatches = PromotionalRuleMatcher.matchAllWithMultipliers(
            result: result,
            promotionalRules: promotionalRules,
            allowCampaignMultipliers: allowMultipleChances,
            capSpendToAiTotal: false,
            spendLadderMode: spendLadderMode,
          );
          if (dartMatches.isNotEmpty) {
            // Trust the deterministic matcher over the AI's own total: when a
            // spend rule matched, its qualifying pool spend (barcode/scope
            // filtered, after discounts) is the company total. Only raises it;
            // scope, competitor filtering and exclusive tiers are unchanged.
            final matcherSpend = qualifyingSpendFromMatches(dartMatches);
            if (matcherSpend > result.targetCompanyTotal) {
              result = result.copyWith(targetCompanyTotal: matcherSpend);
            }
            final double promoMinSpendThreshold = promotionalRules
                .where((r) => r.isSpendBased)
                .map((r) => r.effectiveMinSpend)
                .fold<double>(minimumSpend, (min, s) => s > 0 && (min <= 0 || s < min) ? s : min);

            final cleanedUnfulfilled = reasonsAfterRuleMatch(
              result.unfulfilledConditions,
              reachedMinimum: promoMinSpendThreshold <= 0 || result.targetCompanyTotal >= promoMinSpendThreshold,
            );

            final isStillFailed = cleanedUnfulfilled.isNotEmpty ||
                (promoMinSpendThreshold > 0 && result.targetCompanyTotal < promoMinSpendThreshold) ||
                !result.isBranchMatched;

            final firstMatch = dartMatches.first;
            result = result.copyWith(
              isValid: !isStillFailed,
              unfulfilledConditions: cleanedUnfulfilled,
              matchedRuleId: firstMatch.rule.id,
              matchedRuleTitle: firstMatch.rule.ruleTitle,
              matchedRewardValue: dartMatches.map((m) => m.formattedPrizeSummary).join(' + '),
              matchedRewardAmount: dartMatches.fold<double>(0.0, (sum, m) => sum + m.totalRewardAmount),
              matchedRewardType: firstMatch.rule.rewardType,
              message: !isStillFailed
                  ? 'تم التحقق من الفاتورة ومطابقة العرض الترويجي بنجاح (${firstMatch.rule.ruleTitle}).'
                  : result.message,
            );
          }
        }

        dartStopwatch.stop();
        int dartDurationMs = dartStopwatch.elapsedMilliseconds;

        // 2.0.150+211: the automatic second forensic check (AIR-72, risk >= 40
        // / isTampered -> deep model) was removed on Mohamed's request; the
        // first check's result is final. Admin forced deep re-scan
        // (forceDeepAudit) is unchanged.

        stopwatch.stop();
        final int finalDurationMs = stopwatch.elapsedMilliseconds;
        final double finalDurationSeconds = finalDurationMs / 1000.0;

        // Branch matching fallback validation
        if (retailChainName.trim().isNotEmpty &&
            !isAllBranches &&
            allowedBranches.isNotEmpty) {
          if (!result.isBranchMatched) {
            final detected = result.branchDetected.trim().isNotEmpty
                ? result.branchDetected
                : "فرع غير معتمد";
            return result.copyWith(
              isValid: false,
              isBranchMatched: false,
              durationMs: finalDurationMs,
              durationSeconds: finalDurationSeconds,
              aiDurationMs: aiDurationMs,
              dartDurationMs: dartDurationMs,
              pipelineTierUsed: pipelineTier,
              message:
                  'عذراً، الفاتورة صادرة من ($detected) بينما العرض سارٍ حصرياً في فروع: [${allowedBranches.join("، ")}].',
            );
          }
        }

        // Perform strict Dart-level Date validation if startDate and endDate are set
        if (startDate != null || endDate != null) {
          final rawDateStr = result.receiptDate.trim();
          if (rawDateStr.isNotEmpty) {
            DateTime? parsedDate = parseReceiptDateText(
              rawDateStr,
              startDate: startDate,
              endDate: endDate,
            );
            if (parsedDate != null) {
              if (receiptDayBeforeStart(parsedDate, startDate)) {
                final startStr = campaignFirstDayLabel(startDate);
                return result.copyWith(
                  isValid: false,
                  durationMs: finalDurationMs,
                  durationSeconds: finalDurationSeconds,
                  aiDurationMs: aiDurationMs,
                  dartDurationMs: dartDurationMs,
                  pipelineTierUsed: pipelineTier,
                  message:
                      'تاريخ الشراء بالفاتورة ($rawDateStr) أقدم من تاريخ بداية الحملة ($startStr). الشراء غير مشمول بالعرض.',
                );
              }
              // 2.0.162: the end day is the last inclusive day (Cairo).
              if (receiptDayAfterEnd(parsedDate, endDate)) {
                final endStr = campaignLastDayLabel(endDate);
                return result.copyWith(
                  isValid: false,
                  durationMs: finalDurationMs,
                  durationSeconds: finalDurationSeconds,
                  aiDurationMs: aiDurationMs,
                  dartDurationMs: dartDurationMs,
                  pipelineTierUsed: pipelineTier,
                  message:
                      'تاريخ الشراء بالفاتورة ($rawDateStr) متأخر عن تاريخ نهاية الحملة ($endStr). عذراً، انتهى العرض.',
                );
              }
              // Store normalized and auto-healed date string
              final normalizedDateStr =
                  "${parsedDate.day.toString().padLeft(2, '0')}/${parsedDate.month.toString().padLeft(2, '0')}/${parsedDate.year}";
              result = result.copyWith(receiptDate: normalizedDateStr);
            }
          }
        }

        if (acceptedText) {
          result = withSpendShortfallReason(
            result,
            minimumSpend: minimumSpend,
            hasRules: promotionalRules.isNotEmpty,
          );
        }

        return result.copyWith(
          durationMs: finalDurationMs,
          durationSeconds: finalDurationSeconds,
          aiDurationMs: aiDurationMs,
          dartDurationMs: dartDurationMs,
          pipelineTierUsed: pipelineTier,
        );
  }

  /// TAG-179: a receipt read as accepted, then refused here because the final
  /// company total is under [minimumSpend], still carries the reading's «the
  /// receipt met the minimum». This replaces it with the final amounts. Texts
  /// only: [AiReceiptAnalysisResult.isValid] never changes. With rules
  /// ([hasRules]) the conditions stay empty, so the screen builds its own
  /// reasons from the rules.
  static AiReceiptAnalysisResult withSpendShortfallReason(
    AiReceiptAnalysisResult result, {
    required double minimumSpend,
    required bool hasRules,
  }) {
    if (result.isValid ||
        !result.isBranchMatched ||
        result.unfulfilledConditions.isNotEmpty ||
        minimumSpend <= 0 ||
        result.targetCompanyTotal >= minimumSpend) {
      return result;
    }
    String amount(double v) =>
        v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
    final reason =
        'إجمالي منتجات الشركة ${amount(result.targetCompanyTotal)} ج.م، أقل من الحد الأدنى المطلوب ${amount(minimumSpend)} ج.م.';
    return result.copyWith(
      message: reason,
      unfulfilledConditions: hasRules ? null : [reason],
    );
  }

  /// Whether a refusal reason of the reading says that the spend is below the
  /// minimum. The caller drops such a reason only once a rule matched and the
  /// final total reached the minimum.
  ///
  /// TAG-208: Arabic joins the preposition to the word («للحد الأدنى» has no
  /// alef), so looking for «الحد الأدنى» alone kept a wrong reason and refused
  /// a deserving receipt. The joined and indefinite forms count only when the
  /// reason names nothing else, so a photo, date or branch reason stays.
  static bool isBelowMinimumComplaint(String reason) {
    if (reason.contains('الحد الأدنى') || reason.contains('أقل من')) return true;
    final text = reason.replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ى', 'ي');
    if (!RegExp(r'(^|[^\u0621-\u064A])[وف]?(الحد|للحد|بالحد|لحد|بحد|حد)\s+(ال)?ادني').hasMatch(text)) {
      return false;
    }
    const otherReasons = [
      'صور', 'شاش', 'واضح', 'مقلوب', 'تاريخ', 'فرع', 'فروع', 'سلسل',
      'تلاعب', 'شطب', 'خط اليد', 'يدوي', 'بون', 'مكرر', 'كمي', 'قطع',
    ];
    return !otherReasons.any(text.contains);
  }

  /// The refusal reasons that stay after a promotional rule matched: the ones
  /// about the offer's own conditions go, and the ones about the spend go when
  /// the final total [reachedMinimum]. Photo, fraud and date reasons stay.
  static List<String> reasonsAfterRuleMatch(
    List<String> reasons, {
    required bool reachedMinimum,
  }) {
    return reasons.where((c) {
      final isPromoRuleComplaint = c.contains('شرط عرض') ||
          c.contains('الكمية المشتراة') ||
          c.contains('غير مستوفى') ||
          c.contains('قطعة فقط') ||
          c.contains('قطعتين') ||
          c.contains('شراء 2') ||
          c.contains('غير مشمول');
      return !isPromoRuleComplaint && !(reachedMinimum && isBelowMinimumComplaint(c));
    }).toList();
  }

  /// The company total that agrees with the company lines (outside a
  /// consuming ladder). A sum above [readTotal] always wins (AIR-58). A sum
  /// below it wins only when there are company lines and each has a price and
  /// a quantity (TAG-177): with an unpriced line the read total may hold what
  /// the lines miss. [alwaysFromLines] is for the companies whose guard takes
  /// other brands out of the lines, so their total always follows the lines.
  static double companyTotalFromLines({
    required List<ExtractedProductItem> products,
    required double readTotal,
    required bool alwaysFromLines,
  }) {
    final lines = [
      for (final p in products)
        if (p.isTargetCompany) p,
    ];
    final sum = lines.fold<double>(0.0, (total, p) => total + p.price * p.quantity);
    if (sum > readTotal || alwaysFromLines) return sum;
    final allPriced = lines.isNotEmpty && lines.every((p) => p.price > 0 && p.quantity > 0);
    // Half a piastre, as on the server: a rounding tail is not a wrong total.
    return allPriced && readTotal - sum > 0.005 ? sum : readTotal;
  }

  /// Performs cross-seam line deduplication for genuine multi-part long receipts (AIR-39 & AIR-61).
  /// If an item appears consecutively across the seam boundary of adjacent photos with identical
  /// name, price, and barcode, it is counted once only to prevent double counting.
  static List<ExtractedProductItem> deduplicateCrossSeamProducts(
    List<ExtractedProductItem> products,
  ) {
    if (products.length <= 1) return products;
    final List<ExtractedProductItem> deduplicated = [];
    for (int i = 0; i < products.length; i++) {
      final current = products[i];
      if (deduplicated.isNotEmpty) {
        final prev = deduplicated.last;
        final isSameName = current.name.trim().toLowerCase() ==
            prev.name.trim().toLowerCase();
        final isSamePrice = (current.price - prev.price).abs() < 0.01;
        final isSameBarcode = current.barcode.isNotEmpty &&
            current.barcode == prev.barcode;
        final isSameQuantity = current.quantity == prev.quantity;

        // If consecutive duplicate item on seam boundary, avoid double counting
        if (isSameName &&
            isSamePrice &&
            (isSameBarcode ||
                (current.barcode.isEmpty && prev.barcode.isEmpty)) &&
            isSameQuantity) {
          continue;
        }
      }
      deduplicated.add(current);
    }
    return deduplicated;
  }

  static Map<String, dynamic> _cleanAndParseJson(String raw) {
    var text = raw.trim();
    if (text.startsWith('```json')) {
      text = text.substring(7);
    } else if (text.startsWith('```')) {
      text = text.substring(3);
    }
    if (text.endsWith('```')) {
      text = text.substring(0, text.length - 3);
    }
    text = text.trim();

    final firstBrace = text.indexOf('{');
    final lastBrace = text.lastIndexOf('}');
    if (firstBrace != -1 && lastBrace != -1 && lastBrace > firstBrace) {
      text = text.substring(firstBrace, lastBrace + 1);
    }

    try {
      return Map<String, dynamic>.from(jsonDecode(text))..remove('readingRepair');
    } catch (_) {
      final repaired = _attemptRepairJson(text);
      if (repaired != null) {
        return repaired..['readingRepair'] = 'repaired';
      }
      return _extractFieldsViaRegex(raw)..['readingRepair'] = 'repair_failed';
    }
  }

  static final _nothingAfterComma = RegExp(r',\s*(?:[}\]]|$)');

  static Map<String, dynamic>? _attemptRepairJson(String text) {
    try {
      final kept = StringBuffer();
      int openBraces = 0;
      int openBrackets = 0;
      bool inString = false;
      bool escape = false;

      for (int i = 0; i < text.length; i++) {
        final char = text[i];
        // A comma with nothing after it but a closing bracket, or the end of a
        // cut answer. Only outside quotes: an item's name may hold one.
        if (!inString && char == ',' && _nothingAfterComma.matchAsPrefix(text, i) != null) continue;
        kept.write(char);
        if (escape) {
          escape = false;
          continue;
        }
        if (char == r'\') {
          escape = true;
          continue;
        }
        if (char == '"') {
          inString = !inString;
          continue;
        }
        if (!inString) {
          if (char == '{') openBraces++;
          if (char == '}') openBraces--;
          if (char == '[') openBrackets++;
          if (char == ']') openBrackets--;
        }
      }

      if (inString) kept.write('"');
      // All `]` then all `}`, on purpose: an answer cut inside an item stays
      // unreadable here, so a cut number is never taken as the item's value.
      while (openBrackets > 0) {
        kept.write(']');
        openBrackets--;
      }
      while (openBraces > 0) {
        kept.write('}');
        openBraces--;
      }

      return Map<String, dynamic>.from(jsonDecode(kept.toString()));
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> _extractFieldsViaRegex(String text) {
    final isValidMatch = RegExp(
      r'"isValid"\s*:\s*(true|false)',
      caseSensitive: false,
    ).firstMatch(text);
    final receiptNumMatch = RegExp(
      r'"receiptNumber"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final totalMatch = RegExp(
      r'"targetCompanyTotal"\s*:\s*([\d\.]+)',
    ).firstMatch(text);
    final dateMatch = RegExp(r'"receiptDate"\s*:\s*"([^"]*)"').firstMatch(text);
    final timeMatch = RegExp(r'"receiptTime"\s*:\s*"([^"]*)"').firstMatch(text);
    final storeMatch = RegExp(
      r'"storeChainDetected"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final branchMatch = RegExp(
      r'"branchDetected"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final branchMatchedMatch = RegExp(
      r'"isBranchMatched"\s*:\s*(true|false)',
      caseSensitive: false,
    ).firstMatch(text);
    final messageMatch = RegExp(r'"message"\s*:\s*"([^"]*)"').firstMatch(text);
    final matchedRuleIdMatch = RegExp(
      r'"matchedRuleId"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final matchedRuleTitleMatch = RegExp(
      r'"matchedRuleTitle"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final matchedRewardValueMatch = RegExp(
      r'"matchedRewardValue"\s*:\s*"([^"]*)"',
    ).firstMatch(text);
    final matchedRewardAmountMatch = RegExp(
      r'"matchedRewardAmount"\s*:\s*([\d\.]+)',
    ).firstMatch(text);
    final matchedRewardTypeMatch = RegExp(
      r'"matchedRewardType"\s*:\s*"([^"]*)"',
    ).firstMatch(text);

    return {
      'isValid': isValidMatch?.group(1)?.toLowerCase() == 'true',
      'receiptNumber': receiptNumMatch?.group(1) ?? '',
      'targetCompanyTotal': double.tryParse(totalMatch?.group(1) ?? '') ?? 0.0,
      'receiptDate': dateMatch?.group(1) ?? '',
      'receiptTime': timeMatch?.group(1) ?? '',
      'storeChainDetected': storeMatch?.group(1) ?? '',
      'branchDetected': branchMatch?.group(1) ?? '',
      'isBranchMatched': branchMatchedMatch?.group(1)?.toLowerCase() != 'false',
      'message':
          messageMatch?.group(1) ??
          (isValidMatch?.group(1)?.toLowerCase() == 'true'
              ? 'تمت قراءة الفاتورة بنجاح'
              : 'الفاتورة غير مطابقة للشروط'),
      'matchedRuleId': matchedRuleIdMatch?.group(1) ?? '',
      'matchedRuleTitle': matchedRuleTitleMatch?.group(1) ?? '',
      'matchedRewardValue': matchedRewardValueMatch?.group(1) ?? '',
      'matchedRewardAmount':
          double.tryParse(matchedRewardAmountMatch?.group(1) ?? '') ?? 0.0,
      'matchedRewardType': matchedRewardTypeMatch?.group(1) ?? '',
      'extractedProducts': <Map<String, dynamic>>[],
      'unfulfilledConditions': <String>[],
    };
  }
}
