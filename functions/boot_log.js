/**
 * TAG-249: one log line per page open (how long the page took to appear).
 *
 * The page sends it with navigator.sendBeacon (text/plain, so no CORS
 * preflight): once on the first frame, or once with done=false when it is
 * hidden or closed before that. Nothing is written to Firestore, and nothing
 * personal is logged: no slug, no uid, no full IP, only its first half to tell
 * the mobile networks apart.
 */
const MAX_BODY_CHARS = 1024;
const MAX_MS = 60 * 60 * 1000;
const MAX_BYTES = 50 * 1000 * 1000;
const BOOT_LOG_MAX_INSTANCES = 2;

const PAGES = new Set(["c", "client", "promoter", "submit", "e", "event", "portal", "p", "brand",
  "company", "ops", "agency", "operations", "ep", "event-portal", "admin", "login", "auth", "root"]);
// Where main.dart.js came from (web/flutter_bootstrap.js).
const FILE_SOURCES = new Set(["cdn", "fallback", "skipped", "site"]);
// Why the page gave Cloudflare up (TAG-276).
const FAIL_KINDS = new Set(["no_answer", "stalled", "http", "network", "script"]);
const NETWORKS = new Set(["slow-2g", "2g", "3g", "4g"]);

function int(v, max) {
  return typeof v === "number" && Number.isFinite(v) && v >= 0 && v <= max ? Math.round(v) : null;
}

/** "197.34.10.7" -> "197.34"; "2c0f:fc88:5::1" -> "2c0f:fc88". */
function networkOf(ip) {
  const s = String(ip || "").trim();
  const v4 = /^(?:::ffff:)?(\d{1,3})\.(\d{1,3})\.\d{1,3}\.\d{1,3}$/.exec(s);
  if (v4) return `${v4[1]}.${v4[2]}`;
  const v6 = /^([0-9a-f]{1,4}):([0-9a-f]{1,4}):/i.exec(s);
  return v6 ? `${v6[1]}:${v6[2]}`.toLowerCase() : null;
}

function hostOf(origin) {
  const m = /^https:\/\/([a-z0-9.-]{1,100})$/i.exec(String(origin || ""));
  return m ? m[1].toLowerCase() : null;
}

/** The fields to log, or null when the body is not a boot report. */
function parseBootReport(body, headers = {}) {
  if (typeof body !== "string" || !body || body.length > MAX_BODY_CHARS) return null;
  let d;
  try {
    d = JSON.parse(body);
  } catch {
    return null;
  }
  if (!d || typeof d !== "object" || typeof d.done !== "boolean") return null;
  const ms = int(d.ms, MAX_MS);
  if (ms === null) return null;
  return {
    id: /^[a-z0-9]{6,16}$/.test(d.id) ? d.id : null,
    done: d.done,
    ms,
    page: PAGES.has(d.page) ? d.page : "other",
    htmlMs: int(d.html, MAX_MS),
    jsStartMs: int(d.jsStart, MAX_MS),
    jsEndMs: int(d.jsEnd, MAX_MS),
    // 0 = the copy saved on the device was used.
    jsSentBytes: int(d.jsSent, MAX_BYTES),
    // Same build = same size; it stands for the release number.
    jsSize: int(d.jsSize, MAX_BYTES),
    wasmEndMs: int(d.wasmEnd, MAX_MS),
    files: FILE_SOURCES.has(d.files) ? d.files : null,
    failKind: d.files === "fallback" && FAIL_KINDS.has(d.fail) ? d.fail : null,
    // From asking Cloudflare to the headers of its first answer.
    firstByteMs: int(d.first, MAX_MS),
    wasHidden: d.hid === true,
    net: NETWORKS.has(d.net) ? d.net : null,
    host: hostOf(headers.origin),
    ipNet: networkOf(String(headers["x-forwarded-for"] || "").split(",")[0]),
  };
}

function handleBootLog(req, res, log = (line) => console.log(line)) {
  res.set("Cache-Control", "no-store");
  if (req.method !== "POST") {
    res.status(405).send("");
    return;
  }
  const body = req.rawBody ? req.rawBody.toString("utf8") : req.body;
  const report = parseBootReport(body, req.headers || {});
  if (!report) {
    res.status(400).send("");
    return;
  }
  log(JSON.stringify({ severity: "INFO", message: "page_boot", ...report }));
  res.status(204).send("");
}

module.exports = { handleBootLog, parseBootReport, networkOf, BOOT_LOG_MAX_INSTANCES };
