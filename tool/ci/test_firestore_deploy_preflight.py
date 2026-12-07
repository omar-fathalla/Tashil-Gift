"""TAG-103 self-tests for firestore_deploy_preflight.py (mocked HTTP, no network).
Run: python3 -m unittest discover -s tool/ci -p 'test_*.py'"""
import contextlib
import io
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
import urllib.error
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import firestore_deploy_preflight as pf  # noqa: E402

KEY = {"client_email": "github-deployer@tashil-gift-dev.iam.gserviceaccount.com", "private_key": "unused"}


def fake_sign(_pem, _msg):
    return b"sig"


class _Resp:
    def __init__(self, status, body):
        self.status, self._body = status, body

    def read(self):
        return self._body.encode()

    def __enter__(self):
        return self

    def __exit__(self, *a):
        return False


class FakeOpener:
    """Token call answers 200; the database GET answers `db` in order."""

    def __init__(self, *db):
        self.db = list(db)
        self.requests = []

    def __call__(self, req, timeout=None):
        self.requests.append(req)
        if req.full_url == pf.TOKEN_URL:
            return _Resp(200, json.dumps({"access_token": "tok"}))
        status, body = self.db.pop(0)
        if status == "net":
            raise urllib.error.URLError("down")
        if status != 200:
            raise urllib.error.HTTPError(req.full_url, status, "x", {}, io.BytesIO(body.encode()))
        return _Resp(200, body)


def run(opener, **kw):
    return pf.check("tashil-gift-dev", KEY, opener=opener, sign=fake_sign, now=0, sleep=lambda s: None, **kw)


class PreflightTest(unittest.TestCase):
    def test_ok_is_read_only(self):
        op = FakeOpener((200, json.dumps({"locationId": "me-central1"})))
        self.assertIn("me-central1", run(op))
        db_reqs = [r for r in op.requests if r.full_url != pf.TOKEN_URL]
        self.assertEqual([r.get_method() for r in db_reqs], ["GET"])
        self.assertTrue(db_reqs[0].full_url.endswith("/projects/tashil-gift-dev/databases/(default)"))
        self.assertEqual(db_reqs[0].get_header("Authorization"), "Bearer tok")

    def test_403_names_the_role_and_command(self):
        with self.assertRaises(pf.PreflightError) as cm:
            run(FakeOpener((403, '{"error":{"status":"PERMISSION_DENIED"}}')))
        msg = str(cm.exception)
        self.assertIn("roles/datastore.viewer", msg)
        self.assertIn('gcloud projects add-iam-policy-binding tashil-gift-dev '
                      '--member="serviceAccount:github-deployer@tashil-gift-dev.iam.gserviceaccount.com" '
                      '--role="roles/datastore.viewer"', msg)

    def test_5xx_and_network_retry_then_pass(self):
        self.assertIn("can read", run(FakeOpener((503, "busy"), ("net", ""), (200, "{}"))))

    def test_5xx_gives_up(self):
        with self.assertRaises(pf.PreflightError):
            run(FakeOpener((503, ""), (503, ""), (503, "")))

    def test_404(self):
        with self.assertRaises(pf.PreflightError) as cm:
            run(FakeOpener((404, "")))
        self.assertIn("does not exist", str(cm.exception))

    def test_not_a_service_account_key(self):
        with self.assertRaises(pf.PreflightError):
            pf.check("p", {"type": "authorized_user"}, opener=FakeOpener(), sign=fake_sign)

    def test_main_prints_github_error(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(pf.main(["--project", "p", "--key", "/nonexistent.json"]), 1)
        self.assertIn("::error title=Deploy preflight failed::", out.getvalue())

    @unittest.skipUnless(shutil.which("openssl"), "openssl not installed")
    def test_openssl_jwt_verifies(self):
        with tempfile.TemporaryDirectory() as d:
            key, pub = Path(d, "k.pem"), Path(d, "p.pem")
            subprocess.run(["openssl", "genpkey", "-algorithm", "RSA", "-pkeyopt", "rsa_keygen_bits:2048",
                            "-out", str(key)], check=True, capture_output=True)
            subprocess.run(["openssl", "pkey", "-in", str(key), "-pubout", "-out", str(pub)],
                           check=True, capture_output=True)
            jwt = pf.build_assertion({"client_email": "a@b", "private_key": key.read_text()}, 100)
            head, claims, sig = jwt.split(".")
            self.assertEqual(json.loads(pf.base64.urlsafe_b64decode(claims + "==")),
                             {"iss": "a@b", "scope": pf.SCOPE, "aud": pf.TOKEN_URL, "iat": 100, "exp": 700})
            Path(d, "s").write_bytes(pf.base64.urlsafe_b64decode(sig + "=="))
            ok = subprocess.run(["openssl", "dgst", "-sha256", "-verify", str(pub), "-signature", str(Path(d, "s"))],
                                input=f"{head}.{claims}".encode(), capture_output=True)
            self.assertEqual(ok.returncode, 0, ok.stdout + ok.stderr)


if __name__ == "__main__":
    unittest.main()
