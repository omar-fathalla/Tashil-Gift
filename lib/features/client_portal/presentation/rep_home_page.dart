import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../company_portal/domain/portal_branch_filter.dart';
import '../domain/campaign_load_state.dart';
import '../domain/rep_access.dart';
import '../domain/rep_app_host.dart';
import '../domain/rep_branch_store.dart';
import '../domain/rep_entry.dart';
import '../domain/rep_entry_store.dart';
import 'client_receipt_upload_screen.dart';
import 'rep_companies_screen.dart';
import 'rep_sign_in_screen.dart';
import 'rep_start_screen.dart';

/// TAG-239: the rep app's home. The branch sign-in (TAG-270), then the same
/// rep screen as the web link.
class RepHomePage extends ConsumerStatefulWidget {
  const RepHomePage({
    super.key,
    this.store,
    this.repScreen,
    this.allowLink = kIsDevEnv,
  });

  final RepEntryStore? store;

  /// Tests only: stands in for the rep screen.
  @visibleForTesting
  final Widget Function(RepEntry entry, RepAppHost host)? repScreen;

  /// The company code or link page of TAG-239: dev builds only.
  final bool allowLink;

  @override
  ConsumerState<RepHomePage> createState() => _RepHomePageState();
}

class _RepHomePageState extends ConsumerState<RepHomePage> {
  /// A quick look at another app is not a new open.
  static const _statusEvery = Duration(minutes: 1);
  static const _closeRetry = Duration(seconds: 5);

  late final RepEntryStore _store = widget.store ?? RepEntryStore();
  late final AppLifecycleListener _lifecycle;
  final _page = RepPageProbe();
  bool _loading = true;

  RepBranch? _branch;
  bool _signedIn = false;

  /// The super admin signed this phone out.
  bool _signedOut = false;
  bool _changingBranch = false;

  /// The rep asked for the list: a single company is not opened by itself.
  bool _wantsList = false;

  /// The last answer; null while the server is asked.
  List<RepCompany>? _companies;
  RepAccessException? _companiesError;
  DateTime? _askedAt;

  /// Bumped by each sign-in, so an older answer never signs the phone out.
  int _session = 0;
  Timer? _closeTimer;

  RepEntry? _entry;

  /// The open entry is on the phone: it has worked before.
  bool _saved = false;

  /// What was open when the rep asked to change it: back returns to it, and the
  /// phone keeps it, until something else has opened.
  ({RepEntry entry, bool saved})? _before;

  // The dev link page.
  bool _linkPage = false;
  String _typed = '';
  bool _noCampaign = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    unawaited(_load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _closeTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final entry = await _store.load();
    final signIn = await _store.loadSignIn();
    if (!mounted) return;
    setState(() {
      _branch = signIn?.branch;
      _signedIn = signIn?.signedIn ?? false;
      _signedOut = signIn != null && !signIn.signedIn;
      if (_signedIn || widget.allowLink) {
        _entry = entry;
        _saved = entry != null;
      }
      _loading = false;
    });
    if (_signedIn) unawaited(_askStatus());
  }

  // --- Branch sign-in (TAG-270) ---

  /// A scan, a game or a typed customer is on the open rep screen.
  bool get _repIsBusy => _entry != null && !_changingBranch && !_page.mayClose;

  void _onResume() {
    if (!_signedIn || _changingBranch || _repIsBusy) return;
    final askedAt = _askedAt;
    if (askedAt != null && DateTime.now().difference(askedAt) < _statusEvery) {
      return;
    }
    unawaited(_askStatus());
  }

  /// No answer never closes an open rep screen.
  Future<void> _askStatus() async {
    final session = _session;
    _askedAt = DateTime.now();
    try {
      final access = await ref.read(repAccessServiceProvider).status();
      if (!mounted || session != _session) return;
      if (access.state == RepAccessState.active) {
        _onActive(access);
      } else {
        _signOutWhenIdle();
      }
    } on RepAccessException catch (e) {
      if (!mounted || session != _session || _companies != null) return;
      setState(() => _companiesError = e);
    }
  }

  void _onActive(RepAccess access) {
    final open = _entry == null && _companies == null && !_wantsList;
    setState(() {
      _branch = access.branch;
      _companies = access.companies;
      _companiesError = null;
      if (open && access.companies.length == 1) {
        _setCompany(access.companies.single);
      }
    });
    _keep(_store.saveSignIn(access.branch!, signedIn: true));
  }

  void _refreshCompanies() {
    setState(() {
      _companies = null;
      _companiesError = null;
    });
    unawaited(_askStatus());
  }

  Future<void> _onSignedIn(RepAccess access) async {
    final branch = access.branch!;
    _session++;
    _closeTimer?.cancel();
    // Another branch may run other companies.
    await _tryKeep(_store.clear());
    await _tryKeep(_store.saveSignIn(branch, signedIn: true));
    await RepBranchStore().remember(
      PortalBranchOption(id: branch.id, name: branch.name),
    );
    if (!mounted) return;
    setState(() {
      _signedIn = true;
      _signedOut = false;
      _changingBranch = false;
      _before = null;
      _entry = null;
      _saved = false;
      _wantsList = false;
      _companies = null;
      _askedAt = DateTime.now();
    });
    _onActive(access);
  }

  /// What the rep is doing is finished first.
  void _signOutWhenIdle() {
    _closeTimer?.cancel();
    if (_repIsBusy) {
      _closeTimer = Timer(_closeRetry, _signOutWhenIdle);
      return;
    }
    final branch = _branch;
    _session++;
    setState(() {
      _signedIn = false;
      _signedOut = true;
      _changingBranch = false;
      _before = null;
      _entry = null;
      _saved = false;
      _companies = null;
      _companiesError = null;
    });
    _keep(_store.clear());
    if (branch != null) _keep(_store.saveSignIn(branch, signedIn: false));
  }

  void _setCompany(RepCompany company) {
    _entry = RepEntry(slug: company.slug);
    _wantsList = false;
    _saved = false;
  }

  void _changeBranch() => setState(() => _changingBranch = true);

  // --- The dev link page (TAG-239) ---

  void _open(RepEntry entry, String typed) => setState(() {
    _entry = entry;
    _saved = false;
    _typed = typed;
    _noCampaign = false;
  });

  // --- The open company ---

  void _onLoadState(CampaignLoadState state) {
    final entry = _entry;
    if (entry == null || _saved) return;
    if (state == CampaignLoadState.ok) {
      _saved = true;
      _before = null;
      _keep(_store.save(entry));
    } else if (state == CampaignLoadState.noCampaign) {
      // A wrong code: back to the field, with what was typed still in it. After
      // a branch sign-in: back to the branch's companies.
      setState(() {
        _entry = null;
        _noCampaign = !_signedIn;
        _wantsList = _signedIn;
      });
    }
  }

  void _changeCompany() {
    final companies = _companies;
    if (_signedIn &&
        companies?.length == 1 &&
        companies!.single.slug == _entry?.slug) {
      return _changeBranch(); // Nothing else to choose in this branch.
    }
    final entry = _entry;
    setState(() {
      if (entry != null) _before = (entry: entry, saved: _saved);
      _entry = null;
      _saved = false;
      _typed = '';
      _noCampaign = false;
      _linkPage = !_signedIn;
      _wantsList = _signedIn;
      _companiesError = null;
    });
    if (_signedIn) unawaited(_askStatus());
  }

  void _backToOpen() => setState(() {
    final before = _before!;
    _before = null;
    _entry = before.entry;
    _saved = before.saved;
    _wantsList = false;
    _linkPage = false;
    _noCampaign = false;
  });

  void _keep(Future<void> write) => unawaited(_tryKeep(write));

  Future<void> _tryKeep(Future<void> write) async {
    try {
      await write;
    } catch (e) {
      debugPrint('[RepHome] saving on the phone failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(backgroundColor: Theme.of(context).colorScheme.surface);
    }
    final branch = _branch;
    if (_changingBranch) {
      return RepSignInScreen(
        key: const ValueKey('change-branch'),
        onSignedIn: _onSignedIn,
        lastBranch: branch,
        onBack: () => setState(() => _changingBranch = false),
      );
    }
    final entry = _entry;
    if (entry != null) return _repScreen(entry);
    if (_signedIn && branch != null) {
      return RepCompaniesScreen(
        branch: branch,
        companies: _companies,
        error: _companiesError,
        onOpen: (c) => setState(() => _setCompany(c)),
        onRefresh: _refreshCompanies,
        onChangeBranch: _changeBranch,
        onBack: _before == null ? null : _backToOpen,
      );
    }
    if (widget.allowLink && (_linkPage || _noCampaign)) {
      return RepStartScreen(
        onEntry: _open,
        initialText: _typed,
        noCampaign: _noCampaign,
        onBack: _before != null
            ? _backToOpen
            : () => setState(() {
                _linkPage = false;
                _noCampaign = false;
              }),
      );
    }
    return RepSignInScreen(
      key: ValueKey(_session),
      onSignedIn: _onSignedIn,
      lastBranch: branch,
      signedOut: _signedOut,
      onUseLink: widget.allowLink
          ? () => setState(() => _linkPage = true)
          : null,
    );
  }

  Widget _repScreen(RepEntry entry) {
    final host = RepAppHost(
      onLoadState: _onLoadState,
      onChangeCompany: _changeCompany,
      page: _page,
    );
    return widget.repScreen?.call(entry, host) ??
        ClientReceiptUploadScreen(
          key: ValueKey(entry),
          companySlug: entry.slug,
          initialEventId: entry.eventId.isEmpty ? null : entry.eventId,
          appHost: host,
        );
  }
}
