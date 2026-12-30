/** TAG-270: callers and actions shared by the unit and the emulator tests. */
const {
  repSignInDirectoryHandler, repAccessHandler, setRepBranchCodeHandler,
} = require("../../rep_access");

const SECRET = "unit-test-secret";

const rep = (uid = "rep1", ip = "41.0.0.1", data = {}) => ({
  app: { appId: "app" },
  auth: { uid, token: { firebase: { sign_in_provider: "anonymous" } } },
  rawRequest: { headers: { "x-forwarded-for": `9.9.9.9, ${ip}` } },
  data,
});
const staff = (data, role = "super_admin") => ({
  app: { appId: "app" },
  auth: { uid: "boss", token: { role, firebase: { sign_in_provider: "password" } } },
  rawRequest: { headers: {} },
  data,
});

/** Actions bound to one db; `now` can be moved. The company is acme unless said. */
function actions(db) {
  const a = {
    now: Date.now(),
    makeCode: undefined,
    opts: () => ({ secret: SECRET, now: a.now, makeCode: a.makeCode }),
    directory: (uid) => repSignInDirectoryHandler(db, rep(uid)),
    activate: (branchId, code, uid, ip) =>
      repAccessHandler(db, rep(uid, ip, { action: "activate", branchId, code }), a.opts()),
    status: (uid) => repAccessHandler(db, rep(uid, undefined, { action: "status" }), a.opts()),
    admin: (data, role) =>
      setRepBranchCodeHandler(db, staff({ companySlug: "acme", ...data }, role), a.opts()),
    create: (branchId, signOutAll = false, companySlug = "acme") =>
      a.admin({ action: "create", branchId, signOutAll, companySlug }),
    page: (chainId = "fath", companySlug = "acme") => a.admin({ action: "status", chainId, companySlug }),
  };
  return a;
}

const reason = (e) => (e && e.details && e.details.reason) || (e && e.code);
/** The refusal of [promise]: details.reason, else the code; "ok" when it passes. */
const outcome = (promise) => promise.then(() => "ok", reason);

module.exports = { SECRET, rep, staff, actions, outcome };
