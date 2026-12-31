#!/usr/bin/env bash
# TAG-273: compiles the app's scan rules to functions/scan/scan_rules.js.
# The built file is committed: a functions deploy or a rollback to any SHA then
# ships the rules of that SHA, and needs no Flutter.
#   tool/scan_server/build.sh           rebuild
#   tool/scan_server/build.sh --check   fail when the committed file is stale
set -euo pipefail
cd "$(dirname "$0")/../.."
out=functions/scan/scan_rules.js
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
dart compile js -O2 --no-source-maps -o "$tmp/scan_rules.js" tool/scan_server/main.dart
if [[ "${1:-}" == --check ]]; then
  cmp -s "$tmp/scan_rules.js" "$out" || {
    echo "::error::$out does not match the Dart rules. Run tool/scan_server/build.sh and commit it."; exit 1; }
  echo "$out is up to date"
else
  mkdir -p "$(dirname "$out")"; cp "$tmp/scan_rules.js" "$out"; wc -c "$out"
fi
