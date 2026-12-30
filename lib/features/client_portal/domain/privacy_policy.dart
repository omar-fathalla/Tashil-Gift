import 'package:url_launcher/url_launcher.dart';

/// TAG-365: the page Google Play and the App Store link to as well.
const String kPrivacyPolicyUrl = 'https://www.sw-point.com/tashil-gift/privacy/';

/// Opens it in the phone's browser. False when it did not open.
Future<bool> openPrivacyPolicy() async {
  try {
    return await launchUrl(
      Uri.parse(kPrivacyPolicyUrl),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}
