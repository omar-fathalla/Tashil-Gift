/**
 * TAG-166 on the Firestore emulator (demo-* only): a receipt photo sent on
 * WhatsApp goes through the real webhook and the real claim. Simulated: the
 * WAHA delivery, the photo download, the reader's answer and the reply send.
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const admin = require("../admin_sdk");
const { handleWahaWebhook } = require("../waha_webhook");
const { callGeminiForReceipt } = require("../receipt_verification");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;

const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && (process.env.GCLOUD_PROJECT || "").startsWith("demo-");
const DAY = 86400000;
const SECRET = "s";
let started = false;

function printed(ms) {
  const [y, m, d] = new Date(ms).toISOString().slice(0, 10).split("-");
  return { slash: `${d}/${m}/${y}`, code: `${d}${m}${y.slice(2)}` };
}

async function setup(name, prizes) {
  if (!started) admin.initializeApp({ projectId: process.env.GCLOUD_PROJECT });
  started = true;
  const db = admin.firestore();
  const E = `tag166_${name}_${Date.now()}`;
  const phone = `2010${String(crypto.randomInt(0, 1e8)).padStart(8, "0")}`;
  await db.collection("events").doc(E).set({
    companySlug: E, isActive: true, balanceMode: "campaign_only",
    startDate: new Date(Date.now() - 5 * DAY), endDate: new Date(Date.now() + 5 * DAY),
    branchIds: ["chain_201", "chain_202"], branchNames: ["فرع سموحة (الإسكندرية)", "فرع سموحة ميني (الإسكندرية)"],
    allocatedPrizes: prizes,
  });
  await db.collection("whatsapp_webhook_config").doc("default").set({ enabled: true, autoRepliesEnabled: true });
  await db.collection("whatsapp_sender_links").doc(phone).set({
    phone, campaignId: E, companySlug: E, campaignName: "حملة التجربة", prizeIdentifier: "g", displayName: "نور", active: true,
  });
  const replies = [];
  async function send(id, answer) {
    const original = global.fetch;
    const body = { event: "message", session: "default", payload: {
      id: `${E}_${id}`, from: `${phone}@c.us`, hasMedia: true, media: { mimetype: "image/jpeg" },
    } };
    const res = { set() {}, status(c) { this.code = c; return this; }, json(b) { this.body = b; return this; } };
    await handleWahaWebhook({
      method: "POST", headers: { "x-webhook-token": SECRET }, body, rawBody: Buffer.from(JSON.stringify(body)),
    }, res, {
      secret: SECRET, apiKey: "x", db, baseUrl: "http://waha.invalid",
      serverTimestamp: () => admin.firestore.FieldValue.serverTimestamp(),
      applyCampaignPrizeClaim,
      downloadMedia: async () => ({ bytes: Buffer.from(id), contentType: "image/jpeg" }),
      sendText: async (m) => { replies.push(m.text); return { id: `r-${id}` }; },
      verifyReceiptImage: async (i) => {
        const fakeFetch = async () => ({ ok: true, json: async () => ({
          candidates: [{ content: { parts: [{ text: JSON.stringify({ isValid: true, isBranchMatched: true, ...answer }) }] } }],
        }) });
        global.fetch = fakeFetch;
        try {
          return { result: await callGeminiForReceipt({
            apiKey: "k", imagePayload: i.imagePayload, branches: ["فرع سموحة (الإسكندرية)"], products: [], imageHash: "abcdef123456",
          }) };
        } finally {
          global.fetch = original;
        }
      },
    });
    return res;
  }
  const stock = async () => (await db.collection("events").doc(E).get()).data().allocatedPrizes.map((p) => p.remainingQuantity);
  const receipts = async () => (await db.collection("receipts_transactions").where("campaignId", "==", E).get()).docs.map((d) => d.data());
  return { send, stock, receipts, replies };
}

const general = () => [{ giftId: "g", name: "كوباية", remainingQuantity: 5, allocatedQuantity: 5 }];
const byBranch = () => ["chain_201", "chain_202"].map((branchId, i) => ({
  giftId: "g", name: "كوباية", branchId, branchName: ["سموحة", "سموحة ميني"][i], remainingQuantity: 5, allocatedQuantity: 5,
}));

test("a good receipt takes exactly one gift from its own branch", { skip: !RUN }, async () => {
  const t = await setup("ok", byBranch());
  const today = printed(Date.now());
  const res = await t.send("1", { receiptNumber: "7366", receiptDate: today.slash, branchDetected: "سموحة" });
  assert.equal(res.code, 200);
  assert.equal(res.body.awarded, true);
  assert.deepEqual(await t.stock(), [4, 5]);
  const [r] = await t.receipts();
  assert.equal(r.receipt_date, today.slash);
  assert.equal(r.branch_id, "chain_201");
  assert.equal(r.claimed_gifts.length, 1);
  assert.match(t.replies[0], /ألف مبروك يا نور/);
});

test("a receipt dated before the campaign is refused with no deduction", { skip: !RUN }, async () => {
  const t = await setup("old", general());
  const res = await t.send("1", { receiptNumber: "7366", receiptDate: printed(Date.now() - 60 * DAY).slash, branchDetected: "سموحة" });
  assert.equal(res.code, 200);
  assert.equal(res.body.rejected, true);
  assert.equal(res.body.reason, "receipt_date_outside_campaign");
  assert.deepEqual(await t.stock(), [5]);
  assert.equal((await t.receipts()).length, 0);
  assert.match(t.replies[0], /تاريخ الفاتورة/);
});

test("the same receipt twice, and the same paper by its other number, is paid once", { skip: !RUN }, async () => {
  const t = await setup("dup", general());
  const today = printed(Date.now());
  const full = `7366/2/201/${today.code}`;
  const answer = { receiptDate: today.slash, branchDetected: "سموحة" };
  assert.equal((await t.send("1", { ...answer, receiptNumber: full })).body.awarded, true);
  const again = await t.send("2", { ...answer, receiptNumber: full });
  assert.equal(again.code, 200);
  assert.equal(again.body.rejected, true);
  assert.match(t.replies[1], /اتسجلت قبل كده/);
  const short = await t.send("3", { ...answer, receiptNumber: "7366" });
  assert.equal(short.code, 200);
  assert.equal(short.body.pendingReview, true);
  assert.equal(short.body.reason, "duplicate_receipt");
  assert.deepEqual(await t.stock(), [4]);
});

test("an unreadable date passes as before", { skip: !RUN }, async () => {
  const t = await setup("nodate", general());
  assert.equal((await t.send("1", { receiptNumber: "9001", receiptDate: "null", branchDetected: "" })).body.awarded, true);
  const [r] = await t.receipts();
  assert.equal("receipt_date" in r, false);
  assert.equal("branch_id" in r, false);
  assert.deepEqual(await t.stock(), [4]);
});
