/**
 * TAG-366 on the Firestore emulator (demo-* only): customer data goes only from
 * campaigns that ended 12 months ago, once nothing else needs it, and only
 * when switched on.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, Timestamp } = require("firebase-admin/firestore");
const { runCustomerDataCleanup, removeOneCustomer, STATE } = require("../customer_data_cleanup");
const { run } = require("../scripts/customer_data_cleanup");
const daily = require("../daily_summary");

const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && (process.env.GCLOUD_PROJECT || "").startsWith("demo-");
const opts = { skip: !RUN };
// Its own project: no trigger, and no campaign of another test.
const db = getFirestore(initializeApp({ projectId: "demo-tag366" }, "tag366"));
const NOW = Date.parse("2027-06-15T10:00:00Z");
const OLD = "2026-01-10T10:00:00Z";
const quiet = { log() {}, error() {} };
const receipts = db.collection("receipts_transactions");
let bucket;

function fakeBucket() {
  const files = new Map();
  const b = {
    name: "test-bucket", files, fail: new Set(), onDelete: null,
    put: (path, created = OLD) => files.set(path, created),
    file: (path) => ({
      getMetadata: async () => {
        if (!files.has(path)) throw Object.assign(new Error("No such object"), { code: 404 });
        return [{ timeCreated: files.get(path) }];
      },
      delete: async () => {
        if (b.fail.has(path)) throw new Error("storage down");
        files.delete(path);
      },
    }),
    getFiles: async ({ prefix }) => [[...files].filter(([p]) => p.startsWith(prefix))
      .map(([name, timeCreated]) => ({ name, metadata: { timeCreated } }))],
  };
  return b;
}

test.beforeEach(async () => {
  if (!RUN) return;
  for (const col of await db.listCollections()) await db.recursiveDelete(col);
  bucket = fakeBucket();
});

const campaign = (id, extra = {}) => db.collection("events").doc(id).set({
  companySlug: "acme", eventName: id, isActive: false, branchIds: ["b1"], branchNames: ["فرع"],
  startDate: Timestamp.fromDate(new Date("2026-01-01T10:00:00Z")), endDate: Timestamp.fromDate(new Date("2026-01-31T10:00:00Z")),
  ...extra,
});
async function receipt(id, eventId, extra = {}, { photo = `receipts/acme/${eventId}/${id}.jpg`, created } = {}) {
  if (photo) bucket.put(photo, created);
  await receipts.doc(id).set({
    campaignId: eventId, companySlug: "acme", receipt_number: id, status: "accepted", is_valid: true, submittedByUid: "rep",
    customerName: "منى", customerPhone: "01012345678", target_company_total: 500, total_value: 700, branch_id: "b1",
    receipt_date: "10/01/2026", timestamp: Timestamp.fromDate(new Date(OLD)), claimed_gifts: [{ giftId: "g", name: "هدية", quantity: 1 }],
    extracted_products: [{ name: "p", quantity: 1, price: 500 }],
    ...(photo ? { storage_path: photo, image_url: "https://x/y" } : {}), ...extra,
  });
}
const mode = (m) => db.collection(STATE).doc("_switch").set({ mode: m });
const clean = (extra = {}) => runCustomerDataCleanup({ db, bucket, nowMs: NOW, log: quiet, ...extra });
const get = async (id) => (await receipts.doc(id).get()).data();
const untouched = async (id) => {
  const d = await get(id);
  assert.equal(d.customerPhone, "01012345678", id);
  assert.equal(d.customer_removed_at, undefined, id);
  assert.ok(!d.storage_path || bucket.files.has(d.storage_path), `${id} photo`);
};
const removed = async (id) => {
  const d = await get(id);
  for (const k of ["customerName", "customerPhone", "storage_path", "storage_paths", "image_url", "image_urls"]) assert.equal(k in d, false, `${id} ${k}`);
  assert.ok(d.customer_removed_at, id);
  return d;
};

test("off, or no switch at all: nothing is read or written", opts, async () => {
  await campaign("old");
  await receipt("r1", "old");
  for (const m of [null, "off", "on", true]) {
    if (m !== null) await mode(m);
    assert.deepEqual(await clean(), { mode: "off" });
  }
  await untouched("r1");
});

test("count: the numbers are saved, nothing else changes", opts, async () => {
  await campaign("old");
  await campaign("open_end", { endDate: null });
  await receipt("r1", "old");
  await receipt("r2", "old", { privacy_hold: true });
  await mode("count");
  const t = await clean();
  assert.deepEqual([t.campaigns, t.receipts, t.photos, t.held], [1, 1, 1, 1]);
  await untouched("r1");
  await untouched("r2");
  const report = (await db.collection(STATE).doc("_report").get()).data();
  assert.equal(report.campaigns[0].lastDay, "2026-01-31");
  assert.deepEqual(report.noEndDate.map((e) => e.id), ["open_end"]);
  assert.equal(JSON.stringify(report).includes("01012345678"), false);
});

test("delete: only the campaign that ended 12 months ago", opts, async () => {
  await campaign("old");
  await campaign("running", { isActive: true });
  await campaign("running_long", { isActive: true, endDate: Timestamp.fromDate(new Date("2027-12-31T10:00:00Z")) });
  await campaign("ended_11_months", { endDate: Timestamp.fromDate(new Date("2026-07-01T10:00:00Z")) });
  await campaign("last_day_a_year_ago", { endDate: Timestamp.fromDate(new Date("2026-06-15T10:00:00Z")) });
  await campaign("no_end", { endDate: null });
  const others = ["running", "running_long", "ended_11_months", "last_day_a_year_ago", "no_end", "deleted_campaign"];
  for (const id of ["old", ...others]) await receipt(`r_${id}`, id);
  await mode("delete");
  const t = await clean();
  assert.deepEqual([t.campaigns, t.receipts, t.photos, t.failed], [1, 1, 1, 0]);
  for (const id of others) await untouched(`r_${id}`);
  const d = await removed("r_old");
  assert.deepEqual([d.target_company_total, d.total_value, d.receipt_number, d.claimed_gifts.length, d.branch_id], [500, 700, "r_old", 1, "b1"]);
  assert.equal(bucket.files.size, others.length);

  const again = await clean();
  assert.deepEqual([again.receipts || 0, again.photos || 0], [0, 0]);
  assert.equal((await db.collection(STATE).doc("old").get()).data().salt, undefined);
});

test("reopened or extended while the job runs: the rest of it stays whole", opts, async () => {
  for (const change of [{ isActive: true }, { endDate: Timestamp.fromDate(new Date("2027-12-31T10:00:00Z")) }]) {
    await campaign("old");
    for (let i = 0; i < 6; i++) await receipt(`r${i}`, "old");
    await mode("delete");
    // Between reading the receipts and writing them.
    const file = bucket.file;
    let changed = null;
    bucket.file = (path) => {
      const f = file(path);
      return { ...f, getMetadata: async () => { await (changed ||= db.collection("events").doc("old").update(change)); return f.getMetadata(); } };
    };
    const t = await clean();
    assert.deepEqual([t.receipts, t.photos, t.kept], [0, 0, 6]);
    for (let i = 0; i < 6; i++) await untouched(`r${i}`);
    bucket.file = file;
  }
});

test("a photo used by two receipts goes with the last one", opts, async () => {
  await campaign("old");
  await campaign("running", { isActive: true });
  const both = "receipts/acme/multi_bundles/both.jpg";
  const alsoRunning = "receipts/acme/multi_bundles/also_running.jpg";
  await receipt("a", "old", {}, { photo: both });
  await receipt("b", "old", { storage_paths: [both] }, { photo: null });
  await receipt("c", "old", {}, { photo: alsoRunning });
  await receipt("d", "running", { storage_paths: ["receipts/acme/x.jpg", alsoRunning] }, { photo: null });
  await mode("delete");
  const t = await clean();
  for (const id of ["a", "b", "c"]) await removed(id);
  await untouched("d");
  assert.equal(t.photos, 1);
  assert.deepEqual([...bucket.files.keys()], [alsoRunning]);
});

test("held, recent receipt, recent photo: they stay, and go once nothing holds them", opts, async () => {
  await campaign("old");
  await receipt("held", "old", { privacy_hold: true });
  await receipt("recent", "old", { timestamp: Timestamp.fromDate(new Date("2027-01-01T10:00:00Z")) });
  await receipt("recent_photo", "old", {}, { created: "2027-01-01T10:00:00Z" });
  await receipt("plain", "old");
  await mode("delete");
  const t = await clean();
  assert.deepEqual([t.receipts, t.held, t.recent], [1, 1, 2]);
  for (const id of ["held", "recent", "recent_photo"]) await untouched(id);
  await removed("plain");
  await run(db, { mode: "release", receiptId: "held" });
  assert.equal((await clean({ nowMs: NOW + 8 * 86400000 })).receipts, 1);
  await removed("held");
});

test("old versions, waiting photos, WhatsApp copies and leftover files go too", opts, async () => {
  await campaign("old");
  await receipt("r", "old", {
    recount: { photoPaths: ["receipts/acme/old/recount.jpg"], totalBefore: 100 },
    submittedByUid: "whatsapp:201012345678", waha_message_id: "false_201012345678@c.us_A",
  });
  bucket.put("receipts/acme/old/recount.jpg");
  bucket.put("receipts/acme/old/history.jpg");
  bucket.put("receipts/acme/old/nobody.jpg");
  bucket.put("receipts/acme/old/nobody_recent.jpg", "2027-06-01T10:00:00Z");
  await receipts.doc("r").collection("history").doc("h").set({ customerPhone: "01012345678", customerName: "منى", total_value: 9, storage_path: "receipts/acme/old/history.jpg" });
  await receipts.doc("r").collection("pending_photos").doc("p").set({ bytes: "x" });
  await db.collection("whatsapp_inbound_messages").doc("false_201012345678@c.us_A").set({ campaignId: "old", phone: "201012345678" });
  await db.collection("whatsapp_inbound_messages").doc("other").set({ campaignId: "running", phone: "201012345678" });
  await db.collection("marketing_contacts").doc("m").set({ cleanPhone: "201012345678" });
  await mode("delete");
  await clean();
  const d = await removed("r");
  assert.deepEqual([d.recount, d.submittedByUid, d.waha_message_id], [{ totalBefore: 100 }, "whatsapp:removed", undefined]);
  assert.deepEqual((await receipts.doc("r").collection("history").doc("h").get()).data(), { total_value: 9 });
  assert.equal((await receipts.doc("r").collection("pending_photos").get()).size, 0);
  assert.deepEqual([...bucket.files.keys()], ["receipts/acme/old/nobody_recent.jpg"]);
  assert.deepEqual((await db.collection("whatsapp_inbound_messages").get()).docs.map((x) => x.id), ["other"]);
  assert.equal((await db.collection("marketing_contacts").get()).size, 1);
});

test("Storage down, or stopped half way: the next night finishes and no file is forgotten", opts, async () => {
  await campaign("old");
  for (let i = 0; i < 60; i++) await receipt(`r${String(i).padStart(2, "0")}`, "old", { customerPhone: `010000000${i + 10}` }, { photo: `receipts/acme/inbox/p${i}.jpg` });
  bucket.fail.add("receipts/acme/inbox/p3.jpg");
  await mode("delete");
  const first = await clean({ maxReceipts: 25 });
  assert.equal(first.unfinished, true);
  assert.equal(first.receipts, 25);
  assert.equal(first.failed, 1);
  bucket.fail.clear();
  let total = first.receipts;
  for (let i = 0; i < 3; i++) total += (await clean({ maxReceipts: 25 })).receipts || 0;
  assert.equal(total, 60);
  assert.equal(bucket.files.size, 0);
  assert.ok((await db.collection(STATE).doc("old").get()).data().doneAt);
});

test("the portal's totals and its count of different customers do not move", opts, async () => {
  await campaign("old");
  const phones = ["01012345678", "01012345678", "01112345678", ""];
  for (const [i, customerPhone] of phones.entries()) await receipt(`r${i}`, "old", { customerPhone });
  const sums = async () => {
    for (let i = 0; i < phones.length; i++) await daily.applyReceipt(db, `r${i}`);
    const docs = (await db.collection("daily_campaign_branch_sales").get()).docs.map((d) => d.data());
    const shoppers = docs.filter((d) => d.dayType === "shopper").flatMap((d) => Object.values(d.shoppers)).sort();
    const day = docs.find((d) => d.dayType === "receipt");
    return { shoppers, sales: day.totalSalesAmount, gifts: day.totalGiftsCount, count: day.receiptsCount };
  };
  const before = await sums();
  assert.deepEqual(before.shoppers, [1, 2]);
  await mode("delete");
  await clean();
  assert.deepEqual(await sums(), before);
  assert.deepEqual((await daily.compareCampaign(db, "old")).different, []);
});

test("one customer's request: counts first, then only theirs, not in a running campaign", opts, async () => {
  await campaign("ended", { endDate: Timestamp.fromDate(new Date("2027-05-01T10:00:00Z")) });
  await campaign("running", { isActive: true });
  await receipt("mine", "ended");
  await receipt("mine_20", "ended", { customerPhone: "201012345678" });
  await receipt("mine_running", "running");
  await receipt("mine_held", "ended", { privacy_hold: true });
  await receipt("other", "ended", { customerPhone: "01199999999" });
  await db.collection("marketing_contacts").doc("m").set({ cleanPhone: "201012345678" });
  const ask = (apply) => removeOneCustomer({ db, bucket, phone: "+20 101 234 5678", apply, nowMs: NOW, log: quiet });
  const counted = await ask(false);
  assert.deepEqual([counted.receipts, counted.waiting, counted.marketingContacts], [2, 2, 1]);
  await untouched("mine");
  const done = await ask(true);
  assert.deepEqual([done.receipts, done.photos, done.waiting, done.failed], [2, 2, 2, 0]);
  await removed("mine");
  await removed("mine_20");
  await untouched("mine_running");
  await untouched("mine_held");
  assert.equal((await get("other")).customerPhone, "01199999999");
  assert.equal((await db.collection("marketing_contacts").get()).size, 0);
  assert.equal(JSON.stringify(done).includes("1012345678"), false);
});

test("one customer's request: a paused campaign waits, and the photo inbox goes too", opts, async () => {
  const later = Timestamp.fromDate(new Date("2027-08-01T10:00:00Z"));
  await campaign("ended", { endDate: Timestamp.fromDate(new Date("2027-05-01T10:00:00Z")) });
  await campaign("paused", { endDate: later });
  await campaign("no_end", { endDate: null });
  await receipt("r_paused", "paused");
  await receipt("r_no_end", "no_end");
  await receipt("r_held", "ended", { privacy_hold: true, capture_id: "cap-held" });
  await receipt("r_ended", "ended", { capture_id: "cap-used" }, { photo: "receipts/acme/inbox/cap-used_part1.jpg" });
  const inbox = db.collection("receipt_inbox");
  for (const [id, campaignId, customerPhone] of [["cap-held", "ended", "01012345678"], ["cap-used", "ended", "01012345678"],
    ["cap-alone", "ended", "01012345678"], ["cap-paused", "paused", "01012345678"], ["cap-other", "ended", "01199999999"]]) {
    await inbox.doc(id).set({ campaignId, companySlug: "acme", customerPhone, customerName: "منى" });
    bucket.put(`receipts/acme/inbox/${id}_part1.jpg`);
  }
  const ask = (apply) => removeOneCustomer({ db, bucket, phone: "01012345678", apply, nowMs: NOW, log: quiet });
  const counted = await ask(false);
  assert.deepEqual([counted.receipts, counted.waiting, counted.inbox, counted.inboxWaiting], [1, 3, 2, 2]);
  assert.equal((await inbox.get()).size, 5);
  assert.equal((await ask(true)).failed, 0);
  for (const id of ["r_paused", "r_no_end", "r_held"]) await untouched(id);
  await removed("r_ended");
  assert.deepEqual((await inbox.get()).docs.map((d) => d.id).sort(), ["cap-held", "cap-other", "cap-paused"]);
  assert.deepEqual([...bucket.files.keys()].filter((p) => p.includes("/inbox/")).sort(),
    ["cap-held", "cap-other", "cap-paused"].map((id) => `receipts/acme/inbox/${id}_part1.jpg`));
});

test("a run that stops half way never leaves one customer counted as two", opts, async () => {
  await campaign("old");
  const phones = ["01012345678", "01112345678", "01212345678"];
  for (let i = 0; i < 60; i++) await receipt(`r${String(i).padStart(2, "0")}`, "old", { customerPhone: phones[i % 3] }, { photo: "" });
  const shoppers = async () => {
    for (let i = 0; i < 60; i++) await daily.applyReceipt(db, `r${String(i).padStart(2, "0")}`);
    return (await db.collection("daily_campaign_branch_sales").where("dayType", "==", "shopper").get()).docs
      .flatMap((d) => Object.values(d.data().shoppers)).length;
  };
  assert.equal(await shoppers(), 3);
  await mode("delete");
  await receipt("s_last", "old", { customerPhone: "01512345678" }, { photo: "" });
  assert.equal((await clean({ maxReceipts: 25 })).unfinished, true);
  assert.equal(await shoppers(), 3);
  assert.equal((await get("s_last")).customerPhone, "01512345678");
  await clean();
  assert.equal(await shoppers(), 3);
  assert.equal((await get("s_last")).customerPhone, undefined);
});

test("the switch: deleting needs a fresh count", opts, async () => {
  const on = (nowMs) => run(db, { mode: "delete-on", backup: "x" }, { nowMs });
  await assert.rejects(on(Date.now()), /--count first/);
  await run(db, { mode: "count" });
  await clean();
  await assert.rejects(on(Date.now() + 8 * 86400000), /--count first/);
  assert.equal((await on(Date.now())).mode, "delete");
  assert.equal((await run(db, { mode: "off" })).mode, "off");
});
