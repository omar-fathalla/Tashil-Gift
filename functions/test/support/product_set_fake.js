"use strict";

/**
 * TAG-101 test support: an in-memory Firestore with just what
 * product_set.js uses (doc get / set / delete, where ==, in,
 * array-contains-any, limit, batch, transactions that read refs and
 * queries), and a helper that converts a campaign's inline rules to
 * product-set rules exactly like saveCampaignProductSet + saveCampaignEdit.
 */
const ps = require("../../product_set");

class FakeSnap {
  constructor(id, data, ref) { this.id = id; this._data = data; this.ref = ref; this.exists = data != null; }
  data() { return this._data == null ? undefined : JSON.parse(JSON.stringify(this._data)); }
}

class FakeQuery {
  constructor(store, path, filters = [], max = null) { this.store = store; this.path = path; this.filters = filters; this.max = max; }
  where(field, op, value) { return new FakeQuery(this.store, this.path, this.filters.concat([[field, op, value]]), this.max); }
  limit(n) { return new FakeQuery(this.store, this.path, this.filters, n); }
  async get() {
    this.store.reads.push({ kind: "query", path: this.path, filters: this.filters });
    const prefix = `${this.path}/`;
    let docs = [...this.store.docs.entries()]
      .filter(([p]) => p.startsWith(prefix) && !p.slice(prefix.length).includes("/"))
      .filter(([, d]) => this.filters.every(([f, op, v]) => {
        const x = d[f];
        if (op === "==") return x === v;
        if (op === "in") return v.includes(x);
        if (op === "array-contains-any") return Array.isArray(x) && x.some((e) => v.includes(e));
        throw new Error(`op ${op}`);
      }));
    if (this.max != null) docs = docs.slice(0, this.max);
    return { docs: docs.map(([p, d]) => new FakeSnap(p.slice(prefix.length), d, new FakeDoc(this.store, p))), size: docs.length };
  }
}

class FakeDoc {
  constructor(store, path) { this.store = store; this.path = path; this.id = path.split("/").pop(); }
  collection(name) { return new FakeCollection(this.store, `${this.path}/${name}`); }
  async get() {
    this.store.reads.push({ kind: "doc", path: this.path });
    return new FakeSnap(this.id, this.store.docs.get(this.path), this);
  }
  async set(data) { this.store.docs.set(this.path, JSON.parse(JSON.stringify(data))); }
  async delete() { this.store.docs.delete(this.path); }
}

class FakeCollection extends FakeQuery {
  constructor(store, path) { super(store, path); }
  doc(id) { return new FakeDoc(this.store, `${this.path}/${id}`); }
}

function fakeDb() {
  const store = { docs: new Map(), reads: [] };
  const db = {
    store,
    collection: (name) => new FakeCollection(store, name),
    batch() {
      const ops = [];
      return {
        set: (ref, data) => ops.push(() => ref.set(data)),
        delete: (ref) => ops.push(() => ref.delete()),
        commit: async () => { for (const op of ops) await op(); },
      };
    },
    /** Transactions: reads go through tx.get (counted), writes are applied at the end. */
    async runTransaction(fn) {
      const writes = [];
      const tx = {
        txReads: 0,
        get: async (x) => { tx.txReads++; return x.get(); },
        update: (ref, patch) => writes.push(() => {
          const cur = store.docs.get(ref.path);
          if (!cur) throw new Error(`update of missing ${ref.path}`);
          for (const [k, v] of Object.entries(patch)) {
            if (v && typeof v === "object" && /delete/i.test(String(v.methodName || ""))) delete cur[k];
            else cur[k] = v && typeof v === "object" && v.methodName ? { sentinel: v.methodName } : JSON.parse(JSON.stringify(v));
          }
        }),
        set: (ref, data) => writes.push(() => ref.set(data)),
        delete: (ref) => writes.push(() => ref.delete()),
      };
      const out = await fn(tx);
      for (const w of writes) await w();
      db.lastTx = tx;
      return out;
    },
  };
  return db;
}

const VERSION = "pstest00000001";

/**
 * [event] with every rule that lists items converted: lists removed, summary
 * + productSetVersion added, marker set; docs + meta written to [db].
 */
async function convertEvent(db, eventId, event, { setVersion = VERSION } = {}) {
  const rules = (event.promotionalRules || []).map((r) => Object.assign({ id: r.id }, r));
  const listed = rules.filter((r) => ps.hasInlineLists(r));
  const { docs } = ps.buildProductSetDocs(listed, setVersion);
  const meta = ps.buildMeta(listed, setVersion, { docCount: docs.size, createdAtMs: 1 });
  await ps.persistProductSet(db, eventId, docs, { meta });
  const converted = rules.map((r) => {
    if (!ps.hasInlineLists(r)) return r;
    const out = Object.assign({}, r, meta.rules[String(r.id)], { productSetVersion: setVersion });
    delete out.selectedBarcodes;
    delete out.selectedProductNames;
    delete out.selectedProductIds;
    return out;
  });
  return Object.assign({}, event, {
    promotionalRules: converted,
    productSetRuleIds: listed.map((r) => String(r.id)).sort(),
  });
}

module.exports = { fakeDb, convertEvent, VERSION };
