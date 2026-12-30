import 'package:al_mraay/core/scan/receipt_branch.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a POS Receipt Signature & Template extracted via AI from a sample receipt (البصمة الهيكلية لبونة الفرع)
class BranchReceiptSignature implements ReceiptBranchSignature {
  @override
  final String storeId;
  @override
  final String posNumberPattern;
  @override
  final String receiptPattern;
  @override
  final List<String> headerKeywords;
  final List<String> footerKeywords;
  @override
  final String taxNumber;
  final String commercialReg;
  @override
  final String hotline;
  final String sampleReceiptUrl;
  final String extractedSummary;
  final double confidenceScore;
  final DateTime? scannedAt;

  BranchReceiptSignature({
    this.storeId = '',
    this.posNumberPattern = '',
    this.receiptPattern = '',
    this.headerKeywords = const [],
    this.footerKeywords = const [],
    this.taxNumber = '',
    this.commercialReg = '',
    this.hotline = '',
    this.sampleReceiptUrl = '',
    this.extractedSummary = '',
    this.confidenceScore = 1.0,
    this.scannedAt,
  });

  @override
  bool get hasSignature =>
      storeId.isNotEmpty || receiptPattern.isNotEmpty || headerKeywords.isNotEmpty;

  factory BranchReceiptSignature.fromMap(Map<String, dynamic> data) {
    return BranchReceiptSignature(
      storeId: (data['storeId'] ?? '').toString().trim(),
      posNumberPattern: (data['posNumberPattern'] ?? '').toString().trim(),
      receiptPattern: (data['receiptPattern'] ?? '').toString().trim(),
      headerKeywords: (data['headerKeywords'] as List<dynamic>?)
              ?.map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      footerKeywords: (data['footerKeywords'] as List<dynamic>?)
              ?.map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      taxNumber: (data['taxNumber'] ?? '').toString().trim(),
      commercialReg: (data['commercialReg'] ?? '').toString().trim(),
      hotline: (data['hotline'] ?? '').toString().trim(),
      sampleReceiptUrl: (data['sampleReceiptUrl'] ?? '').toString().trim(),
      extractedSummary: (data['extractedSummary'] ?? '').toString().trim(),
      confidenceScore: (data['confidenceScore'] as num?)?.toDouble() ?? 1.0,
      scannedAt: data['scannedAt'] is Timestamp
          ? (data['scannedAt'] as Timestamp).toDate()
          : (data['scannedAt'] is DateTime ? data['scannedAt'] as DateTime : null),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'storeId': storeId.trim(),
      'posNumberPattern': posNumberPattern.trim(),
      'receiptPattern': receiptPattern.trim(),
      'headerKeywords': headerKeywords,
      'footerKeywords': footerKeywords,
      'taxNumber': taxNumber.trim(),
      'commercialReg': commercialReg.trim(),
      'hotline': hotline.trim(),
      'sampleReceiptUrl': sampleReceiptUrl.trim(),
      'extractedSummary': extractedSummary.trim(),
      'confidenceScore': confidenceScore,
      'scannedAt': scannedAt != null
          ? Timestamp.fromDate(scannedAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  BranchReceiptSignature copyWith({
    String? storeId,
    String? posNumberPattern,
    String? receiptPattern,
    List<String>? headerKeywords,
    List<String>? footerKeywords,
    String? taxNumber,
    String? commercialReg,
    String? hotline,
    String? sampleReceiptUrl,
    String? extractedSummary,
    double? confidenceScore,
    DateTime? scannedAt,
  }) {
    return BranchReceiptSignature(
      storeId: storeId ?? this.storeId,
      posNumberPattern: posNumberPattern ?? this.posNumberPattern,
      receiptPattern: receiptPattern ?? this.receiptPattern,
      headerKeywords: headerKeywords ?? this.headerKeywords,
      footerKeywords: footerKeywords ?? this.footerKeywords,
      taxNumber: taxNumber ?? this.taxNumber,
      commercialReg: commercialReg ?? this.commercialReg,
      hotline: hotline ?? this.hotline,
      sampleReceiptUrl: sampleReceiptUrl ?? this.sampleReceiptUrl,
      extractedSummary: extractedSummary ?? this.extractedSummary,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      scannedAt: scannedAt ?? this.scannedAt,
    );
  }
}

/// Represents a Retail Chain / Hypermarket Organization (e.g. أسواق فتح الله, كارفور, سبينس, سعودي, هايبر وان, بيت الجملة, لولو)
class RetailChainModel {
  final String id;
  final String name;

  /// TAG-270: the name the rep app shows. Null: not known here, so a save leaves
  /// the stored one alone.
  final String? nameEn;
  final String slug;
  final int branchesCount;
  final DateTime? createdAt;

  RetailChainModel({
    required this.id,
    required this.name,
    this.nameEn,
    required this.slug,
    this.branchesCount = 0,
    this.createdAt,
  });

  factory RetailChainModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return RetailChainModel(
      id: doc.id,
      name: data['name'] ?? '',
      nameEn: data['nameEn'] as String?,
      slug: (data['slug'] ?? '').toString().toLowerCase().trim(),
      branchesCount: (data['branchesCount'] as num?)?.toInt() ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  factory RetailChainModel.fromMap(Map<String, dynamic> data, String docId) {
    return RetailChainModel(
      id: docId,
      name: data['name'] ?? '',
      nameEn: data['nameEn'] as String?,
      slug: (data['slug'] ?? '').toString().toLowerCase().trim(),
      branchesCount: (data['branchesCount'] as num?)?.toInt() ?? 0,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : (data['createdAt'] is DateTime ? data['createdAt'] as DateTime : null),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name.trim(),
      if (nameEn != null) 'nameEn': nameEn!.trim(),
      'slug': slug.toLowerCase().trim(),
      'branchesCount': branchesCount,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  RetailChainModel copyWith({
    String? id,
    String? name,
    String? nameEn,
    String? slug,
    int? branchesCount,
    DateTime? createdAt,
  }) {
    return RetailChainModel(
      id: id ?? this.id,
      name: name ?? this.name,
      nameEn: nameEn ?? this.nameEn,
      slug: slug ?? this.slug,
      branchesCount: branchesCount ?? this.branchesCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Represents harvested branch metadata captured from customer / promoter receipts
/// waiting for administrative review and merge into the official BranchModel & BranchReceiptSignature.
class BranchPendingEnrichment {
  final String storeId;
  final String posNumber;
  final String taxNumber;
  final String commercialReg;
  final String hotline;
  final String branchAddress;
  final String receiptNumber;
  final String receiptDate;
  final String sourceReceiptUrl;
  final DateTime? detectedAt;

  BranchPendingEnrichment({
    this.storeId = '',
    this.posNumber = '',
    this.taxNumber = '',
    this.commercialReg = '',
    this.hotline = '',
    this.branchAddress = '',
    this.receiptNumber = '',
    this.receiptDate = '',
    this.sourceReceiptUrl = '',
    this.detectedAt,
  });

  bool get hasActionableData =>
      storeId.isNotEmpty ||
      posNumber.isNotEmpty ||
      taxNumber.isNotEmpty ||
      commercialReg.isNotEmpty ||
      hotline.isNotEmpty ||
      branchAddress.isNotEmpty;

  factory BranchPendingEnrichment.fromMap(Map<String, dynamic> data) {
    return BranchPendingEnrichment(
      storeId: (data['storeId'] ?? '').toString().trim(),
      posNumber: (data['posNumber'] ?? '').toString().trim(),
      taxNumber: (data['taxNumber'] ?? '').toString().trim(),
      commercialReg: (data['commercialReg'] ?? '').toString().trim(),
      hotline: (data['hotline'] ?? '').toString().trim(),
      branchAddress: (data['branchAddress'] ?? data['address'] ?? '').toString().trim(),
      receiptNumber: (data['receiptNumber'] ?? '').toString().trim(),
      receiptDate: (data['receiptDate'] ?? '').toString().trim(),
      sourceReceiptUrl: (data['sourceReceiptUrl'] ?? '').toString().trim(),
      detectedAt: data['detectedAt'] is Timestamp
          ? (data['detectedAt'] as Timestamp).toDate()
          : (data['detectedAt'] is DateTime ? data['detectedAt'] as DateTime : null),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'storeId': storeId.trim(),
      'posNumber': posNumber.trim(),
      'taxNumber': taxNumber.trim(),
      'commercialReg': commercialReg.trim(),
      'hotline': hotline.trim(),
      'branchAddress': branchAddress.trim(),
      'receiptNumber': receiptNumber.trim(),
      'receiptDate': receiptDate.trim(),
      'sourceReceiptUrl': sourceReceiptUrl.trim(),
      'detectedAt': detectedAt != null
          ? Timestamp.fromDate(detectedAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}

/// Represents a Branch / POS Outlet belonging to a Retail Chain (e.g. فرع سموحة, فرع الهانوفيل, فرع عجمي ستار)
class BranchModel implements ReceiptBranch {
  @override
  final String id;
  @override
  final String retailChainId;
  @override
  final String retailChainName;
  @override
  final String branchName;
  @override
  final String city;
  @override
  final String branchCode;
  @override
  final String address;
  @override
  final BranchReceiptSignature? receiptSignature;
  final BranchPendingEnrichment? pendingEnrichment;
  final DateTime? createdAt;

  BranchModel({
    required this.id,
    required this.retailChainId,
    required this.retailChainName,
    required this.branchName,
    this.city = '',
    this.branchCode = '',
    this.address = '',
    this.receiptSignature,
    this.pendingEnrichment,
    this.createdAt,
  });

  factory BranchModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return BranchModel(
      id: doc.id,
      retailChainId: data['retailChainId'] ?? '',
      retailChainName: data['retailChainName'] ?? '',
      branchName: data['branchName'] ?? '',
      city: data['city'] ?? '',
      branchCode: (data['branchCode'] ?? '').toString().trim(),
      address: data['address'] ?? '',
      receiptSignature: data['receiptSignature'] != null && data['receiptSignature'] is Map<String, dynamic>
          ? BranchReceiptSignature.fromMap(data['receiptSignature'] as Map<String, dynamic>)
          : null,
      pendingEnrichment: data['pendingEnrichment'] != null && data['pendingEnrichment'] is Map<String, dynamic>
          ? BranchPendingEnrichment.fromMap(data['pendingEnrichment'] as Map<String, dynamic>)
          : null,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  factory BranchModel.fromMap(Map<String, dynamic> data, String docId) {
    return BranchModel(
      id: docId,
      retailChainId: data['retailChainId'] ?? '',
      retailChainName: data['retailChainName'] ?? '',
      branchName: data['branchName'] ?? '',
      city: data['city'] ?? '',
      branchCode: (data['branchCode'] ?? '').toString().trim(),
      address: data['address'] ?? '',
      receiptSignature: data['receiptSignature'] != null && data['receiptSignature'] is Map<String, dynamic>
          ? BranchReceiptSignature.fromMap(data['receiptSignature'] as Map<String, dynamic>)
          : null,
      pendingEnrichment: data['pendingEnrichment'] != null && data['pendingEnrichment'] is Map<String, dynamic>
          ? BranchPendingEnrichment.fromMap(data['pendingEnrichment'] as Map<String, dynamic>)
          : null,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : (data['createdAt'] is DateTime ? data['createdAt'] as DateTime : null),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'retailChainId': retailChainId,
      'retailChainName': retailChainName.trim(),
      'branchName': branchName.trim(),
      'city': city.trim(),
      'branchCode': branchCode.trim(),
      'address': address.trim(),
      if (receiptSignature != null) 'receiptSignature': receiptSignature!.toMap(),
      if (pendingEnrichment != null) 'pendingEnrichment': pendingEnrichment!.toMap(),
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  BranchModel copyWith({
    String? id,
    String? retailChainId,
    String? retailChainName,
    String? branchName,
    String? city,
    String? branchCode,
    String? address,
    BranchReceiptSignature? receiptSignature,
    BranchPendingEnrichment? pendingEnrichment,
    bool clearPendingEnrichment = false,
    DateTime? createdAt,
  }) {
    return BranchModel(
      id: id ?? this.id,
      retailChainId: retailChainId ?? this.retailChainId,
      retailChainName: retailChainName ?? this.retailChainName,
      branchName: branchName ?? this.branchName,
      city: city ?? this.city,
      branchCode: branchCode ?? this.branchCode,
      address: address ?? this.address,
      receiptSignature: receiptSignature ?? this.receiptSignature,
      pendingEnrichment: clearPendingEnrichment ? null : (pendingEnrichment ?? this.pendingEnrichment),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
