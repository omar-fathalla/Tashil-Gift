/// TAG-119: the browsers some apps open links in (Facebook, Messenger,
/// Instagram, TikTok, Snapchat, LINE). Their camera button, storage and wake
/// lock are less reliable than Chrome's or Safari's, so the rep page shows a
/// hint to open the link in the phone's browser. Pure functions, no web APIs.
library;

final RegExp _inAppPattern = RegExp(
  r'FB_IAB|FBAV|FBAN|FB4A|FBIOS|Messenger|MessengerForiOS|Instagram|'
  r'TikTok|musical_ly|BytedanceWebview|Snapchat|\bLine/',
);

/// True for the in-app browsers above. WhatsApp opens a Chrome Custom Tab or
/// Safari, so it is not one of them. An empty user agent is false.
bool detectInAppBrowser(String userAgent) {
  if (userAgent.isEmpty) return false;
  return _inAppPattern.hasMatch(userAgent);
}

bool isAndroidUserAgent(String userAgent) => userAgent.contains('Android');

bool isIosUserAgent(String userAgent) =>
    RegExp(r'iPhone|iPad|iPod').hasMatch(userAgent);

/// An Android intent link that opens [page] in Chrome, and falls back to the
/// same page in the current browser when Chrome is not installed.
String chromeIntentUrl(Uri page) {
  final query = page.hasQuery ? '?${page.query}' : '';
  final path = page.path.isEmpty ? '/' : page.path;
  final fallback = Uri.encodeComponent(page.toString());
  return 'intent://${page.authority}$path$query'
      '#Intent;scheme=https;package=com.android.chrome;'
      'S.browser_fallback_url=$fallback;end';
}
