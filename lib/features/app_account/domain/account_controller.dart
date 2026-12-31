import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'account_backend.dart';
import 'account_models.dart';
import 'account_store.dart';

enum AccountStage {
  /// Nobody of a company or marketing: the rep app shows.
  none,

  /// A kept account is being opened.
  starting,

  /// The person picks a company.
  choosing,
  open,
}

/// TAG-324: the account of a company person or of branch marketing. It lives
/// beside the rep's session and never touches it.
class AccountController extends ChangeNotifier {
  AccountController({
    AccountBackend? backend,
    AccountStore? store,
    Future<void> Function()? screensClosed,
    this.agencyEnabled = true,
  }) : backend = backend ?? FirebaseAccountBackend(),
       _store = store ?? AccountStore(),
       _screensClosed = screensClosed ?? _nextFrame;

  final AccountBackend backend;
  final AccountStore _store;

  /// False: no agency choice, and no agency company opens (TAG-370).
  final bool agencyEnabled;

  /// What this build may show of the server's answer. Throws when the account
  /// has agency companies only.
  AccountProfile _shown(AccountProfile profile) {
    if (agencyEnabled) return profile;
    final shown = profile.withoutAgency;
    if (shown.companies.isEmpty && profile.companies.isNotEmpty) {
      throw const AccountException(AccountProblem.agencyOnWeb);
    }
    return shown;
  }

  /// Done once the screens of the last company are gone with their listeners.
  final Future<void> Function() _screensClosed;

  // Out of sight no frame comes. The wipe then ends their listeners by itself.
  static Future<void> _nextFrame() => SchedulerBinding.instance.endOfFrame
      .timeout(const Duration(seconds: 1), onTimeout: () {});

  static const _wipeLimit = Duration(seconds: 10);

  /// Coming back to the app asks the server again at most this often.
  static const checkEvery = Duration(minutes: 1);

  AccountStage _stage = AccountStage.none;
  AccountChoice _choice = AccountChoice.rep;
  AccountProfile? _profile;
  OpenAccount? _open;
  String? _toWipe;
  AccountException? _error;
  bool _busy = false;
  bool _offline = false;
  DateTime? _checkedAt;
  ({AccountProfile profile, String token})? _otherType;

  AccountStage get stage => _stage;
  AccountChoice get choice => _choice;
  AccountProfile? get profile => _profile;
  OpenAccount? get open => _open;

  /// Why the last account closed, or why a company did not open.
  AccountException? get error => _error;

  /// A company is being opened, or the account closed.
  bool get busy => _busy;

  /// The last question to the server had no answer: what shows may be old.
  bool get offline => _offline;

  /// Set by a screen while the person has changes that were not saved.
  final ValueNotifier<bool> unsaved = ValueNotifier(false);

  /// Set after the person deleted the account here, until the next step: true
  /// when all of it is gone, false when the server still has to finish.
  bool? get deleted => _deleted;
  bool? _deleted;

  /// The company to go back to from the list.
  AccountCompany? get lastCompany => _last?.company;

  /// The company the session and the data on the phone still belong to.
  OpenAccount? _last;
  String? _lastSlug;

  @override
  void dispose() {
    unsaved.dispose();
    super.dispose();
  }

  Future<void>? _loading;
  bool _chosen = false;
  bool _resumeAsked = false;

  /// Reads what the phone kept, and nothing else: no Firebase, no network. The
  /// app does not wait long for it, so it may end after the first page shows.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    final saved = await _store.load();
    // A choice made while a slow phone was still reading is the newer one.
    if (!_chosen || saved.profile != null) {
      final hidden = saved.choice == AccountChoice.agency && !agencyEnabled;
      _choice = hidden ? AccountChoice.rep : saved.choice;
    }
    _toWipe = saved.toWipe;
    // One with agency companies only closes on the first answer of [check].
    _profile = agencyEnabled ? saved.profile : saved.profile?.withoutAgency;
    _lastSlug = saved.openSlug;
    if (saved.profile != null) _stage = AccountStage.starting;
    notifyListeners();
    if (_resumeAsked) unawaited(resume());
  }

  /// Opens the kept account. The server is asked while its screens show.
  Future<void> resume() async {
    _resumeAsked = true;
    final profile = _profile;
    if (_stage != AccountStage.starting || _busy || profile == null) return;
    _busy = true;
    try {
      await backend.start();
      if (await backend.uid() != profile.personId) {
        await _close(const AccountException(AccountProblem.ended));
        return;
      }
      final company = profile.company(_lastSlug);
      final inToken = company == null ? null : await backend.sessionCompany();
      // The app stopped between two companies: the list, not a wrong one.
      final sameCompany = inToken == null || inToken == company?.slug;
      if (profile.isMarketing || (company != null && sameCompany)) {
        _show(profile, company);
      } else {
        _stage = AccountStage.choosing;
      }
    } catch (e) {
      _error = AccountException.from(e); // Stays on "starting", with a retry.
      return;
    } finally {
      _busy = false;
      notifyListeners();
    }
    unawaited(check());
  }

  void choose(AccountChoice choice) {
    if (choice == _choice) return;
    _chosen = true;
    _choice = choice;
    _error = null;
    _deleted = null;
    _otherType = null;
    notifyListeners();
    // Never before the read: it would write over the kept account.
    unawaited(load().then((_) => _keep()).catchError((Object _) {}));
  }

  /// The real type of the account when it is not the chosen one; null when the
  /// person is in. Throws [AccountException].
  Future<AccountChoice?> signIn(String phone, String password) async {
    _error = null;
    _deleted = null;
    _otherType = null;
    await load();
    // The phone kept an account after all: that one is opening now.
    if (_profile != null) return null;
    await backend.start();
    final answer = await backend.call({
      'action': 'login',
      'phone': phone,
      'password': password,
    });
    final AccountProfile profile;
    final String token;
    try {
      profile = _shown(AccountProfile.fromJson(answer));
      token = answer['customToken'] as String;
    } on AccountException {
      rethrow;
    } catch (_) {
      throw const AccountException(AccountProblem.noAnswer);
    }
    final types = profile.choices;
    if (types.isNotEmpty && !types.contains(_choice)) {
      _otherType = (profile: profile, token: token);
      return types.first;
    }
    await _enter(profile, token);
    return null;
  }

  /// The person agreed to the type the server named: no password again.
  Future<void> continueAs(AccountChoice choice) async {
    final other = _otherType;
    _choice = choice;
    _otherType = null;
    if (other == null) return notifyListeners();
    await _enter(other.profile, other.token);
  }

  Future<void> _enter(AccountProfile profile, String token) async {
    await backend.signIn(token);
    _profile = profile;
    _lastSlug = null;
    try {
      await _keep();
    } catch (_) {
      _profile = null;
      throw const AccountException(AccountProblem.noAnswer);
    }
    _checkedAt = DateTime.now();
    _offline = false;
    final only = profile.companies.length == 1
        ? profile.companies.single
        : null;
    if (profile.isMarketing || only != null) {
      await _openAccount(only);
    } else {
      _stage = AccountStage.choosing;
      notifyListeners();
    }
  }

  /// From the list. What went wrong is in [error].
  Future<void> openCompany(AccountCompany company) => _openAccount(company);

  /// Marketing has no list: the same opening again.
  Future<void> retryMarketing() => _openAccount(null);

  Future<void> _openAccount(AccountCompany? company) async {
    if (_busy) return;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final answer = await backend.call({
        'action': 'open',
        'companySlug': ?company?.slug,
      });
      // It became an agency company after the list was read.
      if (!agencyEnabled && answer['role'] == 'agency_ops') {
        throw const AccountException(AccountProblem.companyRemoved);
      }
      // The old company is gone from the phone before the new one is let in.
      await _wipe();
      final opened = company == null
          ? null
          : AccountCompany.fromJson({
              ...company.toJson(),
              'role': answer['role'],
              'access': answer['access'],
              'eventId': answer['eventId'],
            });
      _toWipe = company?.slug ?? '';
      _lastSlug = company?.slug;
      try {
        await _keep();
      } catch (_) {
        throw const AccountException(AccountProblem.notWiped);
      }
      await backend.signIn(answer['customToken'] as String);
      _show(_profile!, opened);
    } on AccountException catch (e) {
      if (e.endsSession) {
        await _close(e);
      } else {
        if (_last == null) _lastSlug = null;
        _error = e;
        _stage = AccountStage.choosing;
      }
    } finally {
      _busy = false;
      notifyListeners();
    }
    // The list that offered it is old.
    if (_error?.problem == AccountProblem.companyRemoved) {
      await check(force: true);
    }
  }

  void _show(AccountProfile profile, AccountCompany? company) {
    unsaved.value = false;
    _error = null;
    _open = _last = OpenAccount(
      personId: profile.personId,
      personName: profile.name,
      company: company,
    );
    _stage = AccountStage.open;
  }

  /// Back to the list of companies. The open one closes now and is wiped before
  /// another opens.
  void switchCompany() {
    if (_busy || _stage != AccountStage.open) return;
    _open = null;
    _error = null;
    _stage = AccountStage.choosing;
    notifyListeners();
  }

  /// Nothing was opened or wiped since: no question to the server, so it works
  /// with no network too.
  Future<void> backToLast() async {
    final last = _last, profile = _profile;
    if (_busy || last == null || profile == null) return;
    final now = profile.company(last.company?.slug);
    if (now != null && now.sameRight(last.company!)) {
      _show(profile, now);
      return notifyListeners();
    }
    if (now != null) return _openAccount(now);
  }

  /// On every start and return. No answer never closes anything.
  Future<void> check({bool force = false}) async {
    final profile = _profile;
    if (profile == null ||
        _busy ||
        (_stage != AccountStage.open && _stage != AccountStage.choosing)) {
      return;
    }
    final last = _checkedAt;
    if (!force &&
        !_offline &&
        last != null &&
        DateTime.now().difference(last) < checkEvery) {
      return;
    }
    _checkedAt = DateTime.now();
    final session = _session;
    final AccountProfile fresh;
    try {
      fresh = _shown(
        AccountProfile.fromJson(
          await backend.call(const {'action': 'companies'}),
        ),
      );
    } catch (e) {
      final error = AccountException.from(e);
      // Another account, or a company being opened: that one has the word. So
      // has a new session: this answer is about the one before it.
      if (!identical(_profile, profile) || _busy || session != _session) return;
      if (error.endsSession || error.problem == AccountProblem.agencyOnWeb) {
        _busy = true;
        await _close(error);
        _busy = false;
      } else {
        _offline = true;
      }
      return notifyListeners();
    }
    if (!identical(_profile, profile) || _busy) return;
    _offline = false;
    _profile = fresh;
    unawaited(_keep().catchError((Object _) {}));
    final open = _open?.company;
    if (open != null) {
      final now = fresh.company(open.slug);
      if (now == null) {
        _open = _last = null;
        _error = const AccountException(AccountProblem.companyRemoved);
        _stage = AccountStage.choosing;
      } else if (!now.sameRight(open)) {
        // The token still carries the old right.
        _open = null;
        _stage = AccountStage.choosing;
        notifyListeners();
        return _openAccount(now);
      }
    }
    notifyListeners();
  }

  /// The person's own sign-out. The rep's session, code and waiting receipts
  /// stay as they are.
  Future<void> signOut() async {
    if (_busy) return;
    _busy = true;
    await _close(null);
    _busy = false;
    notifyListeners();
  }

  /// TAG-328: deletes the person's own account on the server; [closeDeleted]
  /// then takes it off the phone. True when all of it is gone. Throws
  /// [AccountException]; the account stays open unless it ended.
  Future<bool> requestDelete(String password) async {
    if (_busy) throw const AccountException(AccountProblem.noAnswer);
    _busy = true;
    try {
      final answer = await backend.call({
        'action': 'deleteSelf',
        'password': password,
      }, to: 'portalJoin');
      return answer['finished'] == true;
    } finally {
      _busy = false;
    }
  }

  /// Counts the sessions that [askOwn] opened in place of the last one.
  int _session = 0;

  /// TAG-395: the person's own details, read or changed in «حسابي». A new
  /// password or number ends every session, and the answer opens this one
  /// again. Throws [AccountException]; the account closes when it ended.
  Future<Map<dynamic, dynamic>> askOwn(Map<String, Object?> data) async {
    if (_busy) throw const AccountException(AccountProblem.noAnswer);
    _busy = true;
    try {
      final answer = await backend.call(data, to: 'portalJoin');
      final token = answer['customToken'];
      if (token is String) {
        _session++;
        try {
          await backend.signIn(token);
        } catch (_) {
          // Changed on the server, and the old session is gone.
          throw const AccountException(AccountProblem.ended);
        }
      }
      return answer;
    } on AccountException catch (e) {
      if (e.endsSession) {
        await _close(e);
        _busy = false;
        notifyListeners();
      }
      rethrow;
    } finally {
      _busy = false;
    }
  }

  /// The same as a sign-out: nothing of the rep is touched.
  Future<void> closeDeleted({bool? finished, AccountException? why}) async {
    _deleted = finished;
    _busy = true;
    await _close(why);
    _busy = false;
    notifyListeners();
  }

  Future<void> _close(AccountException? why) async {
    _profile = null;
    _lastSlug = null;
    _offline = false;
    _error = why;
    try {
      await _wipe();
    } on AccountException {
      // [_toWipe] stays: the next account does not open before it is done.
    }
    try {
      await backend.signOut();
    } catch (e) {
      debugPrint('[Account] sign-out failed: ${e.runtimeType}');
    }
    _open = _last = null;
    _stage = AccountStage.none;
    try {
      await _keep();
    } catch (e) {
      debugPrint('[Account] not kept: ${e.runtimeType}');
    }
  }

  /// Closes the open screens, then removes what they kept on the phone.
  Future<void> _wipe() async {
    if (_open != null) {
      _open = null;
      _stage = AccountStage.choosing;
      notifyListeners();
    }
    final slug = _toWipe;
    if (slug == null) return;
    await _screensClosed();
    try {
      await backend.wipe().timeout(_wipeLimit);
      if (slug.isNotEmpty) await _store.forgetCompany(slug);
    } catch (e) {
      debugPrint('[Account] wipe failed: ${e.runtimeType}');
      throw const AccountException(AccountProblem.notWiped);
    }
    _toWipe = null;
    _last = null;
  }

  Future<void> _keep() => _store.save((
    choice: _choice,
    profile: _profile,
    openSlug: _lastSlug,
    toWipe: _toWipe,
  ));
}

/// Null everywhere but in the phone app (lib/main_rep.dart).
final accountControllerProvider = Provider<AccountController?>((_) => null);
