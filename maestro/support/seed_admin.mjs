// Seeds the admin smoke journey (maestro/emulator/admin/, TAG-82 PR 3).
//
// The account and password are fixtures that exist only inside the Auth
// emulator; they are not secrets. The campaign has WhatsApp winner messages
// off. Own ids (maestro-smoke-campaign, maestro-admin-co): the admin flow
// uploads nothing, so it never touches another journey's ledger.
//
// Usage: node maestro/support/seed_admin.mjs   (inside emulators:exec, run by
// tool/ci/maestro_web.sh with every other seed_*.mjs)
import { host, post, putDoc, str, bool, num, list, projectId } from './emulator_rest.mjs';

export const adminEmail = 'maestro-admin@demo.local';
export const adminPassword = 'fixture-pass-maestro';
export const eventId = 'maestro-smoke-campaign';
export const eventName = 'حملة Maestro التجريبية';

async function seedAdmin() {
  const auth = `http://${host}:9099/identitytoolkit.googleapis.com/v1`;
  await post(`${auth}/accounts:signUp?key=demo`, { email: adminEmail, password: adminPassword, returnSecureToken: true });
  const signed = await post(`${auth}/accounts:signInWithPassword?key=demo`, {
    email: adminEmail,
    password: adminPassword,
    returnSecureToken: true,
  });
  await post(
    `${auth}/accounts:update?key=demo`,
    { localId: signed.localId, customAttributes: JSON.stringify({ role: 'super_admin' }) },
    { authorization: 'Bearer owner' },
  );
}

await seedAdmin();
await putDoc('events', eventId, {
  eventName: str(eventName),
  targetCompany: str('كادبري'),
  companySlug: str('maestro-admin-co'),
  minimumSpend: num(200),
  isActive: bool(true),
  gameType: str('chooseGift'),
  retailChainName: str('سلسلة الاختبار'),
  branchNames: list([str('فرع الاختبار')]),
  isAllBranches: bool(true),
  enableWhatsAppWinnerNotification: bool(false),
});
console.log(`seed_admin: admin ${adminEmail} and campaign ${eventId} on ${projectId}`);
