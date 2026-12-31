"use strict";
/** Made-up data for trying the server scan on dev (setup.js writes it). */
const { ean, itemsOf } = (() => {
  const brands = "كادبورى,جلاكسى,سنيكرز,تويكس,باونتى,مارس,كيت كات,اوريو,بيمبو,توينكز,فريسكا,هوهوز,مكفتيز,لوكس,دوف,سيجنال,كلير,ريكسونا,كنور,ليبتون,نسكافيه,ماجى,نستله,هاينز,برسيل,اريال,تايد,داونى,بانتين,اولويز,بامبرز,فاين,زينة,كلوركس,ديتول,المراعى,جهينة,لمار,بيتى,دومتى,ايديتا,تايجر,شيبسى,دوريتوس,تشيتوس,مولتو,تودو,لوتس,نوتيلا,فيريرو".split(",");
  const types = "شوكولاتة,بسكويت,كيك,ويفر,شامبو,صابون,معجون اسنان,مسحوق,عصير,لبن,زبادى,جبنة,مناديل,صلصة,شوربة,قهوة".split(",");
  const flavours = "سادة,بالبندق,بالفراولة,بالكراميل,بالفانيليا,باللوز,بالليمون,بالنعناع,بالحليب,بالمانجو,بالكاكاو,بالموز".split(",");
  const sizes = "50جم,80جم,100جم,120جم,150جم,200جم,400جم,1ق,2ق,6ق,250مل,1لتر".split(",");
  const digit = (b) => { let t = 0; for (let k = 0; k < 12; k++) t += Number(b[k]) * (k % 2 ? 3 : 1); return (10 - (t % 10)) % 10; };
  const eanOf = (i) => { const b = "622" + String(i * 7 + 100000000).padStart(9, "0"); return b + digit(b); };
  const make = (n) => {
    let s = 11;
    const rnd = (m) => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) % m; };
    const seen = new Set();
    const out = [];
    while (out.length < n) {
      const name = [brands[rnd(50)], types[rnd(16)], flavours[rnd(12)], sizes[rnd(12)]].join(" ");
      if (!seen.has(name)) { seen.add(name); out.push({ barcode: eanOf(out.length), name }); }
    }
    return out;
  };
  return { ean: eanOf, itemsOf: make };
})();

const BIG = { slug: "scan8000", name: "شركة 8000 صنف (DEV)", eventId: "dev-scan-big", items: 8000, offered: 8000 };
const SMALL = { slug: "scansmall", name: "شركة تجربة الفحص (DEV)", eventId: "dev-scan-small", items: 20, offered: 15 };
/** The misread name on receipt 604; its item is SMALL's first. It starts with the
 *  item's brand: the reading leaves out a line of a brand it does not know. */
const MISREAD = "دوريتوس فوط بالبندق 400جم";

module.exports = { ean, itemsOf, BIG, SMALL, MISREAD };
