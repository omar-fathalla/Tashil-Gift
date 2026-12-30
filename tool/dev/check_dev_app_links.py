#!/usr/bin/env python3
"""TAG-291: the deployed dev site must answer with OUR assetlinks file.

The config alone does not prove it: Hosting used to answer `[]` by itself.

  python3 tool/dev/check_dev_app_links.py https://tashil-gift-dev.web.app
"""
import json, os, sys, time, urllib.request

EXPECTED = os.path.join(os.path.dirname(os.path.abspath(__file__)), "assetlinks.dev.json")
PATH = "/.well-known/assetlinks.json"


class NoRedirect(urllib.request.HTTPRedirectHandler):
    """Android does not follow a redirect here, so it counts as a failure."""

    def redirect_request(self, *args):
        return None


def problem(url):
    """Why Android would refuse the answer of `url`, or None when it is right."""
    try:
        opener = urllib.request.build_opener(NoRedirect)
        with opener.open(f"{url.rstrip('/')}{PATH}", timeout=20) as r:
            kind, body = r.headers.get_content_type(), r.read().decode("utf-8")
        if kind != "application/json":
            return f"content type is {kind}, not application/json"
        with open(EXPECTED, encoding="utf-8") as f:
            return None if json.loads(body) == json.load(f) else f"unexpected content: {body[:200]}"
    except (OSError, ValueError) as e:
        return str(e)


def main(url, tries=5, wait=5):
    for left in reversed(range(tries)):
        why = problem(url)
        if why is None:
            print(f"{url}{PATH} is tool/dev/assetlinks.dev.json")
            return 0
        if left:  # A new release may take a few seconds to reach every edge.
            time.sleep(wait)
    print(f"::error::{url}{PATH}: {why}")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
