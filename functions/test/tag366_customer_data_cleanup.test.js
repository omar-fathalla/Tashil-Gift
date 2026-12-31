/** TAG-366: who may be touched, decided without a database. */
const test = require("node:test");
const assert = require("node:assert/strict");
const c = require("../customer_data_cleanup");
const { plan } = require("../scripts/customer_data_cleanup");

const at = (iso) => Date.parse(iso);
const stopped = (endDate) => ({ isActive: false, startDate: new Date("2025-11-01T10:00:00Z"), endDate: new Date(endDate) });

test("due at midnight in Cairo after the same day one year later, not a minute before", () => {
  const ev = stopped("2025-12-31T10:00:00Z");
  assert.equal(new Date(c.dueAtMs(ev)).toISOString(), "2026-12-31T22:00:00.000Z");
  assert.equal(c.isDue(ev, at("2026-12-31T21:59:00Z")), false);
  assert.equal(c.isDue(ev, at("2026-12-31T22:00:00Z")), true);
  // 29 February has no same day a year later: the day after it.
  assert.equal(c.isDue(stopped("2028-02-29T10:00:00Z"), at("2029-03-01T10:00:00Z")), false);
  assert.equal(c.isDue(stopped("2028-02-29T10:00:00Z"), at("2029-03-02T10:00:00Z")), true);
});

test("never a running campaign, one with no end date, or one that is unknown", () => {
  const now = at("2040-01-01T00:00:00Z");
  assert.equal(c.isDue(stopped("2025-12-31T10:00:00Z"), now), true);
  assert.equal(c.isDue({ ...stopped("2025-12-31T10:00:00Z"), isActive: true }, now), false);
  for (const endDate of [undefined, null, "", "soon", {}]) assert.equal(c.isDue({ isActive: false, endDate }, now), false);
  assert.equal(c.isDue(null, now), false);
  assert.equal(c.isDue({}, now), false);
});

test("a recent or held receipt stays whatever its campaign says", () => {
  const now = at("2027-06-01T10:00:00Z");
  const state = (extra) => c.stateOf({ timestamp: new Date("2026-01-01T10:00:00Z"), ...extra }, now);
  assert.equal(state({}), "clean");
  assert.equal(state({ timestamp: new Date("2026-06-02T10:00:00Z") }), "recent");
  assert.equal(state({ privacy_hold: true }), "held");
  assert.equal(state({ customer_removed_at: new Date(now) }), "done");
});

test("only photos under the company's own receipts folder", () => {
  const url = (bucket, path) => `https://firebasestorage.googleapis.com/v0/b/${bucket}/o/${encodeURIComponent(path)}?alt=media&token=t`;
  assert.deepEqual(c.photoPaths({
    companySlug: "acme", storage_path: "receipts/acme/ev/a.jpg",
    storage_paths: ["receipts/acme/ev/a.jpg", "receipts/other/ev/b.jpg", "company_logos/acme.png", "receipts/acme/../other/c.jpg", ""],
    recount: { photoPaths: ["receipts/acme/ev/r.jpg"] },
    image_url: url("mine", "receipts/acme/ev/u.jpg"), image_urls: [url("theirs", "receipts/acme/ev/v.jpg"), "data:image/png;base64,AA", null],
  }, "mine"), ["receipts/acme/ev/a.jpg", "receipts/acme/ev/r.jpg", "receipts/acme/ev/u.jpg"]);
  assert.deepEqual(c.photoPaths({ companySlug: "", storage_path: "receipts//x.jpg" }, "mine"), []);
});

test("numbers, totals and gifts are not in the write", () => {
  const keys = Object.keys(c.withoutCustomer({
    receipt_number: "1/2/3", target_company_total: 500, claimed_gifts: [{ giftId: "g" }], branch_id: "b", submittedByUid: "rep",
    customerName: "x", customerPhone: "y", image_url: "z", recount: { photoPaths: ["p"], totalBefore: 1 },
  }));
  assert.deepEqual(keys.sort(), ["customerName", "customerPhone", "image_url", "recount.photoPaths"]);
  assert.equal(c.withoutCustomer({ receipt_number: "1" }), null);
});

test("one phone in every way it is stored", () => {
  for (const typed of ["01012345678", "+20 101 234 5678", "0020-1012345678", "٠١٠١٢٣٤٥٦٧٨", "1012345678"]) {
    assert.equal(c.phoneForms(typed)[0], "01012345678", typed);
    assert.ok(c.phoneForms(typed).includes("201012345678"));
  }
  assert.deepEqual(c.phoneForms("12"), []);
});

test("the script: production needs his approval, deleting needs a backup", () => {
  const p = (args, project = "tashil-gift") => () => plan(args.split(" "), project);
  assert.equal(p("--customer")().mode, "customer");
  assert.equal(p("--project x")().mode, "show");
  assert.throws(p("--count"), /approved-by/);
  assert.throws(p("--customer --apply"), /approved-by/);
  assert.throws(p("--delete-on --approved-by M"), /backup/);
  assert.throws(p("--delete-on", "tashil-gift-dev"), /backup/);
  assert.throws(p("--count --off", "tashil-gift-dev"), /one of/);
  assert.throws(p("--hold", "tashil-gift-dev"), /receipt id/);
  assert.equal(p("--delete-on --approved-by M --backup gs://b")().mode, "delete-on");
});
