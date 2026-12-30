/*
 * TAG-320: the invitation page (web/join.html, served on /join/<token>).
 * TAG-328: the same page is /account/password (phone and new password -> code)
 * and /account/delete (phone -> code -> confirm), both without an invitation.
 *
 * open -> form -> SMS code -> submit -> waiting. The server is portalJoin
 * (functions/portal_join.js); it decides everything, the checks here only give
 * a quick message. The verified phone number is the one in the ID token.
 *
 * The phone sign-in lives in its own Firebase app and in memory only, so it
 * never replaces the session of an admin or a rep in the same browser.
 * The password is never stored. A browser too old for this file keeps the
 * message at the end of join.html.
 */
(function () {
  'use strict';

  var SDK = 'https://www.gstatic.com/firebasejs/13.5.1/';
  var REGION = 'us-central1';
  var RESEND_SECONDS = 45;
  var CALL_MS = 25000;
  var STORE = 'tashil_join_requests_v1';

  // App Check site keys (reCAPTCHA Enterprise), public by design. Production:
  // lib/core/services/app_check_bootstrap.dart. Dev: the GitHub variable
  // DEV_APP_CHECK_RECAPTCHA_SITE_KEY; change both together.
  var APP_CHECK_KEYS = {
    'tashil-gift': '6LeDqgAuAAAAAG85Dr9wbiM2KPg-LTktjT_qfN6H',
    'tashil-gift-dev': '6LeGhjMuAAAAAH2swGdo57Lvd2LDU_xDaFMDNiCX',
  };

  var TEXT = {
    ar: {
      loading: 'بنفتح الدعوة', formTitle: 'حساب جديد', inviteFor: 'دعوة لحساب في',
      name: 'الاسم الثنائي', phone: 'رقم الموبايل', password: 'كلمة السر',
      passwordNote: '8 حروف على الأقل', show: 'إظهار كلمة السر', next: 'التالي', wait: 'لحظة…',
      codeTitle: 'كود التأكيد', codeSent: 'بعتنا كود في رسالة للرقم', codeLabel: 'كود التأكيد، 6 أرقام',
      confirm: 'تأكيد', resend: 'إعادة الإرسال', resendIn: 'إعادة الإرسال بعد {n} ثانية', change: 'غيّر الرقم',
      pendingTitle: 'طلبك وصل', pendingText: 'هنراجع بياناتك، وتقدر تدخل بعد الموافقة برقم موبايلك وكلمة السر.',
      approvedTitle: 'تمت الموافقة', approvedText: 'ادخل برقم موبايلك وكلمة السر.',
      rejectedTitle: 'الطلب اترفض', rejectedText: 'كلّم الشخص اللي بعتلك الدعوة في تسهيل.',
      refresh: 'تحديث', enter: 'دخول', other: 'مش أنت؟ اعمل طلب جديد', still: 'لسه مستني الموافقة. آخر تحديث {t}',
      statusFailed: 'ما قدرناش نحدّث. جرّب تاني.',
      deadTitle: 'الدعوة مش شغالة', deadText: 'اللينك ده انتهى أو اتوقف. اطلب لينك جديد من الشخص اللي بعته لك في تسهيل.',
      netTitle: 'مفيش اتصال', netText: 'راجع النت وحاول تاني.',
      failTitle: 'حصلت مشكلة', failText: 'حاول تاني بعد شوية.',
      busyTitle: 'محاولات كتير', busyText: 'استنى {n} وحاول تاني.',
      browserTitle: 'افتح اللينك في المتصفح', browserText: 'التحقق ما اشتغلش هنا. انسخ اللينك وافتحه في Chrome أو Safari.',
      retry: 'حاول تاني', copy: 'نسخ اللينك', copied: 'اتنسخ',
      minute: 'دقيقة', minutes: '{n} دقايق', hours: 'لبكرة',
      eName: 'اكتب الاسم الثنائي، بالحروف بس.', ePhone: 'اكتب رقم موبايل مصري صح، زي 01000000000.',
      ePassShort: '8 حروف على الأقل.', ePassDigits: 'كلمة السر لازم يكون فيها حروف، مش أرقام بس.',
      ePassPhone: 'ما تكتبش رقم موبايلك في كلمة السر.', ePassSpace: 'شيل المسافة من أول أو آخر كلمة السر.', ePass: 'اختار كلمة سر أقوى.',
      eCode: 'اكتب الـ 6 أرقام.', eCodeWrong: 'الكود غلط.', eCodeOld: 'الكود انتهى. اطلب كود جديد.',
      eTooMany: 'محاولات كتير. استنى شوية وحاول تاني.', eNet: 'مفيش اتصال. راجع النت وحاول تاني.',
      eAgain: 'حصلت مشكلة. حاول تاني.', eNoSms: 'مش قادرين نبعت كود للرقم ده دلوقتي. كلّم تسهيل.',
      eLocked: 'الرقم ده ليه طلب مستني أو حساب متوقف. كلّم تسهيل.',
      eInUse: 'الرقم ده متسجل قبل كده. كلّم تسهيل.', eStopped: 'الحساب ده متوقف. كلّم تسهيل.',
      eMember: 'عندك حساب شغال في الشركة دي. ادخل برقم موبايلك وكلمة السر.',
      eNotAllowed: 'الرقم ده على حساب من نوع تاني. استعمل رقم تاني.', eStale: 'وقت التأكيد انتهى. دوس «التالي» لكود جديد.',
      legal: 'الصفحة محمية بـ reCAPTCHA: {p} و{s} من Google.', privacy: 'الخصوصية', terms: 'الشروط',
      resetTitle: 'كلمة سر جديدة', resetText: 'هنبعتلك كود على رقم حسابك.', newPassword: 'كلمة السر الجديدة',
      resetDone: 'كلمة السر اتغيّرت', resetDoneText: 'ادخل برقم موبايلك وكلمة السر الجديدة. لو كنت داخل على جهاز تاني، هتدخل من أول وجديد.',
      deleteTitle: 'حذف الحساب', deleteText: 'اكتب رقم حسابك، وهنبعتلك كود نتأكد بيه.',
      sureTitle: 'تمسح حسابك؟', sureGone: 'هيتمسح: رقم موبايلك، وكلمة السر، ودخولك على كل الشركات.',
      sureKept: 'هيفضل: اسمك من غير رقمك، في سجل الشغل اللي عملته.', sureEnd: 'مش هتقدر ترجّعه.',
      deleteYes: 'حذف', deleteNo: 'إلغاء',
      deletedTitle: 'الحساب اتمسح', deletedText: 'تقدر تعمل حساب جديد في أي وقت.',
      closedTitle: 'الحساب اتقفل', closedText: 'رقمك اتمسح، وباقي الحذف بيخلص عند تسهيل.',
      keptTitle: 'ما مسحناش حاجة', keptText: 'حسابك زي ما هو.',
      eNoAccount: 'مفيش حساب بالرقم ده.', ePending: 'حسابك لسه مستني الموافقة. كلّم تسهيل.',
      eAskAdmin: 'حسابك بيعدّل أرصدة، فكلمة السر الجديدة من تسهيل بس.',
    },
    en: {
      loading: 'Opening the invitation', formTitle: 'New account', inviteFor: 'Invitation to an account at',
      name: 'First and last name', phone: 'Mobile number', password: 'Password',
      passwordNote: 'At least 8 characters', show: 'Show password', next: 'Next', wait: 'One moment…',
      codeTitle: 'Confirmation code', codeSent: 'We sent a code by SMS to', codeLabel: 'Confirmation code, 6 digits',
      confirm: 'Confirm', resend: 'Send again', resendIn: 'Send again in {n} seconds', change: 'Change number',
      pendingTitle: 'Request received', pendingText: 'We will review your details. After approval, sign in with your mobile number and password.',
      approvedTitle: 'Approved', approvedText: 'Sign in with your mobile number and password.',
      rejectedTitle: 'Request declined', rejectedText: 'Please contact the person at Tashil who sent you the invitation.',
      refresh: 'Refresh', enter: 'Sign in', other: 'Not you? Make a new request', still: 'Still waiting for approval. Last checked {t}',
      statusFailed: 'Could not refresh. Try again.',
      deadTitle: 'This invitation does not work', deadText: 'The link has expired or was stopped. Ask the person at Tashil who sent it for a new one.',
      netTitle: 'No connection', netText: 'Check your internet and try again.',
      failTitle: 'Something went wrong', failText: 'Please try again in a moment.',
      busyTitle: 'Too many tries', busyText: 'Wait {n}, then try again.',
      browserTitle: 'Open the link in your browser', browserText: 'The security check did not work here. Copy the link and open it in Chrome or Safari.',
      retry: 'Try again', copy: 'Copy link', copied: 'Copied',
      minute: 'a minute', minutes: '{n} minutes', hours: 'until tomorrow',
      eName: 'Enter first and last name, letters only.', ePhone: 'Enter a valid Egyptian mobile number, like 01000000000.',
      ePassShort: 'At least 8 characters.', ePassDigits: 'The password needs letters, not only digits.',
      ePassPhone: 'Do not use your mobile number in the password.', ePassSpace: 'Remove the space at the start or end of the password.', ePass: 'Choose a stronger password.',
      eCode: 'Enter the 6 digits.', eCodeWrong: 'The code is wrong.', eCodeOld: 'The code has expired. Ask for a new one.',
      eTooMany: 'Too many tries. Wait a little and try again.', eNet: 'No connection. Check your internet and try again.',
      eAgain: 'Something went wrong. Try again.', eNoSms: 'We cannot send a code to this number now. Please contact Tashil.',
      eLocked: 'This number has a waiting request or a stopped account. Please contact Tashil.',
      eInUse: 'This number is already registered. Please contact Tashil.', eStopped: 'This account is stopped. Please contact Tashil.',
      eMember: 'You already have an account at this company. Sign in with your mobile number and password.',
      eNotAllowed: 'This number belongs to another kind of account. Use another number.', eStale: 'The confirmation has expired. Press Next for a new code.',
      legal: 'This page is protected by reCAPTCHA: Google {p} and {s}.', privacy: 'Privacy', terms: 'Terms',
      resetTitle: 'New password', resetText: 'We will send a code to the number of your account.', newPassword: 'New password',
      resetDone: 'Password changed', resetDoneText: 'Sign in with your mobile number and the new password. Other devices need to sign in again.',
      deleteTitle: 'Delete account', deleteText: 'Enter the number of your account. We will send a code to confirm.',
      sureTitle: 'Delete your account?', sureGone: 'Deleted: your mobile number, your password, and your access to every company.',
      sureKept: 'Kept: your name without your number, in the log of the work you did.', sureEnd: 'This cannot be undone.',
      deleteYes: 'Delete', deleteNo: 'Cancel',
      deletedTitle: 'Account deleted', deletedText: 'You can make a new account at any time.',
      closedTitle: 'Account closed', closedText: 'Your number is deleted. Tashil will finish the rest.',
      keptTitle: 'Nothing was deleted', keptText: 'Your account is as it was.',
      eNoAccount: 'There is no account with this number.', ePending: 'Your account is still waiting for approval. Please contact Tashil.',
      eAskAdmin: 'Your account can change stock, so only Tashil can give you a new password.',
    },
  };

  // ---------------------------------------------------------------- pure

  /** No key for an unknown project: the page stops instead of guessing. */
  function appCheckKey(projectId) {
    return Object.prototype.hasOwnProperty.call(APP_CHECK_KEYS, projectId) ? APP_CHECK_KEYS[projectId] : '';
  }
  function pickLanguage(langs) {
    return /^en\b/i.test(String((langs && langs[0]) || '')) ? 'en' : 'ar';
  }
  function tokenFromPath(path) {
    var m = /^\/join\/([A-Za-z0-9_-]{22})\/?$/.exec(path);
    return m ? m[1] : '';
  }
  function modeFromPath(path) {
    var m = /^\/account\/(password|delete)\/?$/.exec(path);
    return m ? m[1] : 'join';
  }
  // The portal links of lib/main.dart; a test compares the two lists.
  var PORTAL_ROOTS = ['portal', 'p', 'brand', 'company', 'ops', 'agency', 'operations', 'ep', 'event-portal'];
  /** Where "sign in" goes after a new password: a portal of this site, or nowhere. */
  function backPath(search) {
    var to = new URLSearchParams(search).get('to') || '';
    var root = '\\/(?:' + PORTAL_ROOTS.join('|') + ')';
    var pair = '(?:company|slug|event|id)=[A-Za-z0-9_-]+';
    var query = '\\?' + pair + '(?:&' + pair + ')*';
    var safe = new RegExp('^' + root + '(?:\\/[A-Za-z0-9_-]+\\/?(?:' + query + ')?|\\/?' + query + ')$');
    return safe.test(to) ? to : '';
  }
  function latinDigits(v) {
    return String(v)
      .replace(/[\u0660-\u0669]/g, function (c) { return String(c.charCodeAt(0) - 0x0660); })
      .replace(/[\u06F0-\u06F9]/g, function (c) { return String(c.charCodeAt(0) - 0x06f0); });
  }
  // The next three follow functions/portal_people.js; functions/test/tag320_join_page.test.js compares them.
  function egyptMobile(raw) {
    var v = latinDigits(raw).trim().replace(/[\s\-().\u200e\u200f\u202a-\u202e\u2066-\u2069]/g, '');
    var m = /^(?:\+20|0020|20|0)(1[0125]\d{8})$/.exec(v);
    return m ? '+20' + m[1] : '';
  }
  function personName(raw) {
    var v = String(raw).trim().normalize('NFC').replace(/\s+/g, ' ');
    if (v.length > 80 || v.split(' ').length < 2) return '';
    return new RegExp("^[\\p{L}\\p{M}'’.\\- ]+$", 'u').test(v) ? v : '';
  }
  /** '' = good, else the text key of what is wrong. */
  function passwordProblem(v, phone) {
    if (v.trim() !== v) return 'ePassSpace';
    if (v.length < 8) return 'ePassShort';
    if (v.length > 128) return 'ePass';
    var digits = latinDigits(v);
    if (/^\d+$/.test(digits)) return 'ePassDigits';
    return phone && digits.indexOf(phone.slice(3)) >= 0 ? 'ePassPhone' : '';
  }
  function portalPath(role, slug) {
    if (!slug || (role !== 'brand_manager' && role !== 'agency_ops')) return '';
    return (role === 'brand_manager' ? '/portal/' : '/ops/') + encodeURIComponent(slug);
  }
  /** What a failed step means. Anything unknown is "try again". */
  function errorKind(e) {
    var code = String((e && e.code) || '');
    var reason = e && e.details && e.details.reason;
    if (reason === 'throttled') return 'busy';
    if (reason === 'phone_required') return 'stale';
    if (reason === 'account_not_allowed') return 'notAllowed';
    if (code === 'appCheck/fetch-network-error') return 'net';
    if (code.indexOf('appCheck/') === 0) return 'browser';
    if (code === 'auth/user-disabled') return 'locked';
    if (code === 'auth/invalid-verification-code' || code === 'auth/missing-verification-code') return 'codeWrong';
    if (code === 'auth/code-expired' || code === 'auth/invalid-verification-id') return 'codeOld';
    if (code === 'auth/too-many-requests' || code === 'auth/quota-exceeded') return 'tooMany';
    if (code === 'auth/invalid-phone-number') return 'phone';
    if (code === 'auth/operation-not-allowed' || code === 'auth/billing-not-enabled') return 'noSms';
    if (code === 'auth/network-request-failed' || code === 'join/network' || code === 'functions/deadline-exceeded') return 'net';
    if (code === 'functions/unauthenticated' || code === 'auth/captcha-check-failed'
      || code === 'auth/invalid-app-credential' || code === 'auth/missing-app-credential'
      || code === 'auth/firebase-app-check-token-is-invalid' || code === 'auth/web-storage-unsupported'
      || code === 'auth/operation-not-supported-in-this-environment') return 'browser';
    return 'again';
  }

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = {
      TEXT: TEXT, APP_CHECK_KEYS: APP_CHECK_KEYS, appCheckKey: appCheckKey, pickLanguage: pickLanguage,
      tokenFromPath: tokenFromPath, egyptMobile: egyptMobile, personName: personName,
      passwordProblem: passwordProblem, portalPath: portalPath, errorKind: errorKind,
      modeFromPath: modeFromPath, backPath: backPath, PORTAL_ROOTS: PORTAL_ROOTS,
    };
    return;
  }

  // ---------------------------------------------------------------- page

  var lang = pickLanguage(navigator.languages || [navigator.language]);
  var T = TEXT[lang];
  var mode = modeFromPath(location.pathname);
  var fields = { join: ['name', 'phone', 'password'], password: ['phone', 'password'], delete: ['phone'] }[mode];
  var token = tokenFromPath(location.pathname);
  var company = '';
  var current = null;    // the request on the waiting screen
  var fb = null;         // { app, join } once the SDK is ready
  var connecting = null; // promise of fb
  var authReady = null;  // promise of { sdk, user }, loaded behind the form
  var authTries = 0;
  var verifier = null;
  var confirmation = null;
  var signedIn = false;  // the code was accepted; only submit is left
  var sentTo = '';
  var timer = 0;
  var busy = false;
  var $ = function (id) { return document.getElementById(id); };
  var fill = function (text, name, value) { return text.replace('{' + name + '}', value); };
  var fail = function (code) { var e = new Error(code); e.code = code; return e; };

  function show(id) {
    ['loading', 'form', 'code', 'sure', 'done', 'notice'].forEach(function (s) { $('s-' + s).hidden = s !== id; });
    window.scrollTo(0, 0);
    var h = $('s-' + id).querySelector('h1');
    if (h) h.focus();
  }
  function icon(box, name) { box.querySelector('use').setAttribute('href', '#i-' + name); }

  function notice(kind, seconds) {
    var view = {
      dead: ['off', T.deadTitle, T.deadText], net: ['net', T.netTitle, T.netText],
      busy: ['clock', T.busyTitle, fill(T.busyText, 'n', waitText(seconds))],
      browser: ['off', T.browserTitle, T.browserText],
    }[kind] || ['off', T.failTitle, T.failText];
    icon($('s-notice'), view[0]);
    $('notice-title').textContent = view[1];
    $('notice-text').textContent = view[2];
    $('retry').hidden = kind === 'dead';
    $('copy').hidden = kind !== 'browser';
    show('notice');
  }
  function waitText(seconds) {
    var m = Math.ceil((Number(seconds) || 60) / 60);
    return m <= 1 ? T.minute : m > 60 ? T.hours : fill(T.minutes, 'n', m);
  }
  function noticeFor(e) {
    var kind = errorKind(e);
    notice(kind, e && e.details && e.details.retryAfterSec);
  }

  // --- the request of this link, kept so a closed page finds it again

  function readStore() {
    try { return JSON.parse(localStorage.getItem(STORE)) || {}; } catch (_) { return {}; }
  }
  function remember(record) {
    try {
      var all = readStore();
      if (record) all[token] = record; else delete all[token];
      localStorage.setItem(STORE, JSON.stringify(all));
    } catch (_) { /* private mode: only the follow-up is lost */ }
  }

  // --- Firebase

  function timed(promise) {
    var t;
    return Promise.race([promise, new Promise(function (_, no) {
      t = setTimeout(function () { no(fail('join/network')); }, CALL_MS);
    })]).finally(function () { clearTimeout(t); });
  }
  function load(name) {
    return import(SDK + name).catch(function () { throw fail('join/network'); });
  }
  function connect() {
    if (!connecting) {
      connecting = connectOnce();
      connecting.catch(function () { connecting = null; });
    }
    return connecting;
  }
  function connectOnce() {
    var config = fetch('/__/firebase/init.json').then(function (r) {
      if (!r.ok) throw fail('join/network');
      return r.json();
    }, function () { throw fail('join/network'); });
    return timed(Promise.all([
      config, load('firebase-app.js'), load('firebase-app-check.js'), load('firebase-functions.js'),
    ])).then(function (r) {
      var key = appCheckKey(r[0].projectId);
      if (!key) throw fail('join/unknown-project');
      var app = r[1].initializeApp(r[0], 'join');
      var check = r[2].initializeAppCheck(app, { provider: new r[2].ReCaptchaEnterpriseProvider(key), isTokenAutoRefreshEnabled: false });
      fb = { app: app, check: function () { return r[2].getToken(check); }, join: r[3].httpsCallable(r[3].getFunctions(app, REGION), 'portalJoin', { timeout: CALL_MS }) };
      return fb;
    });
  }
  function call(data) {
    return connect().then(function (f) { return f.join(data); }).then(function (r) { return r.data || {}; });
  }
  function auth() {
    if (!authReady) {
      // Some browsers remember a module that failed to load; the query asks again.
      var url = 'firebase-auth.js' + (authTries ? '?' + authTries : '');
      authTries += 1;
      authReady = connect().then(function () { return timed(load(url)); }).then(function (sdk) {
        // initializeAuth, not getAuth: no pop-up helper, which would load a
        // script from apis.google.com that the site's policy blocks.
        var a = sdk.initializeAuth(fb.app, { persistence: sdk.inMemoryPersistence });
        a.languageCode = lang;
        return { sdk: sdk, user: a };
      });
      authReady.catch(function () { authReady = null; });
    }
    return authReady;
  }

  // --- steps

  function start() {
    show('loading');
    if (mode !== 'join') return openAccount();
    if (!token) return notice('dead');
    var mine = readStore()[token];
    if (mine && mine.id && mine.track) return showStatus(mine);
    return openInvite();
  }
  /** No question to the server here, so the device is checked before an SMS is spent. */
  function openAccount() {
    return connect().then(function (f) { return timed(f.check()); }).then(function () {
      show('form');
      return auth().catch(function () { /* asked for again on Next */ });
    }).catch(noticeFor);
  }
  function openInvite() {
    return call({ action: 'open', token: token }).then(function (r) {
      if (!r.ok) return notice(r.reason === 'invite_inactive' ? 'dead' : 'again');
      setCompany(r.companyName);
      show('form');
      return auth().catch(function () { /* asked for again on Next */ });
    }).catch(noticeFor);
  }
  function setCompany(name) {
    company = String(name || '');
    document.querySelectorAll('[data-company]').forEach(function (el) { el.textContent = company; });
  }

  function setError(id, text) {
    $(id + '-err').textContent = text || '';
    var input = $(id);
    if (!input || id === 'form' || id === 'sure') return;
    input.setAttribute('aria-invalid', text ? 'true' : 'false');
    input.parentNode.classList.toggle('bad', !!text);
  }
  /** One step at a time; the button says so and keeps the focus. */
  function working(button, label, run) {
    if (busy) return;
    busy = true;
    button.setAttribute('aria-disabled', 'true');
    button.textContent = T.wait;
    run().catch(function () { /* every step shows its own error */ }).then(function () {
      busy = false;
      button.removeAttribute('aria-disabled');
      button.textContent = label();
    });
  }

  function readForm() {
    var phone = egyptMobile($('phone').value);
    var bad = {
      name: personName($('name').value) ? '' : T.eName,
      phone: phone ? '' : T.ePhone,
      password: T[passwordProblem($('password').value, phone)] || '',
    };
    var first = '';
    fields.forEach(function (id) {
      setError(id, bad[id]);
      if (bad[id] && !first) first = id;
    });
    setError('form', '');
    if (first) { $(first).focus(); return ''; }
    return phone;
  }
  function backToForm(id, text) {
    show('form');
    setError(id, text);
    if (id !== 'form') $(id).focus();
  }

  function sendCode(phone) {
    signedIn = false;
    return auth().then(function (a) {
      if (verifier) { try { verifier.clear(); } catch (_) { /* already gone */ } }
      // A used widget cannot be drawn in the same element again.
      var box = document.createElement('div');
      $('recaptcha').textContent = '';
      $('recaptcha').appendChild(box);
      verifier = new a.sdk.RecaptchaVerifier(a.user, box, { size: 'invisible' });
      return a.sdk.signInWithPhoneNumber(a.user, phone, verifier);
    }).then(function (c) {
      confirmation = c;
      sentTo = phone;
      countdown();
    });
  }
  function countdown() {
    var until = Date.now() + RESEND_SECONDS * 1000;
    clearInterval(timer);
    var tick = function () {
      var left = Math.ceil((until - Date.now()) / 1000);
      $('resend').disabled = left > 0;
      $('resend').textContent = left > 0 ? fill(T.resendIn, 'n', left) : T.resend;
      if (left <= 0) clearInterval(timer);
    };
    timer = setInterval(tick, 1000);
    tick();
  }
  function sendError(e) {
    var texts = { net: T.eNet, tooMany: T.eTooMany, busy: T.eTooMany, noSms: T.eNoSms, locked: T.eLocked };
    return texts[errorKind(e)] || T.eAgain;
  }

  function onNext(ev) {
    ev.preventDefault();
    if (busy) return;
    var phone = readForm();
    if (!phone) return;
    working($('s-form').querySelector('.btn'), function () { return T.next; }, function () {
      return sendCode(phone).then(function () {
        $('sent-to').textContent = '0' + phone.slice(3);
        $('otp').value = '';
        drawOtp();
        setError('otp', '');
        show('code');
        $('otp').focus();
      }).catch(function (e) {
        var kind = errorKind(e);
        if (kind === 'browser') return notice('browser');
        if (kind === 'phone') return backToForm('phone', T.ePhone);
        setError('form', sendError(e));
      });
    });
  }
  function onResend() {
    working($('confirm'), function () { return T.confirm; }, function () {
      $('resend').disabled = true;
      setError('otp', '');
      return sendCode(sentTo).then(function () {
        $('otp').value = '';
        drawOtp();
        $('otp').focus();
      }).catch(function (e) {
        $('resend').disabled = false;
        if (errorKind(e) === 'browser') return notice('browser');
        setError('otp', sendError(e));
      });
    });
  }

  function onConfirm(ev) {
    ev.preventDefault();
    if (busy) return;
    var code = $('otp').value;
    if (!signedIn && code.length !== 6) { setError('otp', T.eCode); $('otp').focus(); return; }
    setError('otp', '');
    working($('confirm'), function () { return T.confirm; }, function () {
      // The code works once. If only the submit failed, the next press repeats the submit.
      var ready = signedIn ? Promise.resolve() : confirmation.confirm(code).then(function () { signedIn = true; });
      return ready.then(function () {
        if (mode === 'delete') {
          return call({ action: 'deleteCheck' }).then(function (r) { return r.ok ? show('sure') : refusedAccount(r.reason); });
        }
        if (mode === 'password') return call({ action: 'resetPassword', password: $('password').value }).then(onReset);
        return call({ action: 'submit', token: token, name: personName($('name').value), password: $('password').value }).then(onSubmitted);
      }).catch(function (e) {
        var kind = errorKind(e);
        if (kind === 'stale') { signedIn = false; return backToForm('form', T.eStale); }
        if (kind === 'notAllowed') { signedIn = false; return backToForm('phone', T.eNotAllowed); }
        if (kind === 'browser') return notice('browser');
        setError('otp', { codeWrong: T.eCodeWrong, codeOld: T.eCodeOld }[kind] || sendError(e));
        if (kind === 'codeWrong') $('otp').focus();
      });
    });
  }
  /** What the server says about the account behind a confirmed number. */
  function refusedAccount(reason) {
    signedIn = false;
    if (reason === 'weak_password') return backToForm('password', T.ePass);
    backToForm('phone', {
      no_account: T.eNoAccount, person_pending: T.ePending, account_stopped: T.eStopped, ask_admin: T.eAskAdmin,
    }[reason] || T.eAgain);
  }
  function forgetSignIn() {
    signedIn = false;
    auth().then(function (a) { return a.sdk.signOut(a.user); }).catch(function () {});
  }
  function finished(title, text, name, href) {
    $('done-title').textContent = title;
    $('done-text').textContent = text;
    icon($('done-badge'), name);
    $('done-company').hidden = $('refresh').hidden = $('other').hidden = true;
    $('enter').hidden = !href;
    if (href) $('enter').setAttribute('href', href);
    show('done');
  }
  function onReset(r) {
    if (!r.ok) return refusedAccount(r.reason);
    $('password').value = '';
    forgetSignIn();
    finished(T.resetDone, T.resetDoneText, 'ok', backPath(location.search));
  }
  function onDelete(ev) {
    ev.preventDefault();
    setError('sure', '');
    working($('delete'), function () { return T.deleteYes; }, function () {
      return call({ action: 'deleteSelf' }).then(function (r) {
        if (!r.ok) return refusedAccount(r.reason);
        try { localStorage.removeItem(STORE); } catch (_) { /* private mode */ }
        forgetSignIn();
        if (r.finished) finished(T.deletedTitle, T.deletedText, 'ok');
        else finished(T.closedTitle, T.closedText, 'lock');
      }).catch(function (e) {
        var kind = errorKind(e);
        if (kind === 'stale') { signedIn = false; return backToForm('form', T.eStale); }
        if (kind === 'notAllowed') { signedIn = false; return backToForm('phone', T.eNotAllowed); }
        if (kind === 'browser') return notice('browser');
        setError('sure', sendError(e));
      });
    });
  }
  function onKeep() {
    if (busy) return;
    forgetSignIn();
    finished(T.keptTitle, T.keptText, 'ok');
  }
  function onSubmitted(r) {
    if (r.ok) {
      var record = { id: r.requestId, track: r.track, name: personName($('name').value), company: company };
      remember(record);
      $('password').value = '';
      auth().then(function (a) { return a.sdk.signOut(a.user); }).catch(function () {});
      showDone(record, { status: 'pending' });
      return;
    }
    if (r.reason === 'invite_inactive') return notice('dead');
    if (r.reason === 'bad_name') return backToForm('name', T.eName);
    if (r.reason === 'weak_password') return backToForm('password', T.ePass);
    if (r.reason === 'phone_in_use') return backToForm('phone', T.eInUse);
    if (r.reason === 'account_stopped') return backToForm('phone', T.eStopped);
    if (r.reason === 'already_member') return backToForm('form', T.eMember);
    setError('otp', T.eAgain);
  }

  function askStatus(record) {
    return call({ action: 'status', requestId: record.id, track: record.track });
  }
  function showStatus(record) {
    return askStatus(record).then(function (r) {
      if (!r.ok) { remember(null); return openInvite(); }
      showDone(record, r);
    }).catch(noticeFor);
  }
  function showDone(record, r) {
    var state = r.status === 'approved' || r.status === 'rejected' ? r.status : 'pending';
    var href = state === 'approved' ? portalPath(r.role, r.companySlug) : '';
    current = record;
    setCompany(record.company);
    $('done-name').textContent = record.name || '';
    $('done-title').textContent = T[state + 'Title'];
    $('done-text').textContent = T[state + 'Text'];
    $('done-badge').classList.toggle('bad', state === 'rejected');
    icon($('done-badge'), { pending: 'clock', approved: 'ok', rejected: 'no' }[state]);
    $('refresh').hidden = state !== 'pending';
    $('enter').hidden = !href;
    if (href) $('enter').setAttribute('href', href);
    $('done-note').textContent = '';
    show('done');
  }
  function onRefresh() {
    var record = current;
    working($('refresh'), function () { return T.refresh; }, function () {
      return askStatus(record).then(function (r) {
        if (!r.ok) { remember(null); return openInvite(); }
        if (r.status !== 'pending') return showDone(record, r);
        $('done-note').textContent = fill(T.still, 't', new Date().toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' }));
      }).catch(function () { $('done-note').textContent = T.statusFailed; });
    });
  }

  /** A shared phone: the next person starts clean, nothing of the last one stays. */
  function onOther() {
    if (busy) return;
    remember(null);
    current = null;
    signedIn = false;
    ['name', 'phone', 'password', 'otp'].forEach(function (id) { $(id).value = ''; setError(id, ''); });
    setError('form', '');
    if ($('password').type === 'text') onEye();
    $('password-note').classList.remove('done');
    drawOtp();
    working($('other'), function () { return T.other; }, openInvite);
  }

  // --- inputs

  function drawOtp() {
    var input = $('otp');
    input.value = latinDigits(input.value).replace(/\D/g, '').slice(0, 6);
    document.querySelectorAll('.otp span').forEach(function (box, k) {
      box.textContent = input.value[k] || '';
      box.classList.toggle('here', k === Math.min(input.value.length, 5));
    });
  }
  function onEye() {
    var hide = $('password').type === 'text';
    $('password').type = hide ? 'password' : 'text';
    $('eye').setAttribute('aria-pressed', String(!hide));
    icon($('eye'), hide ? 'eye' : 'eyeoff');
  }
  function onCopy() {
    var done = function () { $('copy').textContent = T.copied; };
    var show = function () { $('notice-text').textContent = location.href; }; // to copy by hand
    if (navigator.clipboard) navigator.clipboard.writeText(location.href).then(done, show); else show();
  }

  function setUp() {
    document.documentElement.lang = lang;
    document.documentElement.dir = lang === 'ar' ? 'rtl' : 'ltr';
    document.querySelectorAll('[data-t]').forEach(function (el) { el.textContent = T[el.getAttribute('data-t')]; });
    if (mode !== 'join') {
      var reset = mode === 'password';
      document.title = 'Tashil Gift | ' + (reset ? T.resetTitle : T.deleteTitle);
      document.querySelector('[data-t=loading]').textContent = T.wait;
      document.querySelector('[data-t=formTitle]').textContent = reset ? T.resetTitle : T.deleteTitle;
      document.querySelector('[data-t=password]').textContent = T.newPassword;
      $('form-text').textContent = reset ? T.resetText : T.deleteText;
      $('form-text').hidden = false;
      $('form-company').hidden = $('name-row').hidden = true;
      $('password-row').hidden = !reset;
    }
    $('confirm').textContent = T.confirm;
    $('otp').setAttribute('aria-label', T.codeLabel);
    $('eye').setAttribute('aria-label', T.show);
    $('eye').setAttribute('aria-pressed', 'false');
    var link = function (path, text) { return '<a href="https://policies.google.com/' + path + '" target="_blank" rel="noreferrer">' + text + '</a>'; };
    $('legal').innerHTML = fill(fill(T.legal, 'p', link('privacy', T.privacy)), 's', link('terms', T.terms));

    var font = document.createElement('link');
    font.rel = 'stylesheet';
    font.href = 'https://fonts.googleapis.com/css2?family=Cairo:wght@400;600;700&display=swap';
    document.head.appendChild(font);

    $('s-form').addEventListener('submit', onNext);
    $('s-code').addEventListener('submit', onConfirm);
    $('resend').addEventListener('click', onResend);
    $('change').addEventListener('click', function () { if (!busy) { signedIn = false; show('form'); $('phone').focus(); } });
    $('refresh').addEventListener('click', onRefresh);
    $('other').addEventListener('click', onOther);
    $('s-sure').addEventListener('submit', onDelete);
    $('keep').addEventListener('click', onKeep);
    $('retry').addEventListener('click', function () { if (fb || navigator.onLine === false) start(); else location.reload(); });
    $('copy').addEventListener('click', onCopy);
    $('eye').addEventListener('click', onEye);
    $('otp').addEventListener('input', function () { setError('otp', ''); drawOtp(); });
    $('password').addEventListener('input', function () {
      $('password-note').classList.toggle('done', !passwordProblem($('password').value, egyptMobile($('phone').value)));
    });
    ['name', 'phone', 'password'].forEach(function (id) {
      $(id).addEventListener('input', function () { setError(id, ''); });
    });
  }

  window.joinPage = true;
  setUp();
  start();
})();
