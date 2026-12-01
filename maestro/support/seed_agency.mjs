// Seeds the local emulators for the Maestro agency portal journey (TAG-91).
//
// Local only: every URL is checked to be 127.0.0.1/localhost and the project
// is demo-tashil-branch. The portal usernames and passwords are fixtures that
// exist only inside the emulator; they are not secrets. Nothing here reaches
// tashil-gift-dev, tashil-gift, Gemini or WAHA.
//
// Writes:
//   companies/fixture-agency           agency + brand portal accounts
//   company_gifts/maestro-agency-gift   one voucher gift
//   events/maestro-agency-campaign      active campaign, 6 units in two branches
//   receipts_transactions/...           one accepted receipt from today
//
// Keep in sync with patrol_test/agency_portal_test.dart, which seeds the same
// company (with its own campaign ids) for Patrol.
//
// Usage: node maestro/support/seed_agency.mjs   (inside emulators:exec)

import { putDoc, assertLocal, host, projectId } from './emulator_rest.mjs';

export const slug = 'fixture-agency';
export const companyName = 'شركة اختبار الدعاية';
export const agencyUser = 'ops_fixture_agency';
export const agencyPass = 'fixture-ops-pass';
export const brandUser = 'brand_fixture_agency';
export const brandPass = 'fixture-brand-pass';
export const eventId = 'maestro-agency-campaign';
export const eventName = 'حملة Maestro لشركة الدعاية';
export const giftId = 'maestro-agency-gift';
export const giftName = 'قسيمة شراء 100 جنيه';
export const branchA = 'فرع المعادي';
export const branchB = 'فرع الزمالك';
export const seededQty = 6;
export const receiptNo = '888/1/888/281126';
const receiptDoc = `rcpt_${eventId}_888_1_888_281126`;

function fs(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  if (typeof v === 'string') return { stringValue: v };
  if (v instanceof Date) return { timestampValue: v.toISOString() };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(fs) } };
  return { mapValue: { fields: Object.fromEntries(Object.entries(v).map(([k, x]) => [k, fs(x)])) } };
}

const docs = `http://${host}:8080/v1/projects/${projectId}/databases/(default)/documents`;
const owner = { authorization: 'Bearer owner' };

const put = (path, data) =>
  putDoc(path, Object.fromEntries(Object.entries(data).map(([k, v]) => [k, fs(v)])));

async function clearCollection(name) {
  const url = `${docs}/${name}?pageSize=300`;
  assertLocal(url);
  const res = await fetch(url, { headers: owner });
  if (!res.ok) return;
  const body = await res.json();
  for (const d of body.documents || []) {
    const del = `http://${host}:8080/v1/${d.name}`;
    assertLocal(del);
    await fetch(del, { method: 'DELETE', headers: owner });
  }
}

export async function seedAgency() {
  // Wrong-password steps must never lock the fixture account on a rerun.
  await clearCollection('loginThrottle');
  await clearCollection('rateLimits');

  const now = new Date();
  const day = (n) => new Date(now.getTime() + n * 24 * 3600 * 1000);

  await put(`companies/${slug}`, {
    name: companyName,
    slug,
    agencyOpsUsername: agencyUser,
    agencyOpsPassword: agencyPass,
    agencyCredentialVersion: 1,
    brandManagerUsername: brandUser,
    brandManagerPassword: brandPass,
    brandCredentialVersion: 1,
  });
  await put(`company_gifts/${giftId}`, {
    companySlug: slug,
    companyName,
    giftName,
    totalQuantity: 100,
    availableQuantity: 100 - 2 * seededQty,
    allocatedInOtherCampaigns: 0,
    giftType: 'voucher',
    unitValue: 100,
    orderIndex: 0,
    batches: [],
    lowStockThreshold: 0,
    createdAt: now,
  });
  const prize = (branchName, branchId) => ({
    giftId,
    name: giftName,
    giftType: 'voucher',
    unitValue: 100,
    allocatedQuantity: seededQty,
    remainingQuantity: seededQty,
    branchId,
    branchName,
  });
  await put(`events/${eventId}`, {
    eventName,
    targetCompany: companyName,
    companySlug: slug,
    minimumSpend: 100,
    isActive: true,
    isPromoterActive: true,
    isAgencyActive: true,
    isManagerActive: true,
    startDate: day(-2),
    endDate: day(30),
    gameType: 'directGift',
    retailChainName: 'سلسلة الاختبار',
    branchIds: ['agency-branch-a', 'agency-branch-b'],
    branchNames: [branchA, branchB],
    isAllBranches: false,
    enableWhatsAppWinnerNotification: false,
    allocatedPrizes: [prize(branchA, 'agency-branch-a'), prize(branchB, 'agency-branch-b')],
    promotionalRules: [],
  });
  await put(`receipts_transactions/${receiptDoc}`, {
    receipt_number: receiptNo,
    receipt_date: now.toISOString().slice(0, 10),
    status: 'accepted',
    is_valid: true,
    total_value: 640,
    target_company_total: 520,
    store_chain_detected: 'سلسلة الاختبار',
    branch_name: branchA,
    canonical_branch: branchA,
    is_branch_matched: true,
    customerName: 'عميل اختبار',
    customerPhone: '01000000000',
    campaignId: eventId,
    eventId,
    companySlug: slug,
    targetCompany: companyName,
    submittedByUid: 'maestro-promoter',
    timestamp: now,
    createdAt: now,
  });
}

if (import.meta.url === `file://${process.argv[1]}`) {
  await seedAgency();
  console.log(`seed_agency: ${slug} / ${eventId} seeded on the emulators`);
}
