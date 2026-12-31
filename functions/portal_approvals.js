/**
 * TAG-319 + TAG-321: portalApprovals (super admin only).
 *   Requests: list | approve | reject.
 *   People: people | update | updateBranches (marketing) | disable | enable | resetPassword | remove.
 *   log: who changed what. Every change writes its own line with it.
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
  PEOPLE, PEOPLE_SECRETS, REQUESTS, PEOPLE_LOG, EP_LOCK, MARKETING, isMarketing,
  s, isManager, isRole, accessFor, companyGrant, credVersion, rolesOf, logPersonChange, assertSuperAdmin, limitCalls,
} = require("./portal_people");
const { slugOf } = require("./portal_join");
const { cleanId, branchGroups, groupOf, branchView, readBranches, readChains } = require("./rep_access");

const MAX_COMPANIES = 50;
const PAGE = 200;
const ms = (t) => (t && typeof t.toMillis === "function" ? t.toMillis() : 0);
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

const endSessions = (auth, uid) => syncAccount(auth, uid, () => auth.revokeRefreshTokens(uid));

async function list(db, data) {
  const status = ["pending", "approved", "rejected"].includes(data.status) ? data.status : "pending";
  const q = await db.collection(REQUESTS).where("status", "==", status).limit(200).get();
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

/** One branch: the one marketing staff see, or the home branch of a manager (TAG-367). */
function branchIdsOf(raw) {
  const ids = Array.isArray(raw) ? [...new Set(raw.map(cleanId))] : [];
  if (ids.length !== 1 || !ids[0]) throw new HttpsError("invalid-argument", "branchIds is one branch.");
  return ids;
}

/** true, false, or null when the caller says nothing about it. */
function managerOf(raw) {
  if (raw == null) return null;
  if (typeof raw !== "boolean") throw new HttpsError("invalid-argument", "manager is not valid.");
  return raw;
}

/** What the log keeps of a marketing person. */
const marketingOf = (person) => ({ role: MARKETING, branchIds: person.branchIds || [], manager: isManager(person) });

const sameIds = (a, b) => JSON.stringify([...(a || [])].sort()) === JSON.stringify([...(b || [])].sort());
const stale = () => refuse("البيانات اتغيّرت من ساعة ما فتحتها. راجعها وجرّب تاني.");
const decided = () => refuse("الطلب ده اتاخد فيه قرار قبل كده.");

/** The same decision sent again (a lost answer), not another one on a closed request. */
function sameDecision(r, person, { chosen, branches, manager }) {
  if (r.role !== MARKETING) return sameIds(chosen || [r.companySlug], r.approvedSlugs);
  const was = typeof r.approvedManager === "boolean" ? r.approvedManager : isManager(person);
  return sameIds(branches || [r.branchId], r.approvedBranchIds) && (manager === true) === was;
}

async function assertBranches(db, tx, ids) {
  const docs = await Promise.all(ids.map((x) => tx.get(db.collection("branches").doc(x))));
  if (docs.some((d) => !d.exists)) throw missing("الفرع مش موجود.");
}

async function approve(db, data, { by, auth }) {
  const reqRef = db.collection(REQUESTS).doc(idOf(data));
  const chosen = Array.isArray(data.companySlugs) ? [...new Set(data.companySlugs.map(slugOf))] : null;
  if (chosen && (!chosen.length || chosen.length > MAX_COMPANIES || chosen.includes(""))) {
    throw new HttpsError("invalid-argument", "companySlugs is not valid.");
  }
  const branches = data.branchIds === undefined ? null : branchIdsOf(data.branchIds);
  const manager = managerOf(data.manager);
  const uid = await db.runTransaction(async (tx) => {
    const snap = await tx.get(reqRef);
    if (!snap.exists) throw missing("الطلب مش موجود.");
    const r = snap.data();
    const personRef = db.collection(PEOPLE).doc(r.personId);
    const personSnap = await tx.get(personRef);
    const person = personSnap.exists ? personSnap.data() || {} : null;
    if (r.status === "approved" && person && person.status === "approved") {
      if (!sameDecision(r, person, { chosen, branches, manager })) throw decided();
      return r.personId; // sent again
    }
    if (r.status !== "pending") throw decided();
    // They signed up again with another branch after the page was opened.
    if (r.role === MARKETING && data.seenBranchId != null && s(data.seenBranchId) !== r.branchId) throw stale();
    if (!person) throw refuse("حساب الشخص مش موجود.");
    if (person.status === "disabled") throw refuse("الحساب موقوف. رجّعه الأول.");
    if (isMarketing(person) !== (r.role === MARKETING)) throw refuse("نوع الحساب مش نفس نوع الطلب.");
    if (r.role === MARKETING ? chosen : branches || manager !== null) throw refuse("بيانات الموافقة مش مناسبة لنوع الطلب.");
    if (r.role === MARKETING) {
      const ids = branches || [r.branchId];
      await assertBranches(db, tx, ids);
      tx.update(personRef, {
        branchIds: ids, manager: manager === true, roles: [MARKETING], status: "approved", approvedAt: stamp(), approvedBy: by,
      });
      tx.update(reqRef, {
        status: "approved", approvedBranchIds: ids, approvedManager: manager === true, decidedAt: stamp(), decidedBy: by,
      });
      logPersonChange(tx, db, {
        action: "approve", personId: r.personId, name: person.name, by,
        after: marketingOf({ ...person, branchIds: ids, manager: manager === true }),
      });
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
      companies: next, roles: rolesOf(next), status: "approved",
      ...(person.status === "pending" ? { approvedAt: stamp(), approvedBy: by } : {}),
    });
    tx.update(reqRef, { status: "approved", approvedSlugs: slugs, decidedAt: stamp(), decidedBy: by });
    logPersonChange(tx, db, {
      action: "approve", personId: r.personId, name: person.name, by,
      before: { companies: person.companies || {} }, after: { companies: next },
    });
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
    logPersonChange(tx, db, {
      action: "reject", personId: r.personId, name: r.name, by,
      after: r.role === MARKETING ? { role: r.role, branchIds: [r.branchId] } : { companySlug: r.companySlug, role: r.role },
    });
    return stranger ? r.personId : null;
  });
  if (!uid) return { ok: true, accountUpdated: true };
  const done = await syncAccount(auth, uid, () => auth.deleteUser(uid));
  if (done) await reqRef.update({ accountPending: FieldValue.delete() });
  return { ok: true, accountUpdated: done };
}

/**
 * One person, one transaction. [decide] returns null (nothing to change) or
 * { change, before?, after? }; the log line goes with the change.
 */
async function changePerson(db, data, { action, by, removes = false }, decide) {
  const uid = personIdOf(data);
  const ref = db.collection(PEOPLE).doc(uid);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) throw missing("الشخص مش موجود.");
    const person = snap.data() || {};
    if (person.status === "pending") throw refuse("الحساب لسه مستني الموافقة.");
    // removePerson takes the number away first: nothing else finishes it.
    if (!person.phone && !removes) throw refuse("الحساب ده بيتمسح. كمّل الحذف.");
    const out = await decide(person, tx, uid);
    if (!out) return;
    tx.update(ref, out.change);
    logPersonChange(tx, db, {
      action, personId: uid, name: person.name, by, before: out.before || null, after: out.after || null,
    });
  });
  return uid;
}

function personIdOf(data) {
  const uid = s(data.personId);
  if (!uid || uid.length > 128 || uid.includes("/")) throw new HttpsError("invalid-argument", "personId is required.");
  return uid;
}

async function disable(db, data, { by, auth }) {
  const uid = await changePerson(db, data, { action: "disable", by }, (p) => (p.status === "disabled" ? null : {
    change: { status: "disabled", credVersion: credVersion(p) + 1, disabledAt: stamp(), disabledBy: by },
  }));
  return { ok: true, accountUpdated: await lock(auth, uid) };
}

async function enable(db, data, { by, auth }) {
  const uid = await changePerson(db, data, { action: "enable", by }, (p) => (p.status === "approved" ? null : {
    change: { status: "approved", enabledAt: stamp(), enabledBy: by },
  }));
  return { ok: true, accountUpdated: await unlock(auth, uid) };
}

/** A new password, returned once. Every open session of the person ends. */
async function resetPassword(db, data, { by, auth }) {
  const password = generatePassword();
  const hashed = await hashPassword(password);
  const uid = await changePerson(db, data, { action: "resetPassword", by }, (p, tx, id) => {
    tx.set(db.collection(PEOPLE_SECRETS).doc(id), { ...hashed, updatedAt: stamp(), updatedBy: by });
    return { change: { credVersion: credVersion(p) + 1 } };
  });
  return { ok: true, password, accountUpdated: await endSessions(auth, uid) };
}

const badCompanies = () => new HttpsError("invalid-argument", "companies is not valid.");

/** The whole new list as it will be stored; anything unclear is refused. */
function grantsOf(raw) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) throw badCompanies();
  const entries = Object.entries(raw);
  if (!entries.length || entries.length > MAX_COMPANIES) throw badCompanies();
  const out = {};
  for (const [key, g] of entries) {
    const slug = slugOf(key);
    if (!slug || out[slug] || !g || !isRole(g.role) || !["read", "ops"].includes(g.access)) throw badCompanies();
    const eventId = s(g.eventId);
    if (eventId.length > 128 || eventId.includes("/")) throw badCompanies();
    if (g.role === ROLE_BRAND && g.access !== "read") throw refuse("شركة المنتج بتشوف بس، من غير تعديل.");
    // The product company's reports have no single campaign mode.
    if (g.role === ROLE_BRAND && eventId) throw refuse("حملة معيّنة لشركة الدعاية بس.");
    out[slug] = { role: g.role, access: g.access, ...(eventId ? { eventId } : {}) };
  }
  return out;
}

const sameGrants = (a, b) => {
  const flat = (all) => JSON.stringify(Object.keys(all || {}).sort().map((k) => {
    const g = companyGrant({ companies: all }, k) || {};
    return [k, g.role, g.access, g.eventId || ""];
  }));
  return flat(a) === flat(b);
};

/** Companies, campaign and view/edit of one person. Open sessions end. */
async function update(db, data, { by, auth }) {
  const next = grantsOf(data.companies);
  const slugs = Object.keys(next);
  const uid = await changePerson(db, data, { action: "update", by }, async (p, tx) => {
    if (isMarketing(p)) throw refuse("موظف التسويق بيتحدد له فرع، مش شركة.");
    if (sameGrants(p.companies, next)) return null;
    // An edit replaces the whole list, so not over one the editor never saw.
    if (data.seen != null && !sameGrants(p.companies, data.seen)) throw stale();
    const limited = slugs.filter((x) => next[x].eventId);
    const [companies, events, epLock] = await Promise.all([
      Promise.all(slugs.map((x) => tx.get(db.collection("companies").doc(x)))),
      Promise.all(limited.map((x) => tx.get(db.collection("events").doc(next[x].eventId)))),
      limited.length ? tx.get(db.doc(EP_LOCK)) : null,
    ]);
    if (companies.some((c) => !c.exists)) throw missing("الشركة مش موجودة.");
    // Without the switch the rules let a locked token read the whole company.
    if (epLock && !epLock.exists) throw refuse("قفل الحملة الواحدة مش شغال، فمينفعش تحدد حملة معيّنة.");
    events.forEach((e, i) => {
      if (!e.exists || slugOf(e.data().companySlug) !== limited[i]) throw missing("الحملة مش موجودة في الشركة دي.");
    });
    return {
      change: {
        companies: next, roles: rolesOf(next), credVersion: credVersion(p) + 1, updatedAt: stamp(), updatedBy: by,
      },
      before: { companies: p.companies || {} }, after: { companies: next },
    };
  });
  return { ok: true, accountUpdated: await endSessions(auth, uid) };
}

/** A marketing person's branch and kind (left as it is when not sent). Open sessions end. */
async function updateBranches(db, data, { by, auth }) {
  const branchIds = branchIdsOf(data.branchIds);
  const manager = managerOf(data.manager);
  const uid = await changePerson(db, data, { action: "updateBranches", by }, async (p, tx) => {
    if (!isMarketing(p)) throw refuse("الفروع لموظف التسويق بس.");
    const before = marketingOf(p);
    const after = { ...before, branchIds, manager: manager ?? before.manager };
    if (JSON.stringify(before) === JSON.stringify(after)) return null;
    const seen = data.seen;
    if (seen != null && !(sameIds(before.branchIds, seen.branchIds) && before.manager === seen.manager)) throw stale();
    await assertBranches(db, tx, branchIds);
    return {
      change: {
        branchIds, manager: after.manager, credVersion: credVersion(p) + 1, updatedAt: stamp(), updatedBy: by,
      },
      before, after,
    };
  });
  return { ok: true, accountUpdated: await endSessions(auth, uid) };
}

/**
 * Stops the person and takes the number and the password away, then deletes
 * the account, then the document. When the account can't be deleted the person
 * stays stopped and the same call finishes the job.
 */
const remove = async (db, data, { by, auth }) =>
  ({ ok: true, accountUpdated: await removePerson(db, auth, personIdOf(data), { action: "remove", by }) });

/** [action] is "remove" or the person's own "deleteSelf" (TAG-328). True when all of it is gone. */
async function removePerson(db, auth, personId, { action, by, check = () => {} }) {
  const uid = await changePerson(db, { personId }, { action, by, removes: true }, async (p, tx, id) => {
    check(p);
    if (!p.phone) return null;
    const asked = await tx.get(db.collection(REQUESTS).where("personId", "==", id));
    for (const d of asked.docs) {
      tx.update(d.ref, {
        phone: FieldValue.delete(),
        ...(d.data().status === "pending" ? { status: "rejected", decidedAt: stamp(), decidedBy: by } : {}),
      });
    }
    tx.delete(db.collection(PEOPLE_SECRETS).doc(id));
    return {
      change: {
        phone: FieldValue.delete(), email: FieldValue.delete(), authPhonePending: FieldValue.delete(),
        status: "disabled", credVersion: credVersion(p) + 1,
        disabledAt: stamp(), disabledBy: by,
      },
      before: isMarketing(p) ? marketingOf(p) : { companies: p.companies || {} },
    };
  });
  const done = await syncAccount(auth, uid, () => auth.deleteUser(uid));
  if (done) await db.collection(PEOPLE).doc(uid).delete();
  else await lock(auth, uid);
  return done;
}

/** One page, newest first. [cursor] is the last document's id. */
async function pageOf(db, name, query, cursor) {
  const id = s(cursor);
  if (id.length > 128 || id.includes("/")) throw new HttpsError("invalid-argument", "cursor is not valid.");
  const last = id ? await db.collection(name).doc(id).get() : null;
  if (last && !last.exists) throw new HttpsError("aborted", "القايمة اتغيرت. حدّث الصفحة.");
  const q = await (last ? query.startAfter(last) : query).limit(PAGE).get();
  return { docs: q.docs, next: q.docs.length === PAGE ? q.docs[PAGE - 1].id : null };
}

async function people(db, data) {
  const marketing = data.role === MARKETING;
  if (!marketing && !isRole(data.role)) throw new HttpsError("invalid-argument", "role is required.");
  const status = ["approved", "disabled"].includes(data.status) ? data.status : null;
  let query = db.collection(PEOPLE);
  if (marketing) {
    // By kind, as those approved before TAG-321 have no roles. The kind is
    // there from the sign-up, so the waiting ones are left out by status.
    query = query.where("kind", "==", MARKETING).where("status", "in", status ? [status] : ["approved", "disabled"]);
  } else {
    query = query.where("roles", "array-contains", data.role);
    if (status) query = query.where("status", "==", status);
  }
  const { docs, next } = await pageOf(db, PEOPLE, query.orderBy("createdAt", "desc"), data.cursor);
  const viewOf = marketing && docs.length ? await branchNames(db) : null;
  return {
    ok: true,
    next,
    people: docs.map((d) => {
      const p = d.data() || {};
      const companies = {};
      for (const slug of Object.keys(p.companies || {})) {
        const g = companyGrant(p, slug);
        if (g) companies[slug] = g;
      }
      return {
        id: d.id, name: s(p.name), phone: s(p.phone), status: p.status, companies,
        ...(viewOf ? { branches: (p.branchIds || []).map(viewOf), manager: isManager(p) } : {}),
        createdAt: ms(p.createdAt), lastLoginAt: ms(p.lastLoginAt),
      };
    }),
  };
}

/** Who the admins behind [uids] are, for the log. An unknown one stays "". */
async function adminNames(auth, uids) {
  const names = new Map();
  try {
    const found = uids.length ? await auth.getUsers(uids.slice(0, 100).map((uid) => ({ uid }))) : { users: [] };
    for (const u of found.users) names.set(u.uid, s(u.displayName) || s(u.email).split("@")[0]);
  } catch (e) {
    logger.warn("portal approvals: admin names not read", { event: "portal_log_names", code: e && e.code });
  }
  return names;
}

async function log(db, data, { auth }) {
  let query = db.collection(PEOPLE_LOG);
  if (data.personId) query = query.where("personId", "==", personIdOf(data));
  const { docs, next } = await pageOf(db, PEOPLE_LOG, query.orderBy("at", "desc"), data.cursor);
  const rows = docs.map((d) => ({ id: d.id, ...d.data() }));
  const hasBranches = rows.some((r) => [r.before, r.after].some((x) => x && x.branchIds));
  const [names, viewOf] = await Promise.all([
    adminNames(auth, [...new Set(rows.map((r) => r.by))]), hasBranches ? branchNames(db) : null,
  ]);
  const named = (x) => (x && x.branchIds ? { ...x, branches: x.branchIds.map(viewOf) } : x || null);
  return {
    ok: true,
    next,
    log: rows.map((r) => ({
      id: r.id, action: r.action, personId: r.personId, name: s(r.name), by: r.by, byName: names.get(r.by) || "",
      before: named(r.before), after: named(r.after), at: ms(r.at),
    })),
  };
}

const ACTIONS = { list, approve, reject, people, update, updateBranches, disable, enable, resetPassword, remove, log };
const READS = ["list", "people", "log"];

async function portalApprovalsHandler(db, request, { auth }) {
  const by = assertSuperAdmin(request);
  await limitCalls(db, "portalPeopleAdmin", request);
  const data = request.data || {};
  const action = Object.prototype.hasOwnProperty.call(ACTIONS, data.action) ? ACTIONS[data.action] : null;
  if (!action) throw new HttpsError("invalid-argument", "Unknown action.");
  const out = await action(db, data, { by, auth });
  if (!READS.includes(data.action)) logger.info("portal approvals", { event: "portal_approvals", action: data.action, by });
  return out;
}

module.exports = { portalApprovalsHandler, endSessions, removePerson };
