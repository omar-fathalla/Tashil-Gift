// Seeds the delegate (promoter) journey (maestro/emulator/delegate/, TAG-90).
// Same campaign shape as patrol_test/support/delegate_seed.dart.
//
// Own slugs and event ids (maestro-delegate-*), never fixture-co or
// patrol-consuming-upload: the synthetic receipt number is fixed
// (901/1/901/071126), the duplicate check runs per companySlug and the ledger
// doc id is built from the event id. So this seed deletes only its own ledger
// doc, and every journey's seed can run before every flow.
//
// Usage: node maestro/support/seed_delegate.mjs   (inside emulators:exec)
import { putDoc, deleteDoc, str, bool, num, int, list, map, projectId } from './emulator_rest.mjs';

export const slug = 'maestro-delegate-co';
export const eventId = 'maestro-delegate-event';
export const eventName = 'حملة المندوب التجريبية Maestro';
export const pausedSlug = 'maestro-delegate-paused-co';
export const pausedEventId = 'maestro-delegate-paused-event';
export const pausedEventName = 'حملة المندوب الموقوفة Maestro';
export const receiptDocId = `rcpt_${eventId}_901_1_901_071126`;

const gift = (n) => `maestro-delegate-gift-${n}`;

const tier = (id, min, giftId, amount) => map({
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
  rewardOptions: list([map({
    id: str(`opt-${id}`),
    kind: str('voucher'),
    giftId: str(giftId),
    giftType: str('voucher'),
    voucherAmount: num(amount),
    label: str(`قسيمة شراء ${amount} جنيه`),
  })]),
});

const stock = (giftId, unit) => map({
  giftId: str(giftId),
  name: str(`قسيمة شراء ${unit} جنيه`),
  giftType: str('voucher'),
  unitValue: num(unit),
  remainingQuantity: int(5),
  allocatedQuantity: int(5),
});

const campaign = (name, companySlug, promoterActive) => ({
  eventName: str(name),
  targetCompany: str('كادبري'),
  companySlug: str(companySlug),
  minimumSpend: num(200),
  isActive: bool(true),
  isPromoterActive: bool(promoterActive),
  gameType: str('chooseGift'),
  spendLadderMode: str('consuming'),
  allowMultipleChances: bool(true),
  maxChancesPerReceipt: int(3),
  retailChainName: str('سلسلة الاختبار'),
  branchNames: list([str('فرع الاختبار')]),
  isAllBranches: bool(true),
  enableWhatsAppWinnerNotification: bool(false),
  promotionalRules: list([
    tier('tier-200', 200, gift(200), 50),
    tier('tier-350', 350, gift(350), 100),
    tier('tier-500', 500, gift(500), 150),
  ]),
  allocatedPrizes: list([stock(gift(500), 150), stock(gift(500), 100), stock(gift(350), 100)]),
});

await putDoc('events', eventId, campaign(eventName, slug, true));
await putDoc('events', pausedEventId, campaign(pausedEventName, pausedSlug, false));
await deleteDoc('receipts_transactions', receiptDocId);
console.log(`seed_delegate: ${eventId} (${slug}) and paused ${pausedEventId} (${pausedSlug}) on ${projectId}`);
