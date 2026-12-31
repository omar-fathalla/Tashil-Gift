import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../../../core/services/branch_quota.dart';
import '../../../core/utils/branch_names.dart';
import '../../../core/utils/error_handler.dart';
import '../../admin/domain/company_gift_model.dart';
import '../../admin/domain/event_model.dart';
import 'company_phone_data.dart';

/// One gift in one branch of a campaign, whose quota can be changed.
@immutable
class BalanceCell {
  const BalanceCell({
    required this.eventId,
    required this.gift,
    required this.branchName,
    required this.branchId,
  });

  final String eventId;
  final CompanyGiftModel gift;
  final String branchName;
  final String branchId;

  /// The branch is its id (TAG-156): its shown name follows the branch filter.
  String get key => [
        eventId,
        if (branchId.isEmpty) BranchNames.normalizeBranchToken(branchName) else 'id:${branchId.toLowerCase()}',
        BranchQuota.giftKey(gift),
      ].join('|');

  AllocatedPrize? rowIn(EventModel event) =>
      BranchQuota.rowOf(event.allocatedPrizes, gift, branchName: branchName, branchId: branchId);

  int quotaIn(EventModel event) => rowIn(event)?.allocatedQuantity ?? 0;
}

/// A number the person typed and did not save. [from] is the stored one.
@immutable
class BalanceChange {
  const BalanceChange(this.cell, {required this.from, required this.to, this.movedFrom});

  final BalanceCell cell;
  final int from;
  final int to;

  /// What the person had seen when somebody else changed the stored number.
  final int? movedFrom;
}

/// What the last save came to.
enum BalanceNote {
  saved,

  /// Somebody else changed one of the cells: nothing was saved.
  changed,

  /// The server refused, and its words are in [BalanceEditor.reason].
  refused,

  /// The answer got lost, and the server says that nothing was saved.
  lost,

  /// Too many saves in one minute.
  tooMany,

  /// The person may not change the balances of this company any more.
  notAllowed,

  /// The phone or its session was refused before the save began.
  device,

  /// Nobody knows what is stored now: the server has to be asked first.
  unknown,
}

/// TAG-327: the changed balances of one campaign, and their save.
///
/// A save sends only the changed cells, each with the number the person saw,
/// to `updateBranchAllocations`: the server works out what the branch has left
/// at that moment, so a gift given meanwhile stays off, and refuses the save
/// when a cell is no longer what was seen (TAG-216). The server also writes who
/// changed it (TAG-322); the app sends no name.
///
/// After every save the balances are read from the server again, and nothing
/// can be changed before that read succeeds.
class BalanceEditor extends ChangeNotifier {
  BalanceEditor({
    required FirebaseFunctions Function() functions,
    required Future<String?> Function() sessionCompany,
    this.onNotAllowed,
  })  : _functions = functions,
        _sessionCompany = sessionCompany;

  /// Of the open company's session. Never the rep's.
  final FirebaseFunctions Function() _functions;

  /// The company in the session's token.
  final Future<String?> Function() _sessionCompany;

  /// The account has to be asked again: it may be stopped.
  final VoidCallback? onNotAllowed;

  static const _saveLimit = Duration(seconds: 40);

  final Map<String, BalanceChange> _changes = {};
  bool _busy = false;

  /// The campaign of a save whose result was not read.
  String? _unread;
  bool _disposed = false;
  BalanceNote? _note;
  String _reason = '';

  /// Of one campaign at a time.
  List<BalanceChange> get changes => List.unmodifiable(_changes.values);
  bool get isEmpty => _changes.isEmpty;
  int countIn(Iterable<BalanceCell> cells) => cells.where((c) => _changes.containsKey(c.key)).length;
  BalanceChange? of(BalanceCell cell) => _changes[cell.key];

  /// A save, or the read after it, is running.
  bool get busy => _busy;

  /// The server has to be asked with [check] before anything else.
  bool get needsCheck => _unread != null;
  BalanceNote? get note => _note;
  String get reason => _reason;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _tell() {
    if (!_disposed) notifyListeners();
  }

  void change(BalanceCell cell, {required int stored, required int to}) {
    if (_busy || needsCheck) return;
    final from = _changes[cell.key]?.from ?? stored;
    if (to == from) {
      _changes.remove(cell.key);
    } else {
      _changes[cell.key] = BalanceChange(cell, from: from, to: to);
    }
    _note = null;
    _tell();
  }

  void clear() {
    if (_busy) return;
    _changes.clear();
    _note = null;
    _tell();
  }

  /// The stored numbers may be new. A typed number stays, next to the stored
  /// one of now. Call it when data arrived, not from build.
  void follow(CompanyPhoneData data) {
    // During a save the numbers move under it: they are compared at its end.
    if (!_busy && !needsCheck && _follow(data)) _tell();
  }

  bool _follow(CompanyPhoneData data) {
    var moved = false;
    for (final c in changes) {
      final event = data.events.where((e) => e.id == c.cell.eventId).firstOrNull;
      // A deleted campaign has nothing to save.
      final now = event == null ? c.to : c.cell.quotaIn(event);
      if (now == c.from) continue;
      moved = true;
      if (now == c.to) {
        _changes.remove(c.cell.key);
      } else {
        _changes[c.cell.key] = BalanceChange(c.cell, from: now, to: c.to, movedFrom: c.movedFrom ?? c.from);
      }
    }
    return moved;
  }

  /// Saves [seen], the changes as the person confirmed them.
  Future<void> save(CompanyPhoneData data, List<BalanceChange> seen) async {
    if (_busy || needsCheck || seen.isEmpty) return;
    _follow(data);
    final event = data.events.where((e) => e.id == seen.first.cell.eventId).firstOrNull;
    final same = seen.length == _changes.length &&
        seen.every((c) => switch (_changes[c.cell.key]) {
              final now? => now.from == c.from && now.to == c.to,
              null => false,
            });
    if (event == null || !same) {
      _note = BalanceNote.changed;
      return _tell();
    }
    _busy = true;
    _note = null;
    _tell();
    try {
      _note = await _send(data, event, seen);
      switch (_note) {
        case BalanceNote.device || BalanceNote.tooMany || BalanceNote.notAllowed:
          return; // Nothing was written.
        case BalanceNote.saved:
          _changes.clear();
        default:
      }
      final lost = _note == BalanceNote.unknown;
      if (!await data.readCampaign(event.id)) {
        _unread = event.id;
        _note = BalanceNote.unknown;
        return;
      }
      _settle(data, lost: lost);
    } finally {
      _busy = false;
      _tell();
      if (_note == BalanceNote.notAllowed) onNotAllowed?.call();
    }
  }

  /// After [BalanceNote.unknown]: what is really stored now.
  Future<void> check(CompanyPhoneData data) async {
    final id = _unread;
    if (_busy || id == null) return;
    _busy = true;
    _tell();
    final answered = await data.readCampaign(id);
    _busy = false;
    if (answered) {
      _unread = null;
      _settle(data, lost: true);
    }
    _tell();
  }

  /// The server's balances are on the phone again.
  void _settle(CompanyPhoneData data, {required bool lost}) {
    _follow(data);
    // One save is written whole or not at all.
    if (lost) _note = _changes.isEmpty ? BalanceNote.saved : BalanceNote.lost;
  }

  Future<BalanceNote> _send(CompanyPhoneData data, EventModel event, List<BalanceChange> seen) async {
    try {
      final company = (await _sessionCompany().timeout(_saveLimit))?.trim().toLowerCase();
      if (company == null) return BalanceNote.device;
      if (company != data.slug) return BalanceNote.notAllowed;
    } catch (_) {
      return BalanceNote.device;
    }
    try {
      await _functions()
          .httpsCallable('updateBranchAllocations', options: HttpsCallableOptions(timeout: _saveLimit))
          .call<dynamic>({
        'action': 'bulk',
        'companySlug': data.slug,
        'events': [
          {
            'eventId': event.id,
            'edits': [
              for (final c in seen)
                BranchQuota.edit(
                  c.cell.rowIn(event),
                  c.cell.gift,
                  branchName: c.cell.branchName,
                  branchId: c.cell.branchId,
                  from: c.from,
                  to: c.to,
                ),
            ],
          },
        ],
      });
      return BalanceNote.saved;
    } on FirebaseFunctionsException catch (e) {
      if (e.details case {'reason': 'balance_changed'}) return BalanceNote.changed;
      switch (e.code) {
        case 'permission-denied':
          return BalanceNote.notAllowed;
        case 'unauthenticated':
          return BalanceNote.device;
        case 'resource-exhausted':
          return BalanceNote.tooMany;
        case 'failed-precondition' || 'invalid-argument' || 'not-found':
          _reason = serverSentence(e.message);
          return BalanceNote.refused;
      }
      return BalanceNote.unknown;
    } catch (_) {
      return BalanceNote.unknown;
    }
  }
}
