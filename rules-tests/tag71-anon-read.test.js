// TAG-71: anonymous (rep link) sessions read only the catalog of a company
// with a running campaign (public_company_slugs/{slug}, server-written), and
// branches only by id or by retailChainId. Retail chains: get by id only.
const fs = require("fs");
const path = require("path");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const {
  doc,
  getDoc,
  setDoc,
  deleteDoc,
  collection,
  query,
  where,
  getDocs,
} = require("firebase/firestore");

const PROJECT_ID = "demo-tashil-gift";
const RULES_DIR = path.resolve(__dirname, "..");

let testEnv;

const anon = () => testEnv.authenticatedContext("rep-1", {
  firebase: { sign_in_provider: "anonymous", identities: {} },
}).firestore();
const admin = () => testEnv.authenticatedContext("admin-1", { role: "admin" }).firestore();
const partner = () => testEnv.authenticatedContext("partner-1", {
  role: "partner", companySlug: "acme", partnerAccess: "read",
}).firestore();
const partnerUnilever = () => testEnv.authenticatedContext("partner-2", {
  role: "partner", companySlug: "unilever", partnerAccess: "read",
}).firestore();
const guest = () => testEnv.unauthenticatedContext().firestore();

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: fs.readFileSync(path.join(RULES_DIR, "firestore.rules"), "utf8"),
    },
  });
});

afterAll(async () => {
  if (testEnv) await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    // The TAG-71 switch is on (reconcile --enable-rules); see "switch off" below.
    await setDoc(doc(db, "public_company_slugs/_ready"), { note: "on" });
    // Companies with a running campaign (written by the server trigger).
    for (const slug of ["acme", "512", "unilever"]) {
      await setDoc(doc(db, `public_company_slugs/${slug}`), { slug, eventIds: ["e1"] });
    }
    await setDoc(doc(db, "company_products/p-acme"), { companySlug: "acme", productName: "A", barcode: "1" });
    await setDoc(doc(db, "company_products/p-512"), { companySlug: "512", productName: "B", barcode: "2" });
    await setDoc(doc(db, "company_products/p-uni"), { companySlug: "unilever", productName: "C", barcode: "3" });
    await setDoc(doc(db, "company_products/p-rival"), { companySlug: "rival", productName: "D", barcode: "4" });
    await setDoc(doc(db, "company_products_meta/acme"), { version: 1 });
    await setDoc(doc(db, "company_products_meta/rival"), { version: 1 });
    await setDoc(doc(db, "branches/b1"), { retailChainId: "chain-a", branchName: "One" });
    await setDoc(doc(db, "branches/b2"), { retailChainId: "chain-b", branchName: "Two" });
    await setDoc(doc(db, "retail_chains/chain-a"), { name: "Chain A" });
  });
});

describe("TAG-71 catalog (company_products)", () => {
  test("anon reads a running company's catalog with ==", async () => {
    const q = query(collection(anon(), "company_products"), where("companySlug", "==", "acme"));
    await assertSucceeds(getDocs(q));
  });

  test("anon reads Unilever on two slugs with whereIn ['512','unilever']", async () => {
    const q = query(collection(anon(), "company_products"), where("companySlug", "in", ["512", "unilever"]));
    const snap = await assertSucceeds(getDocs(q));
    expect(snap.docs.map((d) => d.id).sort()).toEqual(["p-512", "p-uni"]);
  });

  test("anon is refused for a company with no running campaign", async () => {
    const q = query(collection(anon(), "company_products"), where("companySlug", "==", "rival"));
    await assertFails(getDocs(q));
    await assertFails(getDoc(doc(anon(), "company_products/p-rival")));
  });

  test("anon whereIn with one non-public slug is refused", async () => {
    const q = query(collection(anon(), "company_products"), where("companySlug", "in", ["acme", "rival"]));
    await assertFails(getDocs(q));
  });

  test("anon is refused without a companySlug filter", async () => {
    await assertFails(getDocs(collection(anon(), "company_products")));
  });

  test("anon gets one product of a running company by id", async () => {
    await assertSucceeds(getDoc(doc(anon(), "company_products/p-acme")));
  });

  test("admin and same-company partner unchanged", async () => {
    await assertSucceeds(getDocs(collection(admin(), "company_products")));
    await assertSucceeds(getDoc(doc(partner(), "company_products/p-acme")));
    await assertSucceeds(getDocs(query(collection(partner(), "company_products"), where("companySlug", "==", "acme"))));
    await assertFails(getDoc(doc(partner(), "company_products/p-rival")));
    await assertFails(getDocs(query(collection(guest(), "company_products"), where("companySlug", "==", "acme"))));
  });
});

describe("TAG-71 catalog version (company_products_meta)", () => {
  test("anon reads the meta of a running company only", async () => {
    await assertSucceeds(getDoc(doc(anon(), "company_products_meta/acme")));
    await assertFails(getDoc(doc(anon(), "company_products_meta/rival")));
  });

  test("anon reads meta of a running company even before the meta doc exists", async () => {
    await assertSucceeds(getDoc(doc(anon(), "company_products_meta/unilever")));
  });

  test("admin and same-company partner unchanged", async () => {
    await assertSucceeds(getDoc(doc(admin(), "company_products_meta/rival")));
    await assertSucceeds(getDoc(doc(partner(), "company_products_meta/acme")));
    await assertFails(getDoc(doc(partner(), "company_products_meta/rival")));
  });
});

describe("TAG-71 public_company_slugs", () => {
  test("nobody writes it from a client; anon/partner cannot read it", async () => {
    for (const db of [anon(), admin(), partner(), guest()]) {
      await assertFails(setDoc(doc(db, "public_company_slugs/rival"), { slug: "rival" }));
      await assertFails(deleteDoc(doc(db, "public_company_slugs/acme")));
    }
    await assertFails(getDoc(doc(anon(), "public_company_slugs/acme")));
    await assertFails(getDocs(collection(anon(), "public_company_slugs")));
    await assertSucceeds(getDoc(doc(admin(), "public_company_slugs/acme")));
  });
});

describe("TAG-71 branches", () => {
  test("anon gets a branch by id", async () => {
    await assertSucceeds(getDoc(doc(anon(), "branches/b1")));
  });

  test("anon lists branches filtered by retailChainId (== and in)", async () => {
    await assertSucceeds(getDocs(query(collection(anon(), "branches"), where("retailChainId", "==", "chain-a"))));
    const snap = await assertSucceeds(getDocs(query(collection(anon(), "branches"),
      where("retailChainId", "in", ["chain-a", "chain-b"]))));
    expect(snap.size).toBe(2);
  });

  test("anon cannot list all branches", async () => {
    await assertFails(getDocs(collection(anon(), "branches")));
    await assertFails(getDocs(query(collection(anon(), "branches"), where("branchName", "==", "One"))));
  });

  test("admin and partners still list all branches", async () => {
    await assertSucceeds(getDocs(collection(admin(), "branches")));
    await assertSucceeds(getDocs(collection(partner(), "branches")));
    await assertSucceeds(getDocs(collection(partnerUnilever(), "branches")));
    await assertFails(getDocs(collection(guest(), "branches")));
  });
});

describe("TAG-71 retail_chains", () => {
  test("anon gets a chain by id but cannot list", async () => {
    await assertSucceeds(getDoc(doc(anon(), "retail_chains/chain-a")));
    await assertFails(getDocs(collection(anon(), "retail_chains")));
  });

  test("admin and partners still list chains", async () => {
    await assertSucceeds(getDocs(collection(admin(), "retail_chains")));
    await assertSucceeds(getDocs(collection(partner(), "retail_chains")));
  });
});

describe("TAG-71 switch off (no public_company_slugs/_ready): anon reads as before", () => {
  beforeEach(async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await deleteDoc(doc(ctx.firestore(), "public_company_slugs/_ready"));
    });
  });

  test("catalog and meta of any company, with or without a filter", async () => {
    await assertSucceeds(getDocs(query(collection(anon(), "company_products"), where("companySlug", "==", "rival"))));
    await assertSucceeds(getDoc(doc(anon(), "company_products/p-rival")));
    await assertSucceeds(getDocs(collection(anon(), "company_products")));
    await assertSucceeds(getDoc(doc(anon(), "company_products_meta/rival")));
  });

  test("old web bundle: list all branches and chains", async () => {
    await assertSucceeds(getDocs(collection(anon(), "branches")));
    await assertSucceeds(getDocs(collection(anon(), "retail_chains")));
  });

  test("still no client writes and no anon read of public_company_slugs", async () => {
    await assertFails(setDoc(doc(anon(), "public_company_slugs/_ready"), { note: "x" }));
    await assertFails(setDoc(doc(admin(), "public_company_slugs/_ready"), { note: "x" }));
    await assertFails(getDoc(doc(anon(), "public_company_slugs/_ready")));
    await assertFails(getDocs(query(collection(guest(), "company_products"), where("companySlug", "==", "acme"))));
  });
});
