#!/usr/bin/env python3
"""TAG-246: what a built rep app APK asks the phone for.

  python3 tool/ci/check_android_apk.py --apk app-dev-profile.apk --package com.tashil.gift.dev

Reads the final manifest (after every plugin added its own lines) with aapt2
and fails on a permission that is not in ALLOWED, on http traffic, or on
another package name. A new permission is a decision: Google Play asks about
it, so add it here with the reason.
"""
import argparse
import glob
import os
import re
import subprocess
import sys

ALLOWED = {
    "android.permission.INTERNET",
    "android.permission.ACCESS_NETWORK_STATE",
    "android.permission.CAMERA",
    # TAG-271: the background sender of receipts taken with no network.
    "android.permission.WAKE_LOCK",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    # Google's own libraries behind Firebase. The phone never asks the rep
    # about them, and Firebase calls may depend on them, so they stay.
    "com.google.android.c2dm.permission.RECEIVE",
    "com.google.android.providers.gsf.permission.READ_GSERVICES",
}
# androidx: the app's own, not asked from anybody.
OWN = ".DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"


def problems(permissions, manifest, network, package):
    """All the reasons to refuse, from the three aapt2 dumps."""
    out = []
    m = re.search(r"^package: (\S+)", permissions, re.M)
    found = m.group(1) if m else None
    if found != package:
        out.append(f"package is {found}, not {package}")
    names = set(re.findall(r"^uses-permission(?:-sdk-\d+)?: name='([^']+)'", permissions, re.M))
    if "android.permission.INTERNET" not in names:
        out.append("no permission was read: the aapt2 output has changed")
    for name in sorted(names - ALLOWED - {package + OWN}):
        out.append(f"permission not allowed: {name}")
    if not re.search(r":usesCleartextTraffic\([^)]*\)=false", manifest):
        out.append("android:usesCleartextTraffic is not false")
    if ":networkSecurityConfig(" not in manifest:
        out.append("android:networkSecurityConfig is missing")
    if not re.search(r"cleartextTrafficPermitted=\"?false", network):
        out.append("network_security_config.xml does not refuse http")
    return out, sorted(names)


def network_config_path(resources):
    """A release build shortens the names of the files under res/ (TAG-399)."""
    m = re.search(r"^\s*resource \S+ xml/network_security_config\n.*?\(file\) (\S+)", resources, re.M)
    if not m:
        sys.exit("::error::xml/network_security_config is not in the APK")
    return m.group(1)


def aapt2():
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT") or ""
    tools = glob.glob(os.path.join(sdk, "build-tools", "*", "aapt2"))
    if not tools:
        sys.exit("aapt2 not found: set ANDROID_HOME")
    return max(tools, key=lambda p: [int(n) for n in re.findall(r"\d+", p.split(os.sep)[-2])])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apk", required=True)
    ap.add_argument("--package", required=True)
    args = ap.parse_args()
    tool = aapt2()

    def dump(*what):
        return subprocess.run([tool, "dump", *what, args.apk], check=True, capture_output=True, text=True).stdout

    bad, names = problems(
        dump("permissions"),
        dump("xmltree", "--file", "AndroidManifest.xml"),
        dump("xmltree", "--file", network_config_path(dump("resources"))),
        args.package,
    )
    print(f"{args.package}: {os.path.getsize(args.apk) / 1e6:.1f} MB, permissions:")
    for n in names:
        print(f"  {n}")
    for b in bad:
        print(f"::error::{b}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
