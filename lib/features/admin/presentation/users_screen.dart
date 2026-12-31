import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/partner_portal_auth_service.dart';
import '../data/portal_people_service.dart';
import 'branch_codes_screen.dart';
import 'widgets/admin_page_header.dart';
import 'widgets/portal_invite_dialog.dart';
import 'widgets/user_edit_dialog.dart';
import 'widgets/user_marketing_dialog.dart';
import 'widgets/user_panel.dart';
import 'widgets/user_parts.dart';

enum _Section { reps, marketing, brand, agency, approvals }

enum _View { people, invites, log }

/// The super admin's page for the four kinds of users (TAG-321): branch codes
/// for reps, accounts for company people, requests, invitations and the log.
class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> with SingleTickerProviderStateMixin {
  static const double _tableWidth = 900;
  static const double _panelWidth = 360;

  late final TabController _tabs;
  final _search = TextEditingController();

  _Section _section = _Section.reps;
  _View _view = _View.people;

  List<NamedId>? _companies;
  List<JoinRequest>? _requests;
  final Map<_Section, List<PortalPerson>> _people = {};
  List<PortalInvite>? _invites;

  bool _failed = false;
  bool _busy = false;
  int _loadId = 0;

  String? _placeFilter;
  bool? _activeFilter;
  String? _selectedId;

  /// The company each request will be approved for, when it was changed.
  final Map<String, String> _approveFor = {};
  final Map<String, MarketingPlace> _approvePlace = {};

  AppStrings get _strings => AppStrings.of(ref);
  PortalPeopleService get _service => ref.read(portalPeopleServiceProvider);
  ColorScheme get _colors => Theme.of(context).colorScheme;
  TextTheme get _text => Theme.of(context).textTheme;

  PartnerPortalRole? get _role => switch (_section) {
    _Section.brand => PartnerPortalRole.brandManager,
    _Section.agency => PartnerPortalRole.agencyOps,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _Section.values.length, vsync: this)..addListener(_onTab);
    if (ref.read(isSuperAdminProvider)) _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onTab() {
    final next = _Section.values[_tabs.index];
    if (next == _section) return;
    setState(() {
      _section = next;
      _selectedId = null;
      _placeFilter = null;
      _activeFilter = null;
      _search.clear();
    });
    _load();
  }

  void _show(_View view) {
    setState(() {
      _view = view;
      _invites = null;
    });
    _load();
  }

  /// What the page shows now, plus the requests for the count on the tab. An
  /// older answer never replaces a newer one.
  Future<void> _load() async {
    final id = ++_loadId;
    final section = _section;
    final role = _role;
    final marketing = section == _Section.marketing;
    final invites = _view == _View.invites;
    if (_failed) setState(() => _failed = false);
    try {
      final (companies, requests, people, sent) = await (
        _companies == null ? _service.companies() : Future.value(_companies!),
        _service.requests(),
        role != null
            ? _service.people(role)
            : marketing
            ? _service.marketing()
            : Future<List<PortalPerson>?>.value(),
        invites ? _service.invites() : Future<List<PortalInvite>?>.value(),
      ).wait;
      if (!mounted || id != _loadId) return;
      setState(() {
        _companies = companies;
        // Whoever signed up again with another branch is decided on afresh.
        final asked = {for (final r in _requests ?? const <JoinRequest>[]) r.id: r.branch?.id};
        for (final r in requests) {
          if (asked.containsKey(r.id) && asked[r.id] != r.branch?.id) _approvePlace.remove(r.id);
        }
        _requests = requests;
        if (people != null) _people[section] = people;
        if (invites) _invites = sent;
      });
    } catch (_) {
      if (mounted && id == _loadId) setState(() => _failed = true);
    }
  }

  void _say(String text, {SnackBarAction? action}) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), action: action));

  /// One change at a time, then the page is read again.
  Future<T?> _run<T>(Future<T> Function() action) async {
    if (_busy) return null;
    setState(() => _busy = true);
    try {
      return await action();
    } catch (e) {
      if (mounted) _say(usersErrorText(_strings, e));
      return null;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        unawaited(_load());
      }
    }
  }

  /// [action] answers whether the sign-in account followed the change; when it
  /// did not, the same call finishes it.
  Future<void> _change(Future<bool> Function() action, {String? done}) async {
    final ok = await _run(action);
    if (ok == null || !mounted) return;
    if (ok) {
      _say(done ?? _strings.usersSaved);
    } else {
      _say(
        _strings.usersHalfDone,
        action: SnackBarAction(
          label: _strings.usersRetry,
          onPressed: () => _change(action, done: done),
        ),
      );
    }
  }

  Future<bool> _confirm(String title, String body, String button, {bool danger = false}) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_strings.usersCancel)),
            FilledButton(
              style: danger
                  ? FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                      foregroundColor: Theme.of(context).colorScheme.onError,
                    )
                  : null,
              onPressed: () => Navigator.pop(context, true),
              child: Text(button),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _edit(PortalPerson person, PartnerPortalRole role) async {
    final next = await showDialog<Map<String, PortalGrant>>(
      context: context,
      builder: (_) => UserEditDialog(
        strings: _strings,
        person: person,
        role: role,
        companies: _companies!,
        campaigns: _service.campaigns,
      ),
    );
    if (next != null) await _change(() => _service.update(person, next));
  }

  Future<MarketingPlace?> _pickPlace(
    String name,
    PortalBranch? branch, {
    required bool manager,
    String? note,
  }) =>
      showDialog<MarketingPlace>(
        context: context,
        builder: (_) => UserMarketingDialog(
          strings: _strings,
          name: name,
          branch: branch,
          manager: manager,
          chains: _service.chains,
          note: note,
        ),
      );

  Future<void> _editMarketing(PortalPerson person) async {
    final next = await _pickPlace(
      person.name,
      // Accounts of before TAG-367 may have several: one has to be picked.
      person.branches.length == 1 ? person.branches.single : null,
      manager: person.manager,
      note: _strings.usersEditNote,
    );
    if (next != null) await _change(() => _service.updateMarketing(person, next));
  }

  Future<void> _password(PortalPerson person) async {
    if (!await _confirm(
      _strings.usersPasswordTitle(person.name),
      _strings.usersPasswordAsk,
      _strings.usersPasswordNew,
    )) {
      return;
    }
    final password = await _run(() => _service.resetPassword(person.id));
    if (password == null || !mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PasswordDialog(strings: _strings, name: person.name, password: password),
    );
  }

  Future<void> _stop(PortalPerson person) async {
    if (!person.active) return _change(() => _service.enable(person.id));
    if (await _confirm(_strings.usersStopTitle(person.name), _strings.usersStopBody, _strings.usersStop)) {
      await _change(() => _service.disable(person.id));
    }
  }

  Future<void> _delete(PortalPerson person) async {
    if (await _confirm(
      _strings.usersDeleteTitle(person.name),
      _strings.usersDeleteBody,
      _strings.usersDelete,
      danger: true,
    )) {
      await _change(() => _service.remove(person.id));
    }
  }

  Future<void> _invite({NewInvite? made, String? company, PartnerPortalRole? role}) async {
    await PortalInviteDialog.show(
      context,
      companies: _companies!,
      company: company,
      role: role ?? _role,
      made: made,
    );
    if (mounted) unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    // The server refuses anyone else too.
    if (!ref.watch(isSuperAdminProvider)) return const SizedBox.shrink();
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= _tableWidth;
          final edge = wide ? 24.0 : 16.0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(padding: EdgeInsets.fromLTRB(edge, edge, edge, 8), child: _header()),
              if (_view == _View.people) _tabBar(),
              Expanded(
                child: _view == _View.people && _section == _Section.reps
                    ? const BranchCodesScreen()
                    : _scrolled(edge, wide),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header() {
    if (_view != _View.people) {
      final active = _invites?.where((i) => i.state == InviteState.active).length;
      return Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => _show(_View.people),
            icon: const BackButtonIcon(),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AdminPageHeader(
              title: _view == _View.invites ? _strings.usersInvites : _strings.usersLog,
              subtitle: active == null ? null : _strings.usersActiveInvites(active),
            ),
          ),
        ],
      );
    }
    return AdminPageHeader(
      title: _strings.navUsers,
      actions: [
        FilledButton.icon(
          onPressed: _companies == null ? null : _invite,
          icon: const Icon(Icons.add_rounded),
          label: Text(_strings.usersInvite),
        ),
        OutlinedButton(onPressed: () => _show(_View.invites), child: Text(_strings.usersInvites)),
        OutlinedButton(onPressed: () => _show(_View.log), child: Text(_strings.usersLog)),
        IconButton(
          tooltip: _strings.usersRefresh,
          onPressed: _busy ? null : _load,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }

  Widget _tabBar() {
    final waiting = _requests?.length ?? 0;
    Widget tab(IconData icon, String label, {int count = 0}) => Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 8),
            Badge(
              backgroundColor: _colors.error,
              textColor: _colors.onError,
              label: Text('$count'),
            ),
          ],
        ],
      ),
    );
    return TabBar(
      controller: _tabs,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      tabs: [
        tab(Icons.badge_outlined, _strings.usersRep),
        tab(Icons.campaign_outlined, _strings.usersMarketing),
        tab(Icons.inventory_2_outlined, _strings.usersBrand),
        tab(Icons.business_center_outlined, _strings.usersAgency),
        tab(Icons.how_to_reg_outlined, _strings.usersApprovals, count: waiting),
      ],
    );
  }

  Widget _scrolled(double edge, bool wide) {
    final body = switch (_view) {
      _View.log => _companies == null ? null : _LogView(service: _service, strings: _strings, companies: _companies!),
      _View.invites => _invites == null ? null : _invitesList(_invites!),
      _View.people => switch (_section) {
        _Section.approvals => _requests == null || _companies == null ? null : _approvals(_requests!),
        _ => _people[_section] == null || _companies == null ? null : _peopleList(_people[_section]!, wide),
      },
    };
    return SingleChildScrollView(
      padding: EdgeInsets.all(edge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_failed) ...[
            UsersLoadError(text: _strings.usersLoadFailed, button: _strings.usersRetry, onRetry: _load),
            const SizedBox(height: 16),
          ],
          if (body != null) body else if (!_failed) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: _text.bodyMedium?.copyWith(color: _colors.onSurfaceVariant),
    ),
  );

  // ---- people ----

  /// What the person works for: companies, or branches for marketing.
  List<NamedId> _places(PortalPerson p) => _section == _Section.marketing
      ? [for (final b in p.branches) (id: b.id, name: branchTitle(b))]
      : [for (final slug in p.companies.keys) (id: slug, name: nameOf(_companies!, slug))];

  String _placesLine(PortalPerson p) {
    final names = [for (final x in _places(p)) x.name];
    return names.length <= 2 ? names.join('، ') : '${names.take(2).join('، ')} +${names.length - 2}';
  }

  bool _matches(PortalPerson p) {
    final q = _search.text.trim().toLowerCase();
    return (_placeFilter == null || _places(p).any((x) => x.id == _placeFilter)) &&
        (_activeFilter == null || p.active == _activeFilter) &&
        (q.isEmpty ||
            p.name.toLowerCase().contains(q) ||
            p.phone.contains(q) ||
            _places(p).any((x) => x.name.toLowerCase().contains(q)));
  }

  Widget _peopleList(List<PortalPerson> all, bool wide) {
    if (all.isEmpty) {
      return _note(_section == _Section.marketing ? _strings.usersNoMarketing : _strings.usersNobody);
    }
    final shown = all.where(_matches).toList();
    final selected = shown.where((p) => p.id == _selectedId).firstOrNull;
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _filters(all, wide),
        const SizedBox(height: 16),
        if (shown.isEmpty)
          _note(_strings.usersNoMatch)
        else ...[
          if (wide && selected == null) _tableHead(),
          for (final p in shown) ...[
            wide && selected == null ? _row(p) : _card(p, wide: wide, selected: p == selected),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
    if (!wide || selected == null) return list;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: list),
        const SizedBox(width: 24),
        SizedBox(width: _panelWidth, child: _panel(selected)),
      ],
    );
  }

  Widget _filters(List<PortalPerson> all, bool wide) {
    final marketing = _section == _Section.marketing;
    final places = {for (final p in all) for (final x in _places(p)) x.id: x.name}.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    // The one someone filtered by may be gone after a change.
    final place = places.any((e) => e.key == _placeFilter) ? _placeFilter : _placeFilter = null;
    final search = TextField(
      controller: _search,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: marketing ? _strings.usersSearchBranch : _strings.usersSearch,
        prefixIcon: const Icon(Icons.search_rounded),
      ),
    );
    final placeMenu = UsersMenu<String?>(
      label: marketing ? _strings.usersBranch : _strings.usersCompany,
      value: place,
      items: [(null, _strings.usersAll), for (final e in places) (e.key, e.value)],
      onChanged: (v) => setState(() => _placeFilter = v),
    );
    final status = UsersMenu<bool?>(
      label: _strings.usersStatus,
      value: _activeFilter,
      items: [(null, _strings.usersAll), (true, _strings.usersActive), (false, _strings.usersStopped)],
      onChanged: (v) => setState(() => _activeFilter = v),
    );
    if (wide) {
      return Row(
        children: [
          Expanded(flex: 2, child: search),
          const SizedBox(width: 16),
          Expanded(child: placeMenu),
          const SizedBox(width: 16),
          Expanded(child: status),
        ],
      );
    }
    return Column(
      children: [
        search,
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: placeMenu),
            const SizedBox(width: 8),
            Expanded(child: status),
          ],
        ),
      ],
    );
  }

  static const _flex = [3, 3, 1, 2, 1];

  Widget _cells(List<Widget> cells) => Row(
    children: [
      for (final (i, c) in cells.indexed) ...[
        if (i > 0) const SizedBox(width: 16),
        Expanded(
          flex: _flex[i],
          child: Align(alignment: AlignmentDirectional.centerStart, child: c),
        ),
      ],
    ],
  );

  Widget _tableHead() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: DefaultTextStyle.merge(
      style: _text.labelLarge?.copyWith(color: _colors.onSurfaceVariant),
      child: _cells([
        Text(_strings.usersPerson),
        Text(_section == _Section.marketing ? _strings.usersBranches : _strings.usersCompanies),
        Text(_strings.usersAccess),
        Text(_strings.usersLastLogin),
        Text(_strings.usersStatus),
      ]),
    ),
  );

  String _lastLogin(PortalPerson p) =>
      p.lastLoginAt == null ? _strings.usersNeverIn : usersWhen(_strings, p.lastLoginAt!);

  Widget _who(PortalPerson p) => Row(
    children: [
      UserAvatar(p.name),
      const SizedBox(width: 16),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.name, style: _text.titleSmall, overflow: TextOverflow.ellipsis),
            UserPhone(p.phone),
          ],
        ),
      ),
    ],
  );

  /// Marketing only looks, so the kind says more than «عرض بس».
  Widget _accessPill(PortalPerson p) => _section == _Section.marketing
      ? UserPill(
          _strings.usersMarketingKindShort(p.manager),
          tone: p.manager ? PillTone.strong : PillTone.plain,
        )
      : UserPill.access(_strings, p.canEdit);

  Widget _row(PortalPerson p) => UsersCard(
    onTap: () => _open(p, wide: true),
    child: _cells([
      _who(p),
      Text(_placesLine(p), maxLines: 2, overflow: TextOverflow.ellipsis),
      _accessPill(p),
      Text(_lastLogin(p)),
      UserPill.status(_strings, p.active),
    ]),
  );

  Widget _card(PortalPerson p, {required bool wide, required bool selected}) => UsersCard(
    onTap: () => _open(p, wide: wide),
    selected: selected,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _who(p)),
            const SizedBox(width: 8),
            UserPill.status(_strings, p.active),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text('${_placesLine(p)} · ${_lastLogin(p)}', maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 8),
            _accessPill(p),
          ],
        ),
      ],
    ),
  );

  void _open(PortalPerson p, {required bool wide}) {
    if (wide) {
      setState(() => _selectedId = p.id == _selectedId ? null : p.id);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        // The sheet goes first, so a question or a message is not behind it.
        child: _panel(p, before: () => Navigator.pop(sheet)),
      ),
    );
  }

  Widget _panel(PortalPerson p, {VoidCallback? before}) {
    final role = _role;
    VoidCallback act(Future<void> Function() action) => () {
      before?.call();
      action();
    };
    return UserPanel(
      strings: _strings,
      person: p,
      kind: role == null ? _strings.usersMarketingKind(p.manager) : usersRoleName(_strings, role),
      companies: _companies!,
      service: _service,
      busy: _busy,
      onEdit: act(() => role == null ? _editMarketing(p) : _edit(p, role)),
      onPassword: act(() => _password(p)),
      onStop: act(() => _stop(p)),
      onDelete: act(() => _delete(p)),
    );
  }

  // ---- approvals ----

  Widget _approvals(List<JoinRequest> all) {
    if (all.isEmpty) return _note(_strings.usersNoRequests);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_strings.usersPending(all.length), style: _text.titleSmall),
        const SizedBox(height: 16),
        _grid([for (final r in all) _request(r)]),
      ],
    );
  }

  /// Cards side by side when there is room.
  Widget _grid(List<Widget> cards) => LayoutBuilder(
    builder: (context, box) {
      final columns = (box.maxWidth / 400).floor().clamp(1, 3);
      final width = (box.maxWidth - 16 * (columns - 1)) / columns;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [for (final c in cards) SizedBox(width: width, child: c)],
      );
    },
  );

  Widget _request(JoinRequest r) {
    final company = _approveFor[r.id] ?? r.companySlug;
    // Whoever signs up is staff until the super admin says otherwise.
    final place = _approvePlace[r.id] ?? (r.branch == null ? null : (branch: r.branch!, manager: false));
    final kind = r.marketing ? _strings.usersMarketingKind(place?.manager ?? false) : usersRoleName(_strings, r.role);
    return UsersCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UserAvatar(r.name),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.name, style: _text.titleMedium),
                    Text(
                      r.createdAt == null ? kind : '$kind · ${usersWhen(_strings, r.createdAt!)}',
                      style: _text.bodySmall?.copyWith(color: _colors.onSurfaceVariant),
                    ),
                    UserPhone(r.phone),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.verified_user_outlined, size: 20, color: _colors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(r.marketing ? _strings.usersNumberChecked : _strings.usersPhoneChecked)),
            ],
          ),
          const SizedBox(height: 16),
          if (r.marketing)
            Row(
              children: [
                Expanded(child: Text('${_strings.usersBranch}: ${place == null ? '—' : branchTitle(place.branch)}')),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          final next = await _pickPlace(r.name, place?.branch, manager: place?.manager ?? false);
                          if (next != null && mounted) setState(() => _approvePlace[r.id] = next);
                        },
                  child: Text(_strings.usersEdit),
                ),
              ],
            )
          else
            UsersMenu<String>(
              label: _strings.usersCompany,
              value: company,
              items: [
                for (final c in _companies!) (c.id, c.name),
                if (!_companies!.any((c) => c.id == company)) (company, company),
              ],
              onChanged: _busy ? null : (v) => setState(() => _approveFor[r.id] = v),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(onPressed: _busy ? null : () => _reject(r), child: Text(_strings.usersReject)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _busy || (r.marketing && place == null)
                      ? null
                      : () => _change(
                          () => r.marketing
                              ? _service.approveMarketing(r, place!)
                              : _service.approve(r.id, company),
                          done: _strings.usersApproved,
                        ),
                  child: Text(_strings.usersApprove),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _reject(JoinRequest r) async {
    if (await _confirm(_strings.usersRejectTitle(r.name), _strings.usersRejectBody, _strings.usersReject)) {
      await _change(() => _service.reject(r.id));
    }
  }

  // ---- invitations ----

  Widget _invitesList(List<PortalInvite> all) =>
      all.isEmpty ? _note(_strings.usersNoInvites) : _grid([for (final i in all) _inviteCard(i)]);

  Widget _inviteCard(PortalInvite i) {
    final until = i.expiresAt == null ? '' : usersDate(i.expiresAt!);
    final state = switch (i.state) {
      InviteState.active => _strings.usersUntil(until),
      InviteState.expired => _strings.usersEnded(until),
      InviteState.full => _strings.usersInviteFull,
      InviteState.stopped => _strings.usersInviteStopped,
    };
    final active = i.state == InviteState.active;
    final used = i.requests == 0 ? _strings.usersUnused : _strings.usersUsed(i.requests);
    return UsersCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(nameOf(_companies ?? const [], i.companySlug), style: _text.titleMedium)),
              if (active) UserPill(_strings.usersActive, tone: PillTone.good),
            ],
          ),
          Text(
            '${usersRoleName(_strings, i.role)} · $state · $used',
            style: _text.bodySmall?.copyWith(color: _colors.onSurfaceVariant),
          ),
          if (i.people.isNotEmpty) ...[
            const SizedBox(height: 16),
            InviteUsers(strings: _strings, users: i.people),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: _busy ? null : () => _newLink(i),
                child: Text(_strings.usersNewLink),
              ),
              if (active)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: _colors.error),
                  onPressed: _busy
                      ? null
                      : () => _change(() async {
                          await _service.stopInvite(i.id);
                          return true;
                        }, done: _strings.usersInviteStopped),
                  child: Text(_strings.usersStopShort),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _newLink(PortalInvite i) async {
    final made = await _run(() => _service.createInvite(i.companySlug, i.role, replaceId: i.id));
    if (made != null && mounted) await _invite(made: made, company: i.companySlug, role: i.role);
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.strings, required this.name, required this.password});

  final AppStrings strings;
  final String name;
  final String password;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.strings.usersPasswordNew),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.name),
        const SizedBox(height: 16),
        SelectableText(
          widget.password,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Text(widget.strings.usersPasswordOnce),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.strings.usersClose)),
      FilledButton(
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: widget.password));
          if (mounted) setState(() => _copied = true);
        },
        child: Text(_copied ? widget.strings.usersCopied : widget.strings.usersCopy),
      ),
    ],
  );
}

/// Who did what, newest first, for everyone or for one person.
class _LogView extends StatefulWidget {
  const _LogView({required this.service, required this.strings, required this.companies});

  final PortalPeopleService service;
  final AppStrings strings;
  final List<NamedId> companies;

  @override
  State<_LogView> createState() => _LogViewState();
}

class _LogViewState extends State<_LogView> {
  final List<PeopleLogLine> _lines = [];
  List<NamedId> _people = const [];
  String? _personId;
  String? _next;
  bool _loading = false;
  bool _failed = false;
  int _loadId = 0;

  AppStrings get _strings => widget.strings;

  @override
  void initState() {
    super.initState();
    _load(fresh: true);
    _loadPeople();
  }

  /// Only for the filter: the log itself does not wait for it.
  Future<void> _loadPeople() async {
    try {
      final all = await Future.wait([
        ...PartnerPortalRole.values.map(widget.service.people),
        widget.service.marketing(),
      ]);
      final names = {for (final p in all.expand((x) => x)) p.id: p.name};
      if (mounted) {
        setState(() {
          _people = [for (final e in names.entries) (id: e.key, name: e.value)]
            ..sort((a, b) => a.name.compareTo(b.name));
        });
      }
    } catch (_) {}
  }

  Future<void> _load({bool fresh = false}) async {
    final id = ++_loadId;
    setState(() {
      _loading = true;
      _failed = false;
      if (fresh) {
        _lines.clear();
        _next = null;
      }
    });
    try {
      final page = await widget.service.log(personId: _personId, cursor: _next);
      if (!mounted || id != _loadId) return;
      _lines.addAll(page.lines);
      _next = page.next;
    } catch (_) {
      if (!mounted || id != _loadId) return;
      _failed = true;
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UsersMenu<String?>(
          label: _strings.usersPerson,
          value: _personId,
          items: [(null, _strings.usersAll), for (final p in _people) (p.id, p.name)],
          onChanged: (id) {
            _personId = id;
            _load(fresh: true);
          },
        ),
        const SizedBox(height: 16),
        for (final l in _lines) ...[
          UsersCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _strings.usersLogTitle(
                    l.action,
                    l.name.isEmpty && l.companySlug != null ? nameOf(widget.companies, l.companySlug!) : l.name,
                  ),
                  style: text.titleSmall,
                ),
                for (final change in _changes(l)) Text(change),
                Text(
                  [if (l.byName.isNotEmpty) l.byName, if (l.at != null) usersWhen(_strings, l.at!)].join(' · '),
                  style: muted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (_failed)
          UsersLoadError(text: _strings.usersLoadFailed, button: _strings.usersRetry, onRetry: _load)
        else if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_lines.isEmpty)
          Text(_strings.usersNothingYet, textAlign: TextAlign.center)
        else if (_next != null)
          OutlinedButton(onPressed: _load, child: Text(_strings.usersMore)),
      ],
    );
  }

  /// From one value to the next, in the reading direction (TAG-355).
  String get _to => _strings.isAr ? ' ← ' : ' → ';

  /// «شركة النور: تعديل ← عرض», for the companies that changed, or the
  /// branches before and after.
  Iterable<String> _changes(PeopleLogLine l) sync* {
    String show(PortalGrant? g) => g == null
        ? '—'
        : [
            g.canEdit ? _strings.usersCanEdit : _strings.usersViewOnly,
            if (g.eventId != null) _strings.usersOneCampaign,
          ].join('، ');
    for (final slug in {...l.before.keys, ...l.after.keys}) {
      final (was, now) = (l.before[slug], l.after[slug]);
      if (was != now) yield '${nameOf(widget.companies, slug)}: ${show(was)}$_to${show(now)}';
    }
    final (staff, manager) = (l.managerBefore, l.managerAfter);
    if (manager != null && (l.action == 'approve' || (staff != null && staff != manager))) {
      yield '${_strings.usersKind}: ${[?staff, manager].map(_strings.usersMarketingKind).join(_to)}';
    }
    String names(List<PortalBranch> all) => all.isEmpty ? '—' : all.map(branchTitle).join('، ');
    final (was, now) = (names(l.branchesBefore), names(l.branchesAfter));
    if (was == now) return;
    // A refused request never had the branch.
    yield l.action == 'reject'
        ? '${_strings.usersBranches}: $now'
        : '${_strings.usersBranches}: $was$_to$now';
  }
}
