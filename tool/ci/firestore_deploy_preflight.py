"""TAG-103: before the Firebase deploy step, check the deploy account can read the
Firestore database metadata (`databases/(default)`).

The CLI reads the database location to deploy Firestore triggers
(`onCompanyProductWritten`) and rules. Without `roles/datastore.viewer` it
stops with a 403 halfway through the deploy. This check fails first, with the
command that fixes it.

Read-only: one OAuth token exchange and one GET. It writes nothing.
Standard library + `openssl` (on the GitHub runner) only.

Usage: python3 firestore_deploy_preflight.py --project <project-id> [--key FILE]
(the key defaults to $GOOGLE_APPLICATION_CREDENTIALS).
"""
import argparse
import base64
import json
import os
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

TOKEN_URL = "https://oauth2.googleapis.com/token"
SCOPE = "https://www.googleapis.com/auth/datastore"
DB_URL = "https://firestore.googleapis.com/v1/projects/{project}/databases/(default)"
ROLE = "roles/datastore.viewer"


class PreflightError(Exception):
    pass


def _b64(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def openssl_sign(private_key_pem: str, message: bytes) -> bytes:
    with tempfile.TemporaryDirectory() as d:
        key_path = os.path.join(d, "k.pem")
        fd = os.open(key_path, os.O_WRONLY | os.O_CREAT, 0o600)
        with os.fdopen(fd, "w") as f:
            f.write(private_key_pem)
        out = subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", key_path],
            input=message, capture_output=True, check=False,
        )
    if out.returncode != 0:
        raise PreflightError("could not sign the token request with the service account key (openssl failed)")
    return out.stdout


def build_assertion(key: dict, now: int, sign=openssl_sign) -> str:
    header = _b64(json.dumps({"alg": "RS256", "typ": "JWT"}).encode())
    claims = _b64(json.dumps({
        "iss": key["client_email"], "scope": SCOPE, "aud": TOKEN_URL,
        "iat": now, "exp": now + 600,
    }).encode())
    signing_input = f"{header}.{claims}".encode()
    return f"{header}.{claims}.{_b64(sign(key['private_key'], signing_input))}"


def _http(opener, req):
    """Returns (status, body). Network errors raise PreflightError."""
    try:
        with opener(req, timeout=30) as resp:
            return resp.status, resp.read().decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode("utf-8", "replace")
    except (urllib.error.URLError, TimeoutError, OSError) as e:
        raise PreflightError(f"network error: {e}") from e


def fix_command(project: str, email: str) -> str:
    return (f"gcloud projects add-iam-policy-binding {project} "
            f"--member=\"serviceAccount:{email}\" --role=\"{ROLE}\"")


def check(project: str, key: dict, opener=urllib.request.urlopen, sign=openssl_sign,
          now=None, retries: int = 3, sleep=time.sleep) -> str:
    """Raises PreflightError with an actionable message, else returns a summary line."""
    email = key.get("client_email", "")
    if not email or not key.get("private_key"):
        raise PreflightError("the deploy credentials are not a service account key (no client_email/private_key)")

    assertion = build_assertion(key, int(now if now is not None else time.time()), sign)
    body = urllib.parse.urlencode({
        "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer", "assertion": assertion,
    }).encode()
    status, text = _http(opener, urllib.request.Request(TOKEN_URL, data=body, method="POST"))
    if status != 200:
        raise PreflightError(f"could not get an access token for {email} (HTTP {status}): {text[:300]}")
    token = json.loads(text)["access_token"]

    url = DB_URL.format(project=project)
    for attempt in range(1, retries + 1):
        req = urllib.request.Request(url, headers={"Authorization": f"Bearer {token}"}, method="GET")
        try:
            status, text = _http(opener, req)
        except PreflightError:
            if attempt == retries:
                raise
            sleep(5 * attempt)
            continue
        if status == 200:
            loc = json.loads(text).get("locationId", "?")
            return f"{email} can read projects/{project}/databases/(default) (location {loc})"
        if status in (401, 403):
            raise PreflightError(
                f"{email} cannot read projects/{project}/databases/(default) (HTTP {status}). "
                f"The deploy needs {ROLE} on {project} to read the database location "
                f"(Firestore triggers such as onCompanyProductWritten, and firestore:rules). "
                f"A project owner runs: {fix_command(project, email)}  "
                f"Then re-run this workflow. See docs/08-ci-cd-and-release.md (IAM for deploy)."
            )
        if status == 404:
            raise PreflightError(f"projects/{project}/databases/(default) does not exist (HTTP 404). Check --project.")
        if status < 500 or attempt == retries:
            raise PreflightError(f"unexpected HTTP {status} reading projects/{project}/databases/(default): {text[:300]}")
        sleep(5 * attempt)
    raise PreflightError("unreachable")


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--project", required=True)
    ap.add_argument("--key", default=os.environ.get("GOOGLE_APPLICATION_CREDENTIALS", ""))
    args = ap.parse_args(argv)
    try:
        if not args.key:
            raise PreflightError("no key: pass --key or set GOOGLE_APPLICATION_CREDENTIALS")
        with open(args.key, encoding="utf-8") as f:
            key = json.load(f)
        print(check(args.project, key))
        return 0
    except (PreflightError, OSError, ValueError, KeyError) as e:
        print(f"::error title=Deploy preflight failed::{e}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
