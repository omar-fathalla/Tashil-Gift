/// What the scan needs of a branch, without Firestore (TAG-273). The app's
/// BranchModel is one.
abstract interface class ReceiptBranch {
  String get id;
  String get retailChainId;
  String get retailChainName;
  String get branchName;
  String get city;
  String get branchCode;
  String get address;
  ReceiptBranchSignature? get receiptSignature;
}

/// What a branch prints on its receipts.
abstract interface class ReceiptBranchSignature {
  String get storeId;
  String get posNumberPattern;
  String get receiptPattern;
  List<String> get headerKeywords;
  String get taxNumber;
  String get hotline;
  bool get hasSignature;
}
