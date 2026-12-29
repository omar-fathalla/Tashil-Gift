import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/services/company_gifts_service.dart';
import '../domain/campaign_load_state.dart';
import '../domain/rep_app_links.dart';
import '../domain/rep_app_host.dart';
import '../domain/rep_entry.dart';
import '../domain/rep_entry_store.dart';
import '../domain/rep_queue.dart';
import 'client_receipt_upload_screen.dart';
import 'rep_start_screen.dart';
import 'widgets/change_company_dialog.dart';

/// TAG-239: the rep app's home. The start page until a company opens, then
/// the same rep screen as the web link.
class RepHomePage extends ConsumerStatefulWidget {
  const RepHomePage({super.key, this.store, this.repScreen});

  final RepEntryStore? store;

  /// Tests only: stands in for the rep screen.
  @visibleForTesting
  final Widget Function(RepEntry entry, RepAppHost host)? repScreen;

  @override
  ConsumerState<RepHomePage> createState() => _RepHomePageState();
}

class _RepHomePageState extends ConsumerState<RepHomePage> {
  late final RepEntryStore _store = widget.store ?? RepEntryStore();
  bool _loading = true;
  RepEntry? _entry;

  /// The open entry is on the phone: it has worked before.
  bool _saved = false;
  String _typed = '';
  bool _noCampaign = false;

  @override
  void initState() {
    super.initState();
    _links?.waiting.addListener(_followLink);
    _queue?.opened.addListener(_openKeptCompany);
    _queue?.retake.addListener(_openKeptCompany);
    unawaited(_load());
  }

  @override
  void dispose() {
    _links?.waiting.removeListener(_followLink);
    _queue?.opened.removeListener(_openKeptCompany);
    _queue?.retake.removeListener(_openKeptCompany);
    _linkTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final entry = await _store.load();
    if (!mounted) return;
    setState(() {
      _entry = entry;
      _saved = entry != null;
      _loading = false;
    });
    unawaited(_followLink());
  }

  late final RepQueue? _queue = ref.read(repQueueProvider);

  /// TAG-271: a kept receipt of another company opens that company first.
  /// The rep screen takes the receipt itself when it is of its own company.
  void _openKeptCompany() => scheduleMicrotask(() {
    if (!mounted) return;
    final slug =
        _queue?.opened.value?.companySlug ?? _queue?.retake.value?.companySlug;
    if (slug == null || slug.toLowerCase() == _entry?.slug) return;
    _open(RepEntry(slug: slug.toLowerCase()), slug);
  });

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
    _linkTimer?.cancel();
    if (link != _entry && _entry != null) {
      bool covered() => ModalRoute.of(context)?.isCurrent == false;
      bool mustWait() =>
          CompanyGiftsService.claimOnTheWay ||
          (_activity.saving && !covered());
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
    _typed = typed;
    _noCampaign = false;
  });

  void _onLoadState(CampaignLoadState state) {
    final entry = _entry;
    if (entry == null || _saved) return;
    if (state == CampaignLoadState.ok) {
      _saved = true;
      unawaited(
        _store.save(entry).catchError((Object e) {
          debugPrint('[RepHome] saving the company failed: $e');
        }),
      );
    } else if (state == CampaignLoadState.noCampaign) {
      _queue?.opened.value = null;
      _queue?.retake.value = null;
      // A wrong code: back to the field, with what was typed still in it.
      setState(() {
        _entry = null;
        _noCampaign = true;
      });
    }
  }

  void _changeCompany() {
    unawaited(
      _store.clear().catchError((Object e) {
        debugPrint('[RepHome] clearing the company failed: $e');
      }),
    );
    setState(() {
      _entry = null;
      _saved = false;
      _typed = '';
      _noCampaign = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(backgroundColor: Theme.of(context).colorScheme.surface);
    }
    final entry = _entry;
    if (entry == null) {
      return RepStartScreen(
        onEntry: _open,
        initialText: _typed,
        noCampaign: _noCampaign,
      );
    }
    final host = RepAppHost(
      onLoadState: _onLoadState,
      onChangeCompany: _changeCompany,
      activity: _activity,
      queue: _queue,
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
