#!/usr/bin/env node
/**
 * Keeps the dev admin (dev-admin@example.com on tashil-gift-dev) on the
 * password Mohamed chose, stored in the GitHub secret DEV_ADMIN_PASSWORD.
 * Runs on every push to dev. Does nothing when the secret is empty or the
 * user does not exist yet. Never prints the password. Never production.
 *
 * Usage: GOOGLE_APPLICATION_CREDENTIALS=<dev key> DEV_ADMIN_PASSWORD=... \
 *          node tool/dev/pin_dev_admin_password.js tashil-gift-dev
 */
"use strict";

const fs = require("node:fs");
const path = require("node:path");
const { createRequire } = require("node:module");

const DEV_PROJECT = "tashil-gift-dev";
const ADMIN_EMAIL = "dev-admin@example.com";

async function main() {
  const project = process.argv[2];
  if (project !== DEV_PROJECT) {
    console.error(`Refusing: the only allowed project is ${DEV_PROJECT}.`);
    process.exit(2);
  }
  const keyFile = process.env.GOOGLE_APPLICATION_CREDENTIALS || "";
  const keyProject = keyFile ? JSON.parse(fs.readFileSync(keyFile, "utf8")).project_id : "";
  if (keyProject !== DEV_PROJECT) {
    console.error(`Refusing: the credentials belong to '${keyProject}', not ${DEV_PROJECT}.`);
    process.exit(2);
  }
  const password = process.env.DEV_ADMIN_PASSWORD || "";
  if (!password) {
    console.log("DEV_ADMIN_PASSWORD is not set: the dev admin password is left as it is.");
    return;
  }
  const fnRequire = createRequire(path.join(__dirname, "..", "..", "functions", "package.json"));
  const { initializeApp } = fnRequire("firebase-admin/app");
  const { getAuth } = fnRequire("firebase-admin/auth");
  const auth = getAuth(initializeApp({ projectId: DEV_PROJECT }, "pin-dev-admin"));
  let user;
  try {
    user = await auth.getUserByEmail(ADMIN_EMAIL);
  } catch (err) {
    if (err.code === "auth/user-not-found") {
      console.log(`${ADMIN_EMAIL} does not exist yet; the seed creates it with DEV_ADMIN_PASSWORD.`);
      return;
    }
    throw err;
  }
  await auth.updateUser(user.uid, { password });
  console.log(`${ADMIN_EMAIL}: password set to DEV_ADMIN_PASSWORD (not printed).`);
}

main().catch((err) => {
  console.error(err.message || err);
  process.exit(1);
});
