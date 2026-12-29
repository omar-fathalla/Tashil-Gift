{{flutter_js}}
{{flutter_build_config}}

// TAG-249: the two big boot files (main.dart.js and CanvasKit) come from a copy
// on Cloudflare, because Firebase Hosting and gstatic are very slow on some
// Egyptian lines. The page itself stays on Firebase.
//  - Files are downloaded in full first and only then handed to Flutter. Any
//    error, block or stall before that loads everything the way it was before.
//  - Rollback without a deploy: turn the Worker off (tool/cdn/files_worker.js).
//  - Exact host names only: a preview channel must never get another build.
(function () {
  var FILE_HOSTS = {
    'gift.sw-point.com': 'https://gift-files.sw-point.com',
    'www.gift.sw-point.com': 'https://gift-files.sw-point.com',
    'tashil-gift.web.app': 'https://gift-files.sw-point.com',
    'tashil-gift-dev.web.app': 'https://gift-dev.sw-point.com'
  };
  var STALL_MS = 8000; // no answer, or no new bytes, for this long
  var SKIP_MS = 10 * 60 * 1000; // after a failure, go straight to Firebase
  var SKIP_KEY = 'tashil_files_failed_at';

  function start(config, source) {
    window.__tashilFiles = source; // read by the boot log in index.html
    // serviceWorkerSettings is what the default bootstrap sends too: it only
    // replaces a service worker left on the phone by an old version.
    var options = { serviceWorkerSettings: { serviceWorkerVersion: {{flutter_service_worker_version}} } };
    if (config) options.config = config;
    return _flutter.loader.load(options);
  }

  var base = FILE_HOSTS[window.location.hostname];
  var failedAt = 0;
  try { failedAt = Number(localStorage.getItem(SKIP_KEY)) || 0; } catch (e) {}
  var failedRecently = failedAt > 0 && Math.abs(Date.now() - failedAt) < SKIP_MS;
  if (!base || failedRecently || !window.AbortController || !window.ReadableStream) {
    start(null, base ? 'skipped' : 'site');
    return;
  }

  // The same choice as canvaskit_loader.js in the Flutter SDK.
  var blink = navigator.vendor === 'Google Inc.' || navigator.userAgent.indexOf('Edg/') !== -1;
  var chromium = blink && typeof ImageDecoder !== 'undefined' &&
    typeof Intl.v8BreakIterator !== 'undefined' && typeof Intl.Segmenter !== 'undefined';
  var kit = base + '/canvaskit/' + (chromium ? 'chromium/' : '');

  var control = new AbortController();

  // Reads the whole file into the browser cache; Flutter then finds it there.
  function download(url) {
    return new Promise(function (resolve, reject) {
      var timer;
      function alive() {
        clearTimeout(timer);
        timer = setTimeout(function () { reject(new Error('stalled: ' + url)); }, STALL_MS);
      }
      alive();
      fetch(url, { signal: control.signal }).then(function (answer) {
        if (!answer.ok || !answer.body) throw new Error('HTTP ' + answer.status + ': ' + url);
        var reader = answer.body.getReader();
        function next() {
          alive();
          return reader.read().then(function (part) { return part.done ? null : next(); });
        }
        return next();
      }).then(function () { clearTimeout(timer); resolve(); }, function (error) {
        clearTimeout(timer);
        reject(error);
      });
    });
  }

  // The next open goes straight to Firebase.
  function rememberFailure() {
    try { localStorage.setItem(SKIP_KEY, String(Date.now())); } catch (e) {}
  }

  var fellBack = false;
  function fallBack(error) {
    if (fellBack) return;
    fellBack = true;
    control.abort();
    console.warn('Boot files: using Firebase instead of Cloudflare.', error);
    rememberFailure();
    start(null, 'fallback');
  }

  // TAG-254: rep links wait for Firebase's device check (App Check) before the
  // campaign shows, and Firebase asks for its reCAPTCHA script only once the
  // whole app is running. Asking for the same script here saves that wait:
  // Firebase uses window.grecaptcha.enterprise when it is already there.
  //  - Only after the big files arrived, so it never slows their download. The
  //    other start() calls come before main.dart.js, so they don't do this.
  //  - Nothing waits for it. If it fails, Firebase loads its own as before.
  var REP_ROOTS = ['c', 'client', 'promoter', 'submit', 'event', 'e']; // = kRepLinkRoots

  // The same rule as entryRouteRoot in anonymous_session_policy.dart.
  function routeRoot() {
    var path = window.location.pathname || '';
    var hash = (window.location.hash || '').slice(1);
    if ((path === '' || path === '/') && hash) path = hash.replace(/^!/, '').split('?')[0];
    return (path.split('/').filter(Boolean)[0] || '').toLowerCase();
  }

  function startDeviceCheckEarly() {
    try {
      if (REP_ROOTS.indexOf(routeRoot()) === -1 || window.grecaptcha) return;
      var script = document.createElement('script');
      script.src = 'https://www.google.com/recaptcha/enterprise.js?render=explicit';
      script.async = true;
      script.onload = function () {
        // This small script adds the real one. If that one fails, drop the
        // empty shell, or Firebase would wait on it instead of loading its own.
        var real = document.querySelector('script[src^="https://www.gstatic.com/recaptcha/"]');
        if (real) real.addEventListener('error', function () { window.grecaptcha = undefined; });
      };
      document.head.appendChild(script);
    } catch (e) {}
  }

  Promise.all([
    download(base + '/main.dart.js'),
    download(kit + 'canvaskit.wasm'),
    // Importing it here proves the browser accepts it; Flutter reuses the module.
    download(kit + 'canvaskit.js').then(function () { return import(kit + 'canvaskit.js'); })
  ]).then(function () {
    window.addEventListener('error', function (event) {
      var tag = event.target;
      if (!tag || tag.tagName !== 'SCRIPT' || String(tag.src).indexOf(base + '/') !== 0) return;
      if (tag.src === base + '/main.dart.js') fallBack('script error');
    }, true);
    // A part the page can't open without: DeferredPart calls this and reloads.
    // Not for every failed part: the game sounds are optional (TAG-251).
    window.tashilSkipFileCopy = rememberFailure;
    startDeviceCheckEarly();
    start({ entrypointBaseUrl: base + '/', canvasKitBaseUrl: base + '/canvaskit/' }, 'cdn');
  }).catch(fallBack);
})();
