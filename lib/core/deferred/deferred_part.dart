import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../update/page_reload.dart';
import '../utils/browser_online.dart';
import '../utils/page_session_storage.dart';

/// One `deferred as` library (TAG-250): code that is not in main.dart.js and
/// is downloaded as its own file the first time a page needs it.
///
/// Every caller shares one download, so [main] can start it early and the page
/// waits for the same one. A failed download can be started again.
class DeferredPart {
  DeferredPart(
    this.name,
    this._loadLibrary, {
    PageSessionStorage storage = PageSessionStorage.browser,
    Future<bool> Function()? siteAnswers,
    void Function() reload = reloadForMissingPart,
  })  : _storage = storage,
        _siteAnswers = siteAnswers ?? _versionFileAnswers,
        _reload = reload;

  /// Names the reload flag in sessionStorage.
  final String name;
  final Future<void> Function() _loadLibrary;
  final PageSessionStorage _storage;
  final Future<bool> Function() _siteAnswers;
  final void Function() _reload;

  Future<void>? _loading;
  bool _loaded = false;
  bool get isLoaded => _loaded;

  @visibleForTesting
  String get reloadFlag => 'tashil_part_reload_$name';

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      await _loadLibrary();
      _loaded = true;
      if ((_storage.read(reloadFlag) ?? '').isNotEmpty) {
        _storage.write(reloadFlag, '');
      }
    } catch (_) {
      _loading = null;
      rethrow;
    }
  }

  /// After a failed [load]: a tab left open over a release asks for a file
  /// that is gone or belongs to the other build, and only a reload helps.
  /// Reloads when the site answers; [automatic] does it once per tab until a
  /// load succeeds. False means no reload: show the message.
  ///
  /// Without a network a reload would replace the page with the browser's own
  /// error page, so it is not tried.
  Future<bool> reloadForNewBuild({required bool automatic}) async {
    if (automatic && (_storage.read(reloadFlag) ?? '').isNotEmpty) return false;
    if (!browserOnline.value || !await _siteAnswers()) return false;
    if (automatic) {
      _storage.write(reloadFlag, '1');
      // Storage refused: without the flag this could reload forever.
      if ((_storage.read(reloadFlag) ?? '').isEmpty) return false;
    }
    _reload();
    return true;
  }
}

Future<bool> _versionFileAnswers() async {
  try {
    final uri = Uri.base.replace(
      path: '/version.json',
      queryParameters: {'t': '${DateTime.now().millisecondsSinceEpoch}'},
      fragment: '',
    );
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    return res.statusCode == 200;
  } catch (_) {
    return false;
  }
}
