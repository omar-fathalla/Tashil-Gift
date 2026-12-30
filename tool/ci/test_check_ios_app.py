import os
import subprocess
import sys
import tempfile
import unittest
from base64 import b64encode

sys.path.insert(0, os.path.dirname(__file__))
from check_ios_app import forbidden_code, problems  # noqa: E402

SCRIPT = os.path.join(os.path.dirname(__file__), "..", "..", "ios", "check_app_env.sh")
GOOD = {
    "CFBundleIdentifier": "com.tashil.gift.dev",
    "MinimumOSVersion": "15.0",
    "UIDeviceFamily": [1],
    "ITSAppUsesNonExemptEncryption": False,
    "NSCameraUsageDescription": "x",
    "NSPhotoLibraryUsageDescription": "x",
}
PRIVACY = {"NSPrivacyTracking": False}


class AppTest(unittest.TestCase):
    def check(self, privacy=PRIVACY, **changes):
        return problems({**GOOD, **changes}, privacy, "com.tashil.gift.dev")

    def test_good(self):
        self.assertEqual(self.check(), [])

    def test_each_problem(self):
        for changes in (
            {"CFBundleIdentifier": "com.tashil.gift"},
            {"MinimumOSVersion": "13.0"},
            {"UIDeviceFamily": [1, 2]},
            {"NSMicrophoneUsageDescription": "x"},
            {"NSAppTransportSecurity": {"NSAllowsArbitraryLoads": True}},
            {"NSAppTransportSecurity": {"NSExceptionDomains": {"a.com": {}}}},
            {"ITSAppUsesNonExemptEncryption": True},
            {"privacy": None},
            {"privacy": {"NSPrivacyTracking": True}},
        ):
            with self.subTest(changes):
                self.assertEqual(len(self.check(**changes)), 1)

    def test_forbidden_code(self):
        with tempfile.TemporaryDirectory() as app:
            os.mkdir(os.path.join(app, "Frameworks"))
            files = {
                "Runner": b"abc CLLocationCoordinate2D",
                "Frameworks/r": b"\0AVAudioRecorder\0",
                "Frameworks/s": b"\0CLLocationManager\0CMMotionManager\0",
                "Frameworks/t": b"\0PatrolPlugin\0",
            }
            for name, data in files.items():
                with open(os.path.join(app, name), "wb") as f:
                    f.write(data)
            self.assertEqual(
                forbidden_code(app),
                [
                    ("Patrol", "Frameworks/t"),
                    ("location", "Frameworks/s"),
                    ("microphone", "Frameworks/r"),
                    ("motion", "Frameworks/s"),
                ],
            )


class EnvScriptTest(unittest.TestCase):
    def run_script(self, configuration, *defines):
        coded = ",".join(b64encode(d.encode()).decode() for d in ("FLUTTER_APP_FLAVOR=x", *defines))
        env = {**os.environ, "CONFIGURATION": configuration, "DART_DEFINES": coded}
        return subprocess.run(["sh", SCRIPT], env=env, capture_output=True, text=True)

    def test_matching(self):
        for case in (
            ("Release-dev", "APP_ENV=dev"),
            ("Profile-prod",),
            ("Release-prod", "APP_ENV=prod"),
            ("Debug-dev", "FIREBASE_EMULATOR=true"),
        ):
            with self.subTest(case):
                self.assertEqual(self.run_script(*case).returncode, 0)

    def test_refused(self):
        for case, words in (
            (("Release-dev",), "Flavor 'dev' was built with APP_ENV=prod"),
            (("Debug-prod", "APP_ENV=dev"), "Flavor 'prod' was built with APP_ENV=dev"),
            (("Profile-dev", "FIREBASE_EMULATOR=true"), "needs a debug build"),
        ):
            with self.subTest(case):
                r = self.run_script(*case)
                self.assertEqual(r.returncode, 1)
                self.assertIn(words, r.stdout)


if __name__ == "__main__":
    unittest.main()
