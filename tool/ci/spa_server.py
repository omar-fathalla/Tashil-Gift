#!/usr/bin/env python3
"""Serves a Flutter web build on 127.0.0.1 with SPA fallback (TAG-90).

Deep links such as /promoter/<slug>, /company/<slug> or /ops/<slug> have no
file on disk; like Firebase Hosting's rewrite to /index.html, any path that is
not a file is answered with index.html, so the app's router can handle it.
Loopback only, never a public interface.

Usage: python3 tool/ci/spa_server.py --port 7360 --directory build/web
"""
from __future__ import annotations

import argparse
import functools
import http.server
import os
import sys
import urllib.parse


class SpaHandler(http.server.SimpleHTTPRequestHandler):
    def send_head(self):  # noqa: D401 (stdlib override)
        path = urllib.parse.urlsplit(self.path).path
        local = self.translate_path(path)
        if not os.path.isfile(local) and not (os.path.isdir(local) and path.endswith("/")):
            self.path = "/index.html"
        return super().send_head()

    def end_headers(self):
        # Every run serves a fresh build: never let the browser reuse an old one.
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, fmt, *args):  # quiet: the emulator log is what matters
        if os.environ.get("SPA_SERVER_VERBOSE") == "1":
            super().log_message(fmt, *args)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--port", type=int, default=7360)
    ap.add_argument("--directory", required=True)
    ap.add_argument("--bind", default="127.0.0.1")
    a = ap.parse_args(argv)
    if a.bind not in ("127.0.0.1", "localhost", "::1"):
        print(f"spa_server: refusing non-loopback bind {a.bind}", file=sys.stderr)
        return 2
    if not os.path.isfile(os.path.join(a.directory, "index.html")):
        print(f"spa_server: no index.html in {a.directory}", file=sys.stderr)
        return 2
    handler = functools.partial(SpaHandler, directory=a.directory)
    with http.server.ThreadingHTTPServer((a.bind, a.port), handler) as srv:
        srv.serve_forever()
    return 0


if __name__ == "__main__":
    sys.exit(main())
