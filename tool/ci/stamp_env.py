#!/usr/bin/env python3
"""Stamps the environment into a built web/version.json.

  stamp_env.py build/web dev    -> env "dev",  environment "Development (tashil-gift-dev)"
  stamp_env.py build/web prod   -> env "prod", environment "Production (Firebase)"

Only the built copy is changed (the repo's web/version.json stays env "prod").
Version fields are never touched.

TAG-121: for dev, the Cloud Functions preconnect in the built index.html is
switched to the dev host, so a dev build warms the server it
actually calls. Fails loudly if that line is missing. Prod is never touched.
"""
import json, re, sys

LABELS = {"prod": "Production (Firebase)", "dev": "Development (tashil-gift-dev)"}

if len(sys.argv) != 3 or sys.argv[2] not in LABELS:
    print("usage: stamp_env.py <build/web> <prod|dev>")
    sys.exit(2)
path = f"{sys.argv[1]}/version.json"
env = sys.argv[2]
with open(path, encoding="utf-8") as f:
    d = json.load(f)
d["env"] = env
d["environment"] = LABELS[env]
with open(path, "w", encoding="utf-8") as f:
    json.dump(d, f, indent=2, ensure_ascii=False)
    f.write("\n")
print(f"{path}: env={env}")

DEV_FUNCTIONS_HOST = "us-central1-tashil-gift-dev.cloudfunctions.net"
# The one Cloud Functions preconnect in web/index.html, whatever project it names.
FUNCTIONS_PRECONNECT = re.compile(
    r'(<link rel="preconnect" href="https://)us-central1-[a-z0-9-]+\.cloudfunctions\.net(")')

if env == "dev":
    index_path = f"{sys.argv[1]}/index.html"
    with open(index_path, encoding="utf-8") as f:
        html = f.read()
    html, count = FUNCTIONS_PRECONNECT.subn(rf"\g<1>{DEV_FUNCTIONS_HOST}\g<2>", html)
    if count != 1:
        print(f"{index_path}: expected exactly one Cloud Functions preconnect, found {count}")
        sys.exit(1)
    with open(index_path, "w", encoding="utf-8") as f:
        f.write(html)
    print(f"{index_path}: functions preconnect -> {DEV_FUNCTIONS_HOST}")
