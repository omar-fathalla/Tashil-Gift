#!/usr/bin/env node
"use strict";
/**
 * Draws the made-up receipts for setup.js into ./receipts (needs Playwright).
 *   node receipts.js [YYYY-MM-DD]   the date must be inside the campaign
 */
const path = require("path");
const { SMALL, BIG, MISREAD, itemsOf } = require("./data");

const day = process.argv[2] || new Date().toISOString().slice(0, 10);
const [y, m, d] = day.split("-");
const small = itemsOf(SMALL.items);
const big = itemsOf(BIG.items);
const line = (p, qty, price, name) => ({ name: name || p.name, barcode: p.barcode, qty, price });
const cut = (p, qty, price) => ({ ...line(p, qty, price, p.name.slice(0, 17).trim()), barcode: "" });

const RECEIPTS = [
  // 260 of the offer, one item outside it.
  { no: 601, file: "601_accepted_small", lines: [line(small[1], 2, 45), line(small[5], 1, 80), line(small[8], 3, 30), line(small[17], 1, 60)] },
  // 245 of the offer, names cut by the till, no barcodes.
  { no: 602, file: "602_cut_names_small", lines: [cut(small[2], 2, 55), cut(small[9], 1, 75), cut(small[13], 2, 30)] },
  // 90 of the offer: refused.
  { no: 603, file: "603_below_minimum_small", lines: [line(small[4], 1, 50), line(small[7], 2, 20), line(small[18], 1, 40)] },
  // 230 only when MISREAD counts as small[0], else 110.
  { no: 604, file: "604_unknown_name_small", lines: [{ ...line(small[0], 2, 60, MISREAD), barcode: "" }, line(small[3], 1, 110)] },
  // 25 cut names of the 8000: the slowest search.
  { no: 605, file: "605_25_cut_names_big", lines: Array.from({ length: 25 }, (_, i) => cut(big[150 + i * 310], 1, 20 + i)) },
];

const html = ({ no, lines }) => {
  const total = lines.reduce((s, l) => s + l.qty * l.price, 0);
  const font = (w) => `@font-face{font-family:Cairo;font-weight:${w};src:url(file://${path.resolve(__dirname, `../../../assets/fonts/cairo_static/Cairo-${w === 400 ? "Regular" : "Bold"}.ttf`)})}`;
  return `<html dir="rtl"><style>${font(400)}${font(700)}
body{margin:0;background:#8c8478;padding:36px;width:560px}
.p{background:#fdfcf7;color:#1c1c1c;padding:26px 24px;font:400 20px/1.45 Cairo;box-shadow:0 3px 14px #0006}
.c{text-align:center}b{font-weight:700}hr{border:0;border-top:2px dashed #333;margin:10px 0}
.r{display:flex;justify-content:space-between;gap:10px}.n{direction:ltr;unicode-bidi:isolate}.s{font-size:16px}</style>
<body><div class="p"><div class="c"><b style="font-size:28px">سلسلة تجربة أ</b><br>فرع الاختبار الأول - كود الفرع 101<br><span class="s">DEV TEST ENV</span></div><hr>
<div class="r"><span>رقم الفاتورة</span><b class="n">${no}/2/101/${d}${m}${y.slice(2)}</b></div>
<div class="r"><span>التاريخ</span><span class="n">${d}/${m}/${y} 10:15</span></div>
<div class="r"><span>كاشير 2</span><span>فاتورة ضريبية مبسطة</span></div><hr>
<div class="r"><b>الصنف</b><b>كمية × سعر = إجمالي</b></div>
${lines.map((l) => `<div class="r"><span>${l.name}</span><span class="n">${l.qty} x ${l.price.toFixed(2)} = ${(l.qty * l.price).toFixed(2)}</span></div>${l.barcode ? `<div class="s n">${l.barcode}</div>` : ""}`).join("")}
<hr><div class="r" style="font-size:25px"><b>الإجمالي</b><b class="n">${total.toFixed(2)} EGP</b></div>
<div class="r"><span>نقدي</span><span class="n">${total.toFixed(2)}</span></div><hr><div class="c s">شكرا لزيارتكم</div></div></body></html>`;
};

async function draw() {
  const { chromium } = require("playwright");
  const fs = require("fs");
  const tmp = fs.mkdtempSync(path.join(require("os").tmpdir(), "receipts-"));
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 632, height: 400 }, deviceScaleFactor: 2 });
  for (const r of RECEIPTS) {
    const f = path.join(tmp, `${r.no}.html`);
    fs.writeFileSync(f, `<meta charset="utf-8">${html(r)}`);
    await page.goto(`file://${f}`);
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({ path: path.join(__dirname, "receipts", `${r.file}.jpg`), type: "jpeg", quality: 85, fullPage: true });
  }
  await browser.close();
}

if (require.main === module) draw();
module.exports = { RECEIPTS };
