// TAG-326: the ready totals that test/tag326_company_phone_test.dart shows on
// the phone are the ones made from its receipts here.
// After a change of the receipts: UPDATE_FIXTURE=1 node --test test/tag326_company_phone_fixture.test.js
const test = require("node:test");
const assert = require("node:assert/strict");
const path = require("node:path");
const fs = require("node:fs");
const daily = require("../daily_summary");

const file = path.join(__dirname, "..", "..", "test", "fixtures", "company_phone.json");

test("the phone's totals come from the same receipts", () => {
  const f = JSON.parse(fs.readFileSync(file, "utf8"));
  const campaign = { id: f.campaign.id, companySlug: f.campaign.companySlug, ...daily.branchOptions(f.campaign) };
  const docs = Object.fromEntries(f.receipts.reduce((out, r) => daily.count(out, r, campaign), new Map()));
  if (process.env.UPDATE_FIXTURE) fs.writeFileSync(file, `${JSON.stringify({ ...f, docs }, null, 1)}\n`);
  else assert.deepEqual(docs, f.docs);
});
