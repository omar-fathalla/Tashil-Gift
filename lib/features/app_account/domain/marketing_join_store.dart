import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rep_queue_native/rep_queue_native.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What asks the server about a sent request. [track] is a secret: whoever has
/// it reads the answer, so it has no place in a log.
@immutable
class JoinTicket {
  const JoinTicket({required this.requestId, required this.track});

  factory JoinTicket.fromJson(Map<dynamic, dynamic> json) => JoinTicket(
    requestId: json['requestId'] as String,
    track: json['track'] as String,
  );

  final String requestId;
  final String track;

  Map<String, String> toJson() => {'requestId': requestId, 'track': track};

  @override
  String toString() => 'JoinTicket';
}

/// The sent request, sealed with the phone's own key (the one of the waiting
/// receipts, in the Android Keystore). A phone that cannot seal keeps it until
/// the app closes; the person then signs in and is told to wait.
class JoinStore {
  JoinStore({
    Future<Uint8List> Function(Uint8List)? seal,
    Future<Uint8List> Function(Uint8List)? open,
  }) : _seal = seal ?? const RepQueueNative().encrypt,
       _open = open ?? const RepQueueNative().decrypt;

  static const _key = 'marketing_join_v1';

  final Future<Uint8List> Function(Uint8List) _seal;
  final Future<Uint8List> Function(Uint8List) _open;
  JoinTicket? _ticket;

  Future<void> save(JoinTicket ticket) async {
    _ticket = ticket;
    try {
      final sealed = await _seal(utf8.encode(jsonEncode(ticket.toJson())));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, base64Encode(sealed));
    } catch (e) {
      debugPrint('[Join] request not kept: ${e.runtimeType}');
    }
  }

  Future<JoinTicket?> load() async {
    if (_ticket != null) return _ticket;
    try {
      final prefs = await SharedPreferences.getInstance();
      final sealed = prefs.getString(_key);
      if (sealed == null) return null;
      return _ticket = JoinTicket.fromJson(
        jsonDecode(utf8.decode(await _open(base64Decode(sealed)))) as Map,
      );
    } catch (e) {
      debugPrint('[Join] request not read: ${e.runtimeType}');
      return null;
    }
  }

  Future<void> clear() async {
    _ticket = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

final joinStoreProvider = Provider<JoinStore>((_) => JoinStore());
