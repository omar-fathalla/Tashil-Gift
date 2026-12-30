#!/usr/bin/env python3
"""TAG-349: what a built rep app for iPhone asks the phone for.

  python3 tool/ci/check_ios_app.py --app build/ios/iphoneos/Runner.app --bundle com.tashil.gift.dev

Reads the final Info.plist of the built app and fails on another bundle id,
another minimum iOS, iPad support, a permission that is not in ALLOWED, http
traffic, a missing privacy file, or code from any package that Apple asks a
reason for (or that is only for tests). A new permission is a decision: Apple asks about it, so add it here with the reason.
"""
import argparse
import os
import plistlib
import sys

MIN_IOS = "15.0"
ALLOWED = {
    # The receipt photo.
    "NSCameraUsageDescription",
    # A receipt photo picked from the phone.
    "NSPhotoLibraryUsageDescription",
}
# Code that must not be in the app, whichever package brings it.
FORBIDDEN = {
    # The `record` package. Apple refuses an upload with it and without a
    # microphone text (packages/record_ios_empty).
    "microphone": (b"requestRecordPermission", b"AVAudioRecorder"),
    # file_picker's camera. Apple warns: 90683 (packages/file_picker_no_ios).
    "location": (b"CLLocationManager",),
    "motion": (b"CMMotionManager",),
    # The web test tool (packages/patrol_web).
    "Patrol": (b"PatrolPlugin", b"PatrolServer"),
}


def problems(info, privacy, bundle):
    """All the reasons to refuse, from the two property lists."""
    out = []
    if info.get("CFBundleIdentifier") != bundle:
        out.append(f"bundle id is {info.get('CFBundleIdentifier')}, not {bundle}")
    if info.get("MinimumOSVersion") != MIN_IOS:
        out.append(f"minimum iOS is {info.get('MinimumOSVersion')}, not {MIN_IOS}")
    if info.get("UIDeviceFamily") != [1]:
        out.append(f"UIDeviceFamily is {info.get('UIDeviceFamily')}, not iPhone only")
    for name in permissions(info):
        if name not in ALLOWED:
            out.append(f"permission not allowed: {name}")
    ats = info.get("NSAppTransportSecurity", {})
    if any(k.startswith("NSAllows") and v for k, v in ats.items()) or ats.get("NSExceptionDomains"):
        out.append("NSAppTransportSecurity allows http")
    # Without it App Store Connect asks at every upload. false = only standard
    # encryption: https, and the phone's own for the waiting receipts.
    if info.get("ITSAppUsesNonExemptEncryption") is not False:
        out.append("ITSAppUsesNonExemptEncryption is not false")
    if privacy is None:
        out.append("PrivacyInfo.xcprivacy is not in the app")
    elif privacy.get("NSPrivacyTracking") is not False:
        out.append("PrivacyInfo.xcprivacy does not say NSPrivacyTracking = false")
    return out


def permissions(info):
    return sorted(k for k in info if k.endswith("UsageDescription"))


def forbidden_code(app):
    """(kind, file) of every file in the app that holds code from FORBIDDEN."""
    found = []
    for folder, _, names in os.walk(app):
        for name in names:
            path = os.path.join(folder, name)
            if os.path.islink(path):
                continue
            with open(path, "rb") as f:
                data = f.read()
            for kind, marks in FORBIDDEN.items():
                if any(m in data for m in marks):
                    found.append((kind, os.path.relpath(path, app)))
    return sorted(found)


def load(path):
    if not os.path.exists(path):
        return None
    with open(path, "rb") as f:
        return plistlib.load(f)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--app", required=True)
    ap.add_argument("--bundle", required=True)
    args = ap.parse_args()
    info = load(os.path.join(args.app, "Info.plist"))
    if info is None:
        sys.exit(f"no Info.plist in {args.app}")
    bad = problems(info, load(os.path.join(args.app, "PrivacyInfo.xcprivacy")), args.bundle)
    bad += [f"{kind} code in {f}" for kind, f in forbidden_code(args.app)]
    size = sum(
        os.path.getsize(os.path.join(d, n)) for d, _, names in os.walk(args.app) for n in names
    )
    print(f"{info.get('CFBundleIdentifier')} {info.get('CFBundleShortVersionString')}"
          f"+{info.get('CFBundleVersion')}: {size / 1e6:.1f} MB, iOS {info.get('MinimumOSVersion')}, permissions:")
    for n in permissions(info):
        print(f"  {n}")
    for b in bad:
        print(f"::error::{b}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
