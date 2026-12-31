import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/retail_chains_service.dart';
import '../data/branch_codes_service.dart';

/// TAG-270: the rep app's sign-in codes, by company (TAG-317), chain and
/// branch. Super admin only.
class BranchCodesScreen extends ConsumerStatefulWidget {
  const BranchCodesScreen({super.key});

  @override
  ConsumerState<BranchCodesScreen> createState() => _BranchCodesScreenState();
}

class _BranchCodesScreenState extends ConsumerState<BranchCodesScreen> {
  static const double _sideBySide = 900;
  static const double _oneLineRow = 640;
  static const _companyKey = 'branch_codes_company';
  static const _chainKey = 'branch_codes_chain';

  /// Each refresh reads every branch and code: not more often than this.
  static const _refreshEvery = Duration(seconds: 60);

  AppStrings get _strings => AppStrings.of(ref);
  ColorScheme get _colors => Theme.of(context).colorScheme;
  TextTheme get _text => Theme.of(context).textTheme;
  BranchCodesService get _service => ref.read(branchCodesServiceProvider);

  BranchCodes? _data;
  String? _chainId;

  /// Only what the person picked, here or last time on this device. The
  /// server's own first company is never taken: codes were once made for the
  /// wrong one that way (TAG-380).
  String? _company;
  bool _failed = false;

  /// The server answered and said no: not a network problem.
  bool _refused = false;

  /// One action at a time; the buttons wait.
  bool _busy = false;
  int _request = 0;
  bool _loading = false;
  late final Timer _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onShow: _refresh);
    _timer = Timer.periodic(_refreshEvery, (_) => _refresh());
    unawaited(_open());
  }

  @override
  void dispose() {
    _timer.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _company = prefs.getString(_companyKey);
      _chainId = prefs.getString(_chainKey);
    } catch (e) {
      debugPrint('[BranchCodes] last choice not read: $e');
    }
    if (mounted) await _load();
  }

  void _remember(String key, String value) => unawaited(
    SharedPreferences.getInstance()
        .then((p) => p.setString(key, value))
        .then<void>(
          (_) {},
          onError: (Object e) =>
              debugPrint('[BranchCodes] choice not saved: $e'),
        ),
  );

  /// The phones count, without a sign: a failure keeps the last numbers.
  void _refresh() {
    final state = WidgetsBinding.instance.lifecycleState;
    if (_busy || _loading || _failed || _data == null) return;
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      return;
    }
    // Not under an open dialog.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    unawaited(_load(quiet: true));
  }

  Future<void> _load({bool quiet = false}) async {
    final request = ++_request;
    _loading = true;
    try {
      final data = await _service.status(
        chainId: _chainId,
        companySlug: _company,
      );
      if (!mounted || request != _request) return;
      if (data.chains.isNotEmpty &&
          data.chains.every((c) => c.id != data.chainId)) {
        // The chain picked last time was deleted.
        _chainId = null;
        return await _load(quiet: quiet);
      }
      setState(() {
        _data = data;
        _chainId = data.chainId;
        // Another company in the answer: the one picked is gone. Pick again.
        if (data.companySlug != _company) _company = null;
        _failed = false;
      });
    } catch (e) {
      debugPrint('[BranchCodes] load failed: $e');
      if (quiet || !mounted || request != _request) return;
      setState(() {
        _failed = true;
        _refused =
            e is FirebaseFunctionsException &&
            const {'unauthenticated', 'permission-denied'}.contains(e.code);
      });
    } finally {
      if (request == _request) _loading = false;
    }
  }

  void _pickChain(String id) {
    if (id == _chainId || _busy) return;
    setState(() {
      _chainId = id;
      _failed = false;
    });
    _remember(_chainKey, id);
    unawaited(_load());
  }

  void _pickCompany(String slug) {
    if (slug == _company || _busy) return;
    setState(() {
      _company = slug;
      _failed = false;
    });
    _remember(_companyKey, slug);
    unawaited(_load());
  }

  /// The company shown and its campaigns, for the page and every dialog.
  _Company get _shown => (
    name: _data!.companies.where((c) => c.slug == _company).firstOrNull?.name ?? '',
    campaigns: _data!.campaigns,
  );

  /// Runs [action], then reads the page again whatever happened.
  Future<T?> _run<T>(Future<T> Function() action) async {
    if (_busy) return null;
    setState(() => _busy = true);
    try {
      return await action();
    } catch (e) {
      debugPrint('[BranchCodes] action failed: $e');
      if (mounted) _say(_errorText(e));
      return null;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        unawaited(_load());
      }
    }
  }

  /// A lost answer may have made the code: say so instead of "failed".
  String _errorText(Object e) {
    if (e is TimeoutException) return _strings.branchCodesUnsure;
    if (e is! FirebaseFunctionsException) return _strings.branchCodesFailed;
    return switch (e.code) {
      'deadline-exceeded' ||
      'unavailable' ||
      'internal' ||
      'unknown' => _strings.branchCodesUnsure,
      'not-found' ||
      'resource-exhausted' => e.message ?? _strings.branchCodesFailed,
      _ => _strings.branchCodesFailed,
    };
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _create(CodesBranch branch) async {
    final company = _company!, shown = _shown;
    var signOutAll = false;
    if (branch.state == BranchCodeState.active) {
      final answer = await showDialog<bool>(
        context: context,
        builder: (_) => _NewCodeDialog(branch: branch, company: shown),
      );
      if (answer == null || !mounted) return;
      signOutAll = answer;
    } else if (!await _confirm(
      title: _strings.branchCodesFirstTitle(branch.name),
      company: shown,
      yes: _strings.branchCodesMakeFor(shown.name),
    )) {
      return;
    }
    final made = await _run(
      () => _service.create(
        branch.id,
        companySlug: company,
        signOutAll: signOutAll,
      ),
    );
    if (made == null || !mounted) return;
    await _show([made], shown);
  }

  String get _chainTitle =>
      _data!.chains.where((c) => c.id == _chainId).firstOrNull?.title ?? '';

  /// Asks before a change, with the company in large text.
  Future<bool> _confirm({
    required String title,
    required _Company company,
    required String yes,
    String? body,
  }) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CompanyHead(company),
              if (body != null) ...[const SizedBox(height: 16), Text(body)],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_strings.branchCodesCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(yes),
          ),
        ],
      ),
    );
    return answer == true && mounted;
  }

  Future<void> _stopAll(int codes, int phones) async {
    final chainId = _chainId!, company = _company!, shown = _shown;
    final yes = await _confirm(
      title: _strings.branchCodesStopAllTitle,
      company: shown,
      body: _strings.branchCodesStopAllBody(codes, phones, _chainTitle),
      yes: _strings.branchCodesStopFor(shown.name),
    );
    if (!yes) return;
    final done = await _run(
      () => _service.disableAll(chainId, companySlug: company),
    );
    if (done == null || !mounted || done.failed == 0) return;
    _say(_strings.branchCodesNotStopped(done.failed));
  }

  Future<void> _createMissing(int missing) async {
    final chainId = _chainId!;
    final company = _company!, shown = _shown;
    final yes = await _confirm(
      title: _strings.branchCodesMissingTitle,
      company: shown,
      body: _strings.branchCodesMissingBody(missing, _chainTitle),
      yes: _strings.branchCodesMakeFor(shown.name),
    );
    if (!yes) return;
    final made = await _run(
      () => _service.createMissing(chainId, companySlug: company),
    );
    if (made == null || !mounted) return;
    if (made.failed > 0) _say(_strings.branchCodesSomeFailed(made.failed));
    if (made.codes.isNotEmpty) {
      await _show(made.codes, shown, many: true);
    }
  }

  Future<void> _show(
    List<NewBranchCode> codes,
    _Company company, {
    bool many = false,
  }) => showDialog<void>(
    context: context,
    // A tap outside must not lose a code that is being copied.
    barrierDismissible: false,
    builder: (_) => _CodesDialog(codes: codes, company: company, many: many),
  );

  Future<void> _showAgain(CodesBranch branch) async {
    final company = _company!, shown = _shown;
    if (!branch.canShow) return _say(_strings.branchCodesNotYet);
    final code = await _run(
      () => _service.show(branch.id, companySlug: company),
    );
    if (code == null || !mounted) return;
    await _show([code], shown);
  }

  Future<void> _stop(CodesBranch branch) async {
    final company = _company!;
    final yes = await _confirm(
      title: _strings.branchCodesStopTitle(branch.name),
      company: _shown,
      body: _strings.branchCodesStopBody,
      yes: _strings.branchCodesStop,
    );
    if (!yes) return;
    await _run(() => _service.disable(branch.id, companySlug: company));
  }

  Future<void> _rename(CodesChain chain) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: chain.nameEn),
    );
    if (name == null || name == chain.nameEn || !mounted) return;
    await _run(
      () => ref.read(retailChainsServiceProvider).setChainNameEn(chain.id, name),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The server refuses anyone else too.
    if (!ref.watch(isSuperAdminProvider)) return const SizedBox.shrink();
    final data = _data;
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= _sideBySide;
          return SingleChildScrollView(
            padding: EdgeInsets.all(wide ? 24 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(),
                const SizedBox(height: 16),
                if (data == null)
                  _failed ? _error() : const Center(child: CircularProgressIndicator())
                else if (data.chains.isEmpty)
                  Text(_strings.branchCodesNoChains, textAlign: TextAlign.center)
                else if (data.companies.isEmpty)
                  Text(_strings.branchCodesNoCompanies, textAlign: TextAlign.center)
                else if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 320,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _companyMenu(data),
                            const SizedBox(height: 16),
                            _chains(data),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _company == null ? _pickFirst() : _branches(data),
                      ),
                    ],
                  )
                else ...[
                  _companyMenu(data),
                  const SizedBox(height: 16),
                  if (_company == null)
                    _pickFirst()
                  else ...[
                    _chainMenu(data),
                    const SizedBox(height: 16),
                    _branches(data),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _header() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _strings.branchCodesTitle,
              style: _text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              _strings.branchCodesSubtitle,
              style: _text.bodyMedium?.copyWith(color: _colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
      IconButton(
        tooltip: _strings.branchCodesRefresh,
        onPressed: _busy ? null : _load,
        icon: const Icon(Icons.refresh_rounded),
      ),
    ],
  );

  Widget _error() => Column(
    children: [
      Text(
        _refused ? _strings.branchCodesRefused : _strings.repSignInNoAnswer,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 16),
      FilledButton.tonal(
        onPressed: () {
          setState(() => _failed = false);
          unawaited(_load());
        },
        child: Text(_strings.repSignInRetry),
      ),
    ],
  );

  Widget _card(Widget child) => Material(
    color: _colors.surfaceContainerLow,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: _colors.outlineVariant),
    ),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );

  Widget _chains(BranchCodes data) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _strings.branchCodesChains,
          style: _text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        for (final c in data.chains)
          ListTile(
            key: ValueKey('codes-chain-${c.id}'),
            selected: c.id == _chainId,
            selectedTileColor: _colors.secondaryContainer,
            selectedColor: _colors.onSecondaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            leading: const Icon(Icons.apartment_rounded),
            title: Text(c.title),
            subtitle: _chainNotes(c, data),
            trailing: Text(_strings.branchCodesBranches(c.branches)),
            onTap: () => _pickChain(c.id),
          ),
      ],
    ),
  );

  Widget? _chainNotes(CodesChain c, BranchCodes data) {
    final notes = [
      if (c.nameEn.isNotEmpty) c.name,
      if (c.id == data.defaultChainId) _strings.branchCodesFirst,
    ];
    return notes.isEmpty ? null : Text(notes.join('\n'));
  }

  Widget _companyMenu(BranchCodes data) => DropdownMenu<String>(
    key: const ValueKey('codes-company-menu'),
    expandedInsets: EdgeInsets.zero,
    menuHeight: 400,
    enabled: !_busy,
    requestFocusOnTap: false,
    leadingIcon: const Icon(Icons.business_center_outlined),
    label: Text(_strings.branchCodesCompany),
    initialSelection: _company,
    onSelected: (slug) {
      if (slug != null) _pickCompany(slug);
    },
    dropdownMenuEntries: [
      for (final c in data.companies)
        DropdownMenuEntry(
          value: c.slug,
          label: c.running ? c.name : _strings.branchCodesIdleCompany(c.name),
        ),
    ],
  );

  Widget _chainMenu(BranchCodes data) => DropdownMenu<String>(
    key: const ValueKey('codes-chain-menu'),
    expandedInsets: EdgeInsets.zero,
    enabled: !_busy,
    requestFocusOnTap: false,
    leadingIcon: const Icon(Icons.apartment_rounded),
    label: Text(_strings.repSignInChain),
    initialSelection: _chainId,
    onSelected: (id) {
      if (id != null) _pickChain(id);
    },
    dropdownMenuEntries: [
      for (final c in data.chains) DropdownMenuEntry(value: c.id, label: c.title),
    ],
  );

  Widget _pickFirst() => _card(
    Text(
      _strings.branchCodesPick,
      textAlign: TextAlign.center,
      style: _text.titleMedium,
    ),
  );

  Widget _branches(BranchCodes data) {
    final chain = data.chains.where((c) => c.id == _chainId).firstOrNull;
    if (chain == null) return const SizedBox.shrink();
    // The rows of what was picked before are never shown under this choice.
    final loaded = data.chainId == _chainId && data.companySlug == _company;
    final missing = loaded
        ? data.rows
              .where((r) => r.running && r.state == BranchCodeState.none)
              .length
        : 0;
    final active = [
      if (loaded) ...data.rows.where((r) => r.state == BranchCodeState.active),
    ];
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (loaded) ...[
            _CompanyHead(_shown),
            const SizedBox(height: 8),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      chain.title,
                      style: _text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _strings.branchCodesNameTitle,
                    onPressed: _busy ? null : () => _rename(chain),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  if (chain.id == data.defaultChainId)
                    Tooltip(
                      message: _strings.branchCodesFirst,
                      child: Icon(Icons.star_rounded, color: _colors.primary),
                    )
                  else
                    IconButton(
                      tooltip: _strings.branchCodesMakeFirst,
                      onPressed: _busy
                          ? null
                          : () => _run(() => _service.setDefaultChain(chain.id)),
                      icon: const Icon(Icons.star_outline_rounded),
                    ),
                ],
              ),
              if (active.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _stopAll(
                          active.length,
                          active.fold(0, (sum, r) => sum + r.phones),
                        ),
                  icon: const Icon(Icons.block),
                  label: Text(_strings.branchCodesStopAll),
                ),
              if (missing > 0)
                FilledButton.icon(
                  onPressed: _busy ? null : () => _createMissing(missing),
                  icon: const Icon(Icons.add),
                  label: Text(_strings.branchCodesCreateMissing(missing)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_busy) const LinearProgressIndicator(),
          if (_failed)
            Padding(padding: const EdgeInsets.all(16), child: _error())
          else if (!loaded)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (data.rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                _strings.branchCodesNoBranches,
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final r in data.rows) ...[const Divider(height: 1), _row(r)],
        ],
      ),
    );
  }

  Widget _row(CodesBranch r) {
    final active = r.state == BranchCodeState.active;
    final name = Row(
      children: [
        const Icon(Icons.storefront_outlined, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(r.name, style: _text.titleMedium)),
      ],
    );
    final phones = Text(
      active ? _strings.branchCodesPhones(r.phones) : '',
      style: _text.bodyMedium,
    );
    final stop = TextButton.icon(
      onPressed: _busy ? null : () => _stop(r),
      icon: const Icon(Icons.block),
      label: Text(_strings.branchCodesStop),
    );
    final show = TextButton.icon(
      onPressed: _busy ? null : () => _showAgain(r),
      icon: const Icon(Icons.visibility_outlined),
      label: Text(_strings.branchCodesShow),
    );
    final create = active
        ? OutlinedButton(
            onPressed: _busy ? null : () => _create(r),
            child: Text(_strings.branchCodesNew),
          )
        : FilledButton.tonal(
            // The admin theme paints every filled button in the primary colour.
            style: FilledButton.styleFrom(
              backgroundColor: _colors.secondaryContainer,
              foregroundColor: _colors.onSecondaryContainer,
            ),
            onPressed: _busy ? null : () => _create(r),
            child: Text(_strings.branchCodesCreate),
          );
    return Padding(
      key: ValueKey('codes-branch-${r.id}'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) => box.maxWidth >= _oneLineRow
                ? Row(
                    children: [
                      Expanded(flex: 3, child: name),
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: _pill(r.state),
                        ),
                      ),
                      Expanded(flex: 2, child: phones),
                      if (active) ...[show, stop],
                      const SizedBox(width: 8),
                      SizedBox(width: 136, child: create),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: name),
                          _pill(r.state),
                        ],
                      ),
                      if (active)
                        Padding(
                          // Under the name, after its icon.
                          padding: const EdgeInsetsDirectional.only(start: 32),
                          child: phones,
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [if (active) ...[show, stop], create],
                      ),
                    ],
                  ),
          ),
          if (active && !r.running)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _strings.branchCodesNotRunning,
                style: _text.bodySmall?.copyWith(
                  color: _colors.onSurfaceVariant,
                ),
              ),
            ),
          if (r.activeCodes > 1)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _strings.branchCodesTwoCodes,
                style: _text.bodySmall?.copyWith(color: _colors.error),
              ),
            ),
        ],
      ),
    );
  }

  Widget _pill(BranchCodeState state) {
    final (label, back, front) = switch (state) {
      BranchCodeState.active => (
        _strings.branchCodesOn,
        _colors.primaryContainer,
        _colors.onPrimaryContainer,
      ),
      BranchCodeState.disabled => (
        _strings.branchCodesOff,
        _colors.errorContainer,
        _colors.onErrorContainer,
      ),
      BranchCodeState.none => (
        _strings.branchCodesNone,
        _colors.surfaceContainerHighest,
        _colors.onSurfaceVariant,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: back,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(label, style: _text.labelLarge?.copyWith(color: front)),
      ),
    );
  }
}

typedef _Company = ({String name, List<String> campaigns});

/// Whose codes these are, in large text: a code belongs to one company.
class _CompanyHead extends ConsumerWidget {
  const _CompanyHead(this.company);

  final _Company company;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          company.name,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          AppStrings.of(ref).branchCodesCampaigns(company.campaigns),
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Pops with "sign every phone out"; null when cancelled.
class _NewCodeDialog extends ConsumerStatefulWidget {
  const _NewCodeDialog({required this.branch, required this.company});

  final CodesBranch branch;
  final _Company company;

  @override
  ConsumerState<_NewCodeDialog> createState() => _NewCodeDialogState();
}

class _NewCodeDialogState extends ConsumerState<_NewCodeDialog> {
  bool _signOutAll = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final phones = widget.branch.phones;
    return AlertDialog(
      scrollable: true,
      title: Text(strings.branchCodesNewTitle(widget.branch.name)),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CompanyHead(widget.company),
            const SizedBox(height: 8),
            Text(
              [
                strings.branchCodesOldStops,
                if (phones > 0) strings.branchCodesSignedIn(phones),
              ].join(' '),
            ),
            // Nobody seen for 30 days can still be signed in, so the choice
            // stays even at zero.
            const SizedBox(height: 8),
            RadioGroup<bool>(
              groupValue: _signOutAll,
              onChanged: (v) => setState(() => _signOutAll = v ?? false),
              child: Column(
                children: [
                  RadioListTile(
                    value: false,
                    title: Text(strings.branchCodesStay),
                    subtitle: Text(strings.branchCodesStayWhy),
                  ),
                  RadioListTile(
                    value: true,
                    title: Text(strings.branchCodesLeave),
                    subtitle: Text(strings.branchCodesLeaveWhy),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.branchCodesCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _signOutAll),
          child: Text(strings.branchCodesMake),
        ),
      ],
    );
  }
}

class _CodesDialog extends ConsumerStatefulWidget {
  const _CodesDialog({
    required this.codes,
    required this.company,
    required this.many,
  });

  final List<NewBranchCode> codes;
  final _Company company;
  final bool many;

  @override
  ConsumerState<_CodesDialog> createState() => _CodesDialogState();
}

class _CodesDialogState extends ConsumerState<_CodesDialog> {
  bool _copied = false;

  Future<void> _copy() async {
    final text = widget.many
        ? [
            widget.company.name,
            for (final c in widget.codes) '${c.name}: ${c.code}',
          ].join('\n')
        : widget.codes.single.code;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) setState(() => _copied = true);
    } catch (e) {
      // The browser refused: the code is on screen and can be selected.
      debugPrint('[BranchCodes] copy failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AlertDialog(
      icon: const Icon(Icons.key_rounded),
      title: Text(
        widget.many
            ? strings.branchCodesAllTitle
            : strings.branchCodesOneTitle(widget.codes.single.name),
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CompanyHead(widget.company),
              const SizedBox(height: 8),
              if (widget.many)
                for (final c in widget.codes)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(child: Text(c.name)),
                        SelectableText(
                          c.code,
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SelectableText(
                    widget.codes.single.code,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                widget.many
                    ? strings.branchCodesOnceAll
                    : strings.branchCodesOnce,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.branchCodesDone),
        ),
        FilledButton.icon(
          onPressed: _copy,
          icon: Icon(_copied ? Icons.check : Icons.copy),
          label: Text(
            _copied ? strings.branchCodesCopied : strings.branchCodesCopy,
          ),
        ),
      ],
    );
  }
}

/// Pops with the new English name; null when cancelled.
class _NameDialog extends ConsumerStatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  ConsumerState<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends ConsumerState<_NameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _name.text.trim());

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    return AlertDialog(
      title: Text(strings.branchCodesNameTitle),
      content: TextField(
        controller: _name,
        autofocus: true,
        textDirection: TextDirection.ltr,
        maxLength: 60,
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: strings.branchCodesNameTitle,
          helperText: strings.branchCodesNameHint,
          helperMaxLines: 2,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.branchCodesCancel),
        ),
        FilledButton(onPressed: _save, child: Text(strings.branchCodesSave)),
      ],
    );
  }
}
