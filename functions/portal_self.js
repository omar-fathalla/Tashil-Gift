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
  PEOPLE, PEOPLE_SECRETS, s, companyGrant, credVersion, validPersonPassword, logPersonChange, limitCalls,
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

const ACTIONS = new Map([["resetPassword", resetPassword], ["deleteCheck", deleteCheck], ["deleteSelf", deleteSelf]]);
const isSelfAction = (request) => ACTIONS.has((request.data || {}).action);

async function portalSelfHandler(db, request, { auth, now = Date.now() }) {
  await limitCalls(db, "portalSelf", request);
  return ACTIONS.get(request.data.action)(db, request, { auth, now });
}

module.exports = { isSelfAction, portalSelfHandler };
