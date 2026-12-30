"""TAG-244: only the dev site says that rep links belong to the dev app."""
import json, os, re, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "tool/dev/render_firebase_dev_json.py"
LINKS = ROOT / "tool/dev/assetlinks.dev.json"


class DevAppLinksTest(unittest.TestCase):
    def render(self, web):
        with tempfile.TemporaryDirectory() as d:
            shutil.copy(ROOT / "firebase.json", d)
            if web:
                os.makedirs(Path(d, "build/web"))
            subprocess.run([sys.executable, str(SCRIPT)], cwd=d, check=True, capture_output=True)
            self.assertEqual(Path(d, "firebase.json").read_bytes(), (ROOT / "firebase.json").read_bytes())
            copy = Path(d, "build/web/assetlinks.dev.json")
            return json.loads(Path(d, "firebase.dev.json").read_text("utf-8")), copy.read_bytes() if copy.exists() else None

    def test_dev_hosting_serves_the_file(self):
        prod = json.loads((ROOT / "firebase.json").read_text("utf-8"))["hosting"]
        cfg, served = self.render(web=True)
        dev = cfg["hosting"]
        self.assertEqual(served, LINKS.read_bytes())
        first, *rest = dev["rewrites"]
        self.assertEqual(first, {"source": "/.well-known/assetlinks.json", "destination": "/assetlinks.dev.json"})
        self.assertEqual(rest, prod["rewrites"])
        self.assertEqual(rest[-1]["source"], "**")
        self.assertEqual(dev["headers"][:-1], [
            json.loads(json.dumps(h).replace(
                "https://us-central1-tashil-gift.cloudfunctions.net",
                "https://us-central1-tashil-gift.cloudfunctions.net https://us-central1-tashil-gift-dev.cloudfunctions.net"))
            for h in prod["headers"]])
        self.assertNotIn("assetlinks", (ROOT / "firebase.json").read_text("utf-8"))

    def test_no_web_build_no_copy(self):
        self.assertIsNone(self.render(web=False)[1])

    def test_the_file_names_only_the_dev_app(self):
        (entry,) = json.loads(LINKS.read_text("utf-8"))
        self.assertEqual(entry["relation"], ["delegate_permission/common.handle_all_urls"])
        target = entry["target"]
        self.assertEqual((target["namespace"], target["package_name"]), ("android_app", "com.tashil.gift.dev"))
        for f in target["sha256_cert_fingerprints"]:
            self.assertTrue(re.fullmatch(r"([0-9A-F]{2}:){31}[0-9A-F]{2}", f), f)
        self.assertTrue(target["sha256_cert_fingerprints"])


if __name__ == "__main__":
    unittest.main()
