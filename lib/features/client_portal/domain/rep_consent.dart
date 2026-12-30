import 'package:cloud_firestore/cloud_firestore.dart';

/// TAG-272: the version of the text in `RepTermsPage`. Change it with every
/// change of that text. «draft» until a lawyer has approved it.
const String kRepTermsVersion = 'draft-2026-12-30-2';

/// What a customer agreed to in an older app version. The app does not ask any
/// more, so this is only read back from receipts that version kept offline.
class RepConsent {
  const RepConsent({required this.termsVersion, this.marketing = false});

  final String termsVersion;

  /// Optional: the company may send them its offers.
  final bool marketing;

  /// The proof on the receipt. The time is the server's, never the phone's.
  Map<String, dynamic> toReceipt() => {...toJson(), 'at': FieldValue.serverTimestamp()};

  Map<String, dynamic> toJson() => {'termsVersion': termsVersion, 'marketing': marketing};

  /// Null for a receipt whose customer was not asked.
  static RepConsent? fromJson(Object? json) => switch (json) {
    {'termsVersion': final String version} => RepConsent(
      termsVersion: version,
      marketing: json['marketing'] == true,
    ),
    _ => null,
  };
}
