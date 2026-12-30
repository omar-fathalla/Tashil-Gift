/**
 * TAG-324: portalSession, the sign-in of the app for people with an account of
 * their own (product company, agency, branch marketing).
 *
 * login      phone + password. The answer says who the person is and which
 *            companies they work for. Its token carries personId and
 *            credVersion only: no role, no company, so it opens nothing but
 *            the two actions below.
 * companies  the same answer for a session that is already signed in. The app
 *            asks on every start and return: a stopped account or a new
 *            password ends the session here.
 * open       the token of one company, or of the branch marketing user. The
 *            same action switches company, so no password is asked again.
 *
 * companies and open take the person from the ID token and nothing from the
 * data but the slug to open. Nothing here logs a phone, a name or a password.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { beginAttempt, companyBrand } = require("./partner_portal");
const { recordLoginSuccess } = require("./login_throttle");
const {
  PEOPLE, MARKETING, s, egyptMobile, companyGrant, credVersion, isMarketing,
  marketingTokenSpec, personTokenSpec, verifyPerson, markPersonLogin, limitCalls,
} = require("./portal_people");

const no = (reason) => ({ ok: false, reason });

/** What a signed-in person may open. Companies that no longer exist are left out. */
async function profile(db, person) {
  const base = { ok: true, name: s(person.name), credentialVersion: credVersion(person) };
  if (isMarketing(person)) return { ...base, kind: MARKETING, companies: [] };
  const grants = Object.keys(person.companies || {})
    .map((slug) => ({ slug, grant: companyGrant(person, slug) }))
    .filter((x) => x.grant);
  const snaps = grants.length
    ? await db.getAll(...grants.map((x) => db.collection("companies").doc(x.slug)))
    : [];
  const companies = grants.flatMap(({ slug, grant }, i) => {
    if (!snaps[i].exists) return [];
    const { name, logoUrl } = companyBrand(snaps[i].data());
    return [{ slug, name: name || slug, logoUrl, ...grant }];
  });
  companies.sort((a, b) => a.name.localeCompare(b.name, "ar") || a.slug.localeCompare(b.slug));
  return { ...base, kind: "company", companies };
}

async function login(db, request, { auth }) {
  const data = request.data || {};
  const phone = egyptMobile(data.phone);
  const password = String(data.password || "").slice(0, 200);
  if (!phone) return no("bad_phone");
  if (!password) return no("bad_login");
  const attempt = await beginAttempt(request, db, phone);
  const found = await verifyPerson(db, { phone, password });
  if (!found) return no("bad_login");
  if (found.error) return no(found.error);
  await recordLoginSuccess({ db, ...attempt });
  await markPersonLogin(db, found.uid);
  const claims = { personId: found.uid, credVersion: credVersion(found.data) };
  return {
    ...(await profile(db, found.data)),
    personId: found.uid,
    customToken: await auth.createCustomToken(found.uid, claims),
  };
}

/** The person of this session as stored now, or the reason the session is over. */
async function sessionPerson(db, request) {
  const token = (request.auth && request.auth.token) || {};
  if (!request.auth || !request.auth.uid) throw new HttpsError("unauthenticated", "Sign-in is required.");
  const provider = token.firebase && token.firebase.sign_in_provider;
  if (token.personId !== request.auth.uid || provider === "anonymous" || provider === "phone") {
    throw new HttpsError("permission-denied", "Not a person session.", { reason: "account_not_allowed" });
  }
  await limitCalls(db, "portalSession", request);
  const snap = await db.collection(PEOPLE).doc(request.auth.uid).get();
  const person = snap.exists ? snap.data() || {} : null;
  if (!person || person.status !== "approved") return { ended: "person_stopped" };
  if (credVersion(person) !== token.credVersion) return { ended: "session_ended" };
  return { person };
}

async function companies(db, request) {
  const { person, ended } = await sessionPerson(db, request);
  return ended ? no(ended) : { ...(await profile(db, person)), personId: request.auth.uid };
}

async function open(db, request, { auth }) {
  const { person, ended } = await sessionPerson(db, request);
  if (ended) return no(ended);
  const uid = request.auth.uid;
  if (isMarketing(person)) {
    const spec = marketingTokenSpec(uid, person);
    return { ok: true, kind: MARKETING, customToken: await auth.createCustomToken(spec.uid, spec.claims) };
  }
  const slug = s((request.data || {}).companySlug);
  const grant = slug ? companyGrant(person, slug) : null;
  // A company that no longer exists is not in the list, so it does not open either.
  if (!grant || !(await db.collection("companies").doc(slug).get()).exists) return no("company_not_allowed");
  // A person given one campaign (eventId) gets it locked in the token.
  const spec = personTokenSpec(slug, grant.role, { ...grant, uid, credentialVersion: credVersion(person) });
  return {
    ok: true, kind: "company", companySlug: slug, ...grant,
    customToken: await auth.createCustomToken(spec.uid, spec.claims),
  };
}

const ACTIONS = new Map([["login", login], ["companies", companies], ["open", open]]);

async function portalSessionHandler(db, request, deps) {
  const action = ACTIONS.get((request.data || {}).action);
  if (!action) throw new HttpsError("invalid-argument", "Unknown action.");
  return action(db, request, deps);
}

module.exports = { portalSessionHandler };
