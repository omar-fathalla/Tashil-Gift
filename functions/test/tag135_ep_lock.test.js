/**
 * TAG-135: a campaign user (/ep/ custom login, token lockedEventId) may use
 * decrementCampaignPrize, replaceReceipt and updateBranchAllocations only for
 * its own campaign. The company ops user is unchanged.
 */
const test = require("node:test");
const assert = require("node:assert");
const { fakeDb } = require("./support/fake_firestore");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;
const { updateBranchAllocationsHandler, _test: alloc } = require("../branch_allocations");
const { replaceReceiptHandler } = require("../receipt_replace");

const custom = { firebase: { sign_in_provider: "custom" } };
const CAMP = { ...custom, role: "partner", companySlug: "acme", partnerAccess: "ops", lockedEventId: "A" };
const OPS = { ...custom, role: "partner", companySlug: "acme", partnerAccess: "ops" };

const prize = (giftId, name) => ({ giftId, name, branchName: "B1", allocatedQuantity: 10, remainingQuantity: 10, giftType: "product", unitValue: 0 });

function db() {
  return fakeDb({
    "events/A": { companySlug: "acme", isActive: true, eventName: "A", allocatedPrizes: [prize("gA", "Mug")] },
    "events/B": { companySlug: "acme", isActive: true, eventName: "B", allocatedPrizes: [prize("gB", "Cap")] },
  });
}
const denied = (e) => e.code === "permission-denied";

// ------------------------------------------------------------ decrementCampaignPrize

test("claim: campaign user is refused on another campaign of the same company", async () => {
  const d = db();
  const claim = (eventId, token) => applyCampaignPrizeClaim(d, {
    eventId, receiptId: "r1", decrements: [], receiptPatch: { handed_over_confirmed: true },
    actor: { partner: true, uid: "p", token },
  });
  await assert.rejects(claim("B", CAMP), denied);
  // Own campaign passes the lock (then fails later only because r1 doesn't exist).
  await assert.rejects(claim("A", CAMP), (e) => !denied(e));
  await assert.rejects(claim("B", OPS), (e) => !denied(e));
});

// ------------------------------------------------------------ updateBranchAllocations

const allocReq = (token, data) => ({ auth: { uid: "p", token }, rawRequest: { headers: {} }, data: { companySlug: "acme", ...data } });

test("allocations: lockedEventOf only for partners", () => {
  assert.equal(alloc.lockedEventOf(allocReq(CAMP, {})), "A");
  assert.equal(alloc.lockedEventOf(allocReq(OPS, {})), "");
  assert.equal(alloc.lockedEventOf(allocReq({ role: "admin", lockedEventId: "A" }, {})), "");
});

test("allocations bulk: another campaign refused; own campaign saved", async () => {
  const d = db();
  await assert.rejects(updateBranchAllocationsHandler(d, allocReq(CAMP, {
    action: "bulk", events: [{ eventId: "B", allocatedPrizes: [prize("gB", "Cap")] }],
  })), denied);
  await assert.rejects(updateBranchAllocationsHandler(d, allocReq(CAMP, {
    action: "bulk", events: [{ eventId: "A", allocatedPrizes: [prize("gA", "Mug")] }, { eventId: "B", allocatedPrizes: [prize("gB", "Cap")] }],
  })), denied);
  const r = await updateBranchAllocationsHandler(d, allocReq(CAMP, {
    action: "bulk", events: [{ eventId: "A", allocatedPrizes: [prize("gA", "Mug")] }],
  }));
  assert.equal(r.ok, true);
});

const move = (giftId) => ({ movementType: "branch_allocation", giftId, giftName: "x", quantityChange: 1, previousTotal: 0, newTotal: 1, previousAvailable: 0, newAvailable: 1, reference: "", notes: "" });

test("allocations bulk (review a3f11a77 #1): campaign user logs movements only for its campaign's gifts, tagged with it", async () => {
  const m = (g) => ({ ...move(g), movementType: "branch_allocation_increase" });
  const d = db();
  await assert.rejects(updateBranchAllocationsHandler(d, allocReq(CAMP, {
    action: "bulk", events: [{ eventId: "A", allocatedPrizes: [prize("gA", "Mug")] }], movements: [m("gB")],
  })), denied);
  const r = await updateBranchAllocationsHandler(d, allocReq(CAMP, {
    action: "bulk", events: [{ eventId: "A", allocatedPrizes: [prize("gA", "Mug")] }], movements: [m("gA"), m("mug")],
  }));
  assert.equal(r.movements, 2);
  const logged = [...d.store.entries()].filter(([k]) => k.startsWith("gift_stock_movements/")).map(([, v]) => v);
  assert.equal(logged.length, 2);
  assert.ok(logged.every((x) => x.eventId === "A"));
  // Company ops user: unchanged (any gift, no eventId tag).
  const d2 = db();
  await updateBranchAllocationsHandler(d2, allocReq(OPS, {
    action: "bulk", events: [{ eventId: "A", allocatedPrizes: [prize("gA", "Mug")] }], movements: [m("gB")],
  }));
  const logged2 = [...d2.store.entries()].filter(([k]) => k.startsWith("gift_stock_movements/")).map(([, v]) => v);
  assert.equal(logged2.length, 1);
  assert.equal(logged2[0].eventId, undefined);
});

test("allocations settlement: another campaign refused; own campaign logged under its id", async () => {
  const st = { branchSnapshots: {}, campaignName: "A", cycleTitle: "t", settledBy: "p", totalAllocatedBefore: 0, totalClaimed: 0, totalReturned: 0, newAllocatedStock: 0 };
  const d = db();
  await assert.rejects(updateBranchAllocationsHandler(d, allocReq(CAMP, {
    action: "settlement", eventId: "B", allocatedPrizes: [prize("gB", "Cap")], settlement: st, movement: move("B"),
  })), denied);
  await updateBranchAllocationsHandler(d, allocReq(CAMP, {
    action: "settlement", eventId: "A", allocatedPrizes: [prize("gA", "Mug")], settlement: st, movement: { ...move("gB"), movementType: "settlement_cycle" },
  }));
  const logged = [...d.store.entries()].filter(([k]) => k.startsWith("gift_stock_movements/")).map(([, v]) => v);
  assert.equal(logged.length, 1);
  assert.equal(logged[0].giftId, "A");
  assert.equal(logged[0].eventId, "A");
});

// ------------------------------------------------------------ replaceReceipt

test("replaceReceipt: campaign user refused for another campaign", async () => {
  const ev = { companySlug: "acme", isActive: true };
  const mk = () => ({
    collection: (n) => n === "events"
      ? { doc: () => ({ get: async () => ({ exists: true, data: () => ev }) }) }
      : n === "rateLimits" ? { doc: () => ({}) }
      : { doc: (id) => ({ id, path: `receipts_transactions/${id}`, get: async () => ({ exists: false }) }) },
    runTransaction: async (fn) => fn({ get: async (r) => (r.get ? r.get() : { exists: false }), set: () => {}, update: () => {} }),
  });
  const req = (campaignId, token) => ({
    app: {}, auth: { uid: "p", token }, rawRequest: { headers: {} },
    data: { campaignId, receiptNumber: "1/2", receipt: { receipt_number: "1/2", campaignId, companySlug: "acme", status: "accepted", is_valid: true, total_value: 1, game_played: false, prize_won: null } },
  });
  await assert.rejects(replaceReceiptHandler(mk(), req("B", CAMP)), denied);
  const own = await replaceReceiptHandler(mk(), req("A", CAMP));
  assert.equal(own.mode, "create");
  const ops = await replaceReceiptHandler(mk(), req("B", OPS));
  assert.equal(ops.mode, "create");
});

// ------------------------------------------------------------ switch script

test("ep_lock_switch: show/on/off, both refused, production needs --approved-by", async () => {
  const { plan, run, SWITCH } = require("../scripts/ep_lock_switch");
  assert.equal(plan(["--project", "tashil-gift-dev"], "tashil-gift-dev"), "show");
  assert.equal(plan(["--on"], "tashil-gift-dev"), "on");
  assert.equal(plan(["--off"], "demo-x"), "off");
  assert.throws(() => plan(["--on", "--off"], "tashil-gift-dev"), /not both/);
  assert.throws(() => plan(["--on"], "tashil-gift"), /approved-by/);
  assert.equal(plan(["--on", "--approved-by", "Mohamed"], "tashil-gift"), "on");
  assert.equal(plan([], "tashil-gift"), "show");
  const d = fakeDb({});
  assert.equal(await run(d, "show"), "OFF");
  assert.equal(await run(d, "on", { by: "t" }), "ON");
  assert.equal(d.store.get(SWITCH).on, true);
  assert.equal(await run(d, "off"), "OFF");
  assert.equal(d.store.has(SWITCH), false);
});

// TAG-144: main() must go through ../admin_sdk (firebase-admin@14 has no
// admin.firestore()), and must not write without --on/--off.
test("ep_lock_switch main: uses the sdk it is given; show writes nothing", async () => {
  const { main, SWITCH } = require("../scripts/ep_lock_switch");
  const d = fakeDb({});
  const calls = { init: [], firestore: 0 };
  const sdk = {
    initializeApp: (o) => calls.init.push(o),
    firestore: () => {
      calls.firestore += 1;
      return d;
    },
  };
  const shown = await main(["node", "x", "--project", "demo-x"], sdk);
  assert.deepEqual(shown, { project: "demo-x", mode: "show", state: "OFF" });
  assert.equal(d.store.has(SWITCH), false);
  const on = await main(["node", "x", "--project", "demo-x", "--on"], sdk);
  assert.equal(on.state, "ON");
  assert.equal(d.store.get(SWITCH).on, true);
  assert.deepEqual(calls.init, [{ projectId: "demo-x" }, { projectId: "demo-x" }]);
  assert.equal(calls.firestore, 2);
  const off = await main(["node", "x", "--project", "demo-x", "--off"], sdk);
  assert.equal(off.state, "OFF");
  assert.equal(d.store.has(SWITCH), false);
});

test("ep_lock_switch main: default sdk is ../admin_sdk (no firebase-admin namespace)", () => {
  const src = require("node:fs").readFileSync(require.resolve("../scripts/ep_lock_switch"), "utf8");
  assert.match(src, /require\("\.\.\/admin_sdk"\)/);
  assert.doesNotMatch(src, /require\("firebase-admin"\)/);
  assert.equal(typeof require("../admin_sdk").firestore, "function");
});
