// TAG-271: when a waiting receipt's record and photos may be deleted, and that
// a receipt without capture_id never touches the inbox.
const test = require("node:test");
const assert = require("node:assert/strict");
const { guardCapture, expiresAtMs, captureIdOfPath } = require("../receipt_inbox");

const at = (iso) => ({ toMillis: () => Date.parse(iso) });
const DAY = 24 * 60 * 60 * 1000;

test("a record is kept 7 days after the Cairo end of the last campaign day", () => {
  const event = { isActive: false, endDate: at("2027-01-08T22:00:00Z") }; // 9/1 in Cairo
  const expires = expiresAtMs({ timestamp: at("2027-01-01T10:00:00Z") }, event);
  assert.equal(expires, Date.parse("2027-01-09T22:00:00Z") + 7 * DAY);
});

test("no end date: kept while the campaign runs, 60 days once it stopped", () => {
  const inbox = { timestamp: at("2027-01-01T10:00:00Z") };
  assert.equal(expiresAtMs(inbox, { isActive: true }), null);
  assert.equal(expiresAtMs(inbox, { isActive: false }), Date.parse("2027-01-01T10:00:00Z") + 60 * DAY);
});

test("a deleted campaign keeps nothing", () => assert.equal(expiresAtMs({}, null), 0));

test("only the inbox's own photo names are ever read as a capture", () => {
  assert.equal(captureIdOfPath("receipts/acme/inbox/3f2a1b4c-0000_part2.jpg"), "3f2a1b4c-0000");
  assert.equal(captureIdOfPath("receipts/acme/ev1/3f2a1b4c-0000_part2.jpg"), "");
  assert.equal(captureIdOfPath("receipts/acme/inbox/readme.txt"), "");
});

test("a receipt without capture_id reads nothing", async () => {
  const never = { collection: () => assert.fail("the inbox was read") };
  for (const receipt of [{}, { capture_id: "" }, { capture_id: null }, null]) {
    assert.equal(await guardCapture({ db: never, tx: never, eventId: "E", receiptId: "r", receipt }), null);
  }
});
