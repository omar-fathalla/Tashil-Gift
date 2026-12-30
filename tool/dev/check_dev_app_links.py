#!/usr/bin/env python3
"""TAG-291, TAG-350: the deployed dev site must answer with OUR two files.

The config alone does not prove it: Hosting used to answer `[]` by itself.

  python3 tool/dev/check_dev_app_links.py https://tashil-gift-dev.web.app
"""
import json, os, sys, time, urllib.request

FILES = {
    "/.well-known/assetlinks.json": "assetlinks.dev.json",
    "/.well-known/apple-app-site-association": "apple-app-site-association.dev.json",
}


class NoRedirect(urllib.request.HTTPRedirectHandler):
    """Neither phone follows a redirect here, so it counts as a failure."""

    def redirect_request(self, *args):
        return None


def problem(url, path):
    """Why the phone would refuse the answer of `url`, or None when it is right."""
    expected = os.path.join(os.path.dirname(os.path.abspath(__file__)), FILES[path])
    try:
        opener = urllib.request.build_opener(NoRedirect)
        with opener.open(f"{url.rstrip('/')}{path}", timeout=20) as r:
            kind, body = r.headers.get_content_type(), r.read().decode("utf-8")
        if kind != "application/json":
            return f"content type is {kind}, not application/json"
        with open(expected, encoding="utf-8") as f:
            return None if json.loads(body) == json.load(f) else f"unexpected content: {body[:200]}"
    except (OSError, ValueError) as e:
        return str(e)


def main(url, tries=5, wait=5):
    return max(check(url, path, tries, wait) for path in FILES)


def check(url, path, tries, wait):
    for left in reversed(range(tries)):
        why = problem(url, path)
        if why is None:
            print(f"{url}{path} is tool/dev/{FILES[path]}")
            return 0
        if left:  # A new release may take a few seconds to reach every edge.
            time.sleep(wait)
    print(f"::error::{url}{path}: {why}")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
