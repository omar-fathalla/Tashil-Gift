import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/loading_indicator.dart';
import '../../../core/design/widgets/text_fields.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../company_portal/domain/portal_branch_filter.dart';
import '../domain/rep_access.dart';
import 'widgets/rep_app_page.dart';

/// TAG-270: chain, branch, branch code. Once per phone, until the super admin
/// signs it out or the rep changes the branch.
class RepSignInScreen extends ConsumerStatefulWidget {
  const RepSignInScreen({
    super.key,
    required this.onSignedIn,
    this.lastBranch,
    this.signedOut = false,
    this.onBack,
    this.onUseLink,
  });

  /// Called once, with an active access.
  final Future<void> Function(RepAccess access) onSignedIn;

  /// Chosen when the page opens, so only the code is typed again.
  final RepBranch? lastBranch;

  /// The super admin signed this phone out.
  final bool signedOut;

  /// Set when the phone is still signed in to [lastBranch].
  final VoidCallback? onBack;

  /// Dev builds only: the company code or link page.
  final VoidCallback? onUseLink;

  @override
  ConsumerState<RepSignInScreen> createState() => _RepSignInScreenState();
}

class _RepSignInScreenState extends ConsumerState<RepSignInScreen> {
  final _code = TextEditingController();
  final _branchText = TextEditingController();
  RepDirectory? _directory;
  RepAccessException? _loadError;
  RepChain? _chain;
  RepBranch? _branch;
  RepAccessException? _error;
  bool _badLength = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _branchText.addListener(_onBranchText);
    unawaited(_load());
  }

  @override
  void dispose() {
    _code.dispose();
    _branchText.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final directory = await ref.read(repAccessServiceProvider).directory();
      if (!mounted) return;
      final last = widget.lastBranch;
      final chain =
          directory.chain(last?.chainId) ??
          directory.chain(directory.defaultChainId) ??
          (directory.chains.length == 1 ? directory.chains.single : null);
      setState(() {
        _directory = directory;
        _chain = chain;
        _branch = chain?.branches.where((b) => b.id == last?.id).firstOrNull;
      });
    } on RepAccessException catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  void _retry() {
    setState(() => _loadError = null);
    unawaited(_load());
  }

  void _clearError() {
    if (_error == null && !_badLength) return;
    setState(() {
      _error = null;
      _badLength = false;
    });
  }

  void _pickChain(String? id) {
    final chain = _directory?.chain(id);
    if (chain == null || chain.id == _chain?.id) return;
    _code.clear();
    setState(() {
      _chain = chain;
      _branch = null;
      _error = null;
      _badLength = false;
    });
    _branchText.clear();
  }

  void _pickBranch(String? id) => setState(() {
    _branch = _chain?.branches.where((b) => b.id == id).firstOrNull;
    _error = null;
  });

  /// The field is typed in to search: a branch counts only while its whole
  /// name is there.
  void _onBranchText() {
    final text = _branchText.text.trim();
    if (text == (_branch?.name ?? '')) return;
    final hits = _chain?.branches.where((b) => b.name == text).toList();
    final branch = hits?.length == 1 ? hits!.single : null;
    if (branch?.id == _branch?.id) return;
    // The menu also writes its text while it is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _branchText.text.trim() != text) return;
      if (text == _branch?.name) return;
      setState(() => _branch = branch);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _submit() async {
    final branch = _branch;
    if (branch == null || _busy) return;
    final code = cleanRepCode(_code.text);
    if (code == null) {
      setState(() {
        _error = null;
        _badLength = true;
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _badLength = false;
    });
    try {
      final access = await ref
          .read(repAccessServiceProvider)
          .activate(branch.id, code);
      if (!mounted) return;
      await widget.onSignedIn(access);
    } on RepAccessException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _codeError(AppStrings strings) {
    if (_badLength) return strings.repSignInCodeLength;
    return _error?.problem == RepAccessProblem.wrongCode
        ? strings.repSignInWrongCode
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    return RepAppPage(
      body: widget.signedOut
          ? strings.repSignInRevoked
          : strings.repSignInBody,
      onBack: widget.onBack,
      children: [
        ..._content(strings),
        if (widget.onUseLink != null) ...[
          const SizedBox(height: TashilSpacing.sm),
          TextButton(
            onPressed: _busy ? null : widget.onUseLink,
            child: Text(strings.repSignInByLink),
          ),
        ],
      ],
    );
  }

  List<Widget> _content(AppStrings strings) {
    final directory = _directory;
    final loadError = _loadError;
    if (loadError != null || (directory != null && directory.chains.isEmpty)) {
      return [
        RepMessage(
          loadError == null
              ? strings.repSignInNoBranches
              : repAccessErrorText(strings, loadError),
        ),
        const SizedBox(height: TashilSpacing.lg),
        FilledButton(
          style: RepAppPage.wideButton,
          onPressed: () {
            _directory = null;
            _retry();
          },
          child: Text(strings.repSignInRetry),
        ),
      ];
    }
    if (directory == null) {
      return [
        Center(child: LoadingIndicator(semanticsLabel: strings.loading)),
      ];
    }
    final error = _error;
    final chain = _chain;
    return [
      _menu(
        id: E2eIds.repSignInChain,
        key: const ValueKey(E2eIds.repSignInChain),
        label: strings.repSignInChain,
        icon: Icons.storefront_outlined,
        selected: chain?.id,
        options: [for (final c in directory.chains) (c.id, c.name)],
        onSelected: _pickChain,
      ),
      const SizedBox(height: TashilSpacing.lg),
      // One menu per chain: [selected] only counts when the menu is created,
      // or a rebuild would wipe what is being typed.
      _menu(
        id: E2eIds.repSignInBranch,
        key: ValueKey('${E2eIds.repSignInBranch}-${chain?.id}'),
        label: strings.repSignInBranch,
        icon: Icons.location_on_outlined,
        controller: _branchText,
        selected: chain?.id == widget.lastBranch?.chainId
            ? widget.lastBranch?.id
            : null,
        options: [
          for (final b in chain?.branches ?? const <RepBranch>[])
            (b.id, b.name),
        ],
        onSelected: _pickBranch,
      ),
      const SizedBox(height: TashilSpacing.lg),
      Semantics(
        identifier: E2eIds.repSignInCode,
        child: TashilTextField(
          key: const ValueKey(E2eIds.repSignInCode),
          label: strings.repSignInCode,
          controller: _code,
          enabled: !_busy,
          leadingIcon: Icons.key_outlined,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          supportingText: strings.repSignInCodeHint,
          errorText: _codeError(strings),
          onChanged: (_) => _clearError(),
        ),
      ),
      if (error != null && error.problem != RepAccessProblem.wrongCode) ...[
        const SizedBox(height: TashilSpacing.sm),
        RepMessage(repAccessErrorText(strings, error)),
      ],
      const SizedBox(height: TashilSpacing.xl),
      Semantics(
        identifier: E2eIds.repSignInSubmit,
        child: ListenableBuilder(
          listenable: _code,
          builder: (context, _) => FilledButton(
            key: const ValueKey(E2eIds.repSignInSubmit),
            style: RepAppPage.wideButton,
            onPressed: _busy || _branch == null || _code.text.trim().isEmpty
                ? null
                : _submit,
            child: _busy
                ? LoadingIndicator(size: 32, semanticsLabel: strings.loading)
                : Text(strings.repEntrySubmit),
          ),
        ),
      ),
    ];
  }

  Widget _menu({
    required String id,
    required Key key,
    required String label,
    required IconData icon,
    required String? selected,
    required List<(String, String)> options,
    required ValueChanged<String?> onSelected,
    TextEditingController? controller,
  }) {
    final search = controller != null;
    return Semantics(
      identifier: id,
      child: DropdownMenu<String>(
        key: key,
        controller: controller,
        expandedInsets: EdgeInsets.zero,
        enabled: !_busy && options.isNotEmpty,
        enableFilter: search,
        requestFocusOnTap: search,
        menuHeight: TashilSizes.posButtonHeight * 6,
        leadingIcon: Icon(icon),
        label: Text(label),
        initialSelection: selected,
        filterCallback: search
            ? (entries, query) => [
                for (final e in entries)
                  if (PortalBranchOption(
                    id: e.value,
                    name: e.label,
                  ).matchesQuery(query))
                    e,
              ]
            : null,
        onSelected: onSelected,
        dropdownMenuEntries: [
          for (final (value, name) in options)
            DropdownMenuEntry(value: value, label: name),
        ],
      ),
    );
  }
}

/// A short problem or empty message under the logo.
class RepMessage extends StatelessWidget {
  const RepMessage(this.text, {super.key, this.isError = true});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: isError
              ? theme.colorScheme.error
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

String repAccessErrorText(AppStrings strings, RepAccessException error) =>
    switch (error.problem) {
      RepAccessProblem.wrongCode => strings.repSignInWrongCode,
      RepAccessProblem.tooManyTries => strings.repSignInTooMany(
        ((error.retryAfter ?? const Duration(minutes: 1)).inSeconds / 60)
            .ceil()
            .clamp(1, 24 * 60),
      ),
      RepAccessProblem.device => strings.repSignInDevice,
      RepAccessProblem.noAnswer => strings.repSignInNoAnswer,
    };
