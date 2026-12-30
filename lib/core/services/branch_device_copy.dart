import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/admin/domain/retail_chain_model.dart';
import 'campaign_branch_cache.dart';

/// TAG-301: when the branches Firestore keeps on the phone may stand in for a
/// slow server at scan time. The branches themselves are not stored here:
/// only when the server last answered for a campaign scope, and with which
/// branch ids, so a copy that misses one of them is never used.
class BranchDeviceCopy {
  BranchDeviceCopy({
    Future<SharedPreferences> Function()? prefs,
    this.now = DateTime.now,
  }) : _prefs = prefs ?? SharedPreferences.getInstance;

  static const String storageKey = 'rep_branch_answers_v1';
  static const Duration maxAge = Duration(hours: 12);
  static const int _maxScopes = 8;

  final Future<SharedPreferences> Function() _prefs;
  final DateTime Function() now;

  /// The server answered for [scopeKey] with [branches].
  Future<void> answered(String scopeKey, List<BranchModel> branches) async {
    if (branches.isEmpty) return;
    try {
      final prefs = await _prefs();
      final all = _read(prefs)..remove(scopeKey);
      while (all.length >= _maxScopes) {
        all.remove(all.keys.first);
      }
      all[scopeKey] = {
        'at': now().millisecondsSinceEpoch,
        'ids': [for (final b in branches) b.id],
      };
      await prefs.setString(storageKey, jsonEncode(all));
    } catch (e) {
      debugPrint('[BranchDeviceCopy] not saved: $e');
    }
  }

  /// The phone's own branches for [scopeKey], or null when they are too old,
  /// miss a branch, or cannot be read. [readPhone] must not use the network.
  Future<List<BranchModel>?> read(
    String scopeKey,
    Future<List<BranchModel>> Function() readPhone,
  ) async {
    try {
      final saved = _read(await _prefs())[scopeKey];
      if (saved is! Map) return null;
      final age = now().millisecondsSinceEpoch - (saved['at'] as int);
      if (age < 0 || age > maxAge.inMilliseconds) return null;
      final ids = (saved['ids'] as List).cast<String>();
      final found = await readPhone();
      final have = {for (final b in found) b.id};
      return ids.isNotEmpty && have.containsAll(ids) ? found : null;
    } catch (e) {
      debugPrint('[BranchDeviceCopy] not used: $e');
      return null;
    }
  }

  /// The copy gave a wrong branch: the next scan waits for the server.
  Future<void> distrust(String scopeKey) async {
    try {
      final prefs = await _prefs();
      final all = _read(prefs);
      if (all.remove(scopeKey) != null) {
        await prefs.setString(storageKey, jsonEncode(all));
      }
    } catch (e) {
      debugPrint('[BranchDeviceCopy] not cleared: $e');
    }
  }

  /// Another branch or company, or the phone was signed out.
  Future<void> forgetAll() async {
    CampaignBranchCache.clear();
    try {
      await (await _prefs()).remove(storageKey);
    } catch (e) {
      debugPrint('[BranchDeviceCopy] not cleared: $e');
    }
  }

  static Map<String, dynamic> _read(SharedPreferences prefs) {
    final raw = prefs.getString(storageKey);
    if (raw == null) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }
}
