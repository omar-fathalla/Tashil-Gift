/**
 * TAG-70: portal passwords as server-only hashes.
 *
 * portal_secrets/{secretId}          one doc per company role and per campaign
 *                                    with its own agency user. Holds the
 *                                    username, a scrypt hash (random salt per
 *                                    doc), credentialVersion, the slug and the
 *                                    session uid it was issued for.
 * portal_secrets_by_user/{key}       key = sha256("{slug}|{role}|{username}")
 *                                    -> { secretId }. One read finds the hash.
 *
 * Clients can never read or write either collection (firestore.rules).
 * Nothing in this module logs or returns a password or a hash.
 */
const crypto = require("node:crypto");
const { promisify } = require("node:util");

const scryptAsync = promisify(crypto.scrypt);

const SECRETS = "portal_secrets";
const LOOKUP = "portal_secrets_by_user";
const ROLE_BRAND = "brand_manager";
const ROLE_AGENCY = "agency_ops";

// N=2^14, r=8, p=1: ~16 MiB and tens of ms per check (its functions have 512MiB, TAG-354).
const SCRYPT = Object.freeze({ N: 16384, r: 8, p: 1, keylen: 32 });
const MIN_PASSWORD = 12;
const MAX_PASSWORD = 128;
const GENERATED_LENGTH = 16;
// No look-alikes (0/O, 1/l/I) so the password survives being read aloud or retyped.
const ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";
const SYMBOLS = "#@%+=";

function normUser(username) {
  return String(username == null ? "" : username).trim().toLowerCase();
}

function lookupKey(slug, role, username) {
  return crypto
    .createHash("sha256")
    .update(`${String(slug).trim().toLowerCase()}|${role}|${normUser(username)}`)
    .digest("hex");
}

function companySecretId(slug, role) {
  return `company__${String(slug).trim().toLowerCase()}__${role}`;
}

function campaignSecretId(eventId) {
  return `event__${String(eventId).trim()}`;
}

function scryptParams(stored) {
  return {
    N: Number(stored.N) || SCRYPT.N,
    r: Number(stored.r) || SCRYPT.r,
    p: Number(stored.p) || SCRYPT.p,
    keylen: Number(stored.keylen) || SCRYPT.keylen,
  };
}

/** { algo, salt, hash, N, r, p, keylen } for a new password (random salt). */
async function hashPassword(password) {
  const salt = crypto.randomBytes(16);
  const key = await scryptAsync(String(password), salt, SCRYPT.keylen, {
    N: SCRYPT.N, r: SCRYPT.r, p: SCRYPT.p, maxmem: 64 * 1024 * 1024,
  });
  return { algo: "scrypt", salt: salt.toString("base64"), hash: key.toString("base64"), ...SCRYPT };
}

/** Constant-time check of a password against a stored hash. */
async function verifyPassword(stored, password) {
  if (!stored || stored.algo !== "scrypt" || !stored.salt || !stored.hash) {
    await dummyVerify(password);
    return false;
  }
  const p = scryptParams(stored);
  const expected = Buffer.from(String(stored.hash), "base64");
  const got = await scryptAsync(String(password), Buffer.from(String(stored.salt), "base64"), p.keylen, {
    N: p.N, r: p.r, p: p.p, maxmem: 64 * 1024 * 1024,
  });
  return expected.length === got.length && crypto.timingSafeEqual(expected, got);
}

let dummy = null;
/** Same work as a real check, for unknown users (no timing hint). */
async function dummyVerify(password) {
  if (!dummy) dummy = await hashPassword(crypto.randomBytes(12).toString("hex"));
  const p = scryptParams(dummy);
  await scryptAsync(String(password), Buffer.from(dummy.salt, "base64"), p.keylen, {
    N: p.N, r: p.r, p: p.p, maxmem: 64 * 1024 * 1024,
  });
  return false;
}

/** Constant-time equality for the legacy plaintext fallback. */
function safeEqual(a, b) {
  const x = crypto.createHash("sha256").update(String(a)).digest();
  const y = crypto.createHash("sha256").update(String(b)).digest();
  return crypto.timingSafeEqual(x, y) && String(a) === String(b);
}

function generatePassword(length = GENERATED_LENGTH) {
  const n = Math.max(MIN_PASSWORD, length);
  const out = [];
  for (let i = 0; i < n - 1; i++) out.push(ALPHABET[crypto.randomInt(ALPHABET.length)]);
  // One symbol at a random position (some partner systems ask for one).
  out.splice(crypto.randomInt(out.length + 1), 0, SYMBOLS[crypto.randomInt(SYMBOLS.length)]);
  return out.join("");
}

function validPassword(password) {
  const s = String(password == null ? "" : password);
  return s.trim() === s && s.length >= MIN_PASSWORD && s.length <= MAX_PASSWORD;
}

function validUsername(username) {
  const s = String(username == null ? "" : username).trim();
  return s.length >= 3 && s.length <= 64 && /^[\p{L}\p{N}._@-]+$/u.test(s);
}

module.exports = {
  SECRETS,
  LOOKUP,
  ROLE_BRAND,
  ROLE_AGENCY,
  SCRYPT,
  MIN_PASSWORD,
  normUser,
  lookupKey,
  companySecretId,
  campaignSecretId,
  hashPassword,
  verifyPassword,
  dummyVerify,
  safeEqual,
  generatePassword,
  validPassword,
  validUsername,
};
