/**
 * Just enough Firestore for readers: documents by path (`docs`), the filters
 * ==, in and array-contains-any, batches, and a count of the documents read.
 * `failQuery = n` makes the nth query reject.
 */
function fakeDb(docs) {
  const db = { docs: { ...docs }, reads: 0, failQuery: 0 };
  let queries = 0;
  const doc = (path) => ({
    path,
    get: async () => {
      db.reads++;
      return { exists: path in db.docs, data: () => db.docs[path] };
    },
    collection: (name) => collection(`${path}/${name}`),
  });
  const query = (base, filters) => ({
    select: () => query(base, filters),
    where: (field, op, value) => query(base, [...filters, (d) => (op === "==" ? d[field] === value
      : op === "in" ? value.includes(d[field])
        : (d[field] || []).some((x) => value.includes(x)))]),
    get: async () => {
      if (++queries === db.failQuery) throw new Error("query failed");
      const found = Object.keys(db.docs)
        .filter((p) => p.startsWith(`${base}/`) && !p.slice(base.length + 1).includes("/") && filters.every((f) => f(db.docs[p])));
      db.reads += found.length;
      return { docs: found.map((p) => ({ id: p.split("/").pop(), data: () => db.docs[p] })) };
    },
  });
  const collection = (base) => ({ ...query(base, []), doc: (id) => doc(`${base}/${id}`) });
  return Object.assign(db, {
    collection,
    doc,
    batch: () => {
      const work = [];
      return {
        set: (ref, data) => work.push(() => { db.docs[ref.path] = data; }),
        delete: (ref) => work.push(() => { delete db.docs[ref.path]; }),
        commit: async () => work.forEach((f) => f()),
      };
    },
  });
}

module.exports = { fakeDb };
