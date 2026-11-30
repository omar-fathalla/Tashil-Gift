#!/usr/bin/env python3
"""Pick the tashil-gift-dev Hosting preview channels to delete.

Every PR to dev gets its own channel "pr-<N>" (dev-preview.yml). Channels
outlive their PRs until they expire, and a site can only hold a limited
number of them; once it is full, every new PR's channel deploy fails.

Usage: prune_preview_channels.py CHANNELS_JSON OPEN_PRS_FILE KEEP_CHANNEL
  CHANNELS_JSON  output of `firebase hosting:channel:list --project tashil-gift-dev --json`
  OPEN_PRS_FILE  open PR numbers, one per line
  KEEP_CHANNEL   the channel this run deploys (never deleted)

Prints one channel id per line: every "pr-<N>" channel whose PR is not open.
"live" and channels not named pr-<N> are never touched.
"""
import json
import re
import sys


def channel_ids(doc):
    result = doc.get("result", doc) if isinstance(doc, dict) else doc
    channels = result.get("channels", []) if isinstance(result, dict) else result
    for ch in channels or []:
        name = ch.get("name", "") if isinstance(ch, dict) else str(ch)
        yield name.rsplit("/", 1)[-1]


def to_delete(doc, open_prs, keep):
    out = []
    for cid in channel_ids(doc):
        m = re.fullmatch(r"pr-(\d+)", cid)
        if not m or cid == keep or m.group(1) in open_prs:
            continue
        out.append(cid)
    return sorted(set(out))


def main():
    with open(sys.argv[1]) as f:
        doc = json.load(f)
    with open(sys.argv[2]) as f:
        open_prs = {line.strip() for line in f if line.strip()}
    for cid in to_delete(doc, open_prs, sys.argv[3]):
        print(cid)


if __name__ == "__main__":
    main()
