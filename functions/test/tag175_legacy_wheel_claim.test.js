// TAG-175: a wheel claim where the device picked the gift. It is logged, and
// refused only when system_settings/claims.rejectLegacyWheel is on.
const test = require("node:test");
const assert = require("node:assert");
const { applyCampaignPrizeClaim } = require("../security_functions")._testing;

const SWITCH = "system_settings/claims";

function fakeDb(docs) {
  const store = new Map(Object.entries(docs).map(([k, v]) => [k, JSON.parse(JSON.stringify(v))]));
  const reads = [];
  const snapOf = (r) => ({ exists: store.has(r.path), data: () => store.get(r.path), id: r.id, ref: r });
  const ref = (path) => {
    const r = { path, id: path.split("/").pop() };
    r.get = async () => {
      reads.push(path);
      if (store.get(path) === "unreadable") throw new Error("unavailable");
      return snapOf(r);
    };
    return r;
  };
  const collection = (name) => {
    const q = { doc: (id) => ref(`${name}/${id}`), where: () => q, _query: true, _run: () => [] };
    return q;
  };
  return {
    store, reads, collection,
    runTransaction: async (fn) => fn({
      get: async (r) => (r._query ? { docs: r._run() } : snapOf(r)),
      update: (r, d) => store.set(r.path, Object.assign({}, store.get(r.path), d)),
      set: (r, d) => store.set(r.path, Object.assign({}, store.get(r.path) || {}, d)),
    }),
  };
}

const row = (giftId, branchId, rem = 5) => ({
  giftId, name: `هدية ${giftId}`, giftType: "product", unitValue: 0, branchId, remainingQuantity: rem,
});
const docs = ({ on, event = {}, receipt = {} } = {}) => Object.assign({
  "events/E": Object.assign({
    companySlug: "x", isActive: true, gameType: "wheel", allowMultipleChances: false, maxChancesPerReceipt: 1,
    balanceMode: "campaign_only", allocatedPrizes: [row("gold", "b1"), row("cup", "b1")],
  }, event),
  "receipts_transactions/r1": Object.assign({
    campaignId: "E", submittedByUid: "u1", branch_id: "b1", chances_earned: 1,
    customerName: "عميل سري", customerPhone: "01000000000",
  }, receipt),
}, on === undefined ? {} : { [SWITCH]: on });

const rep = { anonymous: true, uid: "u1", role: "anonymous" };
const claim = (db, { gameType = "wheel", actor = rep, prize = "هدية gold", wheelPick = false } = {}) =>
  applyCampaignPrizeClaim(db, {
    eventId: "E", receiptId: "r1", actor, randomIndex: () => 0,
    decrements: [Object.assign({ prizeIdentifier: prize, branchId: "b1", count: 1, gameType },
      wheelPick ? { wheelPick: true, spinIndex: 0, candidates: [] } : {})],
    receiptPatch: {
      game_played: true, prizes_won: [prize], remaining_chances: 0,
      claimed_gifts: [{ giftId: "", giftName: prize, quantity: 1, unitValue: 0, isVoucher: false }],
    },
  });
const goldLeft = (db) => db.store.get("events/E").allocatedPrizes[0].remainingQuantity;

/** Runs fn and returns the legacy_wheel_claim lines it logged. */
async function logged(t, fn) {
  const lines = [];
  const mock = t.mock.method(console, "warn", (line) => lines.push(String(line)));
  try {
    await fn();
  } finally {
    mock.mock.restore();
  }
  return lines.filter((l) => l.includes("legacy_wheel_claim"));
}

const refused = (err) => {
  assert.strictEqual(err.code, "failed-precondition");
  assert.strictEqual(err.details.reason, "legacy_wheel_rejected");
  assert.match(err.message, /حدّث التطبيق أو الصفحة/);
  return true;
};

const campaigns = {
  "branch stock": { strict: true, event: {} },
  "all branches": { strict: false, event: { isAllBranches: true, allocatedPrizes: [row("gold", ""), row("cup", "")] } },
};

for (const [name, { strict, event }] of Object.entries(campaigns)) {
  test(`${name}: switch off, the claim goes through and is logged without customer data`, async (t) => {
    const db = fakeDb(docs({ event }));
    const lines = await logged(t, () => claim(db));
    assert.strictEqual(goldLeft(db), 4);
    assert.strictEqual(db.store.get("receipts_transactions/r1").claimed_gifts[0].giftId, "gold");
    assert.strictEqual(lines.length, 1);
    assert.deepStrictEqual(JSON.parse(lines[0]), {
      severity: "WARNING", fn: "decrementCampaignPrize", event: "legacy_wheel_claim",
      eventId: "E", receiptId: "r1", uid: "u1", gameType: "wheel", strictBranchStock: strict, role: "anonymous",
    });
  });

  test(`${name}: switch on, the claim is refused and nothing is written`, async (t) => {
    const db = fakeDb(docs({ on: { rejectLegacyWheel: true }, event }));
    const before = JSON.stringify([...db.store]);
    const lines = await logged(t, () => assert.rejects(claim(db), refused));
    assert.strictEqual(JSON.stringify([...db.store]), before);
    assert.strictEqual(lines.length, 0);
  });
}

test("the switch counts as off when it is false, has another value or cannot be read", async () => {
  for (const on of [{ rejectLegacyWheel: false }, { rejectLegacyWheel: "true" }, {}, "unreadable"]) {
    const db = fakeDb(docs({ on }));
    await claim(db);
    assert.strictEqual(goldLeft(db), 4);
    // Its own read, and the one of the stock queue switch (TAG-218).
    assert.deepStrictEqual(db.reads, [SWITCH, SWITCH]);
  }
});

test("other claims in a wheel campaign work with the switch on, unlogged and without its read", async (t) => {
  const others = [
    { gameType: "claim" }, { gameType: "directGift" }, { gameType: "scratch" },
    { gameType: "whatsapp", actor: { system: true, uid: "wa" } }, { wheelPick: true },
  ];
  for (const other of others) {
    const db = fakeDb(docs({ on: { rejectLegacyWheel: true } }));
    const lines = await logged(t, () => claim(db, other));
    assert.strictEqual(goldLeft(db), 4, JSON.stringify(other));
    assert.strictEqual(lines.length, 0);
    assert.deepStrictEqual(db.reads, [SWITCH]); // the stock queue switch (TAG-218)
  }
});

test("staff are never refused, and are logged", async (t) => {
  const db = fakeDb(docs({ on: { rejectLegacyWheel: true } }));
  const lines = await logged(t, () => claim(db, { actor: { staff: true, uid: "a1", role: "admin" } }));
  assert.strictEqual(goldLeft(db), 4);
  assert.strictEqual(JSON.parse(lines[0]).role, "admin");
});

test("a campaign without stock rows is not a legacy claim", async (t) => {
  const db = fakeDb(docs({ on: { rejectLegacyWheel: true }, event: { allocatedPrizes: [] } }));
  const lines = await logged(t, () => assert.rejects(claim(db), (err) => {
    assert.notStrictEqual(err.details && err.details.reason, "legacy_wheel_rejected");
    return true;
  }));
  assert.strictEqual(lines.length, 0);
});

test("a receipt already paid still answers already_claimed with the switch on", async () => {
  const db = fakeDb(docs({ on: { rejectLegacyWheel: true }, receipt: { claimedAt: 1, game_played: true, remaining_chances: 0 } }));
  await assert.rejects(claim(db), (err) => err.details.reason === "already_claimed");
});

test("a gift id sent by the device stays as it is", async () => {
  const db = fakeDb(docs());
  await applyCampaignPrizeClaim(db, {
    eventId: "E", receiptId: "r1", actor: rep,
    decrements: [{ prizeIdentifier: "gold", branchId: "b1", count: 1, gameType: "directGift" }],
    receiptPatch: { claimed_gifts: [{ giftId: "gold", giftName: "الذهب", quantity: 1 }] },
  });
  const gifts = db.store.get("receipts_transactions/r1").claimed_gifts;
  assert.deepStrictEqual(gifts, [{ giftId: "gold", giftName: "الذهب", quantity: 1 }]);
});
