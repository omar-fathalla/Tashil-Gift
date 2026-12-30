#!/usr/bin/env bash
# TAG-286: prints a time zone in which it is about noon now, so a test run
# never crosses midnight between creating a receipt and opening «today».
# Usage: TZ=$(bash tool/ci/noon_tz.sh) <tests>      (an hour 0-23 for the test)
set -euo pipefail
offset=$((12 - 10#${1:-$(date -u +%H)}))
# In Etc/ names the sign is reversed: Etc/GMT-2 is two hours ahead of UTC.
if ((offset > 0)); then echo "Etc/GMT-$offset"; else echo "Etc/GMT+$((-offset))"; fi
