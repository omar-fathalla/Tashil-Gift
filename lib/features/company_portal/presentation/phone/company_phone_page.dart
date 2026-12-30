import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart' as legacy show ThemeMode;
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/country_currency_config.dart';
import '../../../../core/design/bidi.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/loading_indicator.dart';
import '../../../../core/design/widgets/navigation.dart';
import '../../../../core/design/widgets/pull_to_refresh.dart';
import '../../../../core/design/widgets/sheets.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/services/e2e_semantics.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../../core/services/live_data_freshness.dart';
import '../../../../core/services/live_pace.dart';
import '../../../../core/theme/app_theme.dart' show themeModeProvider;
import '../../../admin/domain/event_model.dart';
import '../../../app_account/domain/account_controller.dart';
import '../../../client_portal/presentation/widgets/branch_spend_view.dart' show QuietLine;
import '../../../client_portal/presentation/widgets/rep_message.dart';
import '../../domain/company_phone_data.dart';
import '../../domain/portal_branch_filter.dart';
import 'phone_numbers.dart';
import 'phone_parts.dart';
import 'phone_receipts.dart';

/// TAG-326: the product company in the phone app. It reads what the company's
/// web portal reads and shows the same numbers; nothing here can be changed.
///
/// This file and the ones next to it must not import the portal's web pages:
/// some of them hold the editing of balances (tag326 checks it).
class CompanyPhonePage extends ConsumerStatefulWidget {
  const CompanyPhonePage(this.companySlug, {super.key});

  final String companySlug;

  @override
  ConsumerState<CompanyPhonePage> createState() => _CompanyPhonePageState();
}

class _CompanyPhonePageState extends ConsumerState<CompanyPhonePage> with LivePace {
  static const _tabs = [PhonePage.indicators, PhonePage.receipts, PhonePage.sales, PhonePage.balances];

  CompanyPhoneData? _data;
  bool _sessionFailed = false;
  final _bar = HideOnScroll();

  /// The bar's selection; [_tabs.length] is «المزيد».
  int _tab = 0;

  /// A page opened from «المزيد», and the settings.
  PhonePage? _extra;
  bool _settings = false;
  Map<String, dynamic>? _receipt;

  /// The picked campaign, or every one. Set once from the running campaign:
  /// after that only the person changes it.
  String? _eventId;
  bool _all = false;
  PortalBranchOption? _branch;
  DateTime? _day;

  @override
  Object? get liveStatus => _data?.status;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _data?.dispose();
    _bar.dispose();
    super.dispose();
  }

  /// A session of one campaign may ask for that campaign only, so nothing is
  /// asked before the session says which one it is.
  Future<void> _start() async {
    final providers = ProviderScope.containerOf(context, listen: false);
    try {
      final user = providers.read(firebaseAuthProvider).currentUser;
      final claims = (await user!.getIdTokenResult()).claims ?? const {};
      if (!mounted) return;
      setState(() {
        _sessionFailed = false;
        _data = CompanyPhoneData(
          providers,
          companySlug: widget.companySlug,
          lockedEventId: claims['lockedEventId']?.toString(),
          onChanged: liveDataChanged,
        );
      });
    } catch (_) {
      if (mounted) setState(() => _sessionFailed = true);
    }
  }

  PhonePage? get _page => _tab < _tabs.length ? _tabs[_tab] : _extra;

  bool get _hasBack => _receipt != null || _extra != null || _settings;

  void _back() => setState(() {
        if (_receipt != null) {
          _receipt = null;
        } else {
          _extra = null;
          _settings = false;
        }
      });

  void _pickTab(int tab) {
    _bar.value = true;
    setState(() {
      _tab = tab;
      _extra = null;
      _settings = false;
      _receipt = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final country = ref.watch(activeCountryProvider);
    final text = PhoneText(strings, country.currencySymbolFor(strings.languageCode));
    TashilDestination tab(IconData icon, IconData selected, String label) =>
        TashilDestination(icon: icon, selectedIcon: selected, label: label);
    return PopScope(
      canPop: !_hasBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: _bar.listener(child: paced(context, () => _body(context, text))),
        bottomNavigationBar: HidingNavigationBar(
          visible: _bar,
          selectedIndex: _tab,
          onDestinationSelected: _pickTab,
          destinations: [
            tab(Icons.insights_outlined, Icons.insights, strings.phoneIndicators),
            tab(Icons.receipt_long_outlined, Icons.receipt_long, strings.phoneReceipts),
            tab(Icons.payments_outlined, Icons.payments, strings.phoneSales),
            tab(Icons.inventory_2_outlined, Icons.inventory_2, strings.phoneBalances),
            tab(Icons.more_horiz, Icons.more_horiz, strings.phoneMore),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, PhoneText text) {
    final strings = text.strings;
    if (_tab == _tabs.length && _extra == null) {
      return _list(
        _settings ? _settingsRows(strings) : _moreRows(strings),
        title: _settings ? strings.phoneSettings : null,
        padded: false,
      );
    }
    final data = _data;
    if (data == null) {
      return _sessionFailed
          ? _centre([
              RepMessage(strings.phoneFailed),
              FilledButton.tonal(onPressed: _start, child: Text(strings.repSignInRetry)),
            ])
          : _centre([LoadingIndicator(semanticsLabel: strings.loading)]);
    }
    if (!data.hasCompany) {
      return _centre([
        if (data.freshness == DataFreshness.failed) ...[
          RepMessage(strings.phoneFailed),
          FilledButton.tonal(onPressed: data.retry, child: Text(strings.repSignInRetry)),
        ] else
          LoadingIndicator(semanticsLabel: strings.loading),
      ]);
    }
    final events = data.events;
    if (events.isEmpty) return _centre([RepMessage(strings.phoneNoCampaigns, isError: false)]);
    if (data.isSuspended) return _centre([RepMessage(strings.phoneSuspended, isError: false)]);
    _eventId ??= events.first.id;
    final event = events.where((e) => e.id == _eventId).firstOrNull;
    final page = _page!;
    final receipt = _receipt;
    // Under an open receipt the list stays, with what was loaded in it.
    return Stack(
      children: [
        Offstage(
          offstage: receipt != null,
          child: PullToRefresh(
            onRefresh: data.refresh,
            child: _list(
              [
                _filters(context, data, page, strings),
                if (!_all && event == null)
                  Padding(
                    padding: const EdgeInsets.all(TashilSpacing.lg),
                    child: RepMessage(strings.phoneCampaignGone, isError: false),
                  )
                else
                  ..._numbers(data, page, _all ? null : event, text),
              ],
              title: _extra == null ? null : _extraName(strings, page),
            ),
          ),
        ),
        if (receipt != null)
          _list(
            [
              PhoneReceiptDetails(key: ValueKey(receipt['id']), data: data, receipt: receipt, text: text),
            ],
            title: strings.phoneReceipt,
          ),
      ],
    );
  }

  Widget _centre(List<Widget> children) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(TashilSpacing.page),
          child: Column(spacing: TashilSpacing.lg, children: children),
        ),
      );

  /// [title]: a page opened over another one, with the way back above it.
  Widget _list(List<Widget> children, {String? title, bool padded = true}) => Column(
        children: [
          if (title != null) _backRow(title),
          Expanded(
            // Not a lazy list: the receipts would be read again each time they
            // are scrolled out and in.
            child: SingleChildScrollView(
              // Each page has its own place in its list.
              key: PageStorageKey('phone/$_tab/$title'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: padded ? const EdgeInsets.all(TashilSpacing.page) : EdgeInsets.zero,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
          ),
        ],
      );

  Widget _backRow(String title) => Row(
        spacing: TashilSpacing.sm,
        children: [
          IconButton(
            key: const ValueKey('phone_back'),
            tooltip: AppStrings.of(ref).phoneBack,
            onPressed: _back,
            icon: const BackButtonIcon(),
          ),
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
        ],
      );

  // --- The numbers ---

  /// [event] null: every campaign.
  List<Widget> _numbers(CompanyPhoneData data, PhonePage page, EventModel? event, PhoneText text) {
    final strings = text.strings;
    final filter = data.filterOf(_branch);
    final asked = event == null ? data.events : [event];
    if (PortalBranchFilter.missingIn(filter, asked)) {
      return [
        const SizedBox(height: TashilSpacing.lg),
        RepMessage(strings.portalBranchNotInCampaign(_branch!.name), isError: false),
      ];
    }
    final shown = [
      for (final e in asked)
        if (filter?.hasBranch(e) ?? true) e,
    ];
    data.show(shown);
    final states = {for (final e in shown) e.id: data.stateOf(e.id, page.need)};
    final day = page.hasDay ? _day : null;
    final filters = (branch: _branch, day: day);
    final figures = {
      for (final e in shown)
        if (states[e.id] == CampaignNumbers.ready) e.id: phoneFigures(page, data, e, filters, text),
    };
    final allReady = figures.length == shown.length;
    final unknown = _branch == null || !allReady
        ? 0
        : shown.fold(
            0,
            (n, e) => n + data.unknownBranch(e, branch: _branch!, day: page == PhonePage.receipts ? null : phoneDayKey(day)),
          );
    Widget missing(EventModel e) => PhoneNumbersMissing(
          state: states[e.id]!,
          strings: strings,
          onLoad: () => data.loadReceipts(e.id),
          onRetry: data.retry,
          loadKey: ValueKey(E2eIds.companyLoad(e.id)),
        );
    return [
      _freshness(data, strings),
      if (event != null) ...[
        if (figures[event.id] case final f?)
          PhoneFigureCards(
            text: text,
            figures: [for (final x in f) (label: x.label, value: text.figure(x))],
          )
        else
          missing(event),
      ] else ...[
        // The total is right only with every campaign in it.
        if (figures.isNotEmpty) ...[
          Text(strings.phoneCampaignsTotal, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: TashilSpacing.sm),
          PhoneFigureCards(
            key: const ValueKey('phone_total'),
            text: text,
            figures: [
              for (final (i, x) in figures.values.first.indexed)
                (
                  label: x.label,
                  value: allReady
                      ? text.figure((
                          label: x.label,
                          value: figures.values.fold<num>(0, (n, f) => n + f[i].value),
                          money: x.money,
                        ))
                      : null,
                ),
            ],
          ),
        ],
        for (final e in shown)
          PhoneSection(
            key: ValueKey('phone_campaign_${e.id}'),
            title: e.eventName,
            children: [
              if (figures[e.id] case final f?)
                for (final x in f) PhoneRow(name: x.label, value: text.figure(x))
              else
                missing(e),
            ],
          ),
      ],
      if (page.hasDay) QuietLine(page == PhonePage.receipts ? strings.phoneByUploadDay : strings.phoneByPrintedDay),
      if (unknown > 0) QuietLine(strings.portalBranchUnknownAccepted(unknown)),
      if (event != null && figures.containsKey(event.id)) ...phoneDetails(page, data, event, filters, text),
      if (page == PhonePage.receipts)
        PhoneReceiptsList(
          data: data,
          eventId: event?.id,
          day: day,
          branch: filter,
          text: text,
          onOpen: (r) => setState(() => _receipt = r),
        ),
    ];
  }

  Widget _freshness(CompanyPhoneData data, AppStrings strings) => switch (data.freshness) {
        DataFreshness.confirmed || DataFreshness.idle => const SizedBox(height: TashilSpacing.md),
        DataFreshness.saved => QuietLine(strings.repStockSaved),
        final state => Column(
            children: [
              QuietLine(state == DataFreshness.slow ? strings.phoneSlow : strings.phoneFailed),
              TextButton(
                onPressed: () => unawaited(data.refresh()),
                child: Text(strings.phoneRefresh),
              ),
            ],
          ),
      };

  // --- What is picked above the numbers ---

  Widget _filters(BuildContext context, CompanyPhoneData data, PhonePage page, AppStrings strings) {
    final events = data.events;
    final event = events.where((e) => e.id == _eventId).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TashilSpacing.sm,
      children: [
        if (events.length > 1 || event == null)
          _FilterButton(
            id: E2eIds.companyCampaign,
            icon: Icons.campaign_outlined,
            label: _all ? strings.phoneAllCampaigns : event?.eventName ?? strings.phoneCampaign,
            onPressed: () => _pickCampaign(events, strings),
          ),
        LayoutBuilder(
          builder: (context, box) {
            final buttons = [
              _FilterButton(
                id: E2eIds.companyBranch,
                icon: Icons.location_on_outlined,
                label: _branch?.name ?? strings.portalBranchAll,
                onPressed: () => _pickBranch(data, strings),
              ),
              if (page.hasDay)
                _FilterButton(
                  id: E2eIds.companyDay,
                  icon: Icons.calendar_today_outlined,
                  label: switch (_day) {
                    null => strings.portalAllDays,
                    final d => Bidi.ltr('${d.day}/${d.month}/${d.year}'),
                  },
                  onPressed: () => _pickDay(strings),
                ),
            ];
            return phoneFitsTwo(context, box.maxWidth)
                ? Row(spacing: TashilSpacing.sm, children: [for (final b in buttons) Expanded(child: b)])
                : Column(spacing: TashilSpacing.sm, children: buttons);
          },
        ),
      ],
    );
  }

  Future<void> _pickCampaign(List<EventModel> events, AppStrings strings) async {
    final picked = await showPhonePicker<String?>(
      context,
      title: strings.phoneCampaign,
      searchHint: strings.phoneCampaign,
      nothingFound: strings.phoneNothing,
      selected: _all ? null : _eventId,
      options: [
        (value: null, name: strings.phoneAllCampaigns, under: null, matches: (_) => false),
        for (final e in events)
          (
            value: e.id,
            name: e.eventName,
            under: null,
            matches: (q) => PortalBranchOption(name: e.eventName).matchesQuery(q),
          ),
      ],
    );
    if (picked == null || !mounted) return;
    setState(() {
      _all = picked.value == null;
      _eventId = picked.value ?? _eventId;
    });
  }

  Future<void> _pickBranch(CompanyPhoneData data, AppStrings strings) async {
    final picked = await showPhonePicker<PortalBranchOption?>(
      context,
      title: strings.portalBranchPick,
      searchHint: strings.portalBranchSearch,
      nothingFound: strings.portalBranchNoResults,
      selected: _branch,
      options: [
        (value: null, name: strings.portalBranchAll, under: null, matches: (_) => false),
        for (final b in data.index.branches)
          (
            value: b,
            name: b.name,
            under: b.code.isEmpty ? null : strings.portalBranchCode(b.code),
            matches: b.matchesQuery,
          ),
      ],
    );
    if (picked != null && mounted) setState(() => _branch = picked.value);
  }

  Future<void> _pickDay(AppStrings strings) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final picked = await showActionSheet<String>(
      context: context,
      title: strings.phoneDay,
      groups: [
        [
          SheetAction(label: strings.portalAllDays, value: 'all', selected: _day == null),
          SheetAction(label: strings.phoneToday, value: 'today', selected: _day == today),
          SheetAction(label: strings.phoneYesterday, value: 'yesterday', selected: _day == yesterday),
          SheetAction(label: strings.phonePickDay, value: 'other'),
        ],
      ],
    );
    if (picked == null || !mounted) return;
    var day = switch (picked) { 'today' => today, 'yesterday' => yesterday, _ => null };
    if (picked == 'other') {
      day = await showDatePicker(
        context: context,
        initialDate: _day ?? today,
        firstDate: DateTime(today.year - 3),
        lastDate: today,
      );
      if (day == null || !mounted) return;
    }
    setState(() => _day = day);
  }

  // --- «المزيد» ---

  String _extraName(AppStrings strings, PhonePage page) =>
      page == PhonePage.vouchers ? strings.phoneVouchers : strings.phoneStock;

  List<Widget> _moreRows(AppStrings strings) => [
        for (final (key, icon, label, onTap) in [
          (
            'vouchers',
            Icons.confirmation_number_outlined,
            strings.phoneVouchers,
            () => setState(() => _extra = PhonePage.vouchers),
          ),
          (
            'stock',
            Icons.redeem_outlined,
            strings.phoneStock,
            () => setState(() => _extra = PhonePage.stock),
          ),
          (
            'settings',
            Icons.settings_outlined,
            strings.phoneSettings,
            () => setState(() => _settings = true),
          ),
          ('sign_out', Icons.logout, strings.accountSignOut, () => unawaited(ref.read(accountControllerProvider)?.signOut() ?? Future<void>.value())),
        ])
          ListTile(key: ValueKey('phone_more_$key'), leading: Icon(icon), title: Text(label), onTap: onTap),
      ];

  List<Widget> _settingsRows(AppStrings strings) {
    final lang = strings.languageCode;
    String nameOf(CountryCurrency c) => '${c.name(lang)} (${c.currencySymbolFor(lang)})';
    Widget choice<T>(String title, T value, List<T> values, String Function(T) nameOf, ValueChanged<T> onPicked) =>
        ListTile(
          title: Text(title),
          subtitle: Text(nameOf(value)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () async {
            final picked = await showActionSheet<T>(
              context: context,
              title: title,
              groups: [
                [for (final v in values) SheetAction(label: nameOf(v), value: v, selected: v == value)],
              ],
            );
            if (picked != null && mounted) onPicked(picked);
          },
        );
    return [
      choice<AppLanguage>(
        strings.repMenuLanguage,
        AppLanguage.values.firstWhere((l) => l.code == lang),
        AppLanguage.values,
        (l) => l.label,
        (l) => ref.setLocale(l.code),
      ),
      choice<CountryCurrency>(
        strings.repMenuCountry,
        ref.read(activeCountryProvider),
        CountryCurrencyConfig.supportedCountries,
        nameOf,
        (c) => ref.read(activeCountryProvider.notifier).state = c,
      ),
      SwitchListTile(
        title: Text(strings.phoneDark),
        value: Theme.of(context).brightness == Brightness.dark,
        onChanged: (dark) =>
            ref.read(themeModeProvider.notifier).state = dark ? legacy.ThemeMode.dark : legacy.ThemeMode.light,
      ),
    ];
  }
}

/// A choice above the numbers: what is picked, and an arrow.
class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.id, required this.icon, required this.label, required this.onPressed});

  final String id;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        identifier: id,
        child: FilledButton.tonal(
          key: ValueKey(id),
          onPressed: onPressed,
          child: Row(
            spacing: TashilSpacing.sm,
            children: [
              Icon(icon),
              Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      );
}
