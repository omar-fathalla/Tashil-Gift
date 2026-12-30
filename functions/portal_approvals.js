/**
 * TAG-319: portalApprovals (super admin only): list | approve | reject |
 * disable | enable | resetPassword.
 *
 * Firestore decides, in one transaction; the Firebase Authentication account
 * follows it. If that second step fails the answer says accountUpdated: false
 * and the same action can be sent again: it finishes the account and changes
 * nothing else.
 */
const { HttpsError } = require("firebase-functions/v2/https");
const { FieldValue } = require("firebase-admin/firestore");
const logger = require("firebase-functions/logger");
const { ROLE_BRAND, hashPassword, generatePassword } = require("./portal_secrets");
const {
  PEOPLE, PEOPLE_SECRETS, REQUESTS, MARKETING, isMarketing, s, accessFor, companyGrant, credVersion, assertSuperAdmin, limitCalls,
} = require("./portal_people");
const { slugOf } = require("./portal_join");
const { cleanId, branchGroups, groupOf, branchView, readBranches, readChains } = require("./rep_access");

const MAX_COMPANIES = 50;
const MAX_BRANCHES = 20;
const stamp = () => FieldValue.serverTimestamp();
const refuse = (message) => new HttpsError("failed-precondition", message);
const missing = (message) => new HttpsError("not-found", message);

async function syncAccount(auth, uid, change) {
  try {
    await change();
    return true;
  } catch (e) {
    const code = (e && e.code) || "unknown";
    if (code === "auth/user-not-found") return true;
    logger.error("portal approvals: account not updated", { event: "portal_account_sync", uid, code });
    return false;
  }
}
const lock = (auth, uid) => syncAccount(auth, uid, async () => {
  await auth.updateUser(uid, { disabled: true });
  await auth.revokeRefreshTokens(uid);
});
const unlock = (auth, uid) => syncAccount(auth, uid, () => auth.updateUser(uid, { disabled: false }));

async function list(db, data) {
  const status = ["pending", "approved", "rejected"].includes(data.status) ? data.status : "pending";
  const q = await db.collection(REQUESTS).where("status", "==", status).limit(200).get();
  const ms = (t) => (t && typeof t.toMillis === "function" ? t.toMillis() : 0);
  const viewOf = q.docs.some((d) => d.data().role === MARKETING) ? await branchNames(db) : null;
  const requests = q.docs.map((d) => {
    const r = d.data() || {};
    if (r.role === MARKETING) {
      return {
        id: d.id, personId: r.personId, name: s(r.name), phone: s(r.phone), role: MARKETING,
        branch: viewOf(r.branchId), approvedBranches: (r.approvedBranchIds || []).map(viewOf),
        newPerson: true, status: r.status, createdAt: ms(r.createdAt), decidedAt: ms(r.decidedAt),
      };
    }
    return {
      id: d.id, personId: r.personId, name: s(r.name), phone: s(r.phone), companySlug: r.companySlug,
      role: r.role, newPerson: r.newPerson === true, status: r.status,
      approvedSlugs: r.approvedSlugs || [], createdAt: ms(r.createdAt), decidedAt: ms(r.decidedAt),
    };
  });
  return { ok: true, requests: requests.sort((a, b) => b.createdAt - a.createdAt) };
}

/** id -> { id, name, chainId, chainName }; a branch that is gone keeps its id. */
async function branchNames(db) {
  const [branches, chains] = await Promise.all([readBranches(db), readChains(db)]);
  const groups = branchGroups(branches);
  return (id) => {
    const group = groupOf(groups, id);
    return group ? { ...branchView(group, groups, chains), id } : { id: s(id), name: "", chainId: "", chainName: "" };
  };
}

function idOf(data) {
  const id = s(data.requestId);
  if (!/^[0-9a-f]{32}$/.test(id)) throw new HttpsError("invalid-argument", "requestId is required.");
  return id;
}

async function approve(db, data, { by, auth }) {
  const reqRef = db.collection(REQUESTS).doc(idOf(data));
  const chosen = Array.isArray(data.companySlugs) ? [...new Set(data.companySlugs.map(slugOf))] : null;
  if (chosen && (!chosen.length || chosen.length > MAX_COMPANIES || chosen.includes(""))) {
    throw new HttpsError("invalid-argument", "companySlugs is not valid.");
  }
  const branches = Array.isArray(data.branchIds) ? [...new Set(data.branchIds.map(cleanId))] : null;
  if (branches && (!branches.length || branches.length > MAX_BRANCHES || branches.includes(""))) {
    throw new HttpsError("invalid-argument", "branchIds is not valid.");
  }
  const uid = await db.runTransaction(async (tx) => {
    const snap = await tx.get(reqRef);
    if (!snap.exists) throw missing("الطلب مش موجود.");
    const r = snap.data();
    const personRef = db.collection(PEOPLE).doc(r.personId);
    const personSnap = await tx.get(personRef);
    const person = personSnap.exists ? personSnap.data() || {} : null;
    if (r.status === "approved" && person && person.status === "approved") return r.personId; // sent again
    if (r.status !== "pending") throw refuse("الطلب ده اتاخد فيه قرار قبل كده.");
    if (!person) throw refuse("حساب الشخص مش موجود.");
    if (person.status === "disabled") throw refuse("الحساب موقوف. رجّعه الأول.");
    if (isMarketing(person) !== (r.role === MARKETING)) throw refuse("نوع الحساب مش نفس نوع الطلب.");
    if (r.role === MARKETING ? chosen : branches) throw refuse("بيانات الموافقة مش مناسبة لنوع الطلب.");
    if (r.role === MARKETING) {
      const ids = branches || [r.branchId];
      const docs = await Promise.all(ids.map((x) => tx.get(db.collection("branches").doc(x))));
      if (docs.some((d) => !d.exists)) throw missing("الفرع مش موجود.");
      tx.update(personRef, { branchIds: ids, status: "approved", approvedAt: stamp(), approvedBy: by });
      tx.update(reqRef, { status: "approved", approvedBranchIds: ids, decidedAt: stamp(), decidedBy: by });
      return r.personId;
    }
    const slugs = chosen || [r.companySlug];
    if (r.role === ROLE_BRAND && slugs.length > 1) throw refuse("شركة المنتج بتاخد شركة واحدة في الطلب.");
    const companies = await Promise.all(slugs.map((x) => tx.get(db.collection("companies").doc(x))));
    if (companies.some((c) => !c.exists)) throw missing("الشركة مش موجودة.");
    const next = { ...(person.companies || {}) };
    for (const slug of slugs) {
      const has = companyGrant(person, slug);
      if (has && has.role !== r.role) throw refuse("الشخص ده مسجّل في الشركة دي بنوع تاني.");
      if (!has) next[slug] = { role: r.role, access: accessFor(r.role) };
    }
    if (Object.keys(next).length > MAX_COMPANIES) throw refuse("عدد الشركات كبير.");
    tx.update(personRef, {
      companies: next, status: "approved",
      ...(person.status === "pending" ? { approvedAt: stamp(), approvedBy: by } : {}),
    });
    tx.update(reqRef, { status: "approved", approvedSlugs: slugs, decidedAt: stamp(), decidedBy: by });
    return r.personId;
  });
  return { ok: true, accountUpdated: await unlock(auth, uid) };
}

/**
 * A refused stranger leaves nothing but the request line without the number,
 * so a new invitation starts clean. Someone already approved keeps everything.
 */
async function reject(db, data, { by, auth }) {
  const reqRef = db.collection(REQUESTS).doc(idOf(data));
  const uid = await db.runTransaction(async (tx) => {
    const snap = await tx.get(reqRef);
    if (!snap.exists) throw missing("الطلب مش موجود.");
    const r = snap.data();
    const personRef = db.collection(PEOPLE).doc(r.personId);
    const [personSnap, others] = await Promise.all([
      tx.get(personRef), tx.get(db.collection(REQUESTS).where("personId", "==", r.personId)),
    ]);
    if (r.status === "rejected") return r.accountPending && !personSnap.exists ? r.personId : null; // sent again
    if (r.status !== "pending") throw refuse("الطلب ده اتاخد فيه قرار قبل كده.");
    const stranger = personSnap.exists && personSnap.data().status === "pending"
      && !others.docs.some((d) => d.id !== reqRef.id && d.data().status === "pending");
    if (stranger) {
      tx.delete(personRef);
      tx.delete(db.collection(PEOPLE_SECRETS).doc(r.personId));
    }
    tx.update(reqRef, {
      status: "rejected", phone: FieldValue.delete(), decidedAt: stamp(), decidedBy: by,
      ...(stranger ? { accountPending: true } : {}),
    });
    return stranger ? r.personId : null;
  });
  if (!uid) return { ok: true, accountUpdated: true };
  const done = await syncAccount(auth, uid, () => auth.deleteUser(uid));
  if (done) await reqRef.update({ accountPending: FieldValue.delete() });
  return { ok: true, accountUpdated: done };
}

async function changePerson(db, data, decide) {
  const uid = s(data.personId);
  if (!uid || uid.length > 128 || uid.includes("/")) throw new HttpsError("invalid-argument", "personId is required.");
  const ref = db.collection(PEOPLE).doc(uid);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) throw missing("الشخص مش موجود.");
    const person = snap.data() || {};
    if (person.status === "pending") throw refuse("الحساب لسه مستني الموافقة.");
    const change = decide(person, tx, uid);
    if (change) tx.update(ref, change);
  });
  return uid;
}

async function disable(db, data, { by, auth }) {
  const uid = await changePerson(db, data, (p) => (p.status === "disabled" ? null : {
    status: "disabled", credVersion: credVersion(p) + 1, disabledAt: stamp(), disabledBy: by,
  }));
  return { ok: true, accountUpdated: await lock(auth, uid) };
}

async function enable(db, data, { by, auth }) {
  const uid = await changePerson(db, data, (p) => (p.status === "approved" ? null : {
    status: "approved", enabledAt: stamp(), enabledBy: by,
  }));
  return { ok: true, accountUpdated: await unlock(auth, uid) };
}

/** A new password, returned once. Every open session of the person ends. */
async function resetPassword(db, data, { by, auth }) {
  const password = generatePassword();
  const hashed = await hashPassword(password);
  const uid = await changePerson(db, data, (p, tx, id) => {
    tx.set(db.collection(PEOPLE_SECRETS).doc(id), { ...hashed, updatedAt: stamp(), updatedBy: by });
    return { credVersion: credVersion(p) + 1 };
  });
  return { ok: true, password, accountUpdated: await syncAccount(auth, uid, () => auth.revokeRefreshTokens(uid)) };
}

const ACTIONS = { list, approve, reject, disable, enable, resetPassword };

async function portalApprovalsHandler(db, request, { auth }) {
  const by = assertSuperAdmin(request);
  await limitCalls(db, "portalPeopleAdmin", request);
  const data = request.data || {};
  const action = Object.prototype.hasOwnProperty.call(ACTIONS, data.action) ? ACTIONS[data.action] : null;
  if (!action) throw new HttpsError("invalid-argument", "Unknown action.");
  const out = await action(db, data, { by, auth });
  if (data.action !== "list") logger.info("portal approvals", { event: "portal_approvals", action: data.action, by });
  return out;
}

module.exports = { portalApprovalsHandler };
