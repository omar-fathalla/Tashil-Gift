"""TAG-244, TAG-350: only the dev site says that rep links belong to the dev apps."""
import contextlib, http.server, io, json, os, re, shutil, subprocess, sys, tempfile, threading, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "tool/dev/render_firebase_dev_json.py"
LINKS = ROOT / "tool/dev/assetlinks.dev.json"
APPLE = ROOT / "tool/dev/apple-app-site-association.dev.json"
sys.path.insert(0, str(ROOT / "tool/dev"))
import check_dev_app_links


class DevAppLinksTest(unittest.TestCase):
    def render(self, web):
        with tempfile.TemporaryDirectory() as d:
            shutil.copy(ROOT / "firebase.json", d)
            if web:
                os.makedirs(Path(d, "build/web"))
            subprocess.run([sys.executable, str(SCRIPT)], cwd=d, check=True, capture_output=True)
            self.assertEqual(Path(d, "firebase.json").read_bytes(), (ROOT / "firebase.json").read_bytes())
            copies = [Path(d, "build/web", p.name) for p in (LINKS, APPLE)]
            return json.loads(Path(d, "firebase.dev.json").read_text("utf-8")), [c.read_bytes() for c in copies if c.exists()]

    def test_dev_hosting_serves_the_file(self):
        prod = json.loads((ROOT / "firebase.json").read_text("utf-8"))["hosting"]
        cfg, served = self.render(web=True)
        dev = cfg["hosting"]
        self.assertEqual(served, [LINKS.read_bytes(), APPLE.read_bytes()])
        first, second, *rest = dev["rewrites"]
        self.assertEqual(first, {"source": "/.well-known/assetlinks.json", "destination": "/assetlinks.dev.json"})
        self.assertEqual(second, {"source": "/.well-known/apple-app-site-association",
                                  "destination": "/apple-app-site-association.dev.json"})
        self.assertEqual([h["headers"] for h in dev["headers"][-2:]],
                         [[{"key": "Content-Type", "value": "application/json"}]] * 2)
        self.assertEqual(rest, prod["rewrites"])
        self.assertEqual(rest[-1]["source"], "**")
        self.assertEqual(dev["headers"][:-2], [
            json.loads(json.dumps(h).replace(
                "https://us-central1-tashil-gift.cloudfunctions.net",
                "https://us-central1-tashil-gift.cloudfunctions.net https://us-central1-tashil-gift-dev.cloudfunctions.net"))
            for h in prod["headers"]])
        for name in ("assetlinks", "apple-app-site"):
            self.assertNotIn(name, (ROOT / "firebase.json").read_text("utf-8"))
        # TAG-291: else Hosting answers `[]` itself, before the rewrite.
        self.assertEqual(dev["appAssociation"], "NONE")
        self.assertNotIn("appAssociation", prod)

    def test_the_invitation_page_shows_the_dev_picture(self):
        # TAG-320: one file for both sites; only the picture's address changes.
        page = (ROOT / "web/join.html").read_text("utf-8")
        with tempfile.TemporaryDirectory() as d:
            shutil.copy(ROOT / "firebase.json", d)
            os.makedirs(Path(d, "build/web"))
            Path(d, "build/web/join.html").write_text(page, "utf-8")
            subprocess.run([sys.executable, str(SCRIPT)], cwd=d, check=True, capture_output=True)
            dev = Path(d, "build/web/join.html").read_text("utf-8")
        self.assertIn('content="https://tashil-gift-dev.web.app/icons/tashil-gift-512.png"', dev)
        changed = [(a, b) for a, b in zip(page.splitlines(), dev.splitlines()) if a != b]
        self.assertEqual([a.strip().split('"')[1] for a, _ in changed], ["og:image"])

    def test_no_web_build_no_copy(self):
        self.assertEqual(self.render(web=False)[1], [])

    def test_the_file_names_only_the_dev_app(self):
        (entry,) = json.loads(LINKS.read_text("utf-8"))
        self.assertEqual(entry["relation"], ["delegate_permission/common.handle_all_urls"])
        target = entry["target"]
        self.assertEqual((target["namespace"], target["package_name"]), ("android_app", "com.tashil.gift.dev"))
        for f in target["sha256_cert_fingerprints"]:
            self.assertTrue(re.fullmatch(r"([0-9A-F]{2}:){31}[0-9A-F]{2}", f), f)
        self.assertTrue(target["sha256_cert_fingerprints"])

    def test_the_apple_file_names_only_the_dev_app(self):
        (entry,) = json.loads(APPLE.read_text("utf-8"))["applinks"]["details"]
        self.assertEqual(entry["appIDs"], ["TX5G7GZL6T.com.tashil.gift.dev"])

    def check_answer(self, status, kind, body, apple=None):
        class Site(http.server.BaseHTTPRequestHandler):
            def do_GET(self):
                android = self.path == "/.well-known/assetlinks.json"
                self.send_response(status if android else 200)
                self.send_header("Content-Type", kind if android else "application/json")
                self.send_header("Location", "/elsewhere")
                self.end_headers()
                self.wfile.write(body if android else apple or APPLE.read_bytes())

            def log_message(self, *args):
                pass

        with http.server.HTTPServer(("127.0.0.1", 0), Site) as site:
            threading.Thread(target=site.serve_forever, daemon=True).start()
            try:
                with contextlib.redirect_stdout(io.StringIO()):
                    return check_dev_app_links.main(f"http://127.0.0.1:{site.server_port}", tries=2, wait=0)
            finally:
                site.shutdown()

    def test_the_deployed_answer_is_checked(self):
        good = LINKS.read_bytes()
        self.assertEqual(self.check_answer(200, "application/json", good), 0)
        self.assertEqual(self.check_answer(200, "application/json; charset=utf-8", good), 0)
        for bad in [(200, "application/json", b"[]"), (200, "text/html", good),
                    (200, "application/json", b"<html>"), (302, "application/json", good),
                    (404, "application/json", good)]:
            self.assertEqual(self.check_answer(*bad), 1, bad)
        self.assertEqual(self.check_answer(200, "application/json", good, apple=b"{}"), 1)


if __name__ == "__main__":
    unittest.main()
