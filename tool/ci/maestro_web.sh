#!/usr/bin/env bash
# Gate tool 5: Maestro web (TAG-82 PR 3; runs in CI since TAG-90).
#
#   bash tool/ci/maestro_web.sh                # = emulator
#   bash tool/ci/maestro_web.sh emulator       # maestro/emulator/ on the local emulators
#   bash tool/ci/maestro_web.sh emulator maestro/emulator/delegate   # one journey
#   bash tool/ci/maestro_web.sh dev            # maestro/dev/: small read-only smoke on
#                                              # https://tashil-gift-dev.web.app
#
# This script never installs Maestro. CI installs a pinned version in the
# "maestro" job of .github/workflows/gate.yml; on a computer without it the
# script exits 3 ("not set up here"). Installing it on the Mac is Mohamed's
# decision.
#
# Headless Chromium by default; HEADED=1 shows the browser (needs a display).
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
#   - Runs every maestro/support/seed_*.mjs (one per journey) inside the
#     emulators, then every flow under maestro/emulator/ (config.yaml there
#     picks the subfolders and skips flows tagged "subflow").
#   - Serves the build on 127.0.0.1:7360 with tool/ci/spa_server.py, which
#     answers index.html for any path, so a flow can open /promoter/<slug>
#     or /company/<slug> directly.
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

if [[ "$MODE" == dev && -n "${CI:-}" ]]; then
  echo "maestro_web: the dev smoke runs by hand only, never in CI." >&2; exit 1
fi
command -v maestro >/dev/null \
  || not_set_up "maestro is not installed. CI installs it in the gate's maestro job; on the Mac it needs Mohamed's approval. This script never installs it."
# Maestro names its artifacts after the steps (Arabic text): the JVM must
# write UTF-8 file names, or it fails on the first Arabic step.
if [[ "$(uname -s)" == Linux ]]; then export LC_ALL=C.UTF-8 LANG=C.UTF-8; fi
export JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} -Dsun.jnu.encoding=UTF-8 -Dfile.encoding=UTF-8"
headless=(--headless --screen-size "${MAESTRO_SCREEN_SIZE:-1280x900}")
[[ "${HEADED:-0}" == 1 ]] && headless=()

if [[ "$MODE" == dev ]]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  # Redact the account in case a Maestro version prints typed text.
  set +e
  maestro test "${headless[@]}" --debug-output "$tmp/debug" --test-output-dir "$tmp/out" maestro/dev 2>&1 \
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

# Flows: every flow under maestro/emulator/, or the files/folders given.
shift || true
flows=("$@")
[[ ${#flows[@]} -gt 0 ]] || flows=(maestro/emulator)
headless_q=""
[[ ${#headless[@]} -eq 0 ]] || headless_q=$(printf '%q ' "${headless[@]}")

OUT="$(mkdir -p "${GATE_OUT:-build/gate}/maestro" && cd "${GATE_OUT:-build/gate}/maestro" && pwd)"
LOG="$OUT/emulators.log"

# --no-web-resources-cdn: CanvasKit comes from the build, not gstatic, so the
# run does not depend on the CDN.
flutter build web --release --no-web-resources-cdn --output "$OUT/web" \
  --dart-define=FIREBASE_EMULATOR=true \
  --dart-define=SYNTHETIC_RECEIPT_FIXTURE=true \
  --dart-define=E2E_SEMANTICS=true

if [[ ! -d functions/node_modules ]]; then (cd functions && npm ci --no-audit --no-fund); fi

# Runs inside emulators:exec so the emulators stop with the flows.
inner=$(cat <<EOF
set -e
for seed in maestro/support/seed_*.mjs; do node "\$seed"; done
python3 tool/ci/spa_server.py $WEB_PORT $(printf '%q' "$OUT/web") >/dev/null 2>&1 &
srv=\$!
trap 'kill \$srv 2>/dev/null || true' EXIT
for _ in \$(seq 1 30); do curl -fsS http://127.0.0.1:$WEB_PORT/ >/dev/null 2>&1 && break; sleep 1; done
maestro test $headless_q--format junit --output $(printf '%q' "$OUT/report.xml") \
  --debug-output $(printf '%q' "$OUT/debug") --test-output-dir $(printf '%q' "$OUT/out") \
  $(printf '%q ' "${flows[@]}")
EOF
)

# emulators:exec runs its script with /bin/sh (dash on Linux), which cannot
# read bash's $'...' quoting, so the steps go through a file.
printf '%s\n' "$inner" > "$OUT/inner.sh"

# firebase.patrol.json: firebase.json's Storage target names the prod bucket.
set +e
FIREBASE_DEBUG_MODE=true FIREBASE_DEBUG_FEATURES='{"skipTokenVerification":true}' \
  npx -y "firebase-tools@${FIREBASE_TOOLS_VERSION}" emulators:exec \
  --config firebase.patrol.json --project "$PROJECT" --only auth,firestore,functions,storage \
  "bash $(printf '%q' "$OUT/inner.sh")" 2>&1 | tee "$LOG"
rc=${PIPESTATUS[0]}
set -e

python3 tool/ci/emulator_log_check.py "$LOG" || rc=1
exit "$rc"
