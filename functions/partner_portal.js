/**
 * Partner portal (Brand Executive /portal and Agency Ops /ops) server-side auth.
 *
 * TAG-70: passwords are scrypt hashes in portal_secrets (server only, see
 * portal_secrets.js). The legacy plaintext fields/defaults are read only for
 * an entity with no hash yet, while env_config.portalPasswordFallback() is on.
 * These callables never return a password.
 *
 * partnerPortalInfo:  public branding (name + logo) and credential versions,
 *                     used for the login screen and session revalidation.
 * partnerPortalLogin: verifies username/password for the requested role.
 *
 * TAG-319: the username may be a person's own mobile number. Only for a client
 * that sends personSessions: true, i.e. one that checks such a session with
 * partnerPortalInfo's `person`; an older one would sign the person out on the
 * next reload.
 */
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const admin = require("./admin_sdk");
const { RateLimitError, clientKey, consumeRateLimit, hash } = require("./rate_limit");
const { LoginThrottledError, beginLoginAttempt, isContention, loginClientIp, recordLoginSuccess } = require("./login_throttle");
const { portalPasswordFallback } = require("./env_config");
const {
  SECRETS, LOOKUP, companySecretId, campaignSecretId, lookupKey,
  verifyPassword, dummyVerify, safeEqual,
} = require("./portal_secrets");
const { egyptMobile, verifyPersonLogin, markPersonLogin, personTokenSpec, personSessionState } = require("./portal_people");

const MINUTE = 60 * 1000;
const DAY = 24 * 60 * MINUTE;
const INFO_CLIENT_LIMITS = [
  { name: "min", windowMs: MINUTE, max: 60 },
  { name: "day", windowMs: DAY, max: 2000 },
];

const callableOptions = {
  region: "us-central1",
  memory: "256MiB",
  // Portal visitors are often not signed in. App Check is monitored, not
  // enforced: the Android/iOS builds use the web app id and cannot mint App
  // Check tokens. Brute force is bounded by loginThrottle and rate limits.
  enforceAppCheck: false,
};

const { ROLE_BRAND, ROLE_AGENCY } = require("./portal_secrets");

function str(v) {
  return v === undefined || v === null ? "" : String(v).trim();
}
function ver(v) {
  const n = Number(v);
  return Number.isFinite(n) ? Math.trunc(n) : 1;
}
function cleanId(v, max = 128) {
  const s = str(v);
  if (s.length > max || /[/]/.test(s)) return "";
  return s;
}

// ---- Default credentials (parity with PartnerPortalAuthService in Dart) ----
function sanitizeSlug(raw) {
  const c = str(raw).toLowerCase().replace(/[^a-z0-9_-]/g, "");
  return c || "partner";
}
// Mirrors the Dart code as compiled for the web (dart2js number semantics),
// which is what produced every default credential admins have shared.
function deterministicPin(input, salt) {
  let h = 2166136261;
  const combined = `${salt}:${input}`;
  for (let i = 0; i < combined.length; i++) {
    h = (h ^ combined.charCodeAt(i)) >>> 0;
    h = ((h * 16777619) & 0x7fffffff) >>> 0;
  }
  return String((h % 9000) + 1000);
}
const defaults = {
  brandUser: (s) => `brand_${sanitizeSlug(s)}`,
  brandPass: (s) => `Bm#${sanitizeSlug(s)}${deterministicPin(sanitizeSlug(s), "BM2026")}`,
  agencyUser: (s) => `ops_${sanitizeSlug(s)}`,
  agencyPass: (s) => `Op#${sanitizeSlug(s)}${deterministicPin(sanitizeSlug(s), "OPS2026")}`,
  campUser: (s, e) => {
    const short = String(e).replace(/[^a-zA-Z0-9]/g, "").toLowerCase();
    const suffix = short.length >= 4 ? short.substring(0, 4) : short || "camp";
    return `ops_${sanitizeSlug(s)}_${suffix}`;
  },
  campPass: (s, e) => `Cp#${sanitizeSlug(s)}${deterministicPin(`${sanitizeSlug(s)}:${e}`, "CAMP2026")}`,
};

function sameUser(a, b) {
  return str(a).toLowerCase() === str(b).toLowerCase();
}

/**
 * Legacy plaintext check (field, else the computable default). Used only for
 * an entity that has no portal_secrets doc yet, and only while
 * env_config.portalPasswordFallback() is on (until the production migration).
 */
function legacyCompany(company, slug, role) {
  const c = company || {};
  return role === ROLE_BRAND
    ? { user: str(c.brandManagerUsername) || defaults.brandUser(slug), pass: str(c.brandManagerPassword) || defaults.brandPass(slug) }
    : { user: str(c.agencyOpsUsername) || defaults.agencyUser(slug), pass: str(c.agencyOpsPassword) || defaults.agencyPass(slug) };
}
function legacyCampaign(slug, eventId, data) {
  return {
    user: str(data.customAgencyUsername) || defaults.campUser(slug, eventId),
    pass: str(data.customAgencyPassword) || defaults.campPass(slug, eventId),
  };
}
function legacyMatch(cred, user, pass) {
  const u = sameUser(user, cred.user);
  const p = safeEqual(pass, cred.pass); // always runs (no early exit on the username)
  return u && p;
}

/** Firestore-backed store for verifyLogin (unit tests pass a fake). */
function firestoreStore(db) {
  const get = async (col, id) => {
    const s = await db.collection(col).doc(id).get();
    return s.exists ? s.data() || {} : null;
  };
  return {
    secret: (id) => get(SECRETS, id),
    lookup: (key) => get(LOOKUP, key),
    event: (id) => get("events", id),
    companyEvents: async (slug) => {
      const q = await db.collection("events").where("companySlug", "==", slug).get();
      return q.docs.map((d) => ({ id: d.id, data: d.data() || {} }));
    },
  };
}

/** A campaign agency user is live only while its campaign says so (review 5). */
function campaignLive(event, slug) {
  return !!event && str(event.companySlug).toLowerCase() === slug && event.hasCustomAgencyCredentials === true;
}

/**
 * TAG-70 credential check. Hash first; the legacy plaintext/default check runs
 * only for an entity (company role, or campaign) that has no portal_secrets
 * doc at all, and only while `fallback` is true. Returns a session or {error}.
 */
async function verifyLogin({ store, slug, role, eventId, event, company, username, password, fallback }) {
  const c = company || {};
  const user = str(username);
  const pass = str(password);
  let hashed = false; // at least one scrypt ran (timing)

  const companyCheck = async (r) => {
    const secretId = companySecretId(slug, r);
    const secret = await store.secret(secretId);
    if (secret) {
      const look = await store.lookup(lookupKey(slug, r, user));
      hashed = true;
      if (!look || look.secretId !== secretId) {
        await dummyVerify(pass);
        return null;
      }
      return (await verifyPassword(secret, pass)) ? { username: str(secret.username) || user } : null;
    }
    if (!fallback) return null;
    const legacy = legacyCompany(c, slug, r);
    return legacyMatch(legacy, user, pass) ? { username: legacy.user } : null;
  };

  /** "ok" | "bad" | "missing" for one campaign's own agency user. */
  const campaignCheck = async (id, data) => {
    if (!campaignLive(data, slug)) return { state: "bad" };
    const secret = await store.secret(campaignSecretId(id));
    if (secret) {
      hashed = true;
      const look = await store.lookup(lookupKey(slug, ROLE_AGENCY, user));
      if (!look || look.secretId !== campaignSecretId(id) || str(secret.slug).toLowerCase() !== slug) {
        await dummyVerify(pass);
        return { state: "bad" };
      }
      return (await verifyPassword(secret, pass)) ? { state: "ok", username: str(secret.username) || user } : { state: "bad" };
    }
    if (!fallback) return { state: "missing" };
    const legacy = legacyCampaign(slug, id, data);
    return legacyMatch(legacy, user, pass) ? { state: "ok", username: legacy.user } : { state: "bad" };
  };

  /** Agency user through the lookup (company tier or any live campaign). */
  const agencyByLookup = async () => {
    const look = await store.lookup(lookupKey(slug, ROLE_AGENCY, user));
    if (!look || typeof look.secretId !== "string") return null;
    if (look.secretId === companySecretId(slug, ROLE_AGENCY)) {
      const secret = await store.secret(look.secretId);
      if (!secret) return null;
      hashed = true;
      return (await verifyPassword(secret, pass)) ? { tier: "company", username: str(secret.username) || user } : null;
    }
    if (!look.secretId.startsWith("event__")) return null;
    const id = look.secretId.slice("event__".length);
    const [secret, data] = await Promise.all([store.secret(look.secretId), store.event(id)]);
    if (!secret || str(secret.slug).toLowerCase() !== slug || !campaignLive(data, slug)) return null;
    hashed = true;
    return (await verifyPassword(secret, pass)) ? { tier: "campaign", id, data, username: str(secret.username) || user } : null;
  };

  const companySession = (r, username, version, lockedEventId) =>
    ({ role: r, username, credentialVersion: ver(version), isCampaignTier: false, lockedEventId });
  const campaignSession = (id, data, username) =>
    ({ role: ROLE_AGENCY, username, credentialVersion: ver(data.customAgencyCredentialVersion), isCampaignTier: true, lockedEventId: id });

  const finish = async (result) => {
    if (!hashed) await dummyVerify(pass);
    return result;
  };

  if (role === ROLE_BRAND) {
    const brand = await companyCheck(ROLE_BRAND);
    if (brand) return finish(companySession(ROLE_BRAND, brand.username, c.brandCredentialVersion, null));
    // Wrong portal: same answer as before (agency_creds_on_brand).
    if (await agencyByLookup()) return finish({ error: "agency_creds_on_brand" });
    if (!(await store.secret(companySecretId(slug, ROLE_AGENCY))) && (await companyCheck(ROLE_AGENCY))) {
      return finish({ error: "agency_creds_on_brand" });
    }
    if (fallback && eventId && event && campaignLive(event, slug) && !(await store.secret(campaignSecretId(eventId)))) {
      if (legacyMatch(legacyCampaign(slug, eventId, event), user, pass)) return finish({ error: "agency_creds_on_brand" });
    }
    return finish({ error: "invalid_brand" });
  }

  // agency_ops on a campaign with its own agency user (/ep/): that user only.
  if (eventId && event && campaignLive(event, slug)) {
    const r = await campaignCheck(eventId, event);
    if (r.state === "ok") return finish(campaignSession(eventId, event, r.username));
    if (await companyCheck(ROLE_BRAND)) return finish({ error: "brand_creds_on_agency" });
    return finish({ error: r.state === "missing" ? "campaign_credentials_missing" : "campaign_requires_custom" });
  }

  const hit = await agencyByLookup();
  if (hit && hit.tier === "campaign") {
    // A campaign user opened another campaign's link: refuse, like before.
    if (eventId && eventId !== hit.id) return finish({ error: "invalid_agency" });
    return finish(campaignSession(hit.id, hit.data, hit.username));
  }
  if (hit && hit.tier === "company") {
    return finish(companySession(ROLE_AGENCY, hit.username, c.agencyCredentialVersion, eventId || null));
  }

  if (fallback) {
    // Campaign users not migrated yet (no portal_secrets doc): plaintext/default.
    for (const ev of await store.companyEvents(slug)) {
      if (!campaignLive(ev.data, slug)) continue;
      if (eventId && ev.id !== eventId) continue;
      if (await store.secret(campaignSecretId(ev.id))) continue;
      if (legacyMatch(legacyCampaign(slug, ev.id, ev.data), user, pass)) {
        return finish(campaignSession(ev.id, ev.data, legacyCampaign(slug, ev.id, ev.data).user));
      }
    }
    if (!(await store.secret(companySecretId(slug, ROLE_AGENCY)))) {
      const legacy = legacyCompany(c, slug, ROLE_AGENCY);
      if (legacyMatch(legacy, user, pass)) {
        return finish(companySession(ROLE_AGENCY, legacy.user, c.agencyCredentialVersion, eventId || null));
      }
    }
  }

  if (await companyCheck(ROLE_BRAND)) return finish({ error: "brand_creds_on_agency" });
  return finish({ error: "invalid_agency" });
}

async function loadContext(db, rawSlug, rawEventId) {
  let slug = cleanId(rawSlug).toLowerCase();
  const eventId = cleanId(rawEventId) || null;
  let event = null;
  if (eventId) {
    const s = await db.collection("events").doc(eventId).get();
    if (s.exists) {
      event = s.data() || {};
      if (!slug) slug = cleanId(event.companySlug).toLowerCase();
    }
  }
  let company = null;
  if (slug) {
    const s = await db.collection("companies").doc(slug).get();
    if (s.exists) company = s.data() || {};
  }
  return { slug, eventId, event, company };
}

/** Firebase custom-token uid + claims for an authenticated portal session. */
function portalTokenSpec(slug, session) {
  const locked = session.isCampaignTier && session.lockedEventId ? String(session.lockedEventId) : "";
  const uid = "portal_" + hash(`${slug}|${session.role}|${locked}|${String(session.username).toLowerCase()}`);
  const claims = {
    role: "partner",
    companySlug: slug,
    partnerAccess: session.role === ROLE_AGENCY ? "ops" : "read",
    portalRole: session.role,
    credVersion: session.credentialVersion,
  };
  if (locked) claims.lockedEventId = locked;
  return { uid, claims };
}

/** The public name and logo of a company document. */
function companyBrand(company) {
  const c = company || {};
  const logo = str(c.logoUrl);
  return { name: str(c.name), logoUrl: /^https:\/\//i.test(logo) ? logo : "" };
}

function publicInfo({ slug, eventId, event, company }) {
  const c = company || {};
  const e = event || {};
  const { name, logoUrl } = companyBrand(c);
  return {
    companySlug: slug,
    companyName: name || str(e.targetCompany),
    logoUrl,
    eventId: eventId,
    eventName: event ? str(e.eventName) || null : null,
    brandCredentialVersion: ver(c.brandCredentialVersion),
    agencyCredentialVersion: ver(c.agencyCredentialVersion),
    hasCustomAgencyCredentials: !!(event && e.hasCustomAgencyCredentials === true),
    customAgencyCredentialVersion: ver(e.customAgencyCredentialVersion),
  };
}

/** HTTP 429 with a Retry-After header (Express exposes the response as req.res). */
function tooManyAttempts(request, retryAfterSec) {
  const res = request.rawRequest && request.rawRequest.res;
  if (res && !res.headersSent) res.set("Retry-After", String(retryAfterSec));
  return new HttpsError("resource-exhausted", "Too many attempts. Please wait and try again.", { retryAfterSec });
}

/** Counts a password try before anything else is read, or refuses it. */
async function beginAttempt(request, db, identifier) {
  try {
    return await beginLoginAttempt({ db, identifier, ip: loginClientIp(request.rawRequest) });
  } catch (err) {
    if (err instanceof LoginThrottledError) throw tooManyAttempts(request, err.retryAfterSec);
    // Not counted, so no password is checked: the app says "try again".
    if (isContention(err)) {
      console.warn("login attempt not counted", { event: "login_begin_contention" });
      throw new HttpsError("unavailable", "Busy. Please try again.", { reason: "busy", retryAfterSec: 5 });
    }
    throw err;
  }
}

async function limit(request, db, scope, key, limits) {
  try {
    await consumeRateLimit({ db, scope, key, limits });
  } catch (err) {
    if (err instanceof RateLimitError) throw tooManyAttempts(request, err.retryAfterSec);
    throw err;
  }
}

const partnerPortalInfo = onCall(callableOptions, async (request) => {
  const db = admin.firestore();
  const data = request.data || {};
  await limit(request, db, "portalInfo", clientKey({ uid: request.auth && request.auth.uid, rawRequest: request.rawRequest }), INFO_CLIENT_LIMITS);
  const ctx = await loadContext(db, data.companySlug, data.eventId);
  if (!ctx.slug) throw new HttpsError("invalid-argument", "companySlug or eventId is required.");
  const person = await personSessionState(db, request.auth, ctx.slug);
  return person ? { ...publicInfo(ctx), person } : publicInfo(ctx);
});

// Each password check takes 16 MB outside the heap, and calls share one
// instance: ten at once ran out of 256MiB (TAG-354).
const partnerPortalLogin = onCall({ ...callableOptions, memory: "512MiB" }, async (request) => {
  const db = admin.firestore();
  const data = request.data || {};
  const role = data.role === ROLE_BRAND || data.role === ROLE_AGENCY ? data.role : null;
  const username = str(data.username).slice(0, 200);
  const password = str(data.password).slice(0, 200);
  if (!role) throw new HttpsError("invalid-argument", "role is required.");
  if (!username || !password) throw new HttpsError("invalid-argument", "username and password are required.");

  // Every way of writing one number counts on one limit.
  const phone = egyptMobile(username);

  // Lockout / IP cap is decided before any company, event or credential read.
  const attempt = await beginAttempt(request, db, phone || username);
  const ctx = await loadContext(db, data.companySlug, data.eventId);
  if (!ctx.slug) throw new HttpsError("invalid-argument", "companySlug or eventId is required.");

  const ownUserOnly = ctx.eventId && campaignLive(ctx.event, ctx.slug); // /ep/ with its own user
  const person = phone && data.personSessions === true && !ownUserOnly
    ? await verifyPersonLogin(db, { phone, password, slug: ctx.slug, role, eventId: ctx.eventId })
    : null;
  if (person && !person.error) {
    await recordLoginSuccess({ db, ...attempt });
    await markPersonLogin(db, person.uid);
    const spec = personTokenSpec(ctx.slug, role, person);
    return {
      ok: true,
      info: publicInfo(ctx),
      customToken: await admin.auth().createCustomToken(spec.uid, spec.claims),
      session: {
        companySlug: ctx.slug, role, username: person.name || phone,
        credentialVersion: person.credentialVersion, isCampaignTier: false,
        lockedEventId: person.eventId || null, personId: person.uid,
      },
    };
  }

  const result = person || await verifyLogin({
    ...ctx, store: firestoreStore(db), role, username, password, fallback: portalPasswordFallback(),
  });
  const info = publicInfo(ctx);
  if (result.error) {
    console.warn("partnerPortalLogin rejected", { slug: ctx.slug, role, reason: result.error });
    return { ok: false, reason: result.error, info };
  }
  await recordLoginSuccess({ db, ...attempt });
  const spec = portalTokenSpec(ctx.slug, result);
  const customToken = await admin.auth().createCustomToken(spec.uid, spec.claims);
  return {
    ok: true,
    info,
    customToken,
    session: {
      companySlug: ctx.slug,
      role: result.role,
      username: result.username,
      credentialVersion: result.credentialVersion,
      isCampaignTier: result.isCampaignTier,
      lockedEventId: result.lockedEventId,
    },
  };
});

module.exports = {
  beginAttempt,
  companyBrand,
  partnerPortalInfo,
  partnerPortalLogin,
  portalTokenSpec,
  defaults,
  legacyCompany,
  legacyCampaign,
  _test: { portalTokenSpec, verifyLogin, publicInfo, defaults, deterministicPin, firestoreStore },
};
