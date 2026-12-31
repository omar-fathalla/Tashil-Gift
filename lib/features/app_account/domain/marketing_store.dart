import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firebase_service.dart';
import '../../../core/utils/cairo_day.dart';
import 'account_controller.dart';
import 'account_models.dart';
import 'marketing_models.dart';

/// Asks `marketingView`. The only way these screens get data: a marketing
/// session may read nothing in Firestore or Storage.
typedef MarketingCall =
    Future<Map<dynamic, dynamic>> Function(Map<String, Object?> data);

final marketingCallProvider = Provider<MarketingCall>((ref) {
  final functions = ref.watch(firebaseFunctionsProvider);
  return (data) async {
    final result = await functions
        .httpsCallable(
          'marketingView',
          options: HttpsCallableOptions(timeout: const Duration(seconds: 20)),
        )
        .call<dynamic>(data);
    return result.data as Map;
  };
});

/// The last answer to one question, with what the last try said. [data] stays
/// when a try fails, with the time it is from.
@immutable
class Answer<T> {
  const Answer({this.data, this.at, this.error, this.loading = false});

  final T? data;
  final DateTime? at;
  final AccountException? error;
  final bool loading;

  Answer<T> asking() => Answer(data: data, at: at, loading: true);
  Answer<T> failed(AccountException e) => Answer(data: data, at: at, error: e);
}

/// Which receipts a page shows. The status is picked out on the phone.
@immutable
class ReceiptQuery {
  const ReceiptQuery({this.campaignId, this.day});

  final String? campaignId;

  /// A Cairo day, as `DateTime(y, m, d)`. Null: every day.
  final DateTime? day;

  @override
  bool operator ==(Object other) =>
      other is ReceiptQuery &&
      other.campaignId == campaignId &&
      other.day == day;

  @override
  int get hashCode => Object.hash(campaignId, day);
}

/// Receipts from the newest down, as far as they were asked for.
@immutable
class ReceiptPages {
  const ReceiptPages(this.items, {this.next});

  final List<MarketingReceipt> items;

  /// Where the older ones begin; null when there are none.
  final String? next;

  bool get hasMore => next != null;
}

/// TAG-325: the numbers of the marketing screens, in memory only. They go with
/// the account's providers, so another person never sees them.
class MarketingStore extends ChangeNotifier {
  MarketingStore(
    this._call, {
    this.onSessionEnded,
    DateTime Function() now = DateTime.now,
  }) : _now = now;

  final MarketingCall _call;

  /// The server no longer knows this session: the account asks for itself.
  final void Function()? onSessionEnded;
  final DateTime Function() _now;

  static const pageSize = 50;

  /// A filter that few receipts pass reads on by itself, up to here.
  static const maxPagesAtOnce = 4;
  static const enoughRows = 10;

  /// Coming back to the app asks again for numbers older than this.
  static const staleAfter = Duration(minutes: 1);

  bool _disposed = false;
  List<MarketingBranch> _branches = const [];
  String? _branchId;
  final _answers = <(String?, String, Object?), Answer<Object>>{};
  final _asking = <(String?, String, Object?)>{};

  List<MarketingBranch> get branches => _branches;
  MarketingBranch? get branch =>
      _branches.where((b) => b.id == _branchId).firstOrNull;

  /// Today in Cairo.
  DateTime get today => cairoCalendarDay(_now());

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void pickBranch(String id) {
    if (id == _branchId || !_branches.any((b) => b.id == id)) return;
    _branchId = id;
    notifyListeners();
    unawaited(loadCampaigns());
  }

  Answer<T> _get<T extends Object>(String what, [Object? of]) {
    final a = _answers[(_branchId, what, of)];
    return a == null
        ? Answer<T>()
        : Answer<T>(
            data: a.data as T?,
            at: a.at,
            error: a.error,
            loading: a.loading,
          );
  }

  Answer<List<MarketingCampaign>> get campaigns => _get('campaigns');
  Answer<MarketingSpend> spend(String campaignId) => _get('spend', campaignId);
  Answer<ReceiptPages> receipts(ReceiptQuery query) => _get('receipts', query);
  Answer<MarketingReceipt> receipt(String id) => _get('receipt', id);

  MarketingCampaign? campaign(String id) =>
      campaigns.data?.where((c) => c.id == id).firstOrNull;

  bool isStale(Answer<Object> answer) =>
      answer.at == null || _now().difference(answer.at!) > staleAfter;

  /// One question at a time for each answer; the branch it was asked for keeps
  /// it, whatever branch is open when it comes.
  Future<void> _ask<T extends Object>(
    String what,
    Object? of,
    Future<T> Function(String? branchId, T? last) read,
  ) async {
    final branchId = _branchId;
    var key = (branchId, what, of);
    if (!_asking.add(key)) return;
    final last = _answers[key] ?? const Answer<Object>();
    _answers[key] = last.asking();
    notifyListeners();
    try {
      final data = await read(branchId, last.data as T?);
      if (_disposed) return;
      // The first question of all names no branch: the answer does.
      if (branchId == null) {
        _answers.remove(key);
        key = (_branchId, what, of);
      }
      _answers[key] = Answer<Object>(data: data, at: _now());
    } catch (e) {
      if (_disposed) return;
      final error = _problem(e, branchId);
      _answers[key] = last.failed(error);
      if (error.problem == AccountProblem.campaignGone) {
        unawaited(loadCampaigns());
      }
    } finally {
      _asking.remove((branchId, what, of));
    }
    notifyListeners();
  }

  AccountException _problem(Object e, String? branchId) {
    final details = e is FirebaseFunctionsException ? e.details : null;
    switch (details is Map ? details['reason'] : null) {
      case 'session_ended' || 'not_marketing':
        onSessionEnded?.call();
        return const AccountException(AccountProblem.ended);
      case 'not_in_branch':
        return const AccountException(AccountProblem.campaignGone);
      case 'not_your_branch':
        // The branches of the account changed: ask which they are now.
        if (branchId != null && branchId == _branchId) {
          _branchId = null;
          _branches = const [];
          _answers.clear();
          unawaited(Future(loadCampaigns));
        }
        return const AccountException(AccountProblem.noBranch);
    }
    return AccountException.from(e);
  }

  Future<void> loadCampaigns() =>
      _ask<List<MarketingCampaign>>('campaigns', null, (branchId, _) async {
        final answer = await _call({
          'action': 'campaigns',
          'branchId': ?branchId,
        });
        final campaigns = [
          for (final c in answer['campaigns'] as List)
            MarketingCampaign.fromJson(c as Map),
        ];
        final branches = [
          for (final b in answer['branches'] as List)
            MarketingBranch.fromJson(b as Map),
        ];
        if (branches.isEmpty) {
          throw const AccountException(AccountProblem.noBranch);
        }
        if (!_disposed) {
          _branches = branches;
          _branchId ??= branches.first.id;
        }
        return campaigns;
      });

  Future<void> loadSpend(String campaignId) => _ask<MarketingSpend>(
    'spend',
    campaignId,
    (branchId, _) async => MarketingSpend.fromJson(
      await _call({
        'action': 'spend',
        'branchId': branchId,
        'campaignId': campaignId,
        'period': 'all',
      }),
    ),
  );

  Future<void> loadReceipt(String id) => _ask<MarketingReceipt>(
    'receipt',
    id,
    (branchId, _) async => MarketingReceipt.fromJson(
      (await _call({
            'action': 'receipt',
            'branchId': branchId,
            'receiptId': id,
          }))['receipt']
          as Map,
    ),
  );

  /// The newest receipts of [query], or with [older] the next ones down. Reads
  /// on while few of them are [wanted].
  Future<void> loadReceipts(
    ReceiptQuery query, {
    MarketingStatus? wanted,
    bool older = false,
  }) => _ask<ReceiptPages>('receipts', query, (branchId, last) async {
    final day = query.day;
    final from = day == null
        ? null
        : cairoStartOfDay(day.year, day.month, day.day);
    // `before` counts the receipt sent at that very moment.
    var before = older
        ? last?.next
        : day == null
        ? null
        : cairoStartOfDay(
            day.year,
            day.month,
            day.day + 1,
          ).subtract(const Duration(milliseconds: 1)).toIso8601String();
    if (older && before == null) return last!;
    final found = <String, MarketingReceipt>{
      if (older)
        for (final r in last!.items) r.id: r,
    };
    var fresh = 0;
    for (var page = 1; ; page++) {
      final answer = await _call({
        'action': 'receipts',
        'branchId': branchId,
        'campaignId': ?query.campaignId,
        'limit': pageSize,
        'before': ?before,
        // A server that does not know it sends older receipts too: they are
        // dropped below.
        'since': ?from?.toIso8601String(),
      });
      var passed = false;
      for (final json in answer['receipts'] as List) {
        final r = MarketingReceipt.fromJson(json as Map);
        if (from != null && (r.sentAt?.isBefore(from) ?? true)) {
          passed = true;
          continue;
        }
        if (!found.containsKey(r.id) &&
            (wanted == null || r.status == wanted)) {
          fresh++;
        }
        found[r.id] = r;
      }
      final next = answer['hasMore'] == true && !passed
          ? answer['nextBefore'] as String?
          : null;
      // The same point again would never end.
      final more = next != before ? next : null;
      if (more == null || fresh >= enoughRows || page >= maxPagesAtOnce) {
        return ReceiptPages(found.values.toList(), next: more);
      }
      before = more;
    }
  });
}

final marketingStoreProvider = ChangeNotifierProvider<MarketingStore>(
  (ref) => MarketingStore(
    ref.watch(marketingCallProvider),
    onSessionEnded: () =>
        unawaited(ref.read(accountControllerProvider)?.check(force: true)),
  ),
);
