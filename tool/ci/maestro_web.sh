#!/usr/bin/env bash
# Gate tool 5 (TAG-82 PR 3, CI in TAG-90): Maestro web (Chromium).
#
#   bash tool/ci/maestro_web.sh                # = emulator
#   bash tool/ci/maestro_web.sh emulator       # maestro/emulator/<journey>/*.yaml on the local emulators
#   bash tool/ci/maestro_web.sh dev            # maestro/dev/: small read-only smoke on
#                                              # https://tashil-gift-dev.web.app (by hand, Mac only)
#
# emulator runs on macOS and Linux, locally and in CI (job "maestro" in
# .github/workflows/gate.yml, headless Chromium on ubuntu-24.04). This script
# never installs Maestro: CI installs a pinned, checksum-verified release with
# tool/ci/install_maestro.sh; without `maestro` on PATH it exits 3 ("not set up
# here"), which run_gate.sh reports as not a pass. HEADED=1 shows the browser.
#
# Layout (shared by every journey, TAG-89/90/91):
#   maestro/emulator/<journey>/*.yaml          flows (one level deep; files in
#                                              <journey>/subflows/ are runFlow targets)
#   maestro/support/seed_<journey>.mjs         every seed runs before every flow,
#                                              so each journey uses its own slugs/ids
#
# emulator (the main one):
#   - Builds the web app with FIREBASE_EMULATOR=true (project
#     demo-tashil-branch, 127.0.0.1 only), SYNTHETIC_RECEIPT_FIXTURE=true and
#     E2E_SEMANTICS=true (Flutter builds the accessibility tree Maestro reads;
#     prod and dev builds never set it).
#   - Same server-side lock as Patrol (tool/ci/e2e_safety.sh): demo-* only, no
#     Google credentials, refuses functions/.secret.local and
#     functions/.env.local, WAHA_BACKEND_URL on 127.0.0.1. After the run,
#     tool/ci/emulator_log_check.py fails it on any Gemini/WAHA call.
#   - Runs every maestro/support/seed_*.mjs, then serves the build on
#     127.0.0.1:7360 with SPA fallback (tool/ci/spa_server.py) so deep links
#     like /promoter/<slug> or /company/<slug> load index.html.
#   - JUnit report: $GATE_OUT/maestro/report.xml.
#
# dev (by hand only):
#   - Needs MAESTRO_DEV_ADMIN_EMAIL and MAESTRO_DEV_ADMIN_PASSWORD from the
#     Mac's local environment. They are never printed: Maestro reads MAESTRO_*
#     variables itself, and its output is redacted.
#   - Only signs in and opens a campaign. No receipt, no gift, no save.
#   - Maestro's screenshots and logs (they show the login screen) go to a
#     temp folder that is deleted after the run. Nothing is kept or uploaded.
set -euo pipefail

ROOT=$(git rev-parse --show-toplevel)
cd "$ROOT"
export FIREBASE_TOOLS_VERSION="${FIREBASE_TOOLS_VERSION:-15.37.0}"
MODE="${1:-emulator}"
PROJECT=demo-tashil-branch
WEB_PORT=7360           # must match url: in maestro/emulator/*.yaml
DEV_URL=https://tashil-gift-dev.web.app/

not_set_up() { echo "maestro_web: $*" >&2; exit 3; }

case "$MODE" in
  emulator)
    source tool/ci/e2e_safety.sh
    e2e_safety_check "$PROJECT" maestro_web || exit 1
    ;;
  dev)
    unset GOOGLE_APPLICATION_CREDENTIALS GOOGLE_CLOUD_PROJECT GCLOUD_PROJECT FIREBASE_TOKEN
    for f in maestro/dev/*.yaml; do
      grep -qx "url: $DEV_URL" "$f" || { echo "maestro_web: $f must open $DEV_URL only" >&2; exit 1; }
      if grep -qE '^\s*-\s*(takeScreenshot|startRecording)' "$f"; then
        echo "maestro_web: $f must not take screenshots or recordings (login screen)" >&2; exit 1
      fi
    done
    if [[ -z "${MAESTRO_DEV_ADMIN_EMAIL:-}" || -z "${MAESTRO_DEV_ADMIN_PASSWORD:-}" ]]; then
      echo "maestro_web: set MAESTRO_DEV_ADMIN_EMAIL and MAESTRO_DEV_ADMIN_PASSWORD in the Mac's local environment." >&2
      exit 1
    fi
    ;;
  *) echo "usage: $0 [emulator|dev]" >&2; exit 2 ;;
esac

if [[ "$MODE" == dev ]]; then
  # The hosted smoke signs in with a real dev account: by hand on the Mac only.
  [[ -z "${CI:-}" ]] || { echo "maestro_web: the dev smoke never runs in CI." >&2; exit 1; }
  [[ "$(uname -s)" == Darwin ]] || not_set_up "the dev smoke runs on the Mac only (this is $(uname -s))."
fi
command -v maestro >/dev/null \
  || not_set_up "maestro is not installed (CI: tool/ci/install_maestro.sh; this script never installs it)."
# No usage analytics or upsell banners from the CLI.
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED=true
# Arabic selectors: the JVM must read the flow files as UTF-8 whatever the locale.
export LC_ALL=C.UTF-8 JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} -Dfile.encoding=UTF-8 -Dsun.jnu.encoding=UTF-8"

if [[ "$MODE" == dev ]]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  # Redact the account in case a Maestro version prints typed text.
  set +e
  maestro test -p web --debug-output "$tmp/debug" --test-output-dir "$tmp/out" maestro/dev 2>&1 \
    | python3 -c '
import os, sys
secrets = [v for v in (os.environ.get("MAESTRO_DEV_ADMIN_EMAIL"), os.environ.get("MAESTRO_DEV_ADMIN_PASSWORD")) if v]
for line in sys.stdin:
    for s in secrets:
        line = line.replace(s, "***")
    sys.stdout.write(line)
    sys.stdout.flush()
'
  rc=${PIPESTATUS[0]}
  exit "$rc"
fi

OUT="$(mkdir -p "${GATE_OUT:-build/gate}/maestro" && cd "${GATE_OUT:-build/gate}/maestro" && pwd)"
LOG="$OUT/emulators.log"

flows=()
while IFS= read -r f; do flows+=("$f"); done < <(find maestro/emulator -mindepth 2 -maxdepth 2 -name '*.yaml' | sort)
[[ ${#flows[@]} -gt 0 ]] || { echo "maestro_web: no flows in maestro/emulator/<journey>/" >&2; exit 1; }
seeds=()
while IFS= read -r f; do seeds+=("$f"); done < <(find maestro/support -maxdepth 1 -name 'seed_*.mjs' | sort)
for f in "${flows[@]}"; do
  grep -qE "^url: http://127\.0\.0\.1:$WEB_PORT/" "$f" \
    || { echo "maestro_web: $f must open http://127.0.0.1:$WEB_PORT/ only" >&2; exit 1; }
done
echo "maestro_web: flows: ${flows[*]}"
echo "maestro_web: seeds: ${seeds[*]}"

flutter build web --release --output "$OUT/web" \
  --dart-define=FIREBASE_EMULATOR=true \
  --dart-define=SYNTHETIC_RECEIPT_FIXTURE=true \
  --dart-define=E2E_SEMANTICS=true

if [[ ! -d functions/node_modules ]]; then (cd functions && npm ci --no-audit --no-fund); fi

headless="--headless"
[[ "${HEADED:-0}" == 1 ]] && headless=""

# Runs inside emulators:exec so the emulators stop with the flows.
seed_cmds=""
for s in "${seeds[@]}"; do seed_cmds+="node $(printf '%q' "$s")"$'\n'; done
flow_args=$(printf '%q ' "${flows[@]}")
inner=$(cat <<EOF
set -e
$seed_cmds
python3 tool/ci/spa_server.py --port $WEB_PORT --directory $(printf '%q' "$OUT/web") &
srv=\$!
trap 'kill \$srv 2>/dev/null || true' EXIT
for _ in \$(seq 1 30); do curl -fsS http://127.0.0.1:$WEB_PORT/ >/dev/null 2>&1 && break; sleep 1; done
maestro test -p web $headless --screen-size 1280x900 --exclude-tags subflow \
  --format junit --output $(printf '%q' "$OUT/report.xml") --test-suite-name maestro-emulator \
  --debug-output $(printf '%q' "$OUT/debug") --flatten-debug-output \
  --test-output-dir $(printf '%q' "$OUT/out") $flow_args
EOF
)

# firebase.patrol.json: firebase.json's Storage target names the prod bucket.
set +e
FIREBASE_DEBUG_MODE=true FIREBASE_DEBUG_FEATURES='{"skipTokenVerification":true}' \
  npx -y "firebase-tools@${FIREBASE_TOOLS_VERSION}" emulators:exec \
  --config firebase.patrol.json --project "$PROJECT" --only auth,firestore,functions,storage \
  "bash -c $(printf '%q' "$inner")" 2>&1 | tee "$LOG"
rc=${PIPESTATUS[0]}
set -e

python3 tool/ci/emulator_log_check.py "$LOG" || rc=1
[[ -s "$OUT/report.xml" ]] || { echo "maestro_web: no JUnit report at $OUT/report.xml" >&2; rc=1; }
exit "$rc"
