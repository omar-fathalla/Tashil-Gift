import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

/// TAG-99 (phase 1A): Firestore storage size of a document, using the
/// documented formula (https://firebase.google.com/docs/firestore/storage-size),
/// not the JSON length. Same numbers as functions/firestore_doc_size.js
/// (parity: test/fixtures/firestore_doc_size_cases.json).
///
///  * string: UTF-8 bytes + 1; number, Timestamp, DateTime, FieldValue: 8;
///    bool, null: 1; list: sum of its values; map: sum of (key + value).
///  * document: name (each path segment + 1, plus 16) + fields + 32.
class FirestoreDocSize {
  FirestoreDocSize._();

  /// Campaign save shows a warning from here on.
  static const int warnBytes = 800 * 1024;

  /// Campaign save is refused above this when it makes the doc bigger
  /// (Firestore's own limit is 1 MiB = 1,048,576 bytes).
  static const int blockBytes = 1000 * 1024;

  static int _str(String s) => utf8.encode(s).length + 1;

  static int valueBytes(Object? v) {
    if (v == null) return 1;
    if (v is String) return _str(v);
    if (v is bool) return 1;
    if (v is num) return 8;
    if (v is DateTime || v is Timestamp || v is FieldValue) return 8;
    if (v is GeoPoint) return 16;
    if (v is DocumentReference) return _str(v.path) + 16;
    if (v is Iterable) return v.fold<int>(0, (acc, x) => acc + valueBytes(x));
    if (v is Map) return fieldsBytes(v);
    return 8;
  }

  static int fieldsBytes(Map<dynamic, dynamic> map) {
    var total = 0;
    map.forEach((k, v) => total += _str(k.toString()) + valueBytes(v));
    return total;
  }

  static int docNameBytes(String path) =>
      path.split('/').where((s) => s.isNotEmpty).fold<int>(0, (acc, s) => acc + _str(s)) + 16;

  static int documentBytes(String path, Map<String, dynamic> data) =>
      docNameBytes(path) + fieldsBytes(data) + 32;
}
