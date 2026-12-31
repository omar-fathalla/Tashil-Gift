/// Judges the receipts of a JSON file without compiling to JavaScript, for
/// compare.sh: `dart run tool/scan_server/native.dart in.json out.json`.
library;

import 'dart:convert';
import 'dart:io';

import 'scan_core.dart';

Future<void> main(List<String> args) async {
  final cases = jsonDecode(File(args[0]).readAsStringSync()) as List;
  final out = [for (final c in cases) jsonDecode(await judgeReceipt(jsonEncode(c)))];
  File(args[1]).writeAsStringSync(jsonEncode(out));
}
