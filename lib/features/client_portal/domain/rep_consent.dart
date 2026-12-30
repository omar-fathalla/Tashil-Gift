import 'package:cloud_firestore/cloud_firestore.dart';

/// TAG-272: the terms text the customer agreed to. Change it with every change
/// of the text in `RepTermsPage`; receipts keep the version they were given
/// with. «draft» until a lawyer has approved the text.
const String kRepTermsVersion = 'draft-2026-12-30';

/// What the customer agreed to before their receipt was read (the rep app).
class RepConsent {
  const RepConsent({this.termsVersion = kRepTermsVersion, this.marketing = false});

  final String termsVersion;

  /// Optional: the company may send them its offers.
  final bool marketing;

  /// The proof on the receipt. The time is the server's, never the phone's.
  Map<String, dynamic> toReceipt() => {...toJson(), 'at': FieldValue.serverTimestamp()};

  Map<String, dynamic> toJson() => {'termsVersion': termsVersion, 'marketing': marketing};

  /// Null for a receipt kept by an app version that did not ask.
  static RepConsent? fromJson(Object? json) => switch (json) {
    {'termsVersion': final String version} => RepConsent(
      termsVersion: version,
      marketing: json['marketing'] == true,
    ),
    _ => null,
  };
}
