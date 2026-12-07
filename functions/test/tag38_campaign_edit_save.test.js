/**
 * TAG-38: server campaign edit save. Stock merge parity with the app
 * (test/fixtures/campaign_edit_merge_cases.json is checked by
 * test/tag38_campaign_edit_save_test.dart too), field allowlist, stockRev.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { FieldValue, Timestamp } = require("firebase-admin/firestore");
const {
  saveCampaignEditHandler,
  mergeAllocationsForEdit,
  cleanFields,
  EditRejected,
  EDITOR_FIELDS,
  STOCK_MOVED,
} = require("../campaign_edit_save");

const CASES = JSON.parse(fs.readFileSync(path.join(__dirname, "../../test/fixtures/campaign_edit_merge_cases.json"), "utf8"));

for (const c of CASES) {
  test(`parity with the app: ${c.name}`, () => {
    const run = () => mergeAllocationsForEdit({ opened: c.opened, draft: c.draft, currentRaw: c.current });
    if (c.rejected) {
      assert.throws(run, (e) => e instanceof EditRejected && e.message === c.rejected);
    } else {
      assert.deepEqual(run(), c.expected);
    }
  });
}

test("the field allowlist is the app's editor-owned list (minus allocatedPrizes)", () => {
  const dart = fs.readFileSync(path.join(__dirname, "../../lib/features/admin/domain/event_model.dart"), "utf8");
  const block = dart.split("campaignEditorOwnedFields = {")[1].split("};")[0];
  const keys = [...block.matchAll(/'([A-Za-z]+)'/g)].map((m) => m[1]).filter((k) => k !== "allocatedPrizes");
  assert.deepEqual([...EDITOR_FIELDS].sort(), keys.sort());
});

test("cleanFields refuses fields the editor does not own and converts dates", () => {
  for (const key of ["isActive", "stockRev", "spendLadderMode", "isPromoterActive", "allocatedPrizes", "createdAt"]) {
    assert.throws(() => cleanFields({ [key]: true }), /لا يتعدل/);
  }
  const out = cleanFields({ startDate: 1700000000000, endDate: null, eventName: "x", requiredProducts: [1, "b"] });
  assert.ok(out.startDate instanceof Timestamp);
  assert.equal(out.startDate.toMillis(), 1700000000000);
  assert.equal(out.endDate, null);
  assert.deepEqual(out.requiredProducts, ["1", "b"]);
});

// ------------------------------------------------------------ handler with an in-memory db

function fakeDb(docs) {
  const writes = [];
  const ref = (p) => ({
    path: p,
    collection: (c) => ({ doc: (id) => ref(`${p}/${c}/${id}`) }),
  });
  return {
    writes,
    collection: (c) => ({ doc: (id) => ref(`${c}/${id}`) }),
    async runTransaction(fn) {
      const pending = [];
      const tx = {
        get: async (r) => ({ exists: r.path in docs, data: () => docs[r.path] }),
        update: (r, data) => pending.push({ op: "update", path: r.path, data }),
        set: (r, data) => pending.push({ op: "set", path: r.path, data }),
        delete: (r) => pending.push({ op: "delete", path: r.path }),
      };
      await fn(tx);
      writes.push(...pending);
    },
  };
}

const admin = { uid: "admin1", token: { role: "admin", firebase: { sign_in_provider: "password" } } };
const row = (alloc, rem, extra = {}) => Object.assign({ giftId: "g1", name: "هدية", allocatedQuantity: alloc, remainingQuantity: rem, giftType: "product", unitValue: 0, branchId: "b1" }, extra);

test("only admins can save", async () => {
  const db = fakeDb({});
  for (const auth of [null, { uid: "x", token: { role: "partner" } }, { uid: "x", token: { role: "admin", firebase: { sign_in_provider: "anonymous" } } }]) {
    await assert.rejects(saveCampaignEditHandler(db, { auth, data: { eventId: "e1" } }), (e) => e.code === "permission-denied");
  }
});

test("a claim made while the page was open is kept and stockRev is bumped", async () => {
  const db = fakeDb({ "events/e1": { allocatedPrizes: [row(100, 60)], stockRev: 3 } });
  const res = await saveCampaignEditHandler(db, {
    auth: admin,
    data: { eventId: "e1", fields: { eventName: "جديد" }, openedPrizes: [row(100, 100)], draftPrizes: [row(120, 100)], openedStockRev: 3, saveToken: "t1" },
  });
  assert.equal(res.stockChanged, true);
  const [w] = db.writes;
  assert.equal(w.path, "events/e1");
  assert.equal(w.data.eventName, "جديد");
  assert.equal(w.data.allocatedPrizes[0].remainingQuantity, 80);
  assert.ok(FieldValue.increment(1).isEqual(w.data.stockRev));
  assert.equal(w.data.updatedBy, "admin1");
  assert.equal(w.data.lastSaveToken, "t1");
});

test("stock re-allocated elsewhere since the page opened refuses a stock change and writes nothing", async () => {
  const db = fakeDb({ "events/e1": { allocatedPrizes: [row(100, 100)], stockRev: 4 } });
  await assert.rejects(
    saveCampaignEditHandler(db, { auth: admin, data: { eventId: "e1", openedPrizes: [row(100, 100)], draftPrizes: [row(50, 50)], openedStockRev: 3 } }),
    (e) => e.code === "failed-precondition" && e.message === STOCK_MOVED,
  );
  assert.equal(db.writes.length, 0);
});

test("a text-only edit is not blocked by a moved stockRev and does not touch stock", async () => {
  const db = fakeDb({ "events/e1": { allocatedPrizes: [row(100, 40)], stockRev: 9 } });
  const res = await saveCampaignEditHandler(db, {
    auth: admin,
    data: { eventId: "e1", fields: { welcomeTitle: "أهلاً" }, openedPrizes: [row(100, 100)], draftPrizes: [row(100, 100)], openedStockRev: 1 },
  });
  assert.equal(res.stockChanged, false);
  const [w] = db.writes;
  assert.equal(w.data.welcomeTitle, "أهلاً");
  assert.ok(!("allocatedPrizes" in w.data));
  assert.ok(!("stockRev" in w.data));
});

test("below handed out and missing campaign are refusals with the Arabic message", async () => {
  const db = fakeDb({ "events/e1": { allocatedPrizes: [row(100, 40)] } });
  await assert.rejects(
    saveCampaignEditHandler(db, { auth: admin, data: { eventId: "e1", openedPrizes: [row(100, 100)], draftPrizes: [row(30, 30)] } }),
    (e) => e.code === "failed-precondition" && /أقل من المصروف فعلاً 60/.test(e.message),
  );
  await assert.rejects(
    saveCampaignEditHandler(db, { auth: admin, data: { eventId: "nope" } }),
    (e) => e.code === "failed-precondition" && /الحملة غير موجودة/.test(e.message),
  );
  assert.equal(db.writes.length, 0);
});

test("changed products of a large campaign go to content docs, not the campaign doc", async () => {
  const db = fakeDb({ "events/e1": { allocatedPrizes: [], requiredProducts: ["a"], customPrompt: "p", contentVersion: 2 } });
  const products = Array.from({ length: 12000 }, (_, i) => `منتج طويل الاسم رقم ${i} باركود 6221155${String(i).padStart(6, "0")}`);
  await saveCampaignEditHandler(db, { auth: admin, data: { eventId: "e1", fields: { requiredProducts: products } } });
  const event = db.writes.find((w) => w.path === "events/e1");
  assert.ok(FieldValue.delete().isEqual(event.data.requiredProducts));
  assert.ok(FieldValue.delete().isEqual(event.data.customPrompt));
  assert.equal(event.data.contentVersion, 3);
  assert.equal(event.data.requiredProductsCount, 12000);
  const prompt = db.writes.find((w) => w.path === "events/e1/content/prompt");
  assert.equal(prompt.data.text, "p", "unchanged prompt is carried over");
  const head = db.writes.find((w) => w.path === "events/e1/content/products");
  assert.ok(head.data.chunks > 0);
});
