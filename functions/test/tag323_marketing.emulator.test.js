/**
 * TAG-323 over HTTP against the local emulators (demo- projects only): a
 * branch marketing person signs up, is approved for a branch, and reads that
 * branch only. Run from functions/: npm run test:emulator
 */
const test = require("node:test");
const assert = require("node:assert/strict");
const admin = require("../admin_sdk");
const { marketingTokenSpec } = require("../portal_people");

const PROJECT = process.env.GCLOUD_PROJECT || "";
const RUN = !!process.env.FIRESTORE_EMULATOR_HOST && PROJECT.startsWith("demo-");
const AUTH = `http://${process.env.FIREBASE_AUTH_EMULATOR_HOST || "127.0.0.1:9099"}`;
const opts = { skip: !RUN };
const DAY = 24 * 3600 * 1000;
const PASS = "gift-pass-2027";

let db;
let seq = 0;
const nowSec = () => Math.floor(Date.now() / 1000);
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
/** Unsigned token; the emulator run skips signature checks. */
const idToken = (uid, claims, provider = "custom") => `${b64({ alg: "none", typ: "JWT" })}.${b64({
  iss: `https://securetoken.google.com/${PROJECT}`, aud: PROJECT, sub: uid, user_id: uid, uid,
  iat: nowSec(), exp: nowSec() + 3600, auth_time: nowSec(), firebase: { sign_in_provider: provider }, ...claims,
})}.`;
const appCheck = `${b64({ alg: "none", typ: "JWT" })}.${b64({
  iss: "https://firebaseappcheck.googleapis.com/1", aud: [`projects/${PROJECT}`], sub: "1:1:web:1", exp: nowSec() + 3600,
})}.sig`;

async function call(name, data, { token, check = true } = {}) {
  const res = await fetch(`http://127.0.0.1:5001/${PROJECT}/us-central1/${name}`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json", "X-Forwarded-For": `10.0.0.1, 198.51.100.${++seq % 250}`,
      ...(token ? { Authorization: `Bearer ${token}` } : {}), ...(check ? { "X-Firebase-AppCheck": appCheck } : {}),
    },
    body: JSON.stringify({ data }),
  });
  const body = await res.json();
  return { status: res.status, result: body.result, error: body.error };
}
const ok = async (name, data, token) => {
  const r = await call(name, data, { token });
  assert.equal(r.status, 200, `${name} ${JSON.stringify(data)}: ${JSON.stringify(r)}`);
  return r.result;
};
const boss = () => idToken("t323-boss", { role: "super_admin" }, "password");
const rep = () => idToken("t323-rep", {}, "anonymous");

/** An approved marketing person of [branchIds] and their session. */
async function marketing(uid, branchIds, more = {}) {
  const doc = {
    kind: "marketing", name: "منى السيد", phone: `+2010323${uid.length}`, status: "approved", credVersion: 1, companies: {}, branchIds, ...more,
  };
  await db.collection("portal_people").doc(uid).set(doc);
  const spec = marketingTokenSpec(uid, { ...doc, status: "approved" });
  return idToken(spec.uid, spec.claims);
}

const event = (id, more) => db.collection("events").doc(id).set({
  isActive: true, isPromoterActive: true, eventName: `حملة ${id}`, companySlug: "t323-acme", targetCompany: "أكمي",
  startDate: new Date(Date.now() - 10 * DAY), endDate: new Date(Date.now() + 10 * DAY), ...more,
});
const VOUCHER = { giftId: "g50", name: "فاوتشر 50", giftType: "voucher", unitValue: 50, allocatedQuantity: 20, remainingQuantity: 12 };
const NAMES = { a1: "فرع تجربة", a2: "تجربة الاسم التاني", b1: "فرع تجربة ميني" };
let made = 0;
/** One receipt, a minute older than the one before. */
async function receipt(id, campaignId, more = {}) {
  await db.collection("receipts_transactions").doc(id).set({
    campaignId, companySlug: "t323-acme", receipt_number: id, status: "accepted", is_valid: true, submittedByUid: "t323-rep",
    timestamp: new Date(Date.now() - ++made * 60000), customerPhone: "01012345678", customerName: "عميل سري",
    image_url: "https://example.com/secret.jpg", image_urls: ["https://example.com/secret.jpg"], storage_path: "receipts/secret.jpg",
    total_value: 700, target_company_total: 600,
    extracted_products: [{ name: "شيكولاتة", barcode: "622", quantity: 2, price: 300, isTargetCompany: true }],
    game_played: true, claimed_gifts: [{ giftId: "g50", giftName: "فاوتشر 50", quantity: 1, isVoucher: true, unitValue: 50 }],
    ...more,
  });
}
const atA1 = { branch_id: "t323-a1", branch_detected: NAMES.a1 };
const atA2 = { branch_id: "t323-a2", branch_detected: NAMES.a2 };
const atB = { branch_id: "t323-b1", branch_detected: NAMES.b1 };
const total = (r) => r.gifts.reduce((n, g) => n + g.quantity, 0);
const ids = (r) => r.receipts.map((x) => x.id).sort();

test.before(async () => {
  if (!RUN) return;
  admin.initializeApp({ projectId: PROJECT });
  db = admin.firestore();
  await db.collection("retail_chains").doc("t323").set({ name: "سلسلة تجربة", nameEn: "Test Chain" });
  const branch = (id, code) => db.collection("branches").doc(`t323-${id}`).set({
    retailChainId: "t323", branchName: NAMES[id], branchCode: code, createdAt: new Date(2026, 0, 1),
  });
  await Promise.all([branch("a1", "901"), branch("a2", "901"), branch("b1", "902")]);
  const both = { isAllBranches: false, retailChainId: "t323", branchIds: ["t323-a1", "t323-b1"], branchNames: [NAMES.a1, NAMES.b1] };
  await Promise.all([
    event("t323-both", {
      ...both, agencyName: "وكالة النجوم",
      allocatedPrizes: [
        { ...VOUCHER, branchId: "t323-a1", branchName: NAMES.a1 },
        { ...VOUCHER, branchId: "t323-b1", branchName: NAMES.b1, remainingQuantity: 3 },
      ],
    }),
    event("t323-chain", { isAllBranches: true, retailChainId: "t323", branchIds: [], branchNames: [], companySlug: "t323-beta", targetCompany: "بيتا", allocatedPrizes: [VOUCHER] }),
    event("t323-onlyb", { isAllBranches: false, retailChainId: "t323", branchIds: ["t323-b1"], branchNames: [NAMES.b1] }),
    event("t323-ended", { ...both, isActive: false, endDate: new Date(Date.now() - 5 * DAY) }),
    event("t323-stopped", { ...both, isActive: false }),
    event("t323-old", { ...both, isActive: false, endDate: new Date(Date.now() - 40 * DAY) }),
  ]);
  await db.doc("events/t323-both/stock_used/b_t323-a1").set({
    units: 2, used: { "g:g50#0": { n: 2, giftId: "g50", name: "فاوتشر 50", branchId: "t323-a1", branchName: NAMES.a1 } },
  });
  await receipt("t323-r1", "t323-both", atA1);
  await receipt("t323-r2", "t323-both", atA2); // the branch's second doc
  await receipt("t323-r3", "t323-both", { branch_detected: NAMES.a1 }); // by name only
  await receipt("t323-r4", "t323-both", { ...atA1, status: "rejected", is_valid: false, rejection_reason: "أقل من الحد", claimed_gifts: [], game_played: false });
  await receipt("t323-r5", "t323-both", atB);
  await receipt("t323-r6", "t323-both", { branch_id: "t323-b1", branch_detected: NAMES.a1 }); // its id says another branch
  await receipt("t323-r7", "t323-both", { branch_detected: "فرع غير معروف" });
  await receipt("t323-r8", "t323-both", { ...atA1, timestamp: new Date(Date.now() - 3 * DAY), claimedAt: new Date(Date.now() - 3 * DAY) });
  await receipt("t323-c1", "t323-chain", atA2);
  await receipt("t323-e1", "t323-ended", atA1);
  await receipt("t323-o1", "t323-old", atA1);
});

const view = (token, action, data = {}) => ok("marketingView", { action, branchId: "t323-a1", ...data }, token);
const refused = async (token, data, reason) => {
  const r = await call("marketingView", { branchId: "t323-a1", ...data }, { token });
  assert.equal(r.status, 403, JSON.stringify([data, r]));
  if (reason) assert.equal(r.error.details.reason, reason, JSON.stringify(data));
};

test("campaigns of the branch: whole-chain ones, balance with waiting gifts off, agency, ended and stopped", opts, async () => {
  const r = await view(await marketing("t323-m1", ["t323-a1"]), "campaigns");
  assert.deepEqual(r.branch, { id: r.branch.id, name: r.branch.name, chainId: "t323", chainName: "Test Chain" });
  const by = new Map(r.campaigns.map((c) => [c.id, c]));
  const mine = [...by.keys()].filter((id) => id.startsWith("t323-")).sort();
  assert.deepEqual(mine, ["t323-both", "t323-chain", "t323-ended", "t323-stopped"]);
  assert.deepEqual(mine.map((id) => by.get(id).state), ["running", "running", "ended", "stopped"]);
  assert.deepEqual([by.get("t323-both").agencyName, by.get("t323-chain").agencyName], ["وكالة النجوم", ""]);
  assert.deepEqual([by.get("t323-chain").companySlug, by.get("t323-chain").companyName], ["t323-beta", "بيتا"]);
  assert.deepEqual(by.get("t323-both").balance, {
    shared: false, gifts: [{ giftId: "g50", name: "فاوتشر 50", isVoucher: true, unitValue: 50, allocated: 20, left: 10 }],
  });
  assert.equal(by.get("t323-chain").balance.shared, true);
  assert.equal(by.get("t323-stopped").balance, null);
});

test("receipts: both docs of the branch and by name, never another branch's", opts, async () => {
  const token = await marketing("t323-m2", ["t323-a1"]);
  const one = await view(token, "receipts", { campaignId: "t323-both" });
  assert.deepEqual(ids(one), ["t323-r1", "t323-r2", "t323-r3", "t323-r4", "t323-r8"]);
  assert.equal(one.hasMore, false);
  assert.ok(one.note);
  const all = await view(token, "receipts");
  assert.deepEqual(ids(all).filter((id) => id.startsWith("t323-")),
    ["t323-c1", "t323-e1", "t323-r1", "t323-r2", "t323-r3", "t323-r4", "t323-r8"]);
  const times = all.receipts.map((x) => x.timestamp);
  assert.deepEqual(times, [...times].sort().reverse());
});

test("pages: every receipt once, none lost, whichever query found it", opts, async () => {
  await event("t323-pages", { isAllBranches: false, retailChainId: "t323", branchIds: ["t323-a1"], branchNames: [NAMES.a1] });
  const kinds = [atA1, atA1, atA1, atA2, { branch_detected: NAMES.a1 }, { branch_id: "t323-b1", branch_detected: NAMES.a1 }];
  await Promise.all(Array.from({ length: 60 }, (_, i) => receipt(`t323-p${i}`, "t323-pages", kinds[i % 6])));
  const token = await marketing("t323-m3", ["t323-a1"]);
  const seen = new Set();
  let before;
  for (let page = 0; ; page++) {
    assert.ok(page < 20, "the pages do not end");
    const r = await view(token, "receipts", { campaignId: "t323-pages", limit: 10, ...(before ? { before } : {}) });
    r.receipts.forEach((x) => seen.add(x.id));
    if (!r.hasMore) break;
    assert.notEqual(r.nextBefore, before);
    before = r.nextBefore;
  }
  assert.equal(seen.size, 50);
  await db.collection("events").doc("t323-pages").delete();
});

test("TAG-394: one day: from its first moment to its last, all its pages, nothing older", opts, async () => {
  await event("t394-day", { isAllBranches: false, retailChainId: "t323", branchIds: ["t323-a1"], branchNames: [NAMES.a1] });
  // A Cairo day in winter: 22:00Z to 22:00Z.
  const first = Date.parse("2026-01-14T22:00:00.000Z");
  const last = first + DAY - 1;
  const put = (id, ms, more = atA1) => receipt(id, "t394-day", { ...more, timestamp: new Date(ms) });
  await Promise.all([
    put("t394-older", first - 1), put("t394-first", first), put("t394-last", last), put("t394-next", last + 1),
    ...Array.from({ length: 23 }, (_, i) => put(`t394-m${i}`, first + (i + 1) * 60000, i % 2 ? atA2 : { branch_detected: NAMES.a1 })),
  ]);
  const token = await marketing("t394-m1", ["t323-a1"]);
  const day = { campaignId: "t394-day", since: new Date(first).toISOString() };
  const seen = new Set();
  let before = new Date(last).toISOString();
  for (let page = 0; ; page++) {
    assert.ok(page < 10, "the pages do not end");
    const r = await view(token, "receipts", { ...day, limit: 10, before });
    r.receipts.forEach((x) => seen.add(x.id));
    if (!r.hasMore) break;
    before = r.nextBefore;
  }
  assert.equal(seen.size, 25);
  assert.deepEqual(["t394-first", "t394-last", "t394-older", "t394-next"].map((id) => seen.has(id)), [true, true, false, false]);
  const empty = await view(token, "receipts", { campaignId: "t394-day", since: new Date(last + 2).toISOString() });
  assert.deepEqual([empty.receipts, empty.hasMore], [[], false]);
  assert.equal((await view(token, "receipts", { campaignId: "t394-day" })).receipts.length, 27);
  const wrong = await call("marketingView", { action: "receipts", branchId: "t323-a1", ...day, since: "yesterday" }, { token });
  assert.equal(wrong.status, 400);
  await refused(token, { action: "receipts", ...day, branchId: "t323-b1" });
  await db.collection("events").doc("t394-day").delete();
});

test("one receipt: items and gifts, no photo, no name, a masked phone; another branch's is refused", opts, async () => {
  const token = await marketing("t323-m4", ["t323-a1"]);
  const { receipt: r } = await view(token, "receipt", { receiptId: "t323-r2" });
  assert.deepEqual(r.items, [{ name: "شيكولاتة", barcode: "622", quantity: 2, price: 300, isTargetCompany: true }]);
  assert.deepEqual(r.gifts, [{ giftId: "g50", name: "فاوتشر 50", quantity: 1, isVoucher: true, unitValue: 50 }]);
  assert.equal((await view(token, "receipt", { receiptId: "t323-r4" })).receipt.rejection_reason, "أقل من الحد");
  for (const receiptId of ["t323-r5", "t323-r6", "t323-r7", "t323-o1", "t323-none"]) {
    await refused(token, { action: "receipt", receiptId }, "not_in_branch");
  }
  const everything = JSON.stringify([r, await view(token, "receipts"), await view(token, "campaigns"), await view(token, "spend", { campaignId: "t323-both", period: "all" })]);
  for (const secret of ["عميل سري", "01012345678", "secret.jpg", "t323-rep"]) assert.equal(everything.includes(secret), false, secret);
  assert.equal(r.customer_phone_masked, "********678");
});

test("gifts handed out: the branches and the unknown receipts add up to the admin's number", opts, async () => {
  const token = await marketing("t323-m5", ["t323-a1", "t323-b1"]);
  const spend = (branchId, period) => view(token, "spend", { branchId, period, campaignId: "t323-both" });
  const admin = await ok("branchGiftSpend", { campaignId: "t323-both" }, boss());
  const [a, b] = [await spend("t323-a1", "all"), await spend("t323-b1", "all")];
  assert.deepEqual([a.invoices, total(a), b.invoices, total(b)], [4, 4, 2, 2]);
  assert.equal(total(admin), total(a) + total(b) + 1); // t323-r7: its branch is unknown
  assert.equal(total(await spend("t323-a1", "today")), 3);
});

test("only the person's own branches and campaigns", opts, async () => {
  const token = await marketing("t323-m6", ["t323-a1"]);
  for (const branchId of ["t323-b1", "t323-a2", NAMES.b1, ""]) await refused(token, { action: "campaigns", branchId }, "not_your_branch");
  for (const action of ["receipts", "receipt", "spend"]) {
    await refused(token, { action, branchId: undefined, campaignId: "t323-both", receiptId: "t323-r1", period: "all" }, "not_your_branch");
  }
  for (const campaignId of ["t323-onlyb", "t323-old", "none"]) {
    await refused(token, { action: "receipts", campaignId }, "not_in_branch");
    await refused(token, { action: "spend", campaignId, period: "all" }, "not_in_branch");
  }
});

test("TAG-325: the first call names no branch and gets the person's branches", opts, async () => {
  const token = await marketing("t325-m1", ["t323-gone", "t323-b1", "t323-a1"]);
  const first = await view(token, "campaigns", { branchId: undefined });
  assert.deepEqual(first.branches.map((b) => b.id), ["t323-b1", "t323-a1"]);
  assert.equal(first.manager, false);
  assert.ok(first.branches.every((b) => b.name && b.chainId === "t323"));
  assert.deepEqual(first, await view(token, "campaigns", { branchId: "t323-b1" }));
  assert.equal("branches" in (await view(token, "receipts", { branchId: "t323-a1" })), false);

  const none = await marketing("t325-m2", ["t323-gone"]);
  await refused(none, { action: "campaigns", branchId: undefined }, "not_your_branch");
});

test("TAG-367: a manager opens every branch of the home branch's chain, and no other", opts, async () => {
  const branch = (id, more) => db.collection("branches").doc(id).set({ branchName: id, createdAt: new Date(2026, 0, 1), ...more });
  await Promise.all([
    branch("t367-x", { retailChainId: "t367-other", branchCode: "990" }),
    branch("t367-alone", { branchCode: "991" }), branch("t367-alone2", { branchCode: "992" }),
  ]);
  const token = await marketing("t367-m1", ["t323-b1"], { manager: true });
  const first = await view(token, "campaigns", { branchId: undefined });
  assert.equal(first.manager, true);
  assert.equal(first.branches[0].id, "t323-b1"); // home first
  const mate = first.branches[1].id;
  assert.ok(["t323-a1", "t323-a2"].includes(mate));
  assert.equal(first.branches.length, 2); // two docs are one branch
  // The other branch answers as it does to its own staff.
  const staff = await marketing("t367-m2", ["t323-a1"]);
  for (const [action, more] of [["receipts", { campaignId: "t323-both" }], ["receipt", { receiptId: "t323-r2" }], ["spend", { campaignId: "t323-both", period: "all" }]]) {
    assert.deepEqual(await view(token, action, { ...more, branchId: "t323-a1" }), await view(staff, action, more));
    for (const branchId of ["t367-x", "t367-alone", "nope", undefined]) await refused(token, { action, ...more, branchId }, "not_your_branch");
  }
  const moved = await view(token, "campaigns", { branchId: mate });
  assert.deepEqual(moved.branches, first.branches);
  assert.deepEqual(moved.campaigns, (await view(staff, "campaigns")).campaigns);
  await refused(token, { action: "campaigns", branchId: "t367-x" }, "not_your_branch");
  await refused(token, { action: "receipt", receiptId: "t323-r5" }, "not_in_branch"); // of the branch that is open only

  // A branch opened after the list was kept, asked for by its id.
  await branch("t367-new", { retailChainId: "t323", branchCode: "993" });
  const grown = await view(token, "campaigns", { branchId: "t367-new" });
  assert.deepEqual(grown.branches.map((b) => b.id), ["t323-b1", ...grown.branches.slice(1).map((b) => b.id)]);
  assert.ok(grown.branches.some((b) => b.id === "t367-new"));

  // A home without a chain opens itself only; one that is gone opens nothing.
  const alone = await marketing("t367-m3", ["t367-alone"], { manager: true });
  assert.deepEqual((await view(alone, "campaigns", { branchId: undefined })).branches.map((b) => b.id), ["t367-alone"]);
  await refused(alone, { action: "campaigns", branchId: "t367-alone2" }, "not_your_branch");
  const gone = await marketing("t367-m4", ["t367-gone"], { manager: true });
  await refused(gone, { action: "campaigns", branchId: undefined }, "not_your_branch");
  await refused(gone, { action: "campaigns" }, "not_your_branch");

  // Only a real true counts, and staff again means one branch again.
  await refused(await marketing("t367-m5", ["t323-b1"], { manager: "true" }), { action: "campaigns" }, "not_your_branch");
  await db.collection("portal_people").doc("t367-m1").update({ manager: false });
  await refused(token, { action: "campaigns" }, "not_your_branch");
  for (const id of ["t367-x", "t367-alone", "t367-alone2", "t367-new"]) await db.collection("branches").doc(id).delete();
});

test("a changed branch, a new password and a stopped account count from the next call", opts, async () => {
  const uid = "t323-m7";
  const token = await marketing(uid, ["t323-a1"]);
  const ref = db.collection("portal_people").doc(uid);
  await view(token, "campaigns");
  await ref.update({ branchIds: ["t323-b1"] });
  await refused(token, { action: "campaigns" }, "not_your_branch");
  await view(token, "campaigns", { branchId: "t323-b1" });
  await ref.update({ branchIds: ["t323-a1"], credVersion: 2 });
  await refused(token, { action: "campaigns" }, "session_ended");
  for (const change of [{ credVersion: 1, status: "disabled" }, { status: "pending" }, { status: "approved", kind: "x" }]) {
    await ref.update(change);
    await refused(token, { action: "campaigns" }, "session_ended");
  }
});

test("nobody else gets in, and marketing gets into nothing else", opts, async () => {
  const token = await marketing("t323-m8", ["t323-a1"]);
  const claims = { role: "marketing", personId: "t323-m8", credVersion: 1 };
  for (const other of [rep(), boss(), idToken("t323-m8", { personId: "t323-m8" }), idToken("t323-m8", claims, "anonymous"),
    idToken("x", claims), idToken("p", { role: "partner", companySlug: "t323-acme" })]) {
    await refused(other, { action: "campaigns" }, "not_marketing");
  }
  assert.equal((await call("marketingView", { action: "campaigns" })).status, 401);
  assert.equal((await call("marketingView", { action: "campaigns" }, { token, check: false })).status, 401);
  assert.equal((await call("marketingView", { action: "constructor", branchId: "t323-a1" }, { token })).status, 400);

  const ask = { campaignId: "t323-both", branchName: NAMES.a1, branchId: "t323-a1", receiptId: "t323-r1", eventId: "t323-both" };
  for (const name of ["listBranchReceipts", "branchGiftSpend", "analyzeReceipt", "replaceReceipt", "recountReceipt", "deleteReceipt",
    "findAcceptedCopy", "checkReceiptDuplicate", "listCampaignBranches", "decrementCampaignPrize", "geminiGenerate", "sendWinnerWhatsApp"]) {
    for (const who of [token, idToken("t323-m8", { personId: "t323-m8" })]) {
      assert.equal((await call(name, ask, { token: who })).status, 403, name);
    }
  }
  assert.equal((await db.doc("receipts_transactions/t323-r1").get()).exists, true);
});

test("a rep and a portal see what they saw", opts, async () => {
  const ask = { campaignId: "t323-both", branchName: NAMES.a1, branchId: "t323-a1" };
  const portal = idToken("p", { role: "partner", companySlug: "t323-acme", partnerAccess: "read" });
  // By the campaign's own id and name; r6 (another id, this name) stays in the rep's list as before.
  for (const token of [rep(), portal]) {
    assert.deepEqual(ids(await ok("listBranchReceipts", ask, token)), ["t323-r1", "t323-r3", "t323-r4", "t323-r6", "t323-r8"]);
    assert.equal((await ok("branchGiftSpend", ask, token)).invoices, 3);
  }
  const stranger = idToken("p2", { role: "partner", companySlug: "t323-beta" });
  for (const name of ["listBranchReceipts", "branchGiftSpend"]) assert.equal((await call(name, ask, { token: stranger })).status, 403, name);
});

// ----------------------------------------------------------------- sign-up

async function authApi(path, body) {
  const res = await fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/accounts:${path}?key=fake`, {
    method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body),
  });
  return res.json();
}
async function phoneSignIn(phone) {
  const sent = await authApi("sendVerificationCode", { phoneNumber: phone, recaptchaToken: "x" });
  const all = await (await fetch(`${AUTH}/emulator/v1/projects/${PROJECT}/verificationCodes`)).json();
  const { code } = all.verificationCodes.filter((c) => c.sessionInfo === sent.sessionInfo).pop();
  return authApi("signInWithPhoneNumber", { sessionInfo: sent.sessionInfo, code });
}
const form = (more = {}) => ({ action: "submitMarketing", name: "منى السيد", password: PASS, branchId: "t323-a2", ...more });
const person = async (uid) => (await db.collection("portal_people").doc(uid).get()).data();

test("sign-up: pick a branch, wait, approved for the branch the super admin says", opts, async () => {
  const { chains } = await ok("portalJoin", { action: "branches" });
  const chain = chains.find((c) => c.id === "t323");
  assert.deepEqual([chain.nameEn, chain.branches.length], ["Test Chain", 2]); // no code needed, two docs are one branch
  assert.deepEqual(Object.keys(chain.branches[0]).sort(), ["id", "name"]);

  const user = await phoneSignIn("+201032300001");
  // TAG-367: nobody makes themself a manager.
  const send = (more, token = user.idToken) => ok("portalJoin", form({ manager: true, ...more }), token);
  assert.equal((await call("portalJoin", form(), { token: rep() })).status, 401);
  assert.equal((await send({ password: "12345678" })).reason, "weak_password");
  assert.equal((await send({ branchId: "nope" })).reason, "bad_branch");
  assert.equal(await person(user.localId), undefined);
  const first = await send();
  const second = await send({ branchId: "t323-b1", name: "منى أحمد" });
  assert.equal(second.requestId, first.requestId); // one waiting request a number
  assert.equal((await admin.auth().getUser(user.localId)).disabled, true);
  assert.equal(marketingTokenSpec(user.localId, await person(user.localId)), null);

  const { requests } = await ok("portalApprovals", { action: "list" }, boss());
  const row = requests.find((r) => r.id === first.requestId);
  assert.deepEqual([row.role, row.name, row.phone, row.branch.name, row.branch.chainName],
    ["marketing", "منى أحمد", "+201032300001", NAMES.b1, "Test Chain"]);
  const approve = (more) => call("portalApprovals", { action: "approve", requestId: first.requestId, ...more }, { token: boss() });
  assert.equal((await approve({ companySlugs: ["t323-acme"] })).status, 400);
  assert.equal((await approve({ branchIds: ["nope"] })).status, 404);
  assert.deepEqual((await approve({ branchIds: ["t323-a1"] })).result, { ok: true, accountUpdated: true });
  assert.deepEqual((await approve({ branchIds: ["t323-a1"] })).result, { ok: true, accountUpdated: true }); // sent again
  assert.equal((await approve()).status, 400); // the branch they asked for: another decision than the saved one
  const doc = await person(user.localId);
  assert.deepEqual([doc.kind, doc.status, doc.branchIds, doc.companies], ["marketing", "approved", ["t323-a1"], {}]);
  assert.equal(doc.manager, false);
  assert.deepEqual(await ok("portalJoin", { action: "status", requestId: second.requestId, track: second.track }),
    { ok: true, status: "approved", role: "marketing" });
  assert.equal((await send()).reason, "already_member");
  const spec = marketingTokenSpec(user.localId, doc);
  await view(idToken(spec.uid, spec.claims), "campaigns");

  // Not a company login.
  const login = await ok("partnerPortalLogin", { username: "01032300001", password: PASS, companySlug: "t323-acme", role: "brand_manager", personSessions: true });
  assert.equal(login.ok, false);

  await ok("portalApprovals", { action: "disable", personId: user.localId }, boss());
  await refused(idToken(spec.uid, spec.claims), { action: "campaigns" }, "session_ended");
  assert.equal((await send()).reason, "account_stopped");
});

test("a company person cannot become marketing; a refused one leaves nothing", opts, async () => {
  const company = await phoneSignIn("+201032300002");
  await db.collection("portal_people").doc(company.localId).set({ name: "شخص شركة", phone: "+201032300002", status: "approved", credVersion: 1, companies: { "t323-acme": { role: "agency_ops", access: "ops" } } });
  assert.equal((await ok("portalJoin", form(), company.idToken)).reason, "phone_in_use");
  assert.equal(marketingTokenSpec(company.localId, await person(company.localId)), null);

  const user = await phoneSignIn("+201032300003");
  const { requestId } = await ok("portalJoin", form(), user.idToken);
  await db.collection("companies").doc("t323-acme").set({ name: "أكمي" });
  const inv = await ok("portalInvite", { action: "create", companySlug: "t323-acme", role: "agency_ops" }, boss());
  const byLink = { action: "submit", token: inv.url.split("/join/")[1], name: "منى السيد", password: PASS };
  assert.equal((await ok("portalJoin", byLink, user.idToken)).reason, "phone_in_use");
  await ok("portalApprovals", { action: "reject", requestId }, boss());
  assert.equal(await person(user.localId), undefined);
  await assert.rejects(admin.auth().getUser(user.localId), { code: "auth/user-not-found" });
});
