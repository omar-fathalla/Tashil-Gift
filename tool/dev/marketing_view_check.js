#!/usr/bin/env node
/**
 * TAG-323: made-up data on tashil-gift-dev (or a demo-* emulator) to time
 * marketingView with about production's size: 37 branches, [--campaigns] running
 * campaigns with a stock row per branch and gift, and the receipts of one branch.
 *
 *   node tool/dev/marketing_view_check.js <project> --seed [--campaigns 10]
 *   node tool/dev/marketing_view_check.js <project> --grant <marketingUid> <opsUid>
 *   node tool/dev/marketing_view_check.js <project> --remove   # everything above, both users too
 *
 * --grant gives the two test users (made in the browser by
 * marketing_view_check_page.js) their claims and the marketing account.
 * Every id starts with "tag323t-". Any other project is refused.
 */
"use strict";
const path = require("node:path");
const admin = require(path.join(__dirname, "..", "..", "functions", "admin_sdk.js"));

const P = "tag323t-";
const BRANCHES = 37;
const GIFTS = 8;
const DAY = 24 * 3600 * 1000;
const ID = { chain: `${P}chain`, slug: `${P}co`, state: `${P}users` };
const branchId = (i) => `${P}b${String(i).padStart(2, "0")}`;
const branchName = (i) => `فرع قياس ${i}`;
const pad = (n) => String(n).padStart(2, "0");

/** Runs [make] for 0..n-1 through one bulk writer. */
async function many(db, n, make) {
  const w = db.bulkWriter();
  for (let i = 0; i < n; i++) { const [ref, data] = make(i); w.set(ref, data); }
  await w.close();
}

async function seed(db, campaigns) {
  await db.doc(`retail_chains/${ID.chain}`).set({ name: "سلسلة قياس", nameEn: "Timing Chain" });
  await many(db, BRANCHES, (i) => [db.doc(`branches/${branchId(i)}`), {
    retailChainId: ID.chain, branchName: branchName(i), branchCode: `T${pad(i)}`, createdAt: new Date(),
  }]);
  const all = Array.from({ length: BRANCHES }, (_, i) => i);
  const gifts = Array.from({ length: GIFTS }, (_, g) => ({
    giftId: `${P}g${g}`, name: g < 4 ? `فاوتشر قياس ${(g + 1) * 25}` : `هدية قياس ${g}`,
    giftType: g < 4 ? "voucher" : "physical", unitValue: g < 4 ? (g + 1) * 25 : 0, allocatedQuantity: 500, remainingQuantity: 400,
  }));
  await many(db, campaigns, (c) => [db.doc(`events/${P}e${c}`), {
    isActive: true, isPromoterActive: true, isAgencyActive: true, isManagerActive: true,
    eventName: `حملة قياس ${c}`, targetCompany: "شركة قياس", companySlug: ID.slug,
    startDate: new Date(Date.now() - 5 * DAY), endDate: new Date(Date.now() + 2 * DAY), minimumSpend: 100, gameType: "wheel",
    isAllBranches: false, retailChainId: ID.chain, branchIds: all.map(branchId), branchNames: all.map(branchName),
    allocatedPrizes: all.flatMap((i) => gifts.map((g) => ({ ...g, branchId: branchId(i), branchName: branchName(i) }))),
  }]);
  // Campaign 0 has a long history in the branch, the others two pages.
  const plan = Array.from({ length: campaigns }, (_, c) => Array.from({ length: c ? 60 : 400 }, (_, n) => [c, n])).flat();
  await many(db, plan.length, (i) => {
    const [c, n] = plan[i];
    const at = new Date(Date.now() - (n * 10 + c) * 60000);
    return [db.doc(`receipts_transactions/${P}r${c}-${n}`), {
      campaignId: `${P}e${c}`, companySlug: ID.slug, targetCompany: "شركة قياس", receipt_number: `${n}/1/T00/010127`,
      status: n % 5 ? "accepted" : "rejected", is_valid: n % 5 > 0, submittedByUid: `${P}rep`, timestamp: at, claimedAt: at,
      branch_id: branchId(0), branch_detected: branchName(0), customerPhone: "01000000000", customerName: "عميل قياس",
      total_value: 700, target_company_total: 600, chances_earned: 1, remaining_chances: 0,
      extracted_products: Array.from({ length: 25 }, (_, k) => ({ name: `صنف قياس ${k}`, barcode: `62200000000${pad(k)}`, quantity: 1, price: 28, isTargetCompany: true })),
      ...(n % 5 ? { game_played: true, claimed_gifts: [{ giftId: gifts[n % GIFTS].giftId, giftName: gifts[n % GIFTS].name, quantity: 1, isVoucher: n % GIFTS < 4, unitValue: gifts[n % GIFTS].unitValue }] } : {}),
    }];
  });
  return { branches: BRANCHES, campaigns, stockRowsPerCampaign: BRANCHES * GIFTS, receipts: plan.length, branchId: branchId(0) };
}

/** The user must be the browser's own test user, never an existing account. */
async function testUser(auth, uid) {
  const u = await auth.getUser(uid);
  if (!u.email || !u.email.startsWith(P) || !u.email.endsWith("@example.com")) throw new Error(`${uid} is not a test user of this script`);
  return u;
}

async function grant(db, auth, [marketing, ops]) {
  await testUser(auth, marketing);
  await testUser(auth, ops);
  await db.doc(`portal_people/${marketing}`).set({
    kind: "marketing", name: "تسويق قياس", phone: "", status: "approved", credVersion: 1, companies: {}, branchIds: [branchId(0)],
  });
  await auth.setCustomUserClaims(marketing, { role: "marketing", personId: marketing, credVersion: 1 });
  await auth.setCustomUserClaims(ops, { role: "partner", companySlug: ID.slug, partnerAccess: "ops", portalRole: "agency_ops", credVersion: 1 });
  return { marketing, ops };
}

/** Deletes by our own ids and company only, then says what is left. */
async function remove(db, auth) {
  const F = admin.firestore.FieldPath.documentId();
  const byId = (col) => db.collection(col).where(F, ">=", P).where(F, "<", `${P}~`);
  const byCompany = (col) => db.collection(col).where("companySlug", "==", ID.slug);
  // Receipts before campaigns; the triggers of both write summaries, so those go last.
  for (const q of [byId("receipts_transactions"), byId("events")]) {
    for (const d of (await q.select().get()).docs) await db.recursiveDelete(d.ref);
  }
  const users = [];
  let page;
  do {
    page = await auth.listUsers(1000, page && page.pageToken);
    users.push(...page.users.filter((u) => u.email && u.email.startsWith(P) && u.email.endsWith("@example.com")));
  } while (page.pageToken);
  for (const u of users) { await db.doc(`portal_people/${u.uid}`).delete(); await auth.deleteUser(u.uid); }
  if (!process.env.FIRESTORE_EMULATOR_HOST) await new Promise((r) => setTimeout(r, 45000));
  const rest = () => [
    byId("branches"), byId("retail_chains"), byId("events"), byId("receipts_transactions"), byId("public_company_slugs"), byId("company_products_meta"),
    byId("branch_stock_alerts"), byId("daily_summary_receipts"), byId("daily_campaign_branch_sales"), byCompany("daily_campaign_branch_sales"),
    db.collection("daily_campaign_branch_sales").where(F, ">=", `state_${P}`).where(F, "<", `state_${P}~`),
    byCompany("gift_stock_movements"), byCompany("campaign_stock_settlements"),
  ];
  for (const q of rest()) for (const d of (await q.select().get()).docs) await db.recursiveDelete(d.ref);
  let left = 0;
  for (const q of rest()) left += (await q.select().get()).size;
  return { removedUsers: users.length, left };
}

async function main() {
  const [project, mode, ...more] = process.argv.slice(2);
  const demo = /^demo-[a-z0-9-]+$/.test(project || "");
  if (project !== "tashil-gift-dev" && !(demo && process.env.FIRESTORE_EMULATOR_HOST)) throw new Error("only tashil-gift-dev, or demo-* on the emulator");
  admin.initializeApp({ projectId: project });
  const db = admin.firestore();
  const auth = admin.auth();
  let out;
  if (mode === "--seed") out = await seed(db, more[0] === "--campaigns" ? Math.min(30, Math.max(1, Number(more[1]) || 10)) : 10);
  else if (mode === "--grant" && more.length === 2) out = await grant(db, auth, more);
  else if (mode === "--remove") out = await remove(db, auth);
  else throw new Error("use --seed, --grant <marketingUid> <opsUid> or --remove");
  console.log(JSON.stringify({ project, mode, ...out }));
  if (out.left) process.exitCode = 1;
}

main().catch((e) => { console.error(e.message || e); process.exit(1); });
