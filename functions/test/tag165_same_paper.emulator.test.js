/**
 * TAG-165 on the Firestore emulator (demo-* only): the short and the full
 * number of one paper, claimed at the same moment, take stock once.
 */
const test = require("node:test");
const assert = require("node:assert");
const admin = require("../admin_sdk");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { deterministicDocId } = require("../receipt_duplicate_check");

const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && (process.env.GCLOUD_PROJECT || "").startsWith("demo-");

test("race: full and short claimed together", { skip: !RUN }, async () => {
  admin.initializeApp({ projectId: process.env.GCLOUD_PROJECT });
  const db = admin.firestore();
  for (let round = 0; round < 5; round++) {
    const E = `tag165_${Date.now()}_${round}`;
    await db.collection("events").doc(E).set({
      companySlug: `tag165-${round}`, isActive: true, balanceMode: "campaign_only", allowMultipleChances: false,
      maxChancesPerReceipt: 1, branchIds: ["chain_201"],
      allocatedPrizes: [{ giftId: "g", name: "هدية", giftType: "voucher", unitValue: 50, branchId: "chain_201", remainingQuantity: 5 }],
    });
    const numbers = ["7366/2/201/211226", "7366"];
    for (const n of numbers) {
      await db.collection("receipts_transactions").doc(deterministicDocId(E, n)).set({
        campaignId: E, companySlug: `tag165-${round}`, submittedByUid: "rep", status: "accepted", receipt_number: n,
        branch_id: "chain_201", receipt_date: "21/12/2026", chances_earned: 1, game_played: false,
        extracted_products: [{ name: "أ", barcode: "111", price: 200, quantity: 1, isTargetCompany: true }],
      });
    }
    const results = await Promise.allSettled(numbers.map((n) => applyCampaignPrizeClaim(db, {
      eventId: E, receiptId: deterministicDocId(E, n), actor: { anonymous: true, uid: "rep" },
      decrements: [{ prizeIdentifier: "g", branchId: "chain_201", count: 1 }], receiptPatch: { game_played: true },
    })));
    const failed = results.filter((r) => r.status === "rejected");
    assert.strictEqual(failed.length, 1, JSON.stringify(results));
    assert.strictEqual(failed[0].reason.details && failed[0].reason.details.reason, "duplicate_receipt", String(failed[0].reason));
    const e = (await db.collection("events").doc(E).get()).data();
    assert.strictEqual(e.allocatedPrizes[0].remainingQuantity, 4);
  }
});

test("TAG-207: staff claims of two records with one number, together: stock taken once", { skip: !RUN }, async () => {
  const db = admin.firestore();
  const { findAcceptedCopyHandler } = require("../receipt_accepted_copy");
  const staff = { uid: "admin", token: { role: "admin", firebase: { sign_in_provider: "password" } } };
  for (const number of ["113/3/201/211226", "0042000117735"]) {
    const E = `tag207_${Date.now()}`;
    await db.collection("events").doc(E).set({
      companySlug: "tag207", isActive: true, balanceMode: "campaign_only", allowMultipleChances: false,
      maxChancesPerReceipt: 1, branchIds: ["chain_201"],
      allocatedPrizes: [{ giftId: "g", name: "هدية", giftType: "voucher", unitValue: 50, branchId: "chain_201", remainingQuantity: 5 }],
    });
    const ids = [deterministicDocId(E, number), `${E}_attempt`];
    for (const id of ids) {
      await db.collection("receipts_transactions").doc(id).set({
        campaignId: E, companySlug: "tag207", submittedByUid: "rep", status: "accepted", receipt_number: number,
        component_receipt_numbers: [number], branch_id: "chain_201", receipt_date: "21/12/2026", chances_earned: 1, game_played: false,
        extracted_products: [{ name: "أ", barcode: "111", price: 200, quantity: 1, isTargetCompany: true }],
      });
    }
    const results = await Promise.allSettled(ids.map((id) => applyCampaignPrizeClaim(db, {
      eventId: E, receiptId: id, actor: { staff: true, uid: "admin" },
      decrements: [{ prizeIdentifier: "g", branchId: "chain_201", count: 1 }], receiptPatch: { game_played: true },
    })));
    const paid = results.findIndex((r) => r.status === "fulfilled");
    assert.strictEqual(results.filter((r) => r.status === "rejected").length, 1, JSON.stringify(results));
    assert.strictEqual(results[1 - paid].reason.details && results[1 - paid].reason.details.reason, "duplicate_receipt");
    assert.strictEqual((await db.collection("events").doc(E).get()).data().allocatedPrizes[0].remainingQuantity, 4);
    const { copy } = await findAcceptedCopyHandler(db, { auth: staff, data: { receiptId: ids[1 - paid] } });
    assert.deepStrictEqual([copy.receiptId, copy.claimed, copy.chancesLeft], [ids[paid], true, 0]);
  }
});

test("TAG-234: one number printed twice in a day: each paper is paid once, claimed together", { skip: !RUN }, async () => {
  const db = admin.firestore();
  const { checkReceiptDuplicateHandler } = require("../receipt_duplicate_check");
  const line = (barcode, price) => ({ name: barcode, barcode, price, quantity: 1, isTargetCompany: true });
  const papers = {
    "01:11": { target_company_total: 369, extracted_products: [line("111", 200), line("222", 169)] },
    "21:58": { target_company_total: 348.5, extracted_products: [line("333", 248.5), line("444", 100)] },
  };
  const number = "337/7/201/211226";
  for (let round = 0; round < 5; round++) {
    const E = `tag234_${Date.now()}_${round}`;
    await db.collection("events").doc(E).set({
      companySlug: E, isActive: true, balanceMode: "campaign_only", allowMultipleChances: false,
      maxChancesPerReceipt: 1, branchIds: ["chain_201"],
      allocatedPrizes: [{ giftId: "g", name: "هدية", giftType: "voucher", unitValue: 50, branchId: "chain_201", remainingQuantity: 5 }],
    });
    const base = deterministicDocId(E, number);
    const save = (id, time) => db.collection("receipts_transactions").doc(id).set({
      campaignId: E, companySlug: E, submittedByUid: "rep", status: "accepted", receipt_number: number, receipt_time: time,
      branch_id: "chain_201", receipt_date: "21/12/2026", chances_earned: 1, game_played: false, ...papers["01:11" === time ? time : "21:58"],
    });
    await save(base, "01:11");
    const check = (time) => checkReceiptDuplicateHandler(db, {
      app: {}, auth: { uid: `rep2_${E}`, token: { firebase: { sign_in_provider: "anonymous" } } }, rawRequest: { headers: {} },
      data: {
        receiptNumber: number, companySlug: E, campaignId: E, branchId: "chain_201", receiptDate: "21/12/2026", receiptTime: time,
        companyTotal: papers["21:58"].target_company_total, lines: papers["21:58"].extracted_products,
      },
    });
    const answer = await check("21:58");
    assert.deepStrictEqual([answer.duplicate, answer.receiptDocId], [false, `${base}_t2158`]);
    await save(`${base}_t2158`, "21:58");
    // The same evening paper, its minute read differently by another device.
    assert.strictEqual((await check("21:59")).duplicate, true);
    await save(`${base}_t2159`, "21:59");
    const ids = [base, `${base}_t2158`, `${base}_t2159`];
    const results = await Promise.allSettled(ids.map((receiptId) => applyCampaignPrizeClaim(db, {
      eventId: E, receiptId, actor: { anonymous: true, uid: "rep" },
      decrements: [{ prizeIdentifier: "g", branchId: "chain_201", count: 1 }], receiptPatch: { game_played: true },
    })));
    assert.strictEqual(results[0].status, "fulfilled", String(results[0].reason));
    const refused = results.slice(1).filter((r) => r.status === "rejected");
    assert.strictEqual(refused.length, 1, JSON.stringify(results));
    assert.strictEqual(refused[0].reason.details && refused[0].reason.details.reason, "duplicate_receipt", String(refused[0].reason));
    assert.strictEqual((await db.collection("events").doc(E).get()).data().allocatedPrizes[0].remainingQuantity, 3);
  }
});
