/**
 * Small in-memory Firestore for unit tests (TAG-70): doc get/set/update/
 * delete, getAll, where("f","==",v).get() and runTransaction. Understands
 * FieldValue.delete() / serverTimestamp() / increment().
 */
const { FieldValue } = require("firebase-admin/firestore");

const DELETE = FieldValue.delete();
const isDelete = (v) => v && typeof v.isEqual === "function" && v.isEqual(DELETE);
const isServerTs = (v) => v && typeof v.isEqual === "function" && v.isEqual(FieldValue.serverTimestamp());

function resolve(prev, value) {
  if (isServerTs(value)) return new Date();
  if (value && value.constructor && value.constructor.name === "NumericIncrementTransform") {
    return (Number(prev) || 0) + value.operand;
  }
  return value;
}

function fakeDb(initial = {}) {
  let autoId = 0;
  const store = new Map(Object.entries(initial).map(([k, v]) => [k, structuredClone(v)]));
  const snap = (path) => ({
    id: path.split("/").pop(),
    exists: store.has(path),
    data: () => (store.has(path) ? structuredClone(store.get(path)) : undefined),
    get: (field) => (store.has(path) ? structuredClone(store.get(path)[field]) : undefined),
    ref: ref(path),
  });
  const apply = (path, data, merge) => {
    const base = merge && store.has(path) ? store.get(path) : {};
    const out = { ...base };
    for (const [k, v] of Object.entries(data)) {
      if (isDelete(v)) delete out[k];
      else out[k] = resolve(base[k], v);
    }
    store.set(path, out);
  };
  function ref(path) {
    return {
      path,
      id: path.split("/").pop(),
      get: async () => snap(path),
      set: async (data, opts) => apply(path, data, opts && opts.merge),
      update: async (data) => {
        if (!store.has(path)) throw new Error(`NOT_FOUND ${path}`);
        apply(path, data, true);
      },
      delete: async () => void store.delete(path),
      collection: (c) => collection(`${path}/${c}`),
    };
  }
  function collection(name) {
    const matches = (x, op, value) => {
      if (op === "==") return x === value;
      if (op === "in") return value.includes(x);
      if (op === ">") return typeof x === typeof value && x > value;
      if (op === "array-contains-any") return Array.isArray(x) && x.some((y) => value.includes(y));
      return false;
    };
    const query = (filters, max = Infinity) => ({
      where: (field, op, value) => query(filters.concat([[field, op, value]]), max),
      limit: (n) => query(filters, n),
      select: () => query(filters, max),
      get: async () => {
        const docs = [];
        for (const [path, data] of store) {
          const rest = path.slice(name.length + 1);
          if (!path.startsWith(name + "/") || rest.includes("/") || docs.length >= max) continue;
          if (filters.every(([field, op, value]) => matches(data[field], op, value))) docs.push(snap(path));
        }
        return { docs, empty: docs.length === 0, size: docs.length };
      },
      count: () => ({
        get: async () => {
          const { size } = await query(filters, max).get();
          return { data: () => ({ count: size }) };
        },
      }),
    });
    return {
      doc: (id) => ref(`${name}/${id === undefined ? `auto${++autoId}` : id}`),
      where: (field, op, value) => query([[field, op, value]]),
      select: () => query([]),
      limit: (n) => query([], n),
      get: async () => {
        const docs = [...store.keys()]
          .filter((p) => p.startsWith(name + "/") && !p.slice(name.length + 1).includes("/"))
          .map(snap);
        return { docs, empty: docs.length === 0, size: docs.length };
      },
    };
  }
  const db = {
    store,
    collection,
    doc: (path) => ref(path),
    getAll: async (...refs) => refs.map((r) => snap(r.path)),
    runTransaction: async (fn) => {
      const writes = [];
      const tx = {
        get: async (r) => (r.path ? snap(r.path) : r.get()),
        set: (r, data, opts) => writes.push(() => apply(r.path, data, opts && opts.merge)),
        update: (r, data) => writes.push(() => {
          if (!store.has(r.path)) throw new Error(`NOT_FOUND ${r.path}`);
          apply(r.path, data, true);
        }),
        delete: (r) => writes.push(() => store.delete(r.path)),
      };
      const result = await fn(tx);
      for (const w of writes) w();
      return result;
    },
    batch: () => {
      const writes = [];
      return {
        set: (r, data, opts) => writes.push(() => apply(r.path, data, opts && opts.merge)),
        update: (r, data) => writes.push(() => apply(r.path, data, true)),
        delete: (r) => writes.push(() => store.delete(r.path)),
        commit: async () => writes.forEach((w) => w()),
      };
    },
  };
  return db;
}

module.exports = { fakeDb };
