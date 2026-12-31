/**
 * TAG-328: what people do to their own account, through portalJoin.
 *
 * resetPassword  after a fresh phone sign-in, for people who only look. Whoever
 *                can change balances gets a new password from the super admin:
 *                a phone line may pass to somebody else.
 * deleteCheck    may this number delete its account? Changes nothing of a person.
 * deleteSelf     from the app with the password, from the web page with a fresh
 *                phone sign-in. The same removal as the super admin's.
 *
 * TAG-395, «حسابي» of branch marketing, from the app's own session only:
 * me                 name, phone, email and whether they manage the branch.
 * changePassword     the password now and a new one.
 * changePhoneCheck   may the account move to this number? Asked before a code
 *                    is sent to it.
 * changePhone        the password, and the ID token of a fresh phone sign-in
 *                    with the new number.
 * changeEmail        for contact only: it is kept on the person and never on the
 *                    Authentication account, which phoneSignIn would refuse.
 * A new password or number ends every other session; the answer carries a new
 * token for this one.
 *
 * The person is always the caller; an id in the data is never read. Nothing
 * here logs a name, a phone or a password.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue } = require("firebase-admin/firestore");
const logger = require("firebase-functions/logger");
const { beginAttempt } = require("./partner_portal");
const { COLLECTION, loginClientIp, recordLoginSuccess, throttleKeys } = require("./login_throttle");
const { phoneSignIn } = require("./portal_join");
const { endSessions, removePerson } = require("./portal_approvals");
const { hashPassword, verifyPassword } = require("./portal_secrets");
const {
  PEOPLE, PEOPLE_SECRETS, REQUESTS, s, egyptMobile, companyGrant, credVersion, isMarketing, isManager,
  marketingTokenSpec, validPersonPassword, logPersonChange, limitCalls,
} = require("./portal_people");

const no = (reason) => ({ ok: false, reason });

/** Why this account may not act for itself now, or "". [phone] is the signed-in one, when there is one. */
function notNow(person, phone = "") {
  if (!person || (phone && person.phone && person.phone !== phone)) return "no_account";
  if (person.status === "pending") return "person_pending";
  return person.status === "approved" && person.phone ? "" : "account_stopped";
}
const canEdit = (person) =>
  Object.keys(person.companies || {}).some((slug) => (companyGrant(person, slug) || {}).access === "ops");

/** A code for a number with no account made an empty one: the number does not stay. */
async function forgetEmptySignIn(request, auth) {
  const { identities = {} } = request.auth.token.firebase || {};
  if (Object.keys(identities).some((k) => k !== "phone")) return;
  await auth.deleteUser(request.auth.uid).catch(() => {});
}

async function resetPassword(db, request, { auth, now }) {
  const { uid, phone } = phoneSignIn(request, now);
  const password = (request.data || {}).password;
  const ref = db.collection(PEOPLE).doc(uid);
  const refusal = (person) => notNow(person, phone) || (canEdit(person) ? "ask_admin" : "");
  const seen = await ref.get();
  const first = refusal(seen.exists ? seen.data() : null);
  if (!seen.exists) await forgetEmptySignIn(request, auth);
  if (first) return no(first);
  if (!validPersonPassword(password, phone)) return no("weak_password");
  const hashed = await hashPassword(password);
  const reason = await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const person = snap.exists ? snap.data() || {} : null;
    const why = refusal(person);
    if (why) return why;
    tx.set(db.collection(PEOPLE_SECRETS).doc(uid), { ...hashed, updatedAt: FieldValue.serverTimestamp(), updatedBy: uid });
    tx.update(ref, { credVersion: credVersion(person) + 1 });
    logPersonChange(tx, db, { action: "resetOwnPassword", personId: uid, name: person.name, by: uid });
    return "";
  });
  if (reason) return no(reason);
  await endSessions(auth, uid);
  // Wrong tries with the forgotten password must not keep the owner out now.
  const { userIpKey } = throttleKeys(phone, loginClientIp(request.rawRequest));
  await db.collection(COLLECTION).doc(userIpKey).delete().catch(() => {});
  logger.info("portal self", { event: "portal_self", action: "resetPassword", uid });
  return { ok: true };
}

/** The session of a person signed in with the password (a custom token). */
function ownSession(request) {
  const token = (request.auth && request.auth.token) || {};
  const provider = token.firebase && token.firebase.sign_in_provider;
  return !!request.auth && provider === "custom" && !!request.auth.uid && token.personId === request.auth.uid;
}

/** Stopped with no number = a deletion that did not finish: it goes on. */
const isHalfway = (person) => !!person && person.status === "disabled" && !person.phone;
const deleteRefusal = (person, phone) => (isHalfway(person) ? "" : notNow(person, phone));

/** The web page asks this after the code, before it shows the confirmation. */
async function deleteCheck(db, request, { auth, now }) {
  const { uid, phone } = phoneSignIn(request, now);
  const snap = await db.collection(PEOPLE).doc(uid).get();
  if (!snap.exists) await forgetEmptySignIn(request, auth);
  const why = deleteRefusal(snap.exists ? snap.data() || {} : null, phone);
  return why ? no(why) : { ok: true };
}

async function deleteSelf(db, request, { auth, now }) {
  const withPassword = ownSession(request);
  const { uid, phone = "" } = withPassword ? request.auth : phoneSignIn(request, now);
  const snap = await db.collection(PEOPLE).doc(uid).get();
  const person = snap.exists ? snap.data() || {} : null;
  // The answer of a finished deletion was lost: the session proves whose it was.
  if (!person && withPassword) return { ok: true, finished: true };
  if (!person) await forgetEmptySignIn(request, auth);
  const why = deleteRefusal(person, phone);
  if (why) return no(why);
  if (withPassword && !isHalfway(person)) {
    const password = String((request.data || {}).password || "").slice(0, 200);
    if (!password) return no("bad_login");
    const attempt = await beginAttempt(request, db, s(person.phone));
    const secret = await db.collection(PEOPLE_SECRETS).doc(uid).get();
    if (!(await verifyPassword(secret.exists ? secret.data() : null, password))) return no("bad_login");
    await recordLoginSuccess({ db, ...attempt });
  }
  // Checked again inside: an admin may have stopped the account just now.
  let stopped = "";
  const finished = await removePerson(db, auth, uid, {
    action: "deleteSelf", by: uid,
    check: (p) => {
      stopped = p.phone ? notNow(p) : "";
      if (stopped) throw new HttpsError("failed-precondition", "Not allowed now.", { reason: stopped });
    },
  }).catch((e) => {
    if (stopped) return null;
    throw e;
  });
  if (finished === null) return no(stopped);
  logger.info("portal self", { event: "portal_self", action: "deleteSelf", uid, finished });
  return { ok: true, finished };
}

// ---------------------------------------------------------------- «حسابي» (TAG-395)

/** Why this session may not act on [person] now, or "". */
function sessionRefusal(person, token) {
  if (!person || person.status !== "approved" || !person.phone) return "person_stopped";
  return credVersion(person) === token.credVersion ? "" : "session_ended";
}

/** The branch marketing person of this session, or why it is over. */
async function ownMarketing(db, request) {
  if (!ownSession(request)) {
    throw new HttpsError("permission-denied", "Not a person session.", { reason: "account_not_allowed" });
  }
  const snap = await db.collection(PEOPLE).doc(request.auth.uid).get();
  const person = snap.exists ? snap.data() || {} : null;
  const ended = sessionRefusal(person, request.auth.token);
  if (ended) return { ended };
  if (!isMarketing(person)) {
    throw new HttpsError("permission-denied", "Branch marketing only.", { reason: "not_marketing" });
  }
  return { uid: request.auth.uid, person };
}

/** A wrong try counts like a wrong login. */
async function passwordMatches(db, request, { uid, person }) {
  const password = String((request.data || {}).password || "").slice(0, 200);
  if (!password) return false;
  const attempt = await beginAttempt(request, db, s(person.phone));
  const secret = await db.collection(PEOPLE_SECRETS).doc(uid).get();
  if (!(await verifyPassword(secret.exists ? secret.data() : null, password))) return false;
  await recordLoginSuccess({ db, ...attempt });
  return true;
}

/** Ends every session and opens this one again, as [person] is stored now. */
async function renewSession(auth, uid, person) {
  await endSessions(auth, uid);
  const spec = marketingTokenSpec(uid, person);
  return auth.createCustomToken(spec.uid, spec.claims);
}

/**
 * The person's number on the Authentication account, for «نسيت السر؟» and the
 * deletion page. Sign-in with the password does not need it, so when this fails
 * the number is changed anyway and the next `me` finishes it.
 */
async function moveAuthPhone(db, auth, uid, phone) {
  try {
    const holder = await auth.getUserByPhoneNumber(phone).catch((e) => {
      if (e && e.code === "auth/user-not-found") return null;
      throw e;
    });
    if (!holder || holder.uid !== uid) {
      // Only the empty account that the code made: never a person's.
      if (holder) {
        const others = (holder.providerData || []).some((p) => p.providerId !== "phone");
        if (others || (await db.collection(PEOPLE).doc(holder.uid).get()).exists) throw new Error("number held");
        await auth.deleteUser(holder.uid);
      }
      await auth.updateUser(uid, { phoneNumber: phone });
    }
    await db.collection(PEOPLE).doc(uid).update({ authPhonePending: FieldValue.delete() });
  } catch (e) {
    logger.error("portal self: number not on the account yet", {
      event: "portal_self_auth_phone", uid, code: (e && e.code) || "unknown",
    });
  }
}

async function me(db, request, { auth }) {
  const own = await ownMarketing(db, request);
  if (own.ended) return no(own.ended);
  const { uid, person } = own;
  if (person.authPhonePending) await moveAuthPhone(db, auth, uid, person.phone);
  return { ok: true, name: s(person.name), phone: person.phone, email: s(person.email), manager: isManager(person) };
}

async function changePassword(db, request, { auth }) {
  const own = await ownMarketing(db, request);
  if (own.ended) return no(own.ended);
  const { uid } = own;
  if (!(await passwordMatches(db, request, own))) return no("bad_login");
  const { newPassword } = request.data;
  if (!validPersonPassword(newPassword, own.person.phone)) return no("weak_password");
  const hashed = await hashPassword(newPassword);
  const ref = db.collection(PEOPLE).doc(uid);
  const out = await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const person = snap.exists ? snap.data() || {} : null;
    const why = sessionRefusal(person, request.auth.token);
    if (why) return no(why);
    const next = { credVersion: credVersion(person) + 1 };
    tx.set(db.collection(PEOPLE_SECRETS).doc(uid), { ...hashed, updatedAt: FieldValue.serverTimestamp(), updatedBy: uid });
    tx.update(ref, next);
    logPersonChange(tx, db, { action: "changeOwnPassword", personId: uid, name: person.name, by: uid });
    return { person: { ...person, ...next } };
  });
  if (!out.person) return out;
  logger.info("portal self", { event: "portal_self", action: "changePassword", uid });
  return { ok: true, customToken: await renewSession(auth, uid, out.person) };
}

const withPhone = (db, phone) => db.collection(PEOPLE).where("phone", "==", phone).limit(2);

async function changePhoneCheck(db, request) {
  const own = await ownMarketing(db, request);
  if (own.ended) return no(own.ended);
  const phone = egyptMobile(request.data.phone);
  if (!phone) return no("bad_phone");
  if (phone === own.person.phone) return no("same_phone");
  // Before the number's own answer: a stranger with the phone learns nothing.
  if (!(await passwordMatches(db, request, own))) return no("bad_login");
  return (await withPhone(db, phone).get()).empty ? { ok: true } : no("phone_in_use");
}

/** The new number, from the ID token of its own fresh sign-in, or a reason. */
async function provenPhone(auth, raw, now) {
  const idToken = typeof raw === "string" && raw.length <= 8192 ? raw : "";
  let token = null;
  try {
    token = idToken ? await auth.verifyIdToken(idToken) : null;
    if (!token) return { reason: "phone_required" };
    return phoneSignIn({ auth: { uid: token.uid, token } }, now);
  } catch (e) {
    // The number signs in to another kind of account (staff, an email).
    const held = token && e && e.details && e.details.reason === "account_not_allowed";
    return { reason: held ? "phone_in_use" : "phone_required" };
  }
}

async function changePhone(db, request, { auth, now }) {
  const own = await ownMarketing(db, request);
  if (own.ended) return no(own.ended);
  const { uid } = own;
  if (!(await passwordMatches(db, request, own))) return no("bad_login");
  const proof = await provenPhone(auth, request.data.phoneToken, now);
  if (proof.reason) return no(proof.reason);
  const { phone } = proof;
  const ref = db.collection(PEOPLE).doc(uid);
  const out = await db.runTransaction(async (tx) => {
    const [snap, same, holder, asked] = await Promise.all([
      tx.get(ref), tx.get(withPhone(db, phone)), tx.get(db.collection(PEOPLE).doc(proof.uid)),
      tx.get(db.collection(REQUESTS).where("personId", "==", uid)),
    ]);
    const person = snap.exists ? snap.data() || {} : null;
    const why = sessionRefusal(person, request.auth.token);
    if (why) return no(why);
    if (phone === person.phone) return no("same_phone");
    if (!same.empty || (proof.uid !== uid && holder.exists)) return no("phone_in_use");
    const next = { phone, credVersion: credVersion(person) + 1 };
    tx.update(ref, { ...next, authPhonePending: true });
    // The admin's list of requests shows the number too.
    for (const d of asked.docs) if (d.data().phone) tx.update(d.ref, { phone });
    logPersonChange(tx, db, { action: "changeOwnPhone", personId: uid, name: person.name, by: uid });
    return { person: { ...person, ...next } };
  });
  if (!out.person) return out;
  await moveAuthPhone(db, auth, uid, phone);
  logger.info("portal self", { event: "portal_self", action: "changePhone", uid });
  return { ok: true, phone, customToken: await renewSession(auth, uid, out.person) };
}

/** "" takes it off. null when it is not an address. */
function cleanEmail(raw) {
  const v = s(raw);
  return !v || (v.length <= 254 && /^[^\s@<>",;:()[\]\\]+@[^\s@<>",;:()[\]\\]+\.[^\s@<>",;:()[\]\\.]{2,}$/.test(v)) ? v : null;
}

async function changeEmail(db, request) {
  const own = await ownMarketing(db, request);
  if (own.ended) return no(own.ended);
  const { uid } = own;
  const email = cleanEmail(request.data.email);
  if (email === null) return no("bad_email");
  const ref = db.collection(PEOPLE).doc(uid);
  const why = await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const person = snap.exists ? snap.data() || {} : null;
    const reason = sessionRefusal(person, request.auth.token);
    if (reason || s(person.email) === email) return reason;
    tx.update(ref, { email: email || FieldValue.delete() });
    logPersonChange(tx, db, { action: "changeOwnEmail", personId: uid, name: person.name, by: uid });
    return "";
  });
  if (why) return no(why);
  logger.info("portal self", { event: "portal_self", action: "changeEmail", uid });
  return { ok: true, email };
}

const ACTIONS = new Map([
  ["resetPassword", resetPassword], ["deleteCheck", deleteCheck], ["deleteSelf", deleteSelf],
  ["me", me], ["changePassword", changePassword], ["changePhoneCheck", changePhoneCheck],
  ["changePhone", changePhone], ["changeEmail", changeEmail],
]);
const isSelfAction = (request) => ACTIONS.has((request.data || {}).action);

async function portalSelfHandler(db, request, { auth, now = Date.now() }) {
  // Looking at the page is not one of the few changes a day.
  await limitCalls(db, request.data.action === "me" ? "portalSession" : "portalSelf", request);
  return ACTIONS.get(request.data.action)(db, request, { auth, now });
}

module.exports = { isSelfAction, portalSelfHandler };
