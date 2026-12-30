/**
 * TAG-319: invitation links and the public sign-up behind them.
 *
 * portalInvite (super admin): create | stop | list. The link is returned once,
 *   by create; only sha256(token) is stored.
 * portalJoin (public web page, App Check enforced): open | submit | status.
 *   submit needs a fresh phone sign-in; the number comes from the verified ID
 *   token, never from the form. A request opens nothing by itself.
 *   TAG-323: branches | submitMarketing: branch marketing signs up with no
 *   invitation, for a branch they pick; the super admin still approves.
 *   TAG-328: resetPassword | deleteSelf are in portal_self.js.
 */
const crypto = require("node:crypto");
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue, Timestamp } = require("firebase-admin/firestore");
const logger = require("firebase-functions/logger");
const { hashPassword } = require("./portal_secrets");
const {
  PEOPLE, PEOPLE_SECRETS, REQUESTS, INVITES,
  MARKETING, isMarketing,
  s, isRole, egyptMobile, personName, validPersonPassword, companyGrant, logPersonChange, assertSuperAdmin, limitCalls,
} = require("./portal_people");
const { cleanId, branchGroups, groupOf, branchLabels, readBranches, readChains } = require("./rep_access");

const INVITE_DAYS = 7;
const MAX_REQUESTS = 20;
const FRESH_SIGN_IN_MS = 10 * 60 * 1000;
const TOKEN = /^[A-Za-z0-9_-]{22}$/;

const sha256 = (v) => crypto.createHash("sha256").update(String(v)).digest("hex");
const newToken = () => crypto.randomBytes(16).toString("base64url");
const ms = (t) => (t && typeof t.toMillis === "function" ? t.toMillis() : 0);
const slugOf = (v) => {
  const x = s(v).toLowerCase();
  return x && x.length <= 128 && !x.includes("/") ? x : "";
};
const no = (reason) => ({ ok: false, reason });
const bad = (message) => new HttpsError("invalid-argument", message);

/** One request per person, company and role: a second press lands on the same one. */
const requestId = (uid, slug, role) => sha256(`${uid}|${slug}|${role}`).slice(0, 32);

function inviteState(invite, now) {
  if (!invite || invite.status !== "active") return "stopped";
  if (ms(invite.expiresAt) <= now) return "expired";
  return Number(invite.requests || 0) >= MAX_REQUESTS ? "full" : "active";
}

// ------------------------------------------------------------- super admin

/** An invitation is for a company, not for a person yet. The link stays out. */
const logInvite = (tx, db, action, { companySlug, role }, by) =>
  logPersonChange(tx, db, { action, personId: "", name: "", by, after: { companySlug, role } });

async function createInvite(db, data, { by, now, origin }) {
  const slug = slugOf(data.companySlug);
  if (!slug || !isRole(data.role)) throw bad("companySlug and role are required.");
  const token = newToken();
  const id = sha256(token);
  const expiresAt = Timestamp.fromMillis(now + INVITE_DAYS * 24 * 60 * 60 * 1000);
  const replaces = /^[0-9a-f]{64}$/.test(s(data.replaceId)) ? s(data.replaceId) : "";
  await db.runTransaction(async (tx) => {
    const company = await tx.get(db.collection("companies").doc(slug));
    if (!company.exists) throw new HttpsError("not-found", "الشركة مش موجودة.");
    const oldRef = replaces ? db.collection(INVITES).doc(replaces) : null;
    const old = oldRef ? await tx.get(oldRef) : null;
    if (old && old.exists) {
      if (old.data().companySlug !== slug) throw bad("replaceId belongs to another company.");
      tx.update(oldRef, { status: "stopped", stoppedAt: FieldValue.serverTimestamp(), stoppedBy: by });
    }
    tx.create(db.collection(INVITES).doc(id), {
      companySlug: slug, role: data.role, status: "active", requests: 0,
      createdAt: FieldValue.serverTimestamp(), createdBy: by, expiresAt,
    });
    logInvite(tx, db, "invite", { companySlug: slug, role: data.role }, by);
  });
  return { ok: true, id, url: `${origin}/join/${token}`, expiresAt: expiresAt.toMillis() };
}

async function stopInvite(db, data, { by }) {
  const id = s(data.id);
  if (!/^[0-9a-f]{64}$/.test(id)) throw bad("id is required.");
  const ref = db.collection(INVITES).doc(id);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) throw new HttpsError("not-found", "الدعوة مش موجودة.");
    if (snap.data().status === "stopped") return;
    tx.update(ref, { status: "stopped", stoppedAt: FieldValue.serverTimestamp(), stoppedBy: by });
    logInvite(tx, db, "stopInvite", snap.data(), by);
  });
  return { ok: true };
}

/** invite id -> the people who signed up with it, newest first. Names only. */
async function whoUsed(db, ids) {
  const groups = [];
  for (let i = 0; i < ids.length; i += 30) groups.push(ids.slice(i, i + 30)); // the "in" limit
  const found = await Promise.all(groups.map((g) => db.collection(REQUESTS).where("inviteId", "in", g)
    .select("inviteId", "name", "status", "createdAt").get()));
  const out = new Map();
  for (const d of found.flatMap((q) => q.docs)) {
    const r = d.data() || {};
    const line = { name: s(r.name), status: r.status, createdAt: ms(r.createdAt) };
    out.set(r.inviteId, (out.get(r.inviteId) || []).concat(line));
  }
  for (const people of out.values()) people.sort((a, b) => b.createdAt - a.createdAt);
  return out;
}

async function listInvites(db, data, { now }) {
  const slug = slugOf(data.companySlug);
  const col = db.collection(INVITES);
  const q = await (slug ? col.where("companySlug", "==", slug) : col).orderBy("createdAt", "desc").limit(200).get();
  const used = await whoUsed(db, q.docs.filter((d) => Number(d.data().requests || 0) > 0).map((d) => d.id));
  const invites = q.docs.map((d) => {
    const x = d.data() || {};
    return {
      id: d.id, companySlug: x.companySlug, role: x.role, state: inviteState(x, now),
      requests: Number(x.requests || 0), createdAt: ms(x.createdAt), expiresAt: ms(x.expiresAt),
      people: used.get(d.id) || [],
    };
  });
  return { ok: true, invites };
}

async function portalInviteHandler(db, request, { origin, now = Date.now() }) {
  const by = assertSuperAdmin(request);
  await limitCalls(db, "portalPeopleAdmin", request);
  const data = request.data || {};
  if (data.action === "create") return createInvite(db, data, { by, now, origin });
  if (data.action === "stop") return stopInvite(db, data, { by });
  if (data.action === "list") return listInvites(db, data, { now });
  throw bad("Unknown action.");
}

// ------------------------------------------------------------------ public

async function openInvite(db, data, { now }) {
  if (!TOKEN.test(s(data.token))) return no("invite_inactive");
  const snap = await db.collection(INVITES).doc(sha256(s(data.token))).get();
  const invite = snap.exists ? snap.data() || {} : null;
  // Wrong, stopped, expired and full links all give one answer, with no company.
  if (inviteState(invite, now) !== "active") return no("invite_inactive");
  const company = await db.collection("companies").doc(invite.companySlug).get();
  if (!company.exists) return no("invite_inactive");
  const c = company.data() || {};
  const logo = s(c.logoUrl);
  return {
    ok: true,
    companyName: s(c.name) || invite.companySlug,
    logoUrl: /^https:\/\//i.test(logo) ? logo : "",
    role: invite.role,
  };
}

/** The verified number of a fresh phone sign-in that carries nothing else. */
function phoneSignIn(request, now) {
  const token = (request.auth && request.auth.token) || {};
  const provider = token.firebase && token.firebase.sign_in_provider;
  if (!request.auth || provider !== "phone") {
    throw new HttpsError("unauthenticated", "Phone sign-in is required.", { reason: "phone_required" });
  }
  // An account with a role or an email is somebody else's kind of account:
  // submit locks new accounts, and must never lock an admin out.
  if (token.role || token.email) {
    throw new HttpsError("permission-denied", "This account cannot join.", { reason: "account_not_allowed" });
  }
  if (now - Number(token.auth_time || 0) * 1000 > FRESH_SIGN_IN_MS) {
    throw new HttpsError("unauthenticated", "Sign in again.", { reason: "phone_required" });
  }
  const phone = egyptMobile(token.phone_number);
  if (!phone) throw bad("Egyptian mobile numbers only.");
  return { uid: request.auth.uid, phone };
}

async function submitRequest(db, request, { now, auth }) {
  const data = request.data || {};
  const { uid, phone } = phoneSignIn(request, now);
  const name = personName(data.name);
  if (!name) return no("bad_name");
  if (!validPersonPassword(data.password, phone)) return no("weak_password");
  if (!TOKEN.test(s(data.token))) return no("invite_inactive");
  const inviteRef = db.collection(INVITES).doc(sha256(s(data.token)));
  const personRef = db.collection(PEOPLE).doc(uid);
  const hashed = await hashPassword(data.password);
  const track = newToken();

  const out = await db.runTransaction(async (tx) => {
    const [inviteSnap, personSnap, samePhone] = await Promise.all([
      tx.get(inviteRef), tx.get(personRef),
      tx.get(db.collection(PEOPLE).where("phone", "==", phone).limit(2)),
    ]);
    const invite = inviteSnap.exists ? inviteSnap.data() || {} : null;
    const person = personSnap.exists ? personSnap.data() || {} : null;
    const state = inviteState(invite, now);
    if (!invite || state === "stopped" || state === "expired") return no("invite_inactive");
    if (samePhone.docs.some((d) => d.id !== uid)) return no("phone_in_use");
    if (person && person.status === "disabled") return no("account_stopped");
    if (isMarketing(person)) return no("phone_in_use"); // one number is one kind of account
    const { companySlug: slug, role } = invite;
    if (person && person.status === "approved" && companyGrant(person, slug)) return no("already_member");

    const id = requestId(uid, slug, role);
    const reqRef = db.collection(REQUESTS).doc(id);
    const old = await tx.get(reqRef);
    const again = old.exists && old.data().status === "pending"; // the answer was lost: same request
    if (!again && state === "full") return no("invite_inactive");

    const approved = !!person && person.status === "approved";
    const shownName = approved ? s(person.name) : name;
    if (!approved) {
      tx.set(personRef, {
        name, phone, status: "pending", companies: {}, credVersion: 1,
        createdAt: (person && person.createdAt) || FieldValue.serverTimestamp(),
      });
      tx.set(db.collection(PEOPLE_SECRETS).doc(uid), { ...hashed, updatedAt: FieldValue.serverTimestamp() });
    }
    tx.set(reqRef, {
      personId: uid, name: shownName, phone, companySlug: slug, role, inviteId: inviteRef.id,
      newPerson: !approved, status: "pending", trackHash: sha256(track),
      createdAt: again ? old.data().createdAt : FieldValue.serverTimestamp(),
    });
    if (!again) tx.update(inviteRef, { requests: FieldValue.increment(1) });
    return { ok: true, approved, id };
  });
  if (!out.ok) return out;
  if (!out.approved) await lockNewAccount(db, auth, uid);
  logger.info("portal join request", { event: "portal_join_request", uid, newPerson: !out.approved });
  return { ok: true, requestId: out.id, track };
}

/** Chains and branches to pick from: names only. Not repSignInDirectory, which leaves out branches without a code. */
async function listBranches(db) {
  const [branches, chains] = await Promise.all([readBranches(db), readChains(db)]);
  const groups = branchGroups(branches);
  const byName = (a, b) => a.name.localeCompare(b.name, "ar");
  const out = chains.map((chain) => {
    const mine = groups.filter((g) => s(g.chosen.data.retailChainId).toLowerCase() === chain.id.toLowerCase());
    const labels = branchLabels(mine);
    return {
      id: chain.id, name: s(chain.data.name), nameEn: s(chain.data.nameEn) || s(chain.data.name),
      branches: mine.map((g) => ({ id: g.chosen.id, name: labels.get(g.key) })).filter((b) => b.name).sort(byName),
    };
  });
  return { ok: true, chains: out.filter((c) => c.branches.length).sort(byName) };
}

/** One waiting request per number: sending again replaces it, branch included. */
async function submitMarketing(db, request, { now, auth }) {
  const data = request.data || {};
  const { uid, phone } = phoneSignIn(request, now);
  const name = personName(data.name);
  if (!name) return no("bad_name");
  if (!validPersonPassword(data.password, phone)) return no("weak_password");
  const branchId = cleanId(data.branchId);
  const group = branchId ? groupOf(branchGroups(await readBranches(db)), branchId) : null;
  if (!group) return no("bad_branch");
  const personRef = db.collection(PEOPLE).doc(uid);
  const reqRef = db.collection(REQUESTS).doc(requestId(uid, "", MARKETING));
  const hashed = await hashPassword(data.password);
  const track = newToken();

  const out = await db.runTransaction(async (tx) => {
    const [personSnap, samePhone, old] = await Promise.all([
      tx.get(personRef), tx.get(db.collection(PEOPLE).where("phone", "==", phone).limit(2)), tx.get(reqRef),
    ]);
    const person = personSnap.exists ? personSnap.data() || {} : null;
    if (samePhone.docs.some((d) => d.id !== uid)) return no("phone_in_use");
    if (person && person.status === "disabled") return no("account_stopped");
    if (person && !isMarketing(person)) return no("phone_in_use");
    if (person && person.status === "approved") return no("already_member");
    const again = old.exists && old.data().status === "pending";
    tx.set(personRef, {
      kind: MARKETING, name, phone, status: "pending", companies: {}, branchIds: [], credVersion: 1,
      createdAt: (person && person.createdAt) || FieldValue.serverTimestamp(),
    });
    tx.set(db.collection(PEOPLE_SECRETS).doc(uid), { ...hashed, updatedAt: FieldValue.serverTimestamp() });
    tx.set(reqRef, {
      personId: uid, name, phone, role: MARKETING, branchId: group.chosen.id,
      newPerson: true, status: "pending", trackHash: sha256(track),
      createdAt: again ? old.data().createdAt : FieldValue.serverTimestamp(),
    });
    return { ok: true };
  });
  if (!out.ok) return out;
  await lockNewAccount(db, auth, uid);
  logger.info("portal join request", { event: "portal_join_request", uid, kind: MARKETING });
  return { ok: true, requestId: reqRef.id, track };
}

/**
 * The new account waits locked. Not fatal when it fails: without claims it can
 * do no more than a visitor (approve unlocks it, reject deletes it).
 */
async function lockNewAccount(db, auth, uid) {
  try {
    await auth.updateUser(uid, { disabled: true });
    await auth.revokeRefreshTokens(uid);
    const now = await db.collection(PEOPLE).doc(uid).get(); // approved in between
    if (now.exists && now.data().status === "approved") await auth.updateUser(uid, { disabled: false });
  } catch (e) {
    logger.error("portal join: account not locked", { event: "portal_join_lock", uid, code: e && e.code });
  }
}

async function requestStatus(db, data) {
  const id = s(data.requestId);
  if (!/^[0-9a-f]{32}$/.test(id) || !TOKEN.test(s(data.track))) return no("not_found");
  const snap = await db.collection(REQUESTS).doc(id).get();
  const r = snap.exists ? snap.data() || {} : null;
  if (!r || r.trackHash !== sha256(s(data.track))) return no("not_found");
  const out = { ok: true, status: r.status };
  // The company may have been changed at approval: the login link follows it.
  if (r.role === MARKETING) return { ...out, role: MARKETING };
  if (r.status === "approved") Object.assign(out, { companySlug: (r.approvedSlugs || [r.companySlug])[0], role: r.role });
  return out;
}

async function portalJoinHandler(db, request, { auth, now = Date.now() }) {
  const data = request.data || {};
  if (data.action === "submit") {
    await limitCalls(db, "portalJoinSubmit", request);
    return submitRequest(db, request, { now, auth });
  }
  if (data.action === "submitMarketing") {
    await limitCalls(db, "portalJoinSubmit", request);
    return submitMarketing(db, request, { now, auth });
  }
  await limitCalls(db, "portalJoin", request);
  if (data.action === "branches") return listBranches(db);
  if (data.action === "open") return openInvite(db, data, { now });
  if (data.action === "status") return requestStatus(db, data);
  throw bad("Unknown action.");
}

module.exports = {
  portalInviteHandler, portalJoinHandler, phoneSignIn,
  INVITE_DAYS, MAX_REQUESTS, inviteState, requestId, sha256, slugOf,
};
