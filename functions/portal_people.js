/**
 * TAG-319: one portal account per person (phone + password) instead of the
 * company's shared user.
 *
 * portal_people/{uid}          name, phone (E.164), status, credVersion and
 *                              companies: { slug: { role, access, eventId? } }
 *                              and roles, the list of roles in it (for queries).
 *                              eventId = this campaign only (TAG-321).
 *                              uid = the Firebase Authentication account.
 *                              TAG-323: a branch marketing person has
 *                              kind: "marketing" and branchIds, no company.
 *                              TAG-395: email (contact only, may be missing);
 *                              authPhonePending: the new number is not on the
 *                              Authentication account yet.
 * portal_people_secrets/{uid}  scrypt hash only (portal_secrets.hashPassword).
 * portal_join_requests/{id}    one per person + company + role.
 * portal_invites/{sha256}      an invitation link; the token is never stored.
 * portal_people_log/{id}       who changed what for whom (TAG-321).
 *
 * Clients can never read or write any of the five (firestore.rules). The
 * claims live only in the custom token of a login, never on the account, so a
 * phone sign-in made straight against Firebase carries no permission.
 * Nothing here logs a name, a phone, a password or a link.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue } = require("firebase-admin/firestore");
const logger = require("firebase-functions/logger");
const { RateLimitError, clientKey, consumeRateLimit } = require("./rate_limit");
const { ROLE_BRAND, ROLE_AGENCY, verifyPassword, dummyVerify } = require("./portal_secrets");

const PEOPLE = "portal_people";
const PEOPLE_SECRETS = "portal_people_secrets";
const REQUESTS = "portal_join_requests";
const INVITES = "portal_invites";
const PEOPLE_LOG = "portal_people_log";
const EP_LOCK = "rules_switches/ep_lock";

const MIN_PERSON_PASSWORD = 8;
const MAX_PERSON_PASSWORD = 128;

const s = (v) => (v === undefined || v === null ? "" : String(v).trim());
const isRole = (r) => r === ROLE_BRAND || r === ROLE_AGENCY;

function latinDigits(v) {
  return s(v)
    .replace(/[\u0660-\u0669]/g, (c) => String(c.charCodeAt(0) - 0x0660))
    .replace(/[\u06F0-\u06F9]/g, (c) => String(c.charCodeAt(0) - 0x06f0));
}

/** 01…, 201…, +201… and 00201… of one Egyptian mobile -> +201XXXXXXXXX, else "". */
function egyptMobile(raw) {
  const v = latinDigits(raw).replace(/[\s\-().\u200e\u200f\u202a-\u202e\u2066-\u2069]/g, "");
  const m = /^(?:\+20|0020|20|0)(1[0125]\d{8})$/.exec(v);
  return m ? `+20${m[1]}` : "";
}

/** Two words or more, letters only (any script). "" when it is not a name. */
function personName(raw) {
  const v = s(raw).normalize("NFC").replace(/\s+/g, " ");
  if (v.length > 80 || v.split(" ").length < 2) return "";
  return /^[\p{L}\p{M}'’.\- ]+$/u.test(v) ? v : "";
}

/** The approved design's 8 characters, not only digits, not the phone itself. */
function validPersonPassword(raw, phone) {
  const v = String(raw === undefined || raw === null ? "" : raw);
  if (v.trim() !== v || v.length < MIN_PERSON_PASSWORD || v.length > MAX_PERSON_PASSWORD) return false;
  const digits = latinDigits(v);
  if (/^\d+$/.test(digits)) return false;
  return !(phone && digits.includes(phone.slice(3)));
}

/** What a role may do. A product company only ever reads. */
const accessFor = (role) => (role === ROLE_AGENCY ? "ops" : "read");

function companyGrant(person, slug) {
  const all = person && person.companies;
  if (!all || typeof all !== "object" || !Object.prototype.hasOwnProperty.call(all, slug)) return null;
  const g = all[slug];
  if (!g || !isRole(g.role)) return null;
  const grant = { role: g.role, access: g.role === ROLE_AGENCY && g.access === "ops" ? "ops" : "read" };
  if (g.role === ROLE_AGENCY && s(g.eventId)) grant.eventId = s(g.eventId);
  return grant;
}

/** The roles in [companies]; kept on the document so a list can filter by one. */
const rolesOf = (companies) =>
  [...new Set(Object.values(companies || {}).map((g) => g && g.role).filter(isRole))].sort();

/** One line in the same transaction as the change. No phone, password or link. */
function logPersonChange(tx, db, { action, personId, name, by, before = null, after = null }) {
  tx.set(db.collection(PEOPLE_LOG).doc(), {
    action, personId, name: s(name), by, before, after, at: FieldValue.serverTimestamp(),
  });
}

const credVersion = (person) => {
  const n = Number(person && person.credVersion);
  return Number.isFinite(n) && n >= 1 ? Math.trunc(n) : 1;
};

/** The person who owns this phone, or null. */
async function personByPhone(db, phone) {
  const q = await db.collection(PEOPLE).where("phone", "==", phone).limit(1).get();
  return q.empty ? null : { uid: q.docs[0].id, data: q.docs[0].data() || {} };
}

/**
 * Phone + password: the approved person, null when they do not match, or a
 * reason, given only after the password matched.
 */
async function verifyPerson(db, { phone, password }) {
  const person = await personByPhone(db, phone);
  if (!person) {
    await dummyVerify(password);
    return null;
  }
  const secret = await db.collection(PEOPLE_SECRETS).doc(person.uid).get();
  if (!(await verifyPassword(secret.exists ? secret.data() : null, password))) return null;
  if (person.data.status === "pending") return { error: "person_pending" };
  if (person.data.status !== "approved") return { error: "person_stopped" };
  return person;
}

/**
 * The same for one company and role. null = not a person's login (the caller
 * goes on to the shared users). [eventId] is the link's campaign: a person
 * given one campaign is refused on another campaign's link.
 */
async function verifyPersonLogin(db, { phone, password, slug, role, eventId = null }) {
  const person = await verifyPerson(db, { phone, password });
  if (!person || person.error) return person;
  const grant = companyGrant(person.data, slug);
  if (!grant) return { error: role === ROLE_BRAND ? "invalid_brand" : "invalid_agency" };
  if (grant.role !== role) {
    return { error: role === ROLE_BRAND ? "agency_creds_on_brand" : "brand_creds_on_agency" };
  }
  if (grant.eventId && eventId && grant.eventId !== eventId) return { error: "person_other_campaign" };
  return {
    uid: person.uid, name: s(person.data.name), access: grant.access, credentialVersion: credVersion(person.data),
    ...(grant.eventId ? { eventId: grant.eventId } : {}),
  };
}

/** For the users page only, so it never fails a login. */
async function markPersonLogin(db, uid) {
  try {
    await db.collection(PEOPLE).doc(uid).update({ lastLoginAt: FieldValue.serverTimestamp() });
  } catch (e) {
    logger.warn("portal people: last login not saved", { event: "portal_last_login", uid, code: e && e.code });
  }
}

function personTokenSpec(slug, role, person) {
  return {
    uid: person.uid,
    claims: {
      role: "partner",
      companySlug: slug,
      partnerAccess: person.access,
      portalRole: role,
      credVersion: person.credentialVersion,
      personId: person.uid,
      // From what the person was given, never from the link.
      ...(person.eventId ? { lockedEventId: person.eventId } : {}),
    },
  };
}

/** TAG-323: branch marketing: sees every campaign of their own branches, no company. */
const MARKETING = "marketing";
const isMarketing = (person) => !!person && person.kind === MARKETING;
/** TAG-367: «مدير تسويق الفرع», who may look at every branch of the chain. Set by the super admin only. */
const isManager = (person) => isMarketing(person) && person.manager === true;

/**
 * Token of an approved marketing person, else null. It names no company and no
 * branch: marketingView reads the branches from the person on every call.
 */
function marketingTokenSpec(uid, person) {
  if (!uid || !isMarketing(person) || person.status !== "approved") return null;
  return { uid, claims: { role: MARKETING, credVersion: credVersion(person), personId: uid } };
}

/** partnerPortalInfo's answer about the caller's own person session, else null. */
async function personSessionState(db, auth, slug) {
  const token = (auth && auth.token) || {};
  if (!auth || !auth.uid || token.personId !== auth.uid) return null;
  const snap = await db.collection(PEOPLE).doc(auth.uid).get();
  const person = snap.exists ? snap.data() || {} : null;
  const grant = person && companyGrant(person, slug);
  return {
    active: !!grant && person.status === "approved" && grant.role === token.portalRole,
    credentialVersion: credVersion(person),
  };
}

/**
 * TAG-322: a token with personId writes only while its person may write now
 * for [slug]. The claims alone stay valid for up to an hour after a stop.
 * Fails closed. Returns { uid, name } from the server's own copy, or null for
 * a shared portal user, an admin or a rep (nothing is read for them).
 */
async function assertActivePerson(db, auth, slug) {
  const token = (auth && auth.token) || {};
  if (token.personId === undefined || token.personId === null) return null;
  const refuse = () => {
    throw new HttpsError("permission-denied", "الحساب ده مش مفعّل للتعديل. سجّل الدخول من جديد.", {
      reason: "person_inactive",
    });
  };
  if (!auth.uid || token.personId !== auth.uid) refuse();
  const snap = await db.collection(PEOPLE).doc(auth.uid).get();
  const person = snap.exists ? snap.data() || {} : null;
  const grant = person && companyGrant(person, slug);
  if (!grant || person.status !== "approved" || grant.role !== ROLE_AGENCY || grant.access !== "ops"
    || Number(token.credVersion) !== credVersion(person)) refuse();
  const name = s(person.name);
  if (!name) refuse();
  return { uid: auth.uid, name };
}

function assertSuperAdmin(request) {
  const auth = request.auth;
  const token = (auth && auth.token) || {};
  const provider = token.firebase && token.firebase.sign_in_provider;
  if (!auth || !auth.uid || provider === "anonymous" || token.role !== "super_admin") {
    throw new HttpsError("permission-denied", "إدارة المستخدمين للسوبر أدمن فقط.");
  }
  return auth.uid;
}

async function limitCalls(db, scope, request) {
  try {
    await consumeRateLimit({
      db, scope, key: clientKey({ uid: request.auth && request.auth.uid, rawRequest: request.rawRequest }),
    });
  } catch (err) {
    if (err instanceof RateLimitError) {
      throw new HttpsError("resource-exhausted", "Too many requests.", {
        reason: "throttled", retryAfterSec: err.retryAfterSec,
      });
    }
    throw new HttpsError("unavailable", "Rate limit check unavailable.");
  }
}

module.exports = {
  PEOPLE, PEOPLE_SECRETS, REQUESTS, INVITES, PEOPLE_LOG, EP_LOCK, MIN_PERSON_PASSWORD,
  s, isRole, egyptMobile, personName, validPersonPassword, accessFor, companyGrant, credVersion,
  MARKETING, isMarketing, isManager, marketingTokenSpec,
  rolesOf, logPersonChange, verifyPerson, verifyPersonLogin, markPersonLogin, personTokenSpec, personSessionState, assertActivePerson, assertSuperAdmin, limitCalls,
};
