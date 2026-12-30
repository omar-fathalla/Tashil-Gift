import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/m3_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/dialogs.dart';
import '../../../core/design/widgets/loading_indicator.dart';
import '../../../core/design/widgets/menus.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../client_portal/domain/rep_app_update.dart';
import '../../client_portal/presentation/widgets/rep_message.dart';
import '../../client_portal/presentation/rep_update_screen.dart';
import '../../client_portal/presentation/widgets/rep_app_page.dart';
import '../domain/account_controller.dart';
import '../domain/account_models.dart';
import 'account_delete_dialog.dart';
import 'account_screens.dart';
import 'account_sign_in_form.dart' show accountErrorText;
import 'marketing_parts.dart' show MarketingBranchTitle;

/// TAG-324: a signed-in company or marketing person: the list of companies, or
/// the open one under its header.
class AccountHomePage extends ConsumerStatefulWidget {
  const AccountHomePage({super.key, required this.account});

  final AccountController account;

  @override
  ConsumerState<AccountHomePage> createState() => _AccountHomePageState();
}

class _AccountHomePageState extends ConsumerState<AccountHomePage> {
  AccountController get _account => widget.account;
  late final RepAppUpdate? _update = ref.read(repAppUpdateProvider);
  late final AppLifecycleListener _lifecycle;
  bool _mustUpdate = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_checkUpdate()),
    );
    _account.unsaved.addListener(_showUpdate);
    unawaited(_checkUpdate());
  }

  @override
  void dispose() {
    _account.unsaved.removeListener(_showUpdate);
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _checkUpdate() async {
    final update = _update;
    if (update == null) return;
    await update.load();
    _showUpdate();
    await update.check();
    _showUpdate();
  }

  /// What was typed is saved or dropped first.
  void _showUpdate() {
    final must = _update?.required ?? false;
    if (!mounted || must == _mustUpdate || _account.unsaved.value) return;
    setState(() => _mustUpdate = must);
  }

  /// True when nothing typed would be lost, or the person agreed.
  Future<bool> _mayLeave() async {
    if (!_account.unsaved.value) return true;
    final strings = AppStrings.of(ref);
    final leave = await showTashilDialog<bool>(
      context: context,
      // This context is above the scope of the page.
      builder: (c) => M3Scope(
        child: AlertDialog(
          title: Text(strings.accountUnsavedTitle),
          content: Text(strings.accountUnsavedBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(strings.accountKeepEditing),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(strings.accountDiscard),
            ),
          ],
        ),
      ),
    );
    return leave ?? false;
  }

  Future<void> _switch() async {
    if (await _mayLeave()) _account.switchCompany();
  }

  Future<void> _signOut() async {
    if (await _mayLeave()) await _account.signOut();
  }

  Future<void> _delete() async {
    if (!await _mayLeave() || !mounted) return;
    final answer = await showTashilDialog<AccountDeleteAnswer>(
      context: context,
      barrierDismissible: false,
      builder: (_) => M3Scope(child: AccountDeleteDialog(account: _account)),
    );
    if (answer == null) return;
    await _account.closeDeleted(finished: answer.finished, why: answer.ended);
  }

  @override
  Widget build(BuildContext context) {
    if (_mustUpdate) return const RepUpdateScreen();
    return M3Scope(
      child: ListenableBuilder(
        listenable: _account,
        builder: (context, _) => switch (_account.stage) {
          AccountStage.open => _openPage(context, _account.open!),
          AccountStage.choosing => _companiesPage(context),
          // "none" for the one frame before the rep app is back.
          AccountStage.starting || AccountStage.none => _startingPage(context),
        },
      ),
    );
  }

  Widget _startingPage(BuildContext context) {
    final strings = AppStrings.of(ref);
    final error = _account.error;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(TashilSpacing.page),
            child: error == null || _account.busy
                ? LoadingIndicator(semanticsLabel: strings.loading)
                : Column(
                    spacing: TashilSpacing.lg,
                    children: [
                      RepMessage(accountErrorText(strings, error)),
                      FilledButton(
                        style: RepAppPage.wideButton,
                        onPressed: _account.resume,
                        child: Text(strings.repSignInRetry),
                      ),
                      TextButton(
                        onPressed: _signOut,
                        child: Text(strings.accountSignOut),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _menu(AppStrings strings) => Semantics(
    identifier: E2eIds.accountMenu,
    child: MenuButton(
      icon: Icons.person_outlined,
      tooltip: strings.accountMine,
      menuChildren: [
        Semantics(
          identifier: E2eIds.accountSignOut,
          child: MenuOption(
            key: const ValueKey(E2eIds.accountSignOut),
            label: strings.accountSignOut,
            icon: Icons.logout,
            onPressed: _signOut,
          ),
        ),
        Semantics(
          identifier: E2eIds.accountDelete,
          child: MenuOption(
            key: const ValueKey(E2eIds.accountDelete),
            label: strings.accountDelete,
            icon: Icons.delete_outlined,
            onPressed: _delete,
          ),
        ),
      ],
    ),
  );

  // --- The list of companies ---

  Widget _companiesPage(BuildContext context) {
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final profile = _account.profile;
    final error = _account.error;
    final companies = profile?.companies ?? const <AccountCompany>[];
    final marketing = profile?.isMarketing ?? false;
    final back = _account.lastCompany;
    final firstName = (profile?.name ?? '').split(' ').first;
    return PopScope(
      canPop: back == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_account.backToLast());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: back == null
              ? null
              : BackButton(
                  onPressed: _account.busy ? null : _account.backToLast,
                ),
          title: Text(strings.accountHello(firstName)),
          actions: [
            _menu(strings),
            const SizedBox(width: TashilSpacing.xs),
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: TashilSizes.compactMax,
              ),
              child: ListView(
                padding: const EdgeInsets.all(TashilSpacing.page),
                children: [
                  if (error != null) ...[
                    RepMessage(accountErrorText(strings, error)),
                    const SizedBox(height: TashilSpacing.lg),
                  ] else if (_account.offline)
                    _Offline(onRetry: () => _account.check(force: true)),
                  if (_account.busy)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(TashilSpacing.xl),
                        child: LoadingIndicator(
                          semanticsLabel: strings.loading,
                        ),
                      ),
                    )
                  else if (marketing)
                    FilledButton(
                      style: RepAppPage.wideButton,
                      onPressed: _account.retryMarketing,
                      child: Text(strings.repSignInRetry),
                    )
                  else if (companies.isEmpty)
                    RepMessage(strings.accountNoCompanies, isError: false)
                  else ...[
                    Text(
                      strings.accountPick,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: TashilSpacing.lg),
                    for (final c in companies)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: TashilSpacing.md,
                        ),
                        child: _CompanyCard(
                          company: c,
                          onTap: () => _account.openCompany(c),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- The open company, or marketing ---

  Widget _openPage(BuildContext context, OpenAccount open) {
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final company = open.company;
    final canEdit = company?.canEdit ?? false;
    final many = (_account.profile?.companies.length ?? 0) > 1;
    final firstName = open.personName.split(' ').first;
    return Scaffold(
      appBar: AppBar(
        // A company whose numbers can be changed looks different at a glance.
        backgroundColor: canEdit ? theme.colorScheme.primaryContainer : null,
        foregroundColor: canEdit ? theme.colorScheme.onPrimaryContainer : null,
        toolbarHeight: MediaQuery.textScalerOf(
          context,
        ).scale(TashilSizes.keypadKey),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (company == null)
              const MarketingBranchTitle()
            else
              Text(company.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              canEdit
                  ? '$firstName · ${strings.accountEdit}'
                  : '$firstName · ${strings.accountViewOnly}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
        actions: [
          if (many)
            Semantics(
              identifier: E2eIds.accountSwitch,
              child: FilledButton.icon(
                key: const ValueKey(E2eIds.accountSwitch),
                onPressed: _switch,
                icon: const Icon(Icons.swap_horiz),
                label: Text(strings.accountSwitch),
              ),
            ),
          _menu(strings),
          const SizedBox(width: TashilSpacing.xs),
        ],
      ),
      body: SafeArea(
        // The marketing screen's own bar reaches the bottom of the phone.
        bottom: company != null,
        child: Column(
          children: [
            if (_account.offline)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TashilSpacing.page,
                ),
                child: _Offline(onRetry: () => _account.check(force: true)),
              ),
            Expanded(child: accountScreen(open)),
          ],
        ),
      ),
    );
  }
}

/// What shows may be old, and nothing new comes, until the server answers.
class _Offline extends ConsumerWidget {
  const _Offline({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_outlined,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(width: TashilSpacing.sm),
          Expanded(child: Text(strings.accountOffline)),
          TextButton(onPressed: onRetry, child: Text(strings.repSignInRetry)),
        ],
      ),
    );
  }
}

class _CompanyCard extends ConsumerWidget {
  const _CompanyCard({required this.company, required this.onTap});

  final AccountCompany company;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final canEdit = company.canEdit;
    final id = E2eIds.accountCompany(company.slug);
    final badgeColor = canEdit ? scheme.onPrimary : scheme.onSurfaceVariant;
    return Semantics(
      identifier: id,
      child: Card.filled(
        key: ValueKey(id),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: TashilSpacing.lg,
            vertical: TashilSpacing.sm,
          ),
          leading: CircleAvatar(
            backgroundColor: scheme.primaryContainer,
            foregroundColor: scheme.onPrimaryContainer,
            foregroundImage: company.logoUrl.startsWith('https://')
                ? NetworkImage(company.logoUrl)
                : null,
            onForegroundImageError: company.logoUrl.startsWith('https://')
                ? (_, _) {}
                : null,
            child: const Icon(Icons.apartment_outlined),
          ),
          title: Text(company.name, style: theme.textTheme.titleMedium),
          // Under the name: beside it, a long name has no room on 320.
          subtitle: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(top: TashilSpacing.xs),
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: canEdit ? scheme.primary : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(TashilRadius.small),
                    side: canEdit
                        ? BorderSide.none
                        : BorderSide(color: scheme.outline),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TashilSpacing.sm,
                    vertical: TashilSpacing.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: TashilSpacing.xs,
                    children: [
                      Icon(
                        canEdit
                            ? Icons.edit_outlined
                            : Icons.visibility_outlined,
                        size: theme.textTheme.labelLarge?.fontSize,
                        color: badgeColor,
                      ),
                      Text(
                        canEdit ? strings.accountEdit : strings.accountView,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: badgeColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      ),
    );
  }
}
