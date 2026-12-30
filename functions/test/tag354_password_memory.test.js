/**
 * TAG-354: a password hash takes 16 MB outside the heap. Ten sign-ins on one
 * 256MiB instance ran out of memory and answered 500.
 */
const test = require("node:test");
const assert = require("node:assert/strict");

test("the callables that hash a password have 512MiB, the public info stays small", () => {
  const functions = require("../index");
  const memory = (name) => functions[name].__endpoint.availableMemoryMb;
  for (const name of ["partnerPortalLogin", "portalSession", "portalJoin", "portalApprovals", "setPortalCredentials"]) {
    assert.equal(memory(name), 512, name);
  }
  assert.equal(memory("partnerPortalInfo"), 256);
  // The options were changed for each one alone.
  for (const name of ["portalSession", "portalJoin", "partnerPortalLogin"]) {
    assert.equal(functions[name].__endpoint.region[0], "us-central1", name);
  }
});
