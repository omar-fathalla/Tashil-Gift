#!/usr/bin/env node
/**
 * TAG-101: copy ONE campaign's SETUP from a source project (read only) to
 * tashil-gift-dev, so a company can test the same rules on a dev link.
 *
 *   node tool/dev/copy_campaign_setup_to_dev.js <sourceProject> <eventId> [--apply]
 *
 * Copied: the campaign doc (+ events/{id}/content), the company doc WITHOUT
 * any credential field, the company's catalog (company_products), the gifts
 * the campaign uses (company_gifts), and its branches and chains.
 * Never copied: receipts, customers, ledgers, settlements, portal passwords.
 * The source is only read (no write call is ever made on it). The target is
 * always tashil-gift-dev; existing dev docs with the same id are left as they
 * are, except the campaign copy itself (id `<eventId>_dev`).
 * Needs ADC that can read the source and write tashil-gift-dev.
 */
"use strict";
const path = require("node:path");
const { createRequire } = require("node:module");
const fnRequire = createRequire(path.join(__dirname, "..", "..", "functions", "package.json"));

const TARGET = "tashil-gift-dev";
const SECRET_KEYS = /password|username|credential|token|secret|apikey|whatsappGatewayConfig/i;
const DAY = 24 * 3600 * 1000;

const strip = (obj) => Object.fromEntries(Object.entries(obj || {}).filter(([k]) => !SECRET_KEYS.test(k)));

async function main() {
  const [source, eventId] = process.argv.slice(2);
  const apply = process.argv.includes("--apply");
  if (!source || !eventId) {
    console.error("Usage: copy_campaign_setup_to_dev.js <sourceProject> <eventId> [--apply]");
    process.exit(2);
  }
  if (source === TARGET) throw new Error("source and target are the same project");
  const { initializeApp } = fnRequire("firebase-admin/app");
  const { getFirestore, Timestamp, FieldPath } = fnRequire("firebase-admin/firestore");
  const src = getFirestore(initializeApp({ projectId: source }, "copy-src"));
  const dst = getFirestore(initializeApp({ projectId: TARGET }, "copy-dst"));

  const evSnap = await src.collection("events").doc(eventId).get();
  if (!evSnap.exists) throw new Error(`events/${eventId} not found on ${source}`);
  const ev = strip(evSnap.data());
  const slug = String(ev.companySlug || "");
  const content = await src.collection("events").doc(eventId).collection("content").get();
  const company = slug ? await src.collection("companies").doc(slug).get() : null;
  const products = slug ? await src.collection("company_products").where("companySlug", "==", slug).get() : { docs: [] };
  const giftIds = new Set();
  for (const p of ev.allocatedPrizes || []) if (p && p.giftId) giftIds.add(String(p.giftId));
  for (const r of ev.promotionalRules || []) {
    for (const g of (r && r.linkedGifts) || []) if (g && g.giftId) giftIds.add(String(g.giftId));
    if (r && r.linkedGiftId) giftIds.add(String(r.linkedGiftId));
  }
  const getMany = async (col, ids) => {
    const out = [];
    const list = [...ids].filter(Boolean);
    for (let i = 0; i < list.length; i += 30) {
      const s = await src.collection(col).where(FieldPath.documentId(), "in", list.slice(i, i + 30)).get();
      out.push(...s.docs);
    }
    return out;
  };
  const gifts = await getMany("company_gifts", giftIds);
  const branches = await getMany("branches", new Set(ev.branchIds || []));
  const chainIds = new Set([ev.retailChainId, ...branches.map((b) => b.data().retailChainId)].filter(Boolean));
  const chains = await getMany("retail_chains", chainIds);

  const newId = `${eventId}_dev`;
  const now = Date.now();
  const campaign = Object.assign({}, ev, {
    eventName: `[تجربة dev] ${ev.eventName || ""}`.trim(),
    isActive: true, isPromoterActive: true, isAgencyActive: true, isManagerActive: true, pausedManually: false,
    startDate: Timestamp.fromMillis(now - DAY), endDate: Timestamp.fromMillis(now + 14 * DAY),
    allocatedPrizes: (ev.allocatedPrizes || []).map((p) => Object.assign({}, p, { remainingQuantity: p.allocatedQuantity ?? p.remainingQuantity })),
    copiedFrom: { project: source, eventId, at: new Date(now).toISOString() },
  });
  console.log(JSON.stringify({
    source, target: TARGET, eventId, newId, slug,
    contentDocs: content.size, companyDoc: !!(company && company.exists), products: products.docs.length,
    gifts: gifts.length, branches: branches.length, chains: chains.length,
    rulesBytes: Buffer.byteLength(JSON.stringify(ev.promotionalRules || []), "utf8"),
  }, null, 1));
  if (!apply) { console.log("Dry run only. Add --apply to write to tashil-gift-dev."); return; }

  const writer = dst.bulkWriter();
  const createIfMissing = async (ref, data) => {
    if (!(await ref.get()).exists) writer.set(ref, data);
  };
  if (company && company.exists) await createIfMissing(dst.collection("companies").doc(slug), strip(company.data()));
  for (const d of products.docs) await createIfMissing(dst.collection("company_products").doc(d.id), d.data());
  for (const d of gifts) await createIfMissing(dst.collection("company_gifts").doc(d.id), d.data());
  for (const d of branches) await createIfMissing(dst.collection("branches").doc(d.id), d.data());
  for (const d of chains) await createIfMissing(dst.collection("retail_chains").doc(d.id), d.data());
  for (const d of content.docs) writer.set(dst.collection("events").doc(newId).collection("content").doc(d.id), d.data());
  await writer.close();
  await dst.collection("events").doc(newId).set(campaign);
  console.log(`Wrote events/${newId} on ${TARGET}.`);
}
main().catch((e) => { console.error(e.message || e); process.exit(1); });
