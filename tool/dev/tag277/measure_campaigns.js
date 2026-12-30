#!/usr/bin/env node
/**
 * TAG-277 step 0: FAKE campaigns to measure what the all-branch balances cost
 * the rep app. Run from the repo root on dev (needs functions/node_modules):
 *   node <this file> --project tashil-gift-dev --dry-run
 *   node <this file> --project tashil-gift-dev --confirm tashil-gift-dev
 *   node <this file> --project tashil-gift-dev --confirm tashil-gift-dev --remove
 * Same guard as tool/seed_dev.js: refuses anything but dev or a demo emulator.
 * Touches only documents whose id starts with "tag277-".
 *
 * full  = the campaign as it is today (~115 KB, ~82 KB of balances)
 * small = the same campaign with one branch's balances (what the app would read)
 */
"use strict";
const path = require("node:path");
const { createRequire } = require("node:module");
const root = process.cwd();
const fnRequire = createRequire(path.join(root, "functions", "package.json"));
const { resolveSeedTarget } = require(path.join(root, "tool", "seed_dev_lib.js"));

const DAY = 86400000;
const BRANCHES = 37;
const GIFTS = 9;
const ITEMS = 330;
const FIX = { isDevFixture: true, seededBy: "tag277-measure" };
const n2 = (n) => String(n).padStart(2, "0");
const chain = { id: "tag277-chain", name: "سلسلة قياس (تجربة)", nameEn: "TAG-277 test chain", slug: "tag277-chain", ...FIX };
const branches = Array.from({ length: BRANCHES }, (_, i) => ({
  id: `tag277-chain_9${n2(i + 1)}`, retailChainId: chain.id, retailChainName: chain.name,
  branchName: `فرع قياس السرعة ${n2(i + 1)}`, branchCode: `9${n2(i + 1)}`, city: "مدينة تجربة",
  address: "عنوان وهمي للتجربة", ...FIX,
}));

function campaign(slug, no, full, now) {
  const gifts = Array.from({ length: GIFTS }, (_, g) => ({
    giftId: `tag277-gift-${n2(g + 1)}`, name: `هدية قياس السرعة رقم ${n2(g + 1)} (تجربة)`,
  }));
  const rows = (full ? branches : branches.slice(0, 1)).flatMap((b) => gifts.map((g) => ({
    ...g, giftType: "product", unitValue: 0, branchId: b.id, branchName: b.branchName,
    allocatedQuantity: 100, remainingQuantity: 100,
  })));
  const barcodes = Array.from({ length: ITEMS }, (_, i) => `999${String(277000000 + i)}0`);
  const names = barcodes.map((_, i) => `صنف وهمي لقياس سرعة الفتح ${i + 1} حجم 100 جم`);
  return {
    id: `${slug}-${no}`, eventName: `قياس السرعة ${full ? "كامل" : "فرع واحد"} ${no}`,
    companySlug: slug, targetCompany: `شركة ${slug} (تجربة)`,
    retailChainId: chain.id, retailChainName: chain.name,
    branchIds: branches.map((b) => b.id), branchNames: branches.map((b) => b.branchName),
    isAllBranches: false, isActive: true, isPromoterActive: true, isAgencyActive: false, isManagerActive: false,
    startDate: new Date(now - DAY), endDate: new Date(now + 5 * DAY),
    gameType: "wheel", minimumSpend: 345, requireVoucherSerials: false,
    allowMultipleChances: false, maxChancesPerReceipt: 1,
    enableWhatsAppWinnerNotification: false, enable_whatsapp_winner_notification: false,
    promotionalRules: [{
      id: "tag277-rule", ruleTitle: "اشتري بـ 345 جنيه", conditionType: "by_spend", minSpend: 345,
      matchBrandWords: false, selectedBarcodes: barcodes, selectedProductNames: names,
      linkedGifts: gifts.map((g) => ({ giftId: g.giftId, giftName: g.name, quantity: 1, giftType: "product", unitValue: 0 })),
    }],
    allocatedPrizes: rows, ...FIX,
  };
}

// Three codes of each size: every code gives one true first open on the phone.
const SETS = [
  ...["a", "b", "c"].flatMap((x) => [[`tag277-full-${x}`, 1, true], [`tag277-small-${x}`, 1, false]]),
  ["tag277-full3", 3, true], ["tag277-small3", 3, false],
];

async function main() {
  const target = resolveSeedTarget({ argv: process.argv.slice(2), env: process.env });
  const now = Date.now();
  const events = SETS.flatMap(([slug, count, full]) => Array.from({ length: count }, (_, i) => campaign(slug, i + 1, full, now)));
  const companies = SETS.map(([slug]) => ({ id: slug, slug, name: `شركة ${slug} (تجربة)`, productsCount: 0, ...FIX }));
  const kb = (o) => Math.round(Buffer.byteLength(JSON.stringify(o)) / 1024);
  for (const e of events) console.log(`${e.id}: ${kb(e)} KB as JSON, balances ${kb(e.allocatedPrizes)} KB, ${e.allocatedPrizes.length} rows`);
  const docs = [
    ["retail_chains", chain], ...branches.map((b) => ["branches", b]),
    ...companies.map((c) => ["companies", c]), ...events.map((e) => ["events", e]),
  ];
  const remove = process.argv.includes("--remove");
  console.log(`${remove ? "remove" : "write"} ${docs.length} documents on ${target.projectId}${target.dryRun ? " [dry run]" : ""}`);
  if (target.dryRun) return;
  const { initializeApp } = fnRequire("firebase-admin/app");
  const { getFirestore } = fnRequire("firebase-admin/firestore");
  const db = getFirestore(initializeApp({ projectId: target.projectId }, "tag277"));
  if (remove) {
    // Campaigns first, so the triggers close the company links.
    for (const [col, { id }] of docs.reverse()) {
      if (!id.startsWith("tag277-")) throw new Error(`unexpected id ${id}`);
      const ref = db.collection(col).doc(id);
      if (col === "events") await db.recursiveDelete(ref); else await ref.delete();
    }
    return;
  }
  for (const [col, { id, ...data }] of docs) await db.collection(col).doc(id).set(data);
}
main().catch((e) => { console.error(e.message); process.exit(1); });
