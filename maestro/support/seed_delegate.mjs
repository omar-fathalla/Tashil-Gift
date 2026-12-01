// Seeds the delegate (مندوب) journey for Maestro (TAG-90). Local emulators
// only (see emulator_rest.mjs). Keep in sync with
// patrol_test/support/delegate.dart, which seeds the same data for Patrol.
//
//   - fixture-delegate: one campaign open to delegates, a consuming
//     500/350/200 spend ladder with voucher stock. The synthetic receipt
//     (1402 EGP) earns 3 gifts.
//   - fixture-delegate-paused: one campaign that is active but closed to
//     delegates (isPromoterActive=false), so /promoter/<slug> shows the
//     suspended screen.
//
// WhatsApp winner messages are off. The receipt is the synthetic fixture,
// so Gemini is never called.
import { putDoc, deleteDoc, str, bool, num, int, list, map } from './emulator_rest.mjs';

export const slug = 'fixture-delegate';
export const pausedSlug = 'fixture-delegate-paused';
export const eventId = 'maestro-delegate-ladder';
export const pausedEventId = 'maestro-delegate-paused';
export const eventName = 'حملة المندوب التجريبية';
// Same number tool/ci and SyntheticReceiptFixture use.
const receiptDocId = `rcpt_${eventId}_901_1_901_071126`;

const tier = (id, min, giftId, amount) =>
  map({
    id: str(id),
    ruleTitle: str(`شريحة ${min}`),
    conditionType: str('by_spend'),
    minSpend: num(min),
    triggerProduct: str('كادبري'),
    requiredBrands: list([str('كادبري')]),
    selectedBarcodes: list([str('6220000000011')]),
    rewardType: str('voucher'),
    rewardValue: str(`قسيمة شراء ${amount} جنيه`),
    rewardAmount: num(amount),
    allowMultipliers: bool(true),
    rewardOptions: list([
      map({
        id: str(`opt-${id}`),
        kind: str('voucher'),
        giftId: str(giftId),
        giftType: str('voucher'),
        voucherAmount: num(amount),
        label: str(`قسيمة شراء ${amount} جنيه`),
      }),
    ]),
  });

const stock = (giftId, unit) =>
  map({
    giftId: str(giftId),
    name: str(`قسيمة شراء ${unit} جنيه`),
    giftType: str('voucher'),
    unitValue: num(unit),
    remainingQuantity: int(5),
    allocatedQuantity: int(5),
  });

const campaign = (companySlug, name, promoterOpen) => ({
  eventName: str(name),
  targetCompany: str('كادبري'),
  companySlug: str(companySlug),
  minimumSpend: num(200),
  isActive: bool(true),
  isPromoterActive: bool(promoterOpen),
  gameType: str('chooseGift'),
  spendLadderMode: str('consuming'),
  allowMultipleChances: bool(true),
  maxChancesPerReceipt: int(3),
  retailChainName: str('سلسلة الاختبار'),
  branchNames: list([str('فرع الاختبار')]),
  isAllBranches: bool(true),
  enableWhatsAppWinnerNotification: bool(false),
  promotionalRules: list([
    tier('tier-200', 200, 'delegate-gift-50', 50),
    tier('tier-350', 350, 'delegate-gift-100', 100),
    tier('tier-500', 500, 'delegate-gift-150', 150),
  ]),
  allocatedPrizes: list([
    stock('delegate-gift-150', 150),
    stock('delegate-gift-100', 100),
    stock('delegate-gift-50', 50),
  ]),
});

await putDoc(`events/${eventId}`, campaign(slug, eventName, true));
await putDoc(`events/${pausedEventId}`, campaign(pausedSlug, 'حملة موقوفة للمندوبين', false));
await deleteDoc(`receipts_transactions/${receiptDocId}`);
console.log(`seed_delegate: ${eventId} (/promoter/${slug}) and ${pausedEventId} (/promoter/${pausedSlug})`);
