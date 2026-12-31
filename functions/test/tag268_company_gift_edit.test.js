/**
 * TAG-268: a gift of the catalog is edited or deleted on the server, together
 * with the campaigns that use it. The TAG-100 / TAG-115 cases moved here from
 * test/delete_gift_cascade_test.dart with the code.
 */
const test = require("node:test");
const assert = require("node:assert");
const { fakeDb } = require("./support/fake_firestore");
const { updateCompanyGiftHandler, deleteCompanyGiftHandler, editGiftIn, removeGiftFrom } = require("../company_gift_edit");

const card = "كارت مشتريات 100 جنيه (تجربة)";
const qa = "هدية QA-06";
const link = (giftId, giftName, quantity = 1) => ({ giftId, giftName, quantity, unitValue: 100, giftType: "voucher" });
const label = (links) => links.map((g) => (g.quantity > 1 ? `${g.quantity}x ${g.giftName}` : g.giftName)).join(" + ");
const rule = (id, links, legacy = {}) => ({
  id, ruleTitle: id, conditionType: "by_spend", minSpend: 150, linkedGifts: links,
  linkedGiftId: legacy.id ?? (links[0] ? links[0].giftId : ""), linkedGiftName: legacy.name ?? label(links),
});
const row = (giftId, name, branchId = "", left = 10) => ({
  giftId, name, allocatedQuantity: 10, remainingQuantity: left, branchId, branchName: branchId && `فرع ${branchId}`,
});
const QA = { id: "qa06", name: qa, allowName: true };
const CARD = { id: "card", name: card, allowName: true };
const ids = (rows) => rows.map((p) => p.giftId);

const admin = { uid: "admin-1", token: { role: "admin", email: "a@example.com" } };
const run = (handler) => (db, data, auth = admin) => handler(db, { auth, data });
const update = run(updateCompanyGiftHandler), remove = run(deleteCompanyGiftHandler);

const catalog = () => ({
  "company_gifts/qa06": { companySlug: "devco-choco", giftName: qa, name: qa, totalQuantity: 10, availableQuantity: 10, unitValue: 5 },
  "company_gifts/card": { companySlug: "devco-choco", giftName: card, totalQuantity: 10, availableQuantity: 10 },
});
const event = (fields) => ({ companySlug: "devco-choco", eventName: "حملة", isActive: true, stockRev: 3, ...fields });
// TAG-364: only a campaign that has not opened lets its gift go.
const later = (fields) => event({ startDate: new Date(Date.now() + 5 * 86400000), ...fields });
const waiting = (key, n, entry, bucket = "b_a") => ({ bucket, units: n, sinceMs: 1, used: { [key]: { n, ...entry } } });
const movements = (db) => [...db.store].filter(([k]) => k.startsWith("gift_stock_movements/")).map(([, v]) => v);

test("remove: the rule stays with its other gift, whichever of the two goes", () => {
  const data = { promotionalRules: [rule("r", [link("card", card), link("qa06", qa, 2), link("v25", "فاوتشر 25")])],
    allocatedPrizes: [row("card", card), row("qa06", qa)] };
  const a = removeGiftFrom(data, QA);
  assert.deepStrictEqual(ids(a.promotionalRules[0].linkedGifts), ["card", "v25"]);
  assert.equal(a.promotionalRules[0].linkedGiftId, "card");
  assert.equal(a.promotionalRules[0].minSpend, 150);
  assert.deepStrictEqual(ids(a.allocatedPrizes), ["card"]);
  assert.equal(a.lostAllRules, false);
  const b = removeGiftFrom(data, CARD);
  assert.equal(b.promotionalRules[0].linkedGiftId, "qa06");
  assert.equal(b.promotionalRules[0].linkedGiftName, `2x ${qa} + فاوتشر 25`);
});

test("remove: part of a name, an empty name or another id never matches", () => {
  const data = {
    promotionalRules: [rule("linked", [link("", "كارت مشتريات 100 جنيه")]), rule("legacy", [], { id: "", name: "كارت مشتريات 100 جنيه" }),
      rule("unnamed", [], { id: "", name: "" }), rule("unnamedLink", [link("", "")])],
    allocatedPrizes: [row("", "كارت مشتريات 100 جنيه"), row("card100", "كارت مشتريات 100 جنيه"), row("", ""), row("", "  ")],
  };
  assert.equal(removeGiftFrom(data, { id: "kart", name: "كارت", allowName: true }), null);
  assert.equal(removeGiftFrom(data, { id: "x", name: "", allowName: true }), null);
  const other = removeGiftFrom({ allocatedPrizes: [row("", "هديه qa-06"), row("other", qa)] }, QA);
  assert.deepStrictEqual(ids(other.allocatedPrizes), ["other"], "ة/ه and case are one; another id is another gift");
  const noCompany = removeGiftFrom({ allocatedPrizes: [row("", qa), row("qa06", qa)] }, { ...QA, allowName: false });
  assert.deepStrictEqual(ids(noCompany.allocatedPrizes), [""]);
});

test("remove: a rule goes with its last gift only, and a choice rule keeps its other choices", () => {
  const r = removeGiftFrom({ promotionalRules: [
    rule("modern", [link("qa06", qa)]), rule("legacy", [], { id: "qa06", name: qa }), rule("other", [link("card", card)]),
    { id: "choice", rewardOptions: [link("qa06", qa), link("card", card)] },
    { id: "one-choice", rewardOptions: [link("qa06", qa)] },
  ] }, QA);
  assert.deepStrictEqual(r.promotionalRules.map((x) => x.id), ["other", "choice"]);
  assert.deepStrictEqual(ids(r.promotionalRules[1].rewardOptions), ["card"]);
  assert.equal(removeGiftFrom({ promotionalRules: [rule("m", [link("qa06", qa)])] }, QA).lostAllRules, true);
  assert.equal(removeGiftFrom({ allocatedPrizes: [row("qa06", qa)] }, QA).lostAllRules, false, "it never had rules");
});

test("edit: a row and a link without an id follow the OLD name; another gift with the new name does not change", () => {
  const data = {
    allocatedPrizes: [row("", qa), row("qa06", "اسم قديم جدا"), row("", "الاسم الجديد"), row("card", qa)],
    promotionalRules: [rule("r", [link("", qa, 2), link("card", card)]), rule("legacy", [], { id: "", name: qa }),
      { ...rule("named", [link("qa06", qa)]), linkedGiftName: "كلام الأدمن" },
      { id: "c", rewardOptions: [{ ...link("qa06", qa), label: qa }, { ...link("qa06", qa), label: "اختار الشنطة" }] }],
  };
  const out = editGiftIn(data, QA, { name: "الاسم الجديد الكامل", imageUrl: "https://x/y.png" });
  assert.deepStrictEqual(out.allocatedPrizes.map((p) => p.name), ["الاسم الجديد الكامل", "الاسم الجديد الكامل", "الاسم الجديد", qa]);
  assert.deepStrictEqual(out.allocatedPrizes.map((p) => p.imageUrl), ["https://x/y.png", "https://x/y.png", undefined, undefined]);
  const [r, legacy, named, c] = out.promotionalRules;
  assert.equal(r.linkedGiftName, `2x الاسم الجديد الكامل + ${card}`);
  assert.equal(legacy.linkedGiftName, "الاسم الجديد الكامل");
  assert.equal(named.linkedGiftName, "كلام الأدمن", "a label written by hand stays");
  assert.deepStrictEqual(c.rewardOptions.map((o) => o.label), ["الاسم الجديد الكامل", "اختار الشنطة"]);
  // Nothing but the name and the picture moves.
  assert.deepStrictEqual({ ...out.allocatedPrizes[0], name: qa, imageUrl: undefined }, { ...data.allocatedPrizes[0], imageUrl: undefined });
  assert.equal(editGiftIn(data, QA, { name: "", imageUrl: "" }), null);
});

test("rename: gift and campaigns change together, and waiting counts are not lost with the row's old name", async () => {
  const db = fakeDb({
    ...catalog(),
    "events/e1": event({ allocatedPrizes: [row("", qa, "a"), row("card", card, "a")], promotionalRules: [rule("r", [link("", qa)])] }),
    "events/e1/stock_used/b_a": waiting(`g:${qa.toLowerCase()}#0`, 3, { giftId: "", name: qa, branchId: "a", branchName: "فرع a" }),
    "events/untouched": event({ allocatedPrizes: [row("card", card, "a")] }),
    "events/foreign": event({ companySlug: "other-co", allocatedPrizes: [row("", qa)] }),
  });
  const r = await update(db, { giftId: "qa06", giftName: " هدية جديدة ", unitValue: 7 });
  assert.deepStrictEqual(r, { ok: true, campaigns: ["e1"] });
  const e = db.store.get("events/e1");
  assert.equal(e.allocatedPrizes[0].name, "هدية جديدة");
  assert.equal(e.allocatedPrizes[0].remainingQuantity, 7, "10 less the 3 that waited");
  assert.equal(e.promotionalRules[0].linkedGifts[0].giftName, "هدية جديدة");
  assert.equal(e.stockRev, 4);
  assert.equal(db.store.get("events/e1/stock_used/b_a").units, 0);
  assert.equal(db.store.get("events/untouched").stockRev, 3);
  assert.equal(db.store.get("events/foreign").allocatedPrizes[0].name, qa);
  const g = db.store.get("company_gifts/qa06");
  assert.deepStrictEqual([g.giftName, g.name, g.unitValue], ["هدية جديدة", "هدية جديدة", 7]);
});

test("picture: added and removed; saving the same values does not write the campaign", async () => {
  const db = fakeDb({ ...catalog(), "events/e1": event({ allocatedPrizes: [row("qa06", qa, "a")] }) });
  await update(db, { giftId: "qa06", giftName: qa, unitValue: 5 });
  assert.equal(db.store.get("events/e1").stockRev, 3);
  assert.equal("promotionalRules" in db.store.get("events/e1"), false);
  await update(db, { giftId: "qa06", imageUrl: "https://x/y.png" });
  assert.equal(db.store.get("events/e1").allocatedPrizes[0].imageUrl, "https://x/y.png");
  await update(db, { giftId: "qa06", removeImage: true });
  assert.equal("imageUrl" in db.store.get("events/e1").allocatedPrizes[0], false);
  assert.equal("imageUrl" in db.store.get("company_gifts/qa06"), false);
  assert.equal("promotionalRules" in db.store.get("events/e1"), false, "a field the campaign lacks is not created");
});

test("delete: the other gift stays as it was, and the log keeps what was removed", async () => {
  const db = fakeDb({
    ...catalog(),
    "events/live": later({ allocatedPrizes: [row("card", card, "a", 8), row("qa06", qa, "a")],
      promotionalRules: [rule("r", [link("card", card), link("qa06", qa)])] }),
  });
  const r = await remove(db, { giftId: "qa06" });
  assert.deepStrictEqual(r, { ok: true, deleted: true, campaigns: ["live"], stopped: [] });
  const e = db.store.get("events/live");
  assert.deepStrictEqual(e.allocatedPrizes.map((p) => [p.giftId, p.remainingQuantity]), [["card", 8]]);
  assert.equal(e.isActive, true);
  assert.equal("pausedManually" in e, false);
  assert.equal(e.stockRev, 4);
  assert.equal(db.store.has("company_gifts/qa06"), false);
  const [m] = movements(db);
  assert.equal(m.movementType, "gift_deleted");
  assert.deepStrictEqual(m.removedRows, [{ eventId: "live", branchId: "a", branchName: "فرع a", allocatedQuantity: 10, remainingQuantity: 10 }]);
  // Twice (two tabs): nothing more is written.
  assert.deepStrictEqual(await remove(db, { giftId: "qa06" }), { ok: true, deleted: false, campaigns: [], stopped: [] });
  assert.equal(movements(db).length, 1);
});

test("delete: the last rule losing its last gift stops the campaign, marked paused by the admin (TAG-115)", async () => {
  const db = fakeDb({
    ...catalog(),
    "events/only": later({ promotionalRules: [rule("r", [link("qa06", qa)])], allocatedPrizes: [row("qa06", qa)] }),
    "events/two": later({ promotionalRules: [rule("r", [link("qa06", qa)]), rule("c", [link("card", card)])] }),
    "events/ruleFree": later({ allocatedPrizes: [row("qa06", qa), row("card", card)] }),
  });
  const r = await remove(db, { giftId: "qa06" });
  assert.deepStrictEqual(r.stopped, ["only"]);
  const only = db.store.get("events/only");
  assert.deepStrictEqual([only.isActive, only.pausedManually, only.statusReason, only.statusUpdatedBy], [false, true, "gift_deleted", "admin-1"]);
  assert.ok(only.statusUpdatedAt);
  for (const id of ["two", "ruleFree"]) {
    assert.equal(db.store.get(`events/${id}`).isActive, true);
    assert.equal("statusReason" in db.store.get(`events/${id}`), false);
  }
});

test("TAG-364: a gift of a campaign that has started, running or over, is not deleted, and nothing changes", async () => {
  const day = 86400000, at = (d) => new Date(Date.now() + d * day);
  const used = { allocatedPrizes: [row("qa06", qa, "a")] };
  const started = {
    running: event({ ...used, startDate: at(-3), endDate: at(3) }),
    today: event({ ...used, startDate: new Date() }),
    over: event({ ...used, isActive: false, startDate: at(-30), endDate: at(-9) }),
    noDates: event(used),
    onlyInRule: event({ startDate: at(-3), promotionalRules: [rule("r", [link("qa06", qa), link("card", card)])] }),
    onlyAChoice: event({ startDate: at(-3), promotionalRules: [{ id: "c", rewardOptions: [link("qa06", qa), link("card", card)] }] }),
    byName: event({ startDate: at(-3), allocatedPrizes: [row("", qa, "a")] }),
    movedLater: later({ allocatedPrizes: [row("qa06", qa, "a", 9)] }),
  };
  for (const [id, data] of Object.entries(started)) {
    const db = fakeDb({ ...catalog(), [`events/${id}`]: { ...data, eventName: `حملة ${id}` }, "events/next": later(used) });
    const before = JSON.stringify([...db.store]);
    await assert.rejects(() => remove(db, { giftId: "qa06" }), (e) => {
      assert.equal(e.code, "failed-precondition", id);
      assert.deepStrictEqual(e.details, { reason: "gift_in_started_campaign", campaigns: [id] });
      assert.match(e.message, new RegExp(`«حملة ${id}».*أرصدة الفروع`));
      return true;
    });
    assert.equal(JSON.stringify([...db.store]), before, id);
  }
  const waits = fakeDb({ ...catalog(), "events/w": later(used),
    "events/w/stock_used/b_a": waiting("g:qa06#0", 1, { giftId: "qa06", branchId: "a" }) });
  await assert.rejects(() => remove(waits, { giftId: "qa06" }), { code: "failed-precondition" });

  const many = fakeDb({ ...catalog(), ...Object.fromEntries([1, 2, 3, 4, 5, 6, 7].map((n) => [`events/m${n}`, event({ ...used, eventName: `م${n}` })])) });
  await assert.rejects(() => remove(many, { giftId: "qa06" }), /«م5» و2 كمان/);
});

test("TAG-364: a gift in no campaign, or only beside one that started without it, is deleted", async () => {
  const db = fakeDb({ ...catalog(), "events/running": event({ startDate: new Date(0), allocatedPrizes: [row("card", card, "a"), row("other", qa)] }),
    "events/foreign": event({ companySlug: "other-co", allocatedPrizes: [row("", qa)] }) });
  assert.deepStrictEqual(await remove(db, { giftId: "qa06" }), { ok: true, deleted: true, campaigns: [], stopped: [] });
  assert.equal(db.store.get("events/running").stockRev, 3);
});

test("admins only, and bad input is refused before anything is read", async () => {
  const db = fakeDb({ ...catalog(), "events/e1": event({ allocatedPrizes: [row("qa06", qa)] }) });
  const before = JSON.stringify([...db.store]);
  const who = [
    undefined, { uid: "x", token: {} },
    { uid: "rep", token: { firebase: { sign_in_provider: "anonymous" } } },
    { uid: "anon", token: { role: "admin", firebase: { sign_in_provider: "anonymous" } } },
    { uid: "ops", token: { role: "partner", partnerAccess: "ops", companySlug: "devco-choco" } },
    { uid: "sup", token: { role: "company_supervisor", companySlug: "devco-choco" } },
  ];
  for (const auth of who) {
    for (const call of [() => updateCompanyGiftHandler(db, { auth, data: { giftId: "qa06", giftName: "x" } }),
      () => deleteCompanyGiftHandler(db, { auth, data: { giftId: "qa06" } })]) {
      await assert.rejects(call, (e) => ["unauthenticated", "permission-denied"].includes(e.code));
    }
  }
  for (const data of [{}, { giftId: "a/b", giftName: "x" }, { giftId: "qa06" }, { giftId: "qa06", giftName: "x".repeat(301) },
    { giftId: "qa06", unitValue: -1 }, { giftId: "qa06", unitValue: "5" }, { giftId: "qa06", imageUrl: "javascript:alert(1)" }]) {
    await assert.rejects(() => update(db, data), { code: "invalid-argument" });
  }
  await assert.rejects(() => update(db, { giftId: "ghost", giftName: "x" }), { code: "not-found" });
  assert.equal(JSON.stringify([...db.store]), before);
});
