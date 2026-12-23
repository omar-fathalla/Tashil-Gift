/** TAG-169: the campaign's brand colour and wheel logos in the edit save. */
const test = require("node:test");
const assert = require("node:assert/strict");
const { cleanFields } = require("../campaign_edit_save");

const logo = (i) => `https://firebasestorage.googleapis.com/v0/b/x/o/logo${i}.png?alt=media&token=t`;

test("a colour and up to 8 logos are saved in order", () => {
  const logos = Array.from({ length: 8 }, (_, i) => logo(i));
  const out = cleanFields({ brandColor: "#ef6c00", wheelLogoUrls: logos });
  assert.deepEqual(out, { brandColor: "#EF6C00", wheelLogoUrls: logos });
});

test("both can be cleared", () => {
  assert.deepEqual(cleanFields({ brandColor: "", wheelLogoUrls: [] }), { brandColor: "", wheelLogoUrls: [] });
  assert.deepEqual(cleanFields({ brandColor: null, wheelLogoUrls: null }), { brandColor: "", wheelLogoUrls: [] });
});

test("an editor that does not send them changes nothing", () => {
  assert.deepEqual(Object.keys(cleanFields({ eventName: "x" })), ["eventName"]);
});

test("a bad colour is refused", () => {
  for (const brandColor of ["orange", "#FFF", "EF6C00", "#EF6C00; x", 5, {}]) {
    assert.throws(() => cleanFields({ brandColor }), /RRGGBB/);
  }
});

test("bad logo lists are refused", () => {
  assert.throws(() => cleanFields({ wheelLogoUrls: "https://a/b.png" }), /غير صالحة/);
  assert.throws(() => cleanFields({ wheelLogoUrls: Array.from({ length: 9 }, (_, i) => logo(i)) }), /أقصى عدد/);
  for (const bad of ["http://a/b.png", "javascript:alert(1)", "data:image/png;base64,AA", "https://", "https://a/b c.png", 7, null,
    `https://a/${"x".repeat(2100)}`]) {
    assert.throws(() => cleanFields({ wheelLogoUrls: [bad] }), /رابط لوجو/);
  }
});

test("TAG-174: a repeated logo is saved once and does not count to the limit", () => {
  const logos = Array.from({ length: 8 }, (_, i) => logo(i));
  const out = cleanFields({ wheelLogoUrls: [logo(0), ...logos, logo(3)] });
  assert.deepEqual(out.wheelLogoUrls, logos);
  assert.throws(
    () => cleanFields({ wheelLogoUrls: Array.from({ length: 9 }, (_, i) => logo(i)) }),
    /أقصى عدد لوجوهات العجلة 8/,
  );
  assert.throws(() => cleanFields({ wheelLogoUrls: [logo(0), logo(0), "http://a/b.png"] }), /رابط لوجو/);
});
