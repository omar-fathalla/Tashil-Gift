import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/campaign_load_state.dart';
import '../domain/rep_app_host.dart';
import '../domain/rep_entry.dart';
import '../domain/rep_entry_store.dart';
import 'client_receipt_upload_screen.dart';
import 'rep_start_screen.dart';

/// TAG-239: the rep app's home. The start page until a company opens, then
/// the same rep screen as the web link.
class RepHomePage extends StatefulWidget {
  const RepHomePage({super.key, this.store, this.repScreen});

  final RepEntryStore? store;

  /// Tests only: stands in for the rep screen.
  @visibleForTesting
  final Widget Function(RepEntry entry, RepAppHost host)? repScreen;

  @override
  State<RepHomePage> createState() => _RepHomePageState();
}

class _RepHomePageState extends State<RepHomePage> {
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
    unawaited(_load());
  }

  Future<void> _load() async {
    final entry = await _store.load();
    if (!mounted) return;
    setState(() {
      _entry = entry;
      _saved = entry != null;
      _loading = false;
    });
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
