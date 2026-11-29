#!/usr/bin/env bash
# Installs a pinned Maestro CLI from its official GitHub release (TAG-90).
#
#   MAESTRO_VERSION=2.12.1 MAESTRO_SHA256=<sha256 of maestro.zip> \
#     bash tool/ci/install_maestro.sh [install-dir]
#
# Used by the "maestro" job in .github/workflows/gate.yml. No `curl | bash`
# and no "latest": it downloads
#   https://github.com/mobile-dev-inc/Maestro/releases/download/cli-$MAESTRO_VERSION/maestro.zip
# and refuses it unless its SHA-256 equals MAESTRO_SHA256 (pinned in the
# workflow) AND the release's own checksums_sha256.txt. Prints the bin folder
# on stdout (the caller adds it to PATH). Needs Java 17+ to run Maestro.
set -euo pipefail

: "${MAESTRO_VERSION:?set MAESTRO_VERSION (for example 2.12.1)}"
: "${MAESTRO_SHA256:?set MAESTRO_SHA256 (sha256 of that release maestro.zip)}"
[[ "$MAESTRO_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "install_maestro: bad version '$MAESTRO_VERSION'" >&2; exit 2; }
[[ "$MAESTRO_SHA256" =~ ^[0-9a-f]{64}$ ]] || { echo "install_maestro: MAESTRO_SHA256 must be 64 hex chars" >&2; exit 2; }

DEST="${1:-$HOME/.maestro-ci/$MAESTRO_VERSION}"
BASE="https://github.com/mobile-dev-inc/Maestro/releases/download/cli-$MAESTRO_VERSION"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fsSL --retry 3 -o "$tmp/maestro.zip" "$BASE/maestro.zip"
curl -fsSL --retry 3 -o "$tmp/checksums_sha256.txt" "$BASE/checksums_sha256.txt"

actual=$(sha256sum "$tmp/maestro.zip" | awk '{print $1}')
published=$(awk '$2 == "maestro.zip" || $2 == "*maestro.zip" {print $1}' "$tmp/checksums_sha256.txt")
if [[ "$actual" != "$MAESTRO_SHA256" ]]; then
  echo "install_maestro: maestro.zip sha256 $actual does not match the pinned $MAESTRO_SHA256" >&2; exit 1
fi
if [[ "$actual" != "$published" ]]; then
  echo "install_maestro: maestro.zip sha256 $actual does not match the release checksums ($published)" >&2; exit 1
fi

rm -rf "$DEST"
mkdir -p "$DEST"
unzip -q "$tmp/maestro.zip" -d "$DEST"
[[ -x "$DEST/maestro/bin/maestro" ]] || { echo "install_maestro: no maestro/bin/maestro in the zip" >&2; exit 1; }
echo "install_maestro: Maestro $MAESTRO_VERSION verified (sha256 $actual)" >&2
echo "$DEST/maestro/bin"
