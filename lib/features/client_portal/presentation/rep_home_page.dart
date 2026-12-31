import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/branch_device_copy.dart';
import '../../../core/services/company_gifts_service.dart';
import '../../../core/services/rep_campaign_source.dart';
import '../../app_account/domain/account_controller.dart';
import '../../app_account/domain/account_models.dart';
import '../../app_account/presentation/account_choices.dart';
import '../../app_account/presentation/account_sign_in_form.dart';
import '../../company_portal/domain/portal_branch_filter.dart';
import '../domain/branch_logs.dart';
import '../domain/campaign_load_state.dart';
import '../domain/rep_access.dart';
import '../domain/rep_app_host.dart';
import '../domain/rep_app_links.dart';
import '../domain/rep_app_update.dart';
import '../domain/rep_branch_store.dart';
import '../domain/rep_entry.dart';
import '../domain/rep_entry_store.dart';
import '../domain/rep_queue.dart';
import 'client_receipt_upload_screen.dart';
import 'rep_companies_screen.dart';
import 'rep_sign_in_screen.dart';
import 'rep_start_screen.dart';
import 'rep_update_screen.dart';
import 'widgets/change_company_dialog.dart';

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

  /// TAG-317: the company of the code; null when it is not known.
  RepSignInCompany? _company;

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
    _links?.waiting.addListener(_followLink);
    _queue?.opened.addListener(_openKeptCompany);
    _queue?.retake.addListener(_openKeptCompany);
    // TAG-277: a campaign was stopped, so the saved list is old.
    _source?.onRefused = () {
      if (mounted && _signedIn) unawaited(_askStatus());
    };
    unawaited(_load());
  }

  @override
  void dispose() {
    _links?.waiting.removeListener(_followLink);
    _queue?.opened.removeListener(_openKeptCompany);
    _queue?.retake.removeListener(_openKeptCompany);
    _source?.onRefused = null;
    _linkTimer?.cancel();
    _lifecycle.dispose();
    _closeTimer?.cancel();
    _updateTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final entry = await _store.load();
    final signIn = await _store.loadSignIn();
    final campaigns = await _store.loadCampaigns();
    await _update?.load();
    if (!mounted) return;
    if (signIn != null && signIn.signedIn) _tellSource(signIn.branch, campaigns);
    setState(() {
      _mustUpdate = _update?.required ?? false;
      _branch = signIn?.branch;
      _company = signIn?.company;
      _signedIn = signIn?.signedIn ?? false;
      _signedOut = signIn != null && !signIn.signedIn && !signIn.byRep;
      if (_signedIn || widget.allowLink) {
        _entry = entry;
        _saved = entry != null;
      }
      _loading = false;
    });
    _queue?.signedInCompany = _company?.slug;
    if (!_signedIn) _forgetLogs();
    unawaited(_checkUpdate());
    if (_signedIn) unawaited(_askStatus());
    unawaited(_followLink());
  }

  late final RepQueue? _queue = ref.read(repQueueProvider);

  /// TAG-271: a kept receipt of another company opens that company first.
  /// The rep screen takes the receipt itself when it is of its own company.
  /// The queue opens none of a company that is not the code's (TAG-317).
  void _openKeptCompany() => scheduleMicrotask(() {
    if (!mounted) return;
    // TAG-270: a phone that was signed out opens nothing.
    if (!_signedIn && !widget.allowLink) return;
    final slug =
        _queue?.opened.value?.companySlug ?? _queue?.retake.value?.companySlug;
    if (slug == null || slug.toLowerCase() == _entry?.slug) return;
    _open(RepEntry(slug: slug.toLowerCase()), slug);
  });

  /// TAG-383: the receipts lists kept on the phone are of one sign-in: they go
  /// with it, and with another branch or company.
  void _forgetLogs() => _keep(ref.read(branchLogsProvider)?.clear() ?? Future.value());

  // --- Branch sign-in (TAG-270) ---

  /// A scan, a game or a typed customer is on the open rep screen.
  bool get _repIsBusy =>
      _entry != null &&
      !_changingBranch &&
      (CompanyGiftsService.claimOnTheWay || !_page.mayClose);

  void _onResume() {
    unawaited(_checkUpdate());
    if (!_signedIn || _changingBranch || _repIsBusy) return;
    final askedAt = _askedAt;
    if (askedAt != null && DateTime.now().difference(askedAt) < _statusEvery) {
      return;
    }
    unawaited(_askStatus());
  }

  /// TAG-277: the campaigns the rep page follows, with this branch's stock.
  late final RepCampaignSource? _source = ref.read(repCampaignSourceProvider);

  void _tellSource(RepBranch branch, Map<String, List<String>> campaigns) =>
      _source?.signedIn((id: branch.id, name: branch.name), campaigns);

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
    final campaigns = {for (final c in access.companies) c.slug: c.campaignIds};
    _tellSource(access.branch!, campaigns);
    if (_branch?.id != access.branch!.id || (_company != null && _company!.slug != access.company?.slug)) {
      _forgetLogs();
    }
    _queue?.signedInCompany = access.company?.slug;
    setState(() {
      _branch = access.branch;
      _company = access.company;
      _companies = access.companies;
      _companiesError = null;
      if (open && access.companies.length == 1) {
        _setCompany(access.companies.single);
      }
    });
    _keep(
      _store.saveSignIn(
        access.branch!,
        signedIn: true,
        company: access.company,
        campaigns: campaigns,
      ),
    );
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
    _forgetLogs();
    // Another code is of another branch or company.
    await _tryKeep(_store.clear());
    await _tryKeep(
      _store.saveSignIn(branch, signedIn: true, company: access.company),
    );
    await BranchDeviceCopy().forgetAll();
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
    unawaited(_followLink());
  }

  /// What the rep is doing is finished first.
  void _signOutWhenIdle() {
    _closeTimer?.cancel();
    if (_repIsBusy) {
      _closeTimer = Timer(_closeRetry, _signOutWhenIdle);
      return;
    }
    _leaveBranch(byRep: false);
  }

  /// TAG-314: the rep's own sign-out, on this phone only. The session (uid)
  /// and the kept receipts stay, and they are still sent.
  Future<RepSignOutResult> _signOut(bool Function() leave) async {
    try {
      await ref.read(repAccessServiceProvider).status();
    } on RepAccessException {
      // Signing in again needs the server too.
      return RepSignOutResult.offline;
    }
    if (!mounted || !_signedIn) return RepSignOutResult.done;
    if (CompanyGiftsService.claimOnTheWay || !leave()) {
      return RepSignOutResult.busy;
    }
    _leaveBranch(byRep: true);
    return RepSignOutResult.done;
  }

  void _leaveBranch({required bool byRep}) {
    final branch = _branch;
    _session++;
    _source?.signedOut();
    _forgetLogs();
    _queue?.signedInCompany = null;
    _closeTimer?.cancel();
    setState(() {
      _signedIn = false;
      _signedOut = !byRep;
      _changingBranch = false;
      _before = null;
      _entry = null;
      _saved = false;
      _company = null;
      _companies = null;
      _companiesError = null;
      _linkPage = false;
      _noCampaign = false;
    });
    _keep(_store.clear());
    unawaited(BranchDeviceCopy().forgetAll());
    if (branch != null) {
      _keep(_store.saveSignIn(branch, signedIn: false, byRep: byRep));
    }
  }

  void _setCompany(RepCompany company) {
    _entry = RepEntry(slug: company.slug);
    _wantsList = false;
    _saved = false;
  }

  void _changeBranch() => setState(() => _changingBranch = true);

  // --- Versions (TAG-245) ---

  late final RepAppUpdate? _update = ref.read(repAppUpdateProvider);
  Timer? _updateTimer;
  bool _mustUpdate = false;
  bool _offering = false;

  Future<void> _checkUpdate() async {
    final update = _update;
    if (update == null) return;
    await update.check();
    if (mounted) _showUpdate(update);
  }

  /// What the rep is doing is finished first.
  void _showUpdate(RepAppUpdate update) {
    _updateTimer?.cancel();
    if (update.required == _mustUpdate && update.offer == null) return;
    if (_repIsBusy || _offering || _loading) {
      _updateTimer = Timer(_closeRetry, () => _showUpdate(update));
      return;
    }
    if (update.required != _mustUpdate) {
      setState(() => _mustUpdate = update.required);
    }
    if (update.offer != null) unawaited(_offerUpdate(update));
  }

  Future<void> _offerUpdate(RepAppUpdate update) async {
    _offering = true;
    final yes = await offerRepAppUpdate(context, AppStrings.of(ref));
    _offering = false;
    await update.offered();
    if (yes) await openRepAppStore();
  }

  // --- Links (TAG-244), and the dev link page (TAG-239) ---

  late final RepAppLinks? _links = ref.read(repAppLinksProvider);
  final RepPageActivity _activity = RepPageActivity();
  Timer? _linkTimer;
  bool _askingLink = false;

  /// TAG-244: opens the link the app was opened with. A receipt that was
  /// started is only left when the rep says so, and one that is being saved
  /// or claimed is never left: the link waits.
  Future<void> _followLink() async {
    final links = _links;
    final link = links?.waiting.value;
    if (links == null || link == null || _loading || _askingLink) return;
    // TAG-270: the branch sign-in comes first; the link waits for it.
    if (!_signedIn && !widget.allowLink) return;
    _linkTimer?.cancel();
    if (link != _entry && _entry != null) {
      bool covered() => ModalRoute.of(context)?.isCurrent == false;
      bool mustWait() =>
          CompanyGiftsService.claimOnTheWay || (_activity.saving && !covered());
      void later() => _linkTimer = Timer(
        const Duration(milliseconds: 500),
        () => unawaited(_followLink()),
      );
      if (mustWait()) return later();
      // A page above this one is a game or a list the rep opened.
      if (_activity.started || covered()) {
        _askingLink = true;
        final leave = await confirmOpenLink(context, AppStrings.of(ref));
        _askingLink = false;
        if (!mounted) return;
        // Another link came while this one was being asked about.
        if (links.waiting.value != link) return _followLink();
        if (!leave) return links.done();
        if (mustWait()) return later();
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
    links.done();
    if (link != _entry) _open(link, link.slug);
  }

  void _open(RepEntry entry, String typed) => setState(() {
    _entry = entry;
    _saved = false;
    _changingBranch = false;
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
      _queue?.opened.value = null;
      _queue?.retake.value = null;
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
    unawaited(BranchDeviceCopy().forgetAll());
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
    if (_mustUpdate) return const RepUpdateScreen();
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
        companyName: _company?.name ?? '',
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
    final account = _account;
    if (account == null) return _repSignIn(branch, null);
    return ListenableBuilder(
      listenable: account,
      builder: (context, _) => account.choice == AccountChoice.rep
          ? _repSignIn(branch, AccountChoices(account: account))
          : AccountSignInForm(account: account),
    );
  }

  /// TAG-324: a company or marketing person signs in from the same page.
  late final AccountController? _account = ref.read(accountControllerProvider);

  Widget _repSignIn(RepBranch? branch, Widget? choices) {
    return RepSignInScreen(
      key: ValueKey(_session),
      choices: choices,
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
      onSignOut: _signedIn ? _signOut : null,
      page: _page,
      activity: _activity,
      queue: _queue,
      byCompany: !_signedIn,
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
