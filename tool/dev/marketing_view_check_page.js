/*
 * TAG-323: the browser half of marketing_view_check.js. Paste it in the console
 * of https://tashil-gift-dev.web.app/join.html, where App Check is real. It uses
 * its own Firebase apps in memory, so no session in the browser changes, and the
 * test users' passwords never leave the page.
 *
 *   await tag323.users()   // makes the two test users: give the uids to --grant
 *   await tag323.run()     // timings and checks, as text
 */
globalThis.tag323 = (() => {
  if (location.host !== 'tashil-gift-dev.web.app') throw new Error('dev site only');
  const SDK = 'https://www.gstatic.com/firebasejs/13.5.1/';
  const KEY = '6LeGhjMuAAAAAH2swGdo57Lvd2LDU_xDaFMDNiCX';
  const P = 'tag323t-';
  let kit;
  async function open() {
    if (kit) return kit;
    const [config, app, check, fn, auth] = await Promise.all([
      fetch('/__/firebase/init.json').then((r) => r.json()),
      ...['firebase-app.js', 'firebase-app-check.js', 'firebase-functions.js', 'firebase-auth.js'].map((f) => import(SDK + f)),
    ]);
    if (config.projectId !== 'tashil-gift-dev') throw new Error('not the dev project');
    const session = (name) => {
      const a = app.initializeApp(config, P + name);
      check.initializeAppCheck(a, { provider: new check.ReCaptchaEnterpriseProvider(KEY), isTokenAutoRefreshEnabled: false });
      const functions = fn.getFunctions(a, 'us-central1');
      return {
        auth: auth.initializeAuth(a, { persistence: auth.inMemoryPersistence }),
        call: (f, data) => fn.httpsCallable(functions, f, { timeout: 60000 })(data).then((r) => r.data),
      };
    };
    kit = { sdk: auth, marketing: session('marketing'), ops: session('ops'), rep: session('rep') };
    return kit;
  }
  async function users() {
    const k = await open();
    const make = async (who) => {
      const pass = crypto.randomUUID() + crypto.randomUUID();
      return (await k.sdk.createUserWithEmailAndPassword(k[who].auth, `${P}${who}-${Date.now()}@example.com`, pass)).user.uid;
    };
    await k.sdk.signInAnonymously(k.rep.auth);
    return { marketing: await make('marketing'), ops: await make('ops') };
  }
  const size = (r) => Math.round(new Blob([JSON.stringify(r)]).size / 1024);
  async function run(rounds = 6) {
    const k = await open();
    await Promise.all(['marketing', 'ops'].map((w) => k[w].auth.currentUser.getIdToken(true)));
    const at = { branchId: `${P}b00` };
    const e0 = `${P}e0`;
    const out = [];
    const time = async (label, who, f, data, note) => {
      const ms = [];
      let last;
      for (let i = 0; i < rounds; i++) {
        const t = performance.now();
        last = await k[who].call(f, data);
        ms.push(Math.round(performance.now() - t));
      }
      const later = ms.slice(1).sort((a, b) => a - b);
      out.push(`${label}: first ${ms[0]} ms, then median ${later[Math.floor(later.length / 2)]}, max ${later[later.length - 1]} (${size(last)} KB) ${note(last)}`);
      return last;
    };
    const mv = (label, data, note) => time(label, 'marketing', 'marketingView', { ...at, ...data }, note);
    await mv('campaigns', { action: 'campaigns' }, (r) => `${r.campaigns.length} campaigns, ${r.campaigns[0].balance.gifts.length} gifts each`);
    await mv('receipts, all campaigns', { action: 'receipts' }, (r) => `${r.receipts.length} receipts`);
    await mv('receipts, one campaign', { action: 'receipts', campaignId: e0 }, (r) => `${r.receipts.length} receipts`);
    await mv('spend today', { action: 'spend', campaignId: e0, period: 'today' }, (r) => `${r.gifts.length} kinds`);
    await mv('spend all (400 receipts)', { action: 'spend', campaignId: e0, period: 'all' }, (r) => `${r.gifts.reduce((n, g) => n + g.quantity, 0)} gifts, 320 expected`);
    await mv('one receipt', { action: 'receipt', receiptId: `${P}r0-1` }, (r) => `${r.receipt.items.length} items`);

    const check = async (label, who, f, data, good) => {
      let got;
      try { got = await k[who].call(f, data); got = good.ok ? `ok: ${good.ok(got)}` : 'ANSWERED, WRONG'; } catch (e) {
        got = `${good.code === e.code ? 'ok, refused' : 'WRONG'}: ${e.code} ${e.message}`;
      }
      out.push(`${label}: ${got}`);
    };
    const name = 'فرع قياس 0';
    const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'Africa/Cairo' }).format(new Date());
    const refused = { code: 'functions/permission-denied' };
    const edit = (from, to) => ({
      action: 'bulk', companySlug: `${P}co`,
      events: [{ eventId: e0, edits: [{ giftId: `${P}g0`, name: 'فاوتشر قياس 25', branchId: `${P}b01`, branchName: 'فرع قياس 1', from, to }] }],
    });
    for (const who of ['rep', 'ops']) {
      await check(`${who} listBranchReceipts`, who, 'listBranchReceipts', { campaignId: e0, branchName: name, branchId: `${P}b00` }, { ok: (r) => `${r.receipts.length} receipts` });
      await check(`${who} branchGiftSpend`, who, 'branchGiftSpend', { campaignId: e0, branchName: name, branchId: `${P}b00`, day: today }, { ok: (r) => JSON.stringify(r).slice(0, 120) });
    }
    await check('ops updateBranchAllocations 500 to 510', 'ops', 'updateBranchAllocations', edit(500, 510), { ok: (r) => JSON.stringify(r).slice(0, 160) });
    // Past the guard: the missing picture is the function's own first check.
    await check('rep analyzeReceipt without a picture', 'rep', 'analyzeReceipt', {}, { code: 'functions/invalid-argument' });
    await check('marketing listBranchReceipts', 'marketing', 'listBranchReceipts', { campaignId: e0, branchName: name }, refused);
    await check('marketing analyzeReceipt', 'marketing', 'analyzeReceipt', { imagePayload: 'x' }, refused);
    await check('marketing updateBranchAllocations', 'marketing', 'updateBranchAllocations', edit(510, 520), refused);
    await check('marketing, another branch', 'marketing', 'marketingView', { action: 'campaigns', branchId: `${P}b01` }, refused);
    await check('rep marketingView', 'rep', 'marketingView', { ...at, action: 'campaigns' }, refused);
    await check('ops marketingView', 'ops', 'marketingView', { ...at, action: 'campaigns' }, refused);
    return out.join('\n');
  }
  return { users, run };
})();
