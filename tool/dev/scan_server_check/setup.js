#!/usr/bin/env node
"use strict";
/**
 * Dev only: two made-up companies, one with 8000 items, and a campaign for each
 * to try the server scan (TAG-273, 307, 308, 315). Everything is marked
 * `scanServerCheck: true`; --remove deletes only that and its receipts.
 *
 *   node tool/dev/scan_server_check/setup.js --seed | --remove | --show
 *     --spelling   adds MISREAD for scansmall, as the catalog page does
 *     --reread     raises scan8000's catalog version: the next scan reads it again
 *
 * Rep links: /c/scan8000 and /c/scansmall. Receipt photos: ./receipts.
 */
const { createRequire } = require("module");
const path = require("path");
const { BIG, SMALL, MISREAD, itemsOf } = require("./data");

const PROJECT = "tashil-gift-dev";
const ROOT = path.join(__dirname, "..", "..", "..");
const fnRequire = createRequire(path.join(ROOT, "functions", "package.json"));
const { writeProductSetVersion, compactRule } = require(path.join(ROOT, "functions", "product_set"));
const MARK = { scanServerCheck: true };
const DAY = 24 * 60 * 60 * 1000;
const BRANCHES = [["dev-chain-a_101", "فرع الاختبار الأول"], ["dev-chain-a_102", "فرع الاختبار الثاني"]];

function ruleOf(company) {
  const offer = itemsOf(company.items).slice(0, company.offered);
  return {
    id: `${company.eventId}-rule`, ruleTitle: "اشتري بـ 200 جنيه", triggerProduct: "أصناف العرض", conditionType: "by_spend",
    minSpend: 200, minQuantity: 1, allowMultipliers: false, matchBrandWords: false, rewardType: "game_spin", rewardValue: "لفة",
    selectedBarcodes: offer.map((p) => p.barcode), selectedProductNames: offer.map((p) => p.name), selectedProductIds: [],
    linkedGifts: [{ giftId: `${company.slug}-mug`, giftName: "مج تجربة", quantity: 1, giftType: "product", unitValue: 0 }],
  };
}

const eventOf = (company, rule) => ({
  ...MARK, eventName: `تجربة الفحص: ${company.name}`, targetCompany: company.name, companySlug: company.slug,
  retailChainId: "dev-chain-a", retailChainName: "سلسلة تجربة أ", branchIds: BRANCHES.map((b) => b[0]), branchNames: BRANCHES.map((b) => b[1]),
  isAllBranches: false, isActive: true, isPromoterActive: true, isAgencyActive: true, isManagerActive: true,
  startDate: new Date(Date.now() - 2 * DAY), endDate: new Date(Date.now() + 14 * DAY), gameType: "wheel", minimumSpend: 200,
  allowMultipleChances: false, maxChancesPerReceipt: 1, requireVoucherSerials: false, enableWhatsAppWinnerNotification: false,
  welcomeTitle: "حملة تجربة", welcomeMessage: "بيانات وهمية للتجربة فقط.", termsAndConditions: "بيانات وهمية للتجربة فقط.",
  promotionalRules: [rule],
  allocatedPrizes: BRANCHES.map(([branchId, branchName]) => ({
    giftId: `${company.slug}-mug`, name: "مج تجربة", giftType: "product", unitValue: 0, branchId, branchName, allocatedQuantity: 50, remainingQuantity: 50,
  })),
});

async function seed(db) {
  for (const company of [SMALL, BIG]) {
    const existing = await db.collection("companies").doc(company.slug).get();
    if (existing.exists && existing.data().scanServerCheck !== true) throw new Error(`companies/${company.slug} is not this script's`);
    await existing.ref.set({ ...MARK, slug: company.slug, name: company.name, productsCount: company.items });
    // The trigger on every item bumps one version document, so not all at once.
    const items = itemsOf(company.items);
    for (let at = 0; at < items.length; at += 200) {
      const batch = db.batch();
      for (const p of items.slice(at, at + 200)) {
        batch.set(db.collection("company_products").doc(`${company.slug}_${p.barcode}`),
          { ...MARK, companySlug: company.slug, companyName: company.name, productName: p.name, barcode: p.barcode });
      }
      await batch.commit();
      await new Promise((r) => setTimeout(r, 1000));
    }
    let rule = ruleOf(company);
    if (company === BIG) {
      const { summaries } = await writeProductSetVersion(db, company.eventId, [rule]);
      rule = compactRule(rule, summaries[rule.id]);
    }
    await db.collection("events").doc(company.eventId).set(eventOf(company, rule));
    console.log(`${company.slug}: ${items.length} items, campaign ${company.eventId}`);
  }
}

async function remove(db) {
  const writer = db.bulkWriter();
  for (const { slug, eventId } of [SMALL, BIG]) {
    const company = await db.collection("companies").doc(slug).get();
    if (!company.exists || company.data().scanServerCheck !== true) { console.log(`${slug}: nothing of this script`); continue; }
    const found = await Promise.all([
      db.collection("company_products").where("companySlug", "==", slug).get(),
      db.collection("receipts_transactions").where("campaignId", "==", eventId).get(),
      db.collection("receipt_scans").where("campaignIds", "array-contains", eventId).get(),
      db.collection("company_product_spellings").where("companySlug", "==", slug).get(),
      db.collection("company_catalog_packed").where("catalog", "==", slug).get(),
    ]);
    for (const snap of found) for (const d of snap.docs) writer.delete(d.ref);
    await db.recursiveDelete(db.collection("events").doc(eventId), writer);
    for (const p of [`companies/${slug}`, `company_products_meta/${slug}`, `company_spellings_meta/${slug}`]) writer.delete(db.doc(p));
    console.log(`${slug}: ${found.map((s) => s.size).join(" + ")} documents and the campaign`);
  }
  await writer.close();
}

async function show(db) {
  for (const { slug, eventId } of [SMALL, BIG]) {
    const [meta, event, receipts] = await Promise.all([
      db.doc(`company_products_meta/${slug}`).get(), db.doc(`events/${eventId}`).get(),
      db.collection("receipts_transactions").where("campaignId", "==", eventId).get(),
    ]);
    console.log(JSON.stringify({
      slug, version: (meta.data() || {}).version, campaign: event.exists, spellings: event.get("companySpellings") === true,
      left: (event.get("allocatedPrizes") || []).map((p) => p.remainingQuantity),
      receipts: receipts.docs.map((d) => { const r = d.data(); return { no: r.receipt_number, status: r.status, scan: !!r.server_scan_id, total: r.target_company_total, prize: r.prize_won || null }; }),
    }));
  }
}

async function spelling(db) {
  const { companySpellingsHandler } = require(path.join(ROOT, "functions", "company_spellings_admin"));
  console.log(await companySpellingsHandler(db, {
    auth: { uid: "scan-server-check", token: { role: "super_admin" } },
    data: { action: "add", companySlug: SMALL.slug, barcode: itemsOf(1)[0].barcode, spelling: MISREAD, confirm: true },
  }));
}

async function reread(db) {
  const { FieldValue } = fnRequire("firebase-admin/firestore");
  await db.doc(`company_products_meta/${BIG.slug}`).set({ version: FieldValue.increment(1) }, { merge: true });
}

async function main() {
  const mode = { "--seed": seed, "--remove": remove, "--show": show, "--spelling": spelling, "--reread": reread }[process.argv[2]];
  if (!mode) throw new Error("--seed, --remove, --show, --spelling or --reread");
  const { initializeApp } = fnRequire("firebase-admin/app");
  const { getFirestore } = fnRequire("firebase-admin/firestore");
  const app = initializeApp({ projectId: PROJECT }, "scan-server-check");
  await mode(getFirestore(app));
}

if (require.main === module) main().catch((e) => { console.error(e.message || e); process.exit(1); });
module.exports = { ruleOf, eventOf, seed, remove };
