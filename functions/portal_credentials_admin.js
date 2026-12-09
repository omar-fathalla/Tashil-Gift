/**
 * TAG-70: setPortalCredentials (staff only). The only writer of portal
 * usernames, passwords and campaign agency users.
 *
 * action "status":  usernames, versions and whether a hash exists. No secrets.
 * action "set":     new password (generated, or typed by the admin, >= 12
 *                   chars) and optionally a new username, for target
 *                   "brand" | "agency" (company) or "campaign" (turns the
 *                   campaign's own agency user on). Returns the password once.
 * action "disable": campaign only. Turns the campaign's own user off.
 *
 * One transaction writes portal_secrets + the lookup, removes the old lookup,
 * bumps the version on the company/campaign doc (what partnerPortalInfo
 * reads for in-app session revalidation) and deletes the plaintext field.
 * Then the old session uid's refresh tokens are revoked (server-side logout;
 * an ID token already issued lives up to 1 hour).
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue } = require("firebase-admin/firestore");
const { consumeRateLimit, RateLimitError } = require("./rate_limit");
const ps = require("./portal_secrets");
const { portalTokenSpec, defaults, legacyCompany, legacyCampaign } = require("./partner_portal");

const STAFF_ROLES = new Set(["super_admin", "admin"]);
const MINUTE = 60 * 1000;
const LIMITS = [
  { name: "min", windowMs: MINUTE, max: 30 },
  { name: "day", windowMs: 24 * 60 * MINUTE, max: 500 },
];

const COMPANY_FIELDS = {
  brand: {
    role: ps.ROLE_BRAND,
    user: "brandManagerUsername",
    pass: "brandManagerPassword",
    version: "brandCredentialVersion",
    defaultUser: (slug) => defaults.brandUser(slug),
  },
  agency: {
    role: ps.ROLE_AGENCY,
    user: "agencyOpsUsername",
    pass: "agencyOpsPassword",
    version: "agencyCredentialVersion",
    defaultUser: (slug) => defaults.agencyUser(slug),
  },
};

const RELOAD = "حدّث الصفحة (Reload) وجرّب تاني.";

class Refused extends Error {}

const str = (v) => (v == null ? "" : String(v).trim());
const sameUser = (a, b) => str(a).toLowerCase() === str(b).toLowerCase();
const ver = (v) => {
  const n = Number(v);
  return Number.isFinite(n) && n >= 1 ? Math.trunc(n) : 1;
};
const cleanId = (v) => {
  const s = str(v);
  return s && s.length <= 128 && !s.includes("/") ? s : "";
};

function assertStaff(auth) {
  const provider = auth && auth.token && auth.token.firebase && auth.token.firebase.sign_in_provider;
  const role = auth && auth.token ? auth.token.role : null;
  if (!auth || !auth.uid || provider === "anonymous" || !STAFF_ROLES.has(role)) {
    throw new HttpsError("permission-denied", "إدارة بيانات دخول البوابات للإدارة فقط.");
  }
}

/** Session uid a portal user got at login (partner_portal.portalTokenSpec). */
function sessionUid(slug, role, username, eventId) {
  return portalTokenSpec(slug, {
    role,
    username,
    isCampaignTier: !!eventId,
    lockedEventId: eventId || null,
  }).uid;
}

/**
 * Revokes refresh tokens. A uid that never signed in has no user record
 * (createCustomToken makes none): auth/user-not-found counts as done
 * (review 9f132e72 note 1). Any other failure is logged without user data.
 */
async function revokeSessions(auth, uids) {
  let revoked = true;
  for (const uid of [...new Set(uids.filter(Boolean))]) {
    try {
      await auth.revokeRefreshTokens(uid);
    } catch (e) {
      const code = e && (e.code || (e.errorInfo && e.errorInfo.code));
      if (code === "auth/user-not-found") continue;
      revoked = false;
      console.error("setPortalCredentials: revokeRefreshTokens failed", { code: code || "unknown" });
    }
  }
  return revoked;
}

function pickUsername(requested, fallback) {
  const u = str(requested) || str(fallback);
  if (!ps.validUsername(u)) {
    throw new Refused("اسم المستخدم لازم يكون من 3 لـ 64 حرف (حروف وأرقام و . _ - @) من غير مسافات.");
  }
  return u;
}

function pickPassword(requested) {
  if (requested == null || requested === "") return ps.generatePassword();
  if (!ps.validPassword(requested)) {
    throw new Refused(`كلمة المرور لازم تكون ${ps.MIN_PASSWORD} حرف على الأقل ومن غير مسافات في الأول أو الآخر.`);
  }
  return String(requested);
}

async function statusOf(db, slug, eventId) {
  const companyRef = db.collection("companies").doc(slug);
  const refs = [
    companyRef,
    db.collection(ps.SECRETS).doc(ps.companySecretId(slug, ps.ROLE_BRAND)),
    db.collection(ps.SECRETS).doc(ps.companySecretId(slug, ps.ROLE_AGENCY)),
  ];
  if (eventId) {
    refs.push(db.collection("events").doc(eventId), db.collection(ps.SECRETS).doc(ps.campaignSecretId(eventId)));
  }
  const snaps = await db.getAll(...refs);
  const data = (s) => (s.exists ? s.data() || {} : null);
  const company = data(snaps[0]) || {};
  const side = (key, secret) => {
    const f = COMPANY_FIELDS[key];
    return {
      username: str(secret && secret.username) || str(company[f.user]) || f.defaultUser(slug),
      credentialVersion: ver(company[f.version]),
      hasHash: !!secret,
      // No hash and no stored password: the login still accepts the computable default.
      onDefault: !secret && !str(company[f.pass]),
    };
  };
  const out = {
    companySlug: slug,
    brand: side("brand", data(snaps[1])),
    agency: side("agency", data(snaps[2])),
  };
  if (eventId) {
    const ev = data(snaps[3]);
    const secret = data(snaps[4]);
    out.campaign = ev
      ? {
        eventId,
        enabled: ev.hasCustomAgencyCredentials === true,
        username: str(secret && secret.username) || str(ev.customAgencyUsername) || defaults.campUser(slug, eventId),
        credentialVersion: ver(ev.customAgencyCredentialVersion),
        hasHash: !!secret,
      }
      : null;
  }
  return out;
}

async function setCompany(db, { slug, target, username, password, by }) {
  const f = COMPANY_FIELDS[target];
  const secretId = ps.companySecretId(slug, f.role);
  const companyRef = db.collection("companies").doc(slug);
  const secretRef = db.collection(ps.SECRETS).doc(secretId);
  const plain = pickPassword(password);
  const hashed = await ps.hashPassword(plain);
  // Review f8fb4771 note 1: campaign users not hashed yet have no lookup doc,
  // so their legacy username is checked here (agency role only).
  const unhashedCampaignUsers = f.role === ps.ROLE_AGENCY ? await legacyCampaignUsers(db, slug) : [];

  return db.runTransaction(async (tx) => {
    const [companySnap, secretSnap] = await Promise.all([tx.get(companyRef), tx.get(secretRef)]);
    if (!companySnap.exists) throw new Refused("الشركة مش موجودة.");
    const company = companySnap.data() || {};
    const old = secretSnap.exists ? secretSnap.data() || {} : null;
    const oldUser = str(old && old.username) || str(company[f.user]) || f.defaultUser(slug);
    const newUser = pickUsername(username, oldUser);
    if (unhashedCampaignUsers.some((u) => sameUser(u, newUser))) {
      throw new Refused("اسم المستخدم ده مستخدم ليوزر حملة في الشركة دي. اختار اسم تاني.");
    }
    const key = ps.lookupKey(slug, f.role, newUser);
    const lookupRef = db.collection(ps.LOOKUP).doc(key);
    const lookupSnap = await tx.get(lookupRef);
    if (lookupSnap.exists && (lookupSnap.data() || {}).secretId !== secretId) {
      throw new Refused("اسم المستخدم ده مستخدم لنفس البوابة في الشركة دي. اختار اسم تاني.");
    }
    const version = Math.max(ver(company[f.version]), ver(old && old.credentialVersion)) + 1;
    const uid = sessionUid(slug, f.role, newUser, null);
    const oldUid = str(old && old.sessionUid) || sessionUid(slug, f.role, oldUser, null);

    tx.set(secretRef, {
      kind: "company",
      slug,
      role: f.role,
      username: newUser,
      ...hashed,
      credentialVersion: version,
      lookupKey: key,
      sessionUid: uid,
      updatedAt: FieldValue.serverTimestamp(),
      updatedBy: by,
    });
    tx.set(lookupRef, { secretId, slug, role: f.role });
    if (old && old.lookupKey && old.lookupKey !== key) tx.delete(db.collection(ps.LOOKUP).doc(old.lookupKey));
    tx.update(companyRef, {
      [f.user]: newUser,
      [f.version]: version,
      [f.pass]: FieldValue.delete(),
      credentialsUpdatedAt: FieldValue.serverTimestamp(),
    });
    return { username: newUser, password: plain, credentialVersion: version, revokeUids: [oldUid, uid] };
  });
}

/** Legacy usernames of flagged campaigns of this company that have no hash yet. */
async function legacyCampaignUsers(db, slug, exceptEventId) {
  const q = await db.collection("events").where("companySlug", "==", slug).get();
  const out = [];
  for (const d of q.docs) {
    if (exceptEventId && d.id === exceptEventId) continue;
    const ev = d.data() || {};
    if (ev.hasCustomAgencyCredentials !== true) continue;
    const sec = await db.collection(ps.SECRETS).doc(ps.campaignSecretId(d.id)).get();
    if (sec.exists) continue;
    out.push(legacyCampaign(slug, d.id, ev).user);
  }
  return out;
}

async function setCampaign(db, { eventId, username, password, by }) {
  const secretId = ps.campaignSecretId(eventId);
  const eventRef = db.collection("events").doc(eventId);
  const secretRef = db.collection(ps.SECRETS).doc(secretId);
  const plain = pickPassword(password);
  const hashed = await ps.hashPassword(plain);

  return db.runTransaction(async (tx) => {
    const [eventSnap, secretSnap] = await Promise.all([tx.get(eventRef), tx.get(secretRef)]);
    if (!eventSnap.exists) throw new Refused("الحملة مش موجودة.");
    const ev = eventSnap.data() || {};
    const slug = cleanId(ev.companySlug).toLowerCase();
    if (!slug) throw new Refused("الحملة مالهاش كود شركة.");
    const old = secretSnap.exists ? secretSnap.data() || {} : null;
    // The old user may belong to another company if the campaign moved:
    // its uid comes from the slug it was issued for (review 9f132e72 note 2).
    const oldSlug = str(old && old.slug).toLowerCase() || slug;
    const oldUser = str(old && old.username) || str(ev.customAgencyUsername) || defaults.campUser(slug, eventId);
    const newUser = pickUsername(username, oldUser);
    // Review f8fb4771 note 1: the company agency user may not be hashed yet.
    const agencySecretRef = db.collection(ps.SECRETS).doc(ps.companySecretId(slug, ps.ROLE_AGENCY));
    const [agencySecretSnap, companySnap] = await Promise.all([
      tx.get(agencySecretRef),
      tx.get(db.collection("companies").doc(slug)),
    ]);
    const otherCampaigns = await legacyCampaignUsers(db, slug, eventId);
    if (otherCampaigns.some((u) => sameUser(u, newUser))) {
      throw new Refused("اسم المستخدم ده مستخدم ليوزر حملة تانية في الشركة دي. اختار اسم تاني.");
    }
    if (!agencySecretSnap.exists) {
      const legacy = legacyCompany(companySnap.exists ? companySnap.data() || {} : {}, slug, ps.ROLE_AGENCY);
      if (sameUser(legacy.user, newUser)) {
        throw new Refused("اسم المستخدم ده هو يوزر العمليات بتاع الشركة. اختار اسم تاني للحملة.");
      }
    }
    const key = ps.lookupKey(slug, ps.ROLE_AGENCY, newUser);
    const lookupRef = db.collection(ps.LOOKUP).doc(key);
    const lookupSnap = await tx.get(lookupRef);
    if (lookupSnap.exists && (lookupSnap.data() || {}).secretId !== secretId) {
      throw new Refused("اسم المستخدم ده مستخدم لبوابة العمليات في الشركة دي (يوزر الشركة أو حملة تانية). اختار اسم تاني.");
    }
    const version = Math.max(ver(ev.customAgencyCredentialVersion), ver(old && old.credentialVersion)) + 1;
    const uid = sessionUid(slug, ps.ROLE_AGENCY, newUser, eventId);
    const oldUid = str(old && old.sessionUid) || sessionUid(oldSlug, ps.ROLE_AGENCY, oldUser, eventId);

    tx.set(secretRef, {
      kind: "campaign",
      slug,
      role: ps.ROLE_AGENCY,
      eventId,
      username: newUser,
      ...hashed,
      credentialVersion: version,
      lookupKey: key,
      sessionUid: uid,
      updatedAt: FieldValue.serverTimestamp(),
      updatedBy: by,
    });
    tx.set(lookupRef, { secretId, slug, role: ps.ROLE_AGENCY });
    if (old && old.lookupKey && old.lookupKey !== key) tx.delete(db.collection(ps.LOOKUP).doc(old.lookupKey));
    // The campaign doc is readable by reps and brand managers: no password
    // and no username on it (the username lives in portal_secrets).
    tx.update(eventRef, {
      hasCustomAgencyCredentials: true,
      customAgencyCredentialVersion: version,
      customAgencyPassword: FieldValue.delete(),
      customAgencyUsername: FieldValue.delete(),
    });
    return { username: newUser, password: plain, credentialVersion: version, revokeUids: [oldUid, uid] };
  });
}

async function disableCampaign(db, { eventId }) {
  const secretId = ps.campaignSecretId(eventId);
  const eventRef = db.collection("events").doc(eventId);
  const secretRef = db.collection(ps.SECRETS).doc(secretId);
  return db.runTransaction(async (tx) => {
    const [eventSnap, secretSnap] = await Promise.all([tx.get(eventRef), tx.get(secretRef)]);
    if (!eventSnap.exists) throw new Refused("الحملة مش موجودة.");
    const ev = eventSnap.data() || {};
    const slug = cleanId(ev.companySlug).toLowerCase();
    const old = secretSnap.exists ? secretSnap.data() || {} : null;
    const oldSlug = str(old && old.slug).toLowerCase() || slug;
    const oldUser = str(old && old.username) || str(ev.customAgencyUsername) || defaults.campUser(oldSlug, eventId);
    const oldUid = str(old && old.sessionUid) || sessionUid(oldSlug, ps.ROLE_AGENCY, oldUser, eventId);
    const version = Math.max(ver(ev.customAgencyCredentialVersion), ver(old && old.credentialVersion)) + 1;
    if (old) tx.delete(secretRef);
    if (old && old.lookupKey) tx.delete(db.collection(ps.LOOKUP).doc(old.lookupKey));
    tx.update(eventRef, {
      hasCustomAgencyCredentials: false,
      customAgencyCredentialVersion: version,
      customAgencyPassword: FieldValue.delete(),
      customAgencyUsername: FieldValue.delete(),
    });
    return { credentialVersion: version, revokeUids: [oldUid] };
  });
}

/**
 * @param {object} db Firestore (Admin SDK)
 * @param {{auth: object, data: object}} request
 * @param {{auth: {revokeRefreshTokens: Function}}} deps
 */
async function setPortalCredentialsHandler(db, request, deps) {
  assertStaff(request.auth);
  try {
    await consumeRateLimit({ db, scope: "portalCreds", key: "uid:" + request.auth.uid, limits: LIMITS });
  } catch (e) {
    if (e instanceof RateLimitError) {
      throw new HttpsError("resource-exhausted", "محاولات كتير. استنى شوية وجرّب تاني.", { retryAfterSec: e.retryAfterSec });
    }
    throw e;
  }
  const data = request.data && typeof request.data === "object" ? request.data : {};
  const action = str(data.action) || "set";
  const target = str(data.target);
  const eventId = cleanId(data.eventId);
  const slug = cleanId(data.companySlug).toLowerCase();
  const by = request.auth.uid;

  try {
    if (action === "status") {
      if (!slug) throw new Refused("كود الشركة مطلوب.");
      return { ok: true, ...(await statusOf(db, slug, eventId)) };
    }
    if (action === "set" && (target === "brand" || target === "agency")) {
      if (!slug) throw new Refused("كود الشركة مطلوب.");
      const r = await setCompany(db, { slug, target, username: data.username, password: data.password, by });
      const revoked = await revokeSessions(deps.auth, r.revokeUids);
      return { ok: true, username: r.username, password: r.password, credentialVersion: r.credentialVersion, revoked };
    }
    if (action === "set" && target === "campaign") {
      if (!eventId) throw new Refused("رقم الحملة مطلوب.");
      const r = await setCampaign(db, { eventId, username: data.username, password: data.password, by });
      const revoked = await revokeSessions(deps.auth, r.revokeUids);
      return { ok: true, username: r.username, password: r.password, credentialVersion: r.credentialVersion, revoked };
    }
    if (action === "disable" && target === "campaign") {
      if (!eventId) throw new Refused("رقم الحملة مطلوب.");
      const r = await disableCampaign(db, { eventId });
      const revoked = await revokeSessions(deps.auth, r.revokeUids);
      return { ok: true, credentialVersion: r.credentialVersion, revoked };
    }
    throw new Refused(`طلب غير معروف. ${RELOAD}`);
  } catch (e) {
    if (e instanceof Refused) throw new HttpsError("failed-precondition", e.message);
    throw e;
  }
}

module.exports = { setPortalCredentialsHandler, revokeSessions, sessionUid, statusOf };
