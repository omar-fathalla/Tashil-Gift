#!/usr/bin/env python3
"""Fails if an emulator log shows a call that leaves the machine (TAG-82 PR 2).

The Patrol tests must never reach Gemini or WhatsApp (WAHA). The app calls
them only through Cloud Functions, so the lock is on the server side: this
script reads the emulators:exec output and fails when

  - a function that talks to Gemini or WAHA started executing, or
  - a Gemini / Vertex AI / WAHA host appears anywhere in the log, or
  - a Firebase/GCP project that is not demo-* is named (projects/<id>,
    --project <id>, or a hosted app/storage host of the real projects), TAG-90.

Usage: python3 tool/ci/emulator_log_check.py LOG_FILE
Exit 0 = clean, 1 = forbidden call found, 2 = usage error.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

# Functions that call Gemini (geminiGenerate, analyzeReceipt) or WAHA.
FORBIDDEN_FUNCTIONS = [
    "geminiGenerate",
    "analyzeReceipt",
    "sendWinnerWhatsApp",
    "wahaProxy",
    "manageWhatsappSenderLink",
    "updateWhatsappWebhookConfig",
]
FORBIDDEN_HOSTS = [
    "waha.sw-point.com",
    "generativelanguage.googleapis.com",
    "firebasevertexai.googleapis.com",
    "aiplatform.googleapis.com",
]

# projects/<id>/..., --project <id>, "project <id>": every id must be demo-*.
PROJECT_RE = re.compile(r'(?:\bprojects/|--project[ =]+|\bproject[ :=]+"?)(?P<id>[a-z][a-z0-9-]{4,29})\b')
REAL_HOST_RE = re.compile(r'\btashil-gift(?:-dev)?\.(?:web\.app|firebaseapp\.com|appspot\.com|firebasestorage\.app)')

# The functions emulator prints: Beginning execution of "us-central1-geminiGenerate"
EXEC_RE = re.compile(r'Beginning execution of "(?:[a-z0-9-]+-)?(?P<fn>[A-Za-z0-9_]+)"')


def scan(text: str) -> list[str]:
    found = []
    for n, line in enumerate(text.splitlines(), 1):
        m = EXEC_RE.search(line)
        if m and m.group("fn") in FORBIDDEN_FUNCTIONS:
            found.append(f"{n}: function {m.group('fn')} ran: {line.strip()}")
            continue
        hit = False
        for h in FORBIDDEN_HOSTS:
            if h in line:
                found.append(f"{n}: host {h}: {line.strip()}")
                hit = True
                break
        if hit:
            continue
        bad = [m.group("id") for m in PROJECT_RE.finditer(line) if not m.group("id").startswith("demo-")]
        if bad or REAL_HOST_RE.search(line):
            found.append(f"{n}: non-demo project {bad[0] if bad else REAL_HOST_RE.search(line).group(0)}: {line.strip()}")
    return found


def main(argv: list[str]) -> int:
    if len(argv) != 1:
        print(__doc__, file=sys.stderr)
        return 2
    path = Path(argv[0])
    if not path.is_file():
        print(f"emulator_log_check: no log at {path}", file=sys.stderr)
        return 2
    found = scan(path.read_text(encoding="utf-8", errors="replace"))
    if found:
        print(f"emulator_log_check: {len(found)} call(s) that must not happen in an e2e run:")
        for f in found:
            print("  " + f)
        return 1
    print("emulator_log_check: OK (no Gemini or WAHA call, demo-* projects only)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
