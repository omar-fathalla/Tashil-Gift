#!/usr/bin/env bash
# TAG-273, run by CI: the committed bundle is the current Dart rules, and it
# answers the same as they do natively.
set -euo pipefail
cd "$(dirname "$0")/../.."
tool/scan_server/build.sh --check
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
node tool/scan_server/compare.js write "$tmp/cases.json"
dart run tool/scan_server/native.dart "$tmp/cases.json" "$tmp/native.json"
node tool/scan_server/compare.js check "$tmp/cases.json" "$tmp/native.json"
