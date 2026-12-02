import 'package:al_mraay/core/utils/in_app_browser_detect.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-119: real user agents of in-app browsers and of normal browsers.
void main() {
  const inApp = {
    'Facebook Android':
        'Mozilla/5.0 (Linux; Android 12; SM-M315F Build/SP1A.210812.016; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/131.0.6778.135 Mobile Safari/537.36 [FB_IAB/FB4A;FBAV/494.0.0.48.71;]',
    'Facebook iOS':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 [FBAN/FBIOS;FBAV/470.0.0.37.108;FBBV/620000000;FBDV/iPhone14,5;FBMD/iPhone;FBSN/iOS;FBSV/17.5;FBSS/3;FBCR/;FBID/phone;FBLC/ar_AR;FBOP/5]',
    'Messenger Android':
        'Mozilla/5.0 (Linux; Android 12; SM-M315F Build/SP1A.210812.016; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/131.0.6778.135 Mobile Safari/537.36 [FB_IAB/Orca-Android;FBAV/485.0.0.40.109;]',
    'Messenger iOS':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 LightSpeed [FBAN/MessengerLiteForiOS;FBAV/470.0.0.31.105;FBBV/615000000;FBDV/iPhone14,5;FBMD/iPhone;FBSN/iOS;FBSV/17.5;FBSS/3;FBCR/;FBID/phone;FBLC/ar;FBOP/0]',
    'Instagram Android':
        'Mozilla/5.0 (Linux; Android 12; SM-M315F Build/SP1A.210812.016; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/131.0.6778.135 Mobile Safari/537.36 Instagram 361.0.0.46.88 Android (31/12; 420dpi; 1080x2186; samsung; SM-M315F; m31; exynos9611; ar_EG; 674675155)',
    'Instagram iOS':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 Instagram 345.0.0.24.95 (iPhone14,5; iOS 17_5; ar_EG; ar; scale=3.00; 1170x2532; 634163555)',
    'TikTok Android':
        'Mozilla/5.0 (Linux; Android 12; SM-M315F Build/SP1A.210812.016; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/131.0.6778.135 Mobile Safari/537.36 trill_370103 JsSdk/1.0 NetType/WIFI Channel/googleplay AppName/musical_ly app_version/37.1.3 ByteLocale/ar ByteFullLocale/ar Region/EG BytedanceWebview/d8a21c6',
    'Snapchat iOS':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 Snapchat/13.10.0.40 (like Safari/8618.2.12.10.5, panda)',
    'LINE iOS':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 Safari Line/14.9.0',
  };
  const normal = {
    'Chrome Android (M31)':
        'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/138.0.0.0 Mobile Safari/537.36',
    'Samsung Internet':
        'Mozilla/5.0 (Linux; Android 12; SAMSUNG SM-M315F) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/27.0 Chrome/125.0.0.0 Mobile Safari/537.36',
    'Safari iOS':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1',
    'WhatsApp (Chrome Custom Tab)':
        'Mozilla/5.0 (Linux; Android 12; SM-M315F) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.6778.135 Mobile Safari/537.36',
    'Chrome iOS':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) CriOS/131.0.6778.73 Mobile/15E148 Safari/604.1',
    'empty': '',
  };

  group('detectInAppBrowser', () {
    inApp.forEach((name, ua) {
      test('true for $name', () => expect(detectInAppBrowser(ua), isTrue));
    });
    normal.forEach((name, ua) {
      test('false for $name', () => expect(detectInAppBrowser(ua), isFalse));
    });
  });

  test('platform helpers', () {
    expect(isAndroidUserAgent(inApp['Facebook Android']!), isTrue);
    expect(isIosUserAgent(inApp['Facebook Android']!), isFalse);
    expect(isIosUserAgent(inApp['Instagram iOS']!), isTrue);
    expect(isAndroidUserAgent(inApp['Instagram iOS']!), isFalse);
  });

  group('chromeIntentUrl', () {
    test('keeps host, path and query, with a fallback to the same page', () {
      final page = Uri.parse('https://tashil-gift-dev.web.app/c/devco-choco?ref=fb');
      expect(
        chromeIntentUrl(page),
        'intent://tashil-gift-dev.web.app/c/devco-choco?ref=fb'
        '#Intent;scheme=https;package=com.android.chrome;'
        'S.browser_fallback_url=${Uri.encodeComponent(page.toString())};end',
      );
    });

    test('an Arabic slug stays percent-encoded and the fallback is one field', () {
      final page = Uri.parse('https://tashil-gift-dev.web.app/c/${Uri.encodeComponent('شركة-تجربة')}');
      final url = chromeIntentUrl(page);
      expect(url, startsWith('intent://tashil-gift-dev.web.app/c/%D8%B4'));
      expect(url, isNot(contains('شركة')));
      final fallback = RegExp(r'S\.browser_fallback_url=([^;]*);end$').firstMatch(url)!.group(1)!;
      expect(fallback, isNot(contains(';')));
      expect(Uri.decodeComponent(fallback), page.toString());
    });

    test('no query adds no question mark; empty path becomes /', () {
      expect(chromeIntentUrl(Uri.parse('https://a.example/c/x')),
          startsWith('intent://a.example/c/x#Intent;'));
      expect(chromeIntentUrl(Uri.parse('https://a.example')),
          startsWith('intent://a.example/#Intent;'));
    });
  });
}
