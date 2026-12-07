#!/usr/bin/env node
/**
 * TAG-70 steps 7 and 8: move portal passwords to portal_secrets (hashes).
 * DRY-RUN by default: it only reads and prints counts. It never prints a
 * username or a password, in any mode.
 *
 *   # step 7, report only
 *   node scripts/migrate_portal_secrets.js --project <id>
 *   # step 7, write the hashes (same credentialVersion: sessions and the
 *   # passwords already shared keep working)
 *   node scripts/migrate_portal_secrets.js --project <id> --apply [--approved-by "<name>"]
 *   # step 8, report / delete the plaintext fields
 *   node scripts/migrate_portal_secrets.js --project <id> --purge [--apply ...]
 *
 * Only tashil-gift-dev, tashil-gift and demo-* projects are accepted. A write
 * to tashil-gift needs --approved-by and Mohamed's own approval for that step.
 *
 * Hash mode: for every company role (brand, agency) and every campaign with
 * hasCustomAgencyCredentials == true that has no portal_secrets doc yet, the
 * password that works today (the field, else the computable default) is
 * hashed. --apply stops before writing anything if two entities would share
 * a lookup key (same company + role + username). Running it twice writes
 * nothing the second time.
 *
 * Purge mode: deletes brandManagerPassword / agencyOpsPassword /
 * customAgencyPassword only where the portal_secrets hash matches the field
 * (and customAgencyUsername from a campaign whose secret holds it), plus
 * customAgencyPassword from every campaign whose flag is not true (never used
 * to sign in, still readable by brand managers). There is no backup of the
 * plaintext on purpose: the hash is the backup.
 */
const ps = require("../portal_secrets");
const { legacyCompany, legacyCampaign, defaults } = require("../partner_portal");

const ALLOWED_PROJECTS = ["tashil-gift-dev", "tashil-gift"];
const str = (v) => (v == null ? "" : String(v).trim());
const ver = (v) => {
  const n = Number(v);
  return Number.isFinite(n) && n > 0 ? Math.floor(n) : 0;
};

function checkProject(project) {
  const p = str(project);
  if (!p) throw new Error("--project is required");
  if (p.startsWith("demo-") || ALLOWED_PROJECTS.includes(p)) return p;
  throw new Error(`project "${p}" is not allowed (only ${ALLOWED_PROJECTS.join(", ")} or demo-*)`);
}

const COMPANY_ROLES = [
  { role: ps.ROLE_BRAND, user: "brandManagerUsername", pass: "brandManagerPassword", version: "brandCredentialVersion", defUser: defaults.brandUser },
  { role: ps.ROLE_AGENCY, user: "agencyOpsUsername", pass: "agencyOpsPassword", version: "agencyCredentialVersion", defUser: defaults.agencyUser },
];

/**
 * Step 7 planner (pure; exported for tests). Inputs are plain objects:
 * companies/events: [{id, data}], secrets: {secretId: data}, lookups: {key: data}.
 * Returned writes hold the plaintext only in memory for hashing.
 */
function planHash({ companies, events, secrets, lookups }) {
  const writes = [];
  const report = { companies: companies.length, campaignsFlagged: 0, alreadyHashed: 0, toHash: 0, onDefault: 0, onDefaultCampaigns: 0, duplicateKeys: 0, skippedNoSlug: 0 };
  const owners = new Map(); // lookupKey -> Set(secretId)
  const own = (key, id) => {
    if (!owners.has(key)) owners.set(key, new Set());
    owners.get(key).add(id);
  };
  for (const [id, s] of Object.entries(secrets)) if (s && s.lookupKey) own(s.lookupKey, id);
  for (const [key, l] of Object.entries(lookups)) if (l && l.secretId) own(key, l.secretId);

  for (const { id, data } of companies) {
    const slug = str(id).toLowerCase();
    const c = data || {};
    for (const f of COMPANY_ROLES) {
      const secretId = ps.companySecretId(slug, f.role);
      if (secrets[secretId]) {
        report.alreadyHashed++;
        continue;
      }
      const cred = legacyCompany(c, slug, f.role);
      const isDefault = !str(c[f.pass]);
      if (isDefault) report.onDefault++;
      const key = ps.lookupKey(slug, f.role, cred.user);
      own(key, secretId);
      writes.push({ kind: "company", secretId, slug, role: f.role, eventId: null, username: cred.user, password: cred.pass, credentialVersion: ver(c[f.version]), lookupKey: key, onDefault: isDefault });
    }
  }
  for (const { id, data } of events) {
    const ev = data || {};
    if (ev.hasCustomAgencyCredentials !== true) continue;
    report.campaignsFlagged++;
    const slug = str(ev.companySlug).toLowerCase();
    if (!slug) {
      report.skippedNoSlug++;
      continue;
    }
    const secretId = ps.campaignSecretId(id);
    if (secrets[secretId]) {
      report.alreadyHashed++;
      continue;
    }
    const cred = legacyCampaign(slug, id, ev);
    const isDefault = !str(ev.customAgencyPassword);
    if (isDefault) report.onDefaultCampaigns++;
    const key = ps.lookupKey(slug, ps.ROLE_AGENCY, cred.user);
    own(key, secretId);
    writes.push({ kind: "campaign", secretId, slug, role: ps.ROLE_AGENCY, eventId: id, username: cred.user, password: cred.pass, credentialVersion: ver(ev.customAgencyCredentialVersion), lookupKey: key, onDefault: isDefault });
  }
  const dupKeys = new Set([...owners].filter(([, ids]) => ids.size > 1).map(([k]) => k));
  report.duplicateKeys = dupKeys.size;
  report.toHash = writes.length;
  return { writes, report, dupKeys };
}

/** The portal_secrets doc for one planned write (hash computed here). */
async function secretDoc(w, now) {
  const { sessionUid } = require("../portal_credentials_admin");
  const hashed = await ps.hashPassword(w.password);
  const doc = {
    kind: w.kind,
    slug: w.slug,
    role: w.role,
    username: w.username,
    ...hashed,
    credentialVersion: w.credentialVersion,
    lookupKey: w.lookupKey,
    sessionUid: sessionUid(w.slug, w.role, w.username, w.eventId),
    updatedAt: now,
    updatedBy: "migrate_portal_secrets",
    migrated: true,
  };
  if (w.eventId) doc.eventId = w.eventId;
  return doc;
}

/**
 * Step 8 planner (async: it checks each field against its hash; exported for
 * tests). Returns per-doc field deletions and counts, never values.
 */
async function planPurge({ companies, events, secrets }) {
  const deletes = []; // {col, id, fields[]}
  const report = { companyFieldsPurged: 0, companyFieldsKept: 0, campaignPurged: 0, campaignKept: 0, unflaggedPurged: 0 };
  for (const { id, data } of companies) {
    const slug = str(id).toLowerCase();
    const c = data || {};
    const fields = [];
    for (const f of COMPANY_ROLES) {
      const plain = str(c[f.pass]);
      if (!plain) continue;
      const s = secrets[ps.companySecretId(slug, f.role)];
      if (s && (await ps.verifyPassword(s, plain))) {
        fields.push(f.pass);
        report.companyFieldsPurged++;
      } else {
        report.companyFieldsKept++;
      }
    }
    if (fields.length) deletes.push({ col: "companies", id, fields });
  }
  for (const { id, data } of events) {
    const ev = data || {};
    const plain = str(ev.customAgencyPassword);
    if (ev.hasCustomAgencyCredentials !== true) {
      if (Object.prototype.hasOwnProperty.call(ev, "customAgencyPassword") && plain) {
        deletes.push({ col: "events", id, fields: ["customAgencyPassword"] });
        report.unflaggedPurged++;
      }
      continue;
    }
    const s = secrets[ps.campaignSecretId(id)];
    if (!s) {
      if (plain) report.campaignKept++;
      continue;
    }
    const fields = [];
    if (plain) {
      if (await ps.verifyPassword(s, plain)) {
        fields.push("customAgencyPassword");
        report.campaignPurged++;
      } else {
        report.campaignKept++;
      }
    }
    const user = str(ev.customAgencyUsername);
    if (user && user.toLowerCase() === str(s.username).toLowerCase() && (!plain || fields.length)) fields.push("customAgencyUsername");
    if (fields.length) deletes.push({ col: "events", id, fields });
  }
  return { deletes, report };
}

async function readAll(db) {
  const [cs, es, ss, ls] = await Promise.all([
    db.collection("companies").get(),
    db.collection("events").get(),
    db.collection(ps.SECRETS).get(),
    db.collection(ps.LOOKUP).get(),
  ]);
  const map = (snap) => Object.fromEntries(snap.docs.map((d) => [d.id, d.data() || {}]));
  return {
    companies: cs.docs.map((d) => ({ id: d.id, data: d.data() || {} })),
    events: es.docs.map((d) => ({ id: d.id, data: d.data() || {} })),
    secrets: map(ss),
    lookups: map(ls),
  };
}

/** Writes one secret + lookup; skips if either appeared meanwhile. */
async function applyHash(db, w, now) {
  const doc = await secretDoc(w, now);
  const secretRef = db.collection(ps.SECRETS).doc(w.secretId);
  const lookupRef = db.collection(ps.LOOKUP).doc(w.lookupKey);
  return db.runTransaction(async (tx) => {
    const [s, l] = await Promise.all([tx.get(secretRef), tx.get(lookupRef)]);
    if (s.exists) return "skip";
    if (l.exists && (l.data() || {}).secretId !== w.secretId) return "conflict";
    tx.set(secretRef, doc);
    tx.set(lookupRef, { secretId: w.secretId, slug: w.slug, role: w.role });
    return "written";
  });
}

async function main() {
  const argv = process.argv.slice(2);
  const arg = (n) => {
    const i = argv.indexOf(`--${n}`);
    return i >= 0 && argv[i + 1] && !argv[i + 1].startsWith("--") ? argv[i + 1] : "";
  };
  const project = checkProject(arg("project"));
  const apply = argv.includes("--apply");
  const purge = argv.includes("--purge");
  if (apply && project === "tashil-gift" && !arg("approved-by")) {
    throw new Error("writing to tashil-gift needs --approved-by \"<name>\" (Mohamed's own approval for this step)");
  }
  const admin = require("../admin_sdk");
  admin.initializeApp({ projectId: project });
  const db = admin.firestore();
  const data = await readAll(db);

  if (!purge) {
    const { writes, report } = planHash(data);
    console.log(JSON.stringify({ mode: "hash", project, apply, report }, null, 2));
    if (!apply) return;
    if (report.duplicateKeys > 0) throw new Error(`stopped: ${report.duplicateKeys} duplicate lookup key(s); fix usernames first (nothing written)`);
    const now = admin.firestore.FieldValue.serverTimestamp();
    const out = { written: 0, skip: 0, conflict: 0 };
    for (const w of writes) out[await applyHash(db, w, now)]++;
    console.log(JSON.stringify({ result: out }, null, 2));
    if (out.conflict) process.exitCode = 1;
    return;
  }

  const { deletes, report } = await planPurge(data);
  console.log(JSON.stringify({ mode: "purge", project, apply, report, docs: deletes.length }, null, 2));
  if (!apply) return;
  const del = admin.firestore.FieldValue.delete();
  let done = 0;
  for (const d of deletes) {
    await db.collection(d.col).doc(d.id).update(Object.fromEntries(d.fields.map((f) => [f, del])));
    done++;
  }
  console.log(JSON.stringify({ result: { docsUpdated: done } }, null, 2));
}

if (require.main === module) {
  main().catch((err) => {
    console.error(err.message || String(err));
    process.exit(1);
  });
}

module.exports = { planHash, planPurge, secretDoc, checkProject, applyHash, readAll };
