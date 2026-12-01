// Seeds the brand (company) portal journey for Maestro (TAG-89).
//
// Local only: every URL must be 127.0.0.1/localhost and the project
// demo-tashil-branch. The portal usernames and passwords are fixtures that
// exist only inside the emulator; they are not secrets and are not the
// tashil-gift-dev portal accounts. Own slug and ids (fixture-company,
// maestro-company-*) so this never collides with the delegate or agency seeds.
//
// Usage: node maestro/support/seed_company.mjs   (inside emulators:exec)

const projectId = 'demo-tashil-branch';
const host = '127.0.0.1';
export const slug = 'fixture-company';
export const companyName = 'شركة Maestro للبراند';
export const eventId = 'maestro-company-event';
export const branch = 'فرع Maestro الرئيسي';
export const brandUser = 'brand_maestro_fixture';
export const brandPass = 'fixture-brand-pass-m';
export const agencyUser = 'ops_maestro_fixture';
export const agencyPass = 'fixture-ops-pass-m';
export const receipts = ['MC-2001', 'MC-2002'];

if (!projectId.startsWith('demo-')) throw new Error('project must be demo-*');

function assertLocal(url) {
  const { hostname } = new URL(url);
  if (hostname !== '127.0.0.1' && hostname !== 'localhost') throw new Error(`Refusing non-local URL ${url}`);
}

const docs = `http://${host}:8080/v1/projects/${projectId}/databases/(default)/documents`;
const owner = { authorization: 'Bearer owner' };

async function put(collection, id, fields) {
  const url = `${docs}/${collection}/${id}`;
  assertLocal(url);
  const res = await fetch(url, {
    method: 'PATCH',
    headers: { 'content-type': 'application/json', ...owner },
    body: JSON.stringify({ fields }),
  });
  if (!res.ok) throw new Error(`${res.status} ${collection}/${id}\n${(await res.text()).slice(0, 400)}`);
}

// A rerun on the same emulator must not start locked out by the wrong-password step.
async function clearThrottle() {
  for (const c of ['loginThrottle', 'rateLimits']) {
    const url = `${docs}/${c}?pageSize=300`;
    assertLocal(url);
    const res = await fetch(url, { headers: owner });
    if (!res.ok) continue;
    for (const d of (await res.json()).documents || []) {
      await fetch(`http://${host}:8080/v1/${d.name}`, { method: 'DELETE', headers: owner });
    }
  }
}

const str = (v) => ({ stringValue: v });
const bool = (v) => ({ booleanValue: v });
const num = (v) => ({ doubleValue: v });
const int = (v) => ({ integerValue: String(v) });
const ts = (d) => ({ timestampValue: d.toISOString() });
const list = (values) => ({ arrayValue: { values } });
const map = (fields) => ({ mapValue: { fields } });

const now = new Date();
const day = 24 * 60 * 60 * 1000;
const ymd = now.toISOString().slice(0, 10);

await clearThrottle();
await put('companies', slug, {
  name: str(companyName),
  slug: str(slug),
  brandManagerUsername: str(brandUser),
  brandManagerPassword: str(brandPass),
  brandCredentialVersion: int(1),
  agencyOpsUsername: str(agencyUser),
  agencyOpsPassword: str(agencyPass),
  agencyCredentialVersion: int(1),
});
await put('events', eventId, {
  eventName: str('حملة Maestro لبوابة البراند'),
  targetCompany: str(companyName),
  companySlug: str(slug),
  minimumSpend: num(100),
  isActive: bool(true),
  isManagerActive: bool(true),
  isAgencyActive: bool(true),
  isPromoterActive: bool(true),
  gameType: str('directGift'),
  retailChainName: str('سلسلة الاختبار'),
  branchNames: list([str(branch)]),
  isAllBranches: bool(false),
  enableWhatsAppWinnerNotification: bool(false),
  startDate: ts(new Date(now - 7 * day)),
  endDate: ts(new Date(+now + 30 * day)),
  createdAt: ts(new Date(now - 7 * day)),
  allocatedPrizes: list([
    map({
      giftId: str('maestro-company-gift'),
      name: str('قسيمة شراء 50 جنيه'),
      giftType: str('voucher'),
      unitValue: num(50),
      branchName: str(branch),
      remainingQuantity: int(8),
      allocatedQuantity: int(10),
    }),
  ]),
});
for (const [n, number] of receipts.entries()) {
  await put('receipts_transactions', `rcpt_${eventId}_${number}`, {
    receipt_number: str(number),
    receipt_date: str(ymd),
    status: str('accepted'),
    is_valid: bool(true),
    total_value: num(250 + n * 100),
    target_company_total: num(200 + n * 100),
    campaignId: str(eventId),
    companySlug: str(slug),
    targetCompany: str(companyName),
    store_chain_detected: str('سلسلة الاختبار'),
    canonical_branch: str(branch),
    is_branch_matched: bool(true),
    customerName: str(`عميل Maestro ${n + 1}`),
    customerPhone: str(`0100000001${n + 1}`),
    game_played: bool(true),
    prize_won: str('قسيمة شراء 50 جنيه'),
    // Seconds ago: the invoices tab opens on "today" (midnight-safe).
    timestamp: ts(new Date(now - (10 - n) * 1000)),
  });
}
console.log(`seed_company: ${slug} (brand + agency portal users), ${eventId}, ${receipts.length} receipts on ${projectId}`);
