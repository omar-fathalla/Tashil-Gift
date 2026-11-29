// Shared helpers for the Maestro seeds (maestro/support/seed_<journey>.mjs).
// Not a seed itself: tool/ci/maestro_web.sh runs only seed_*.mjs.
//
// Local only: every URL must be 127.0.0.1/localhost and the project
// demo-tashil-branch. Nothing here reaches tashil-gift-dev, tashil-gift,
// Gemini or WAHA.

export const projectId = 'demo-tashil-branch';
export const host = '127.0.0.1';
if (!projectId.startsWith('demo-')) throw new Error('project must be demo-*');

const owner = { authorization: 'Bearer owner' };
const docs = `http://${host}:8080/v1/projects/${projectId}/databases/(default)/documents`;

export function assertLocal(url) {
  const { hostname } = new URL(url);
  if (hostname !== '127.0.0.1' && hostname !== 'localhost') {
    throw new Error(`Refusing non-local URL ${url}`);
  }
}

export async function post(url, body, headers = {}) {
  assertLocal(url);
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...headers },
    body: JSON.stringify(body),
  });
  const text = await res.text();
  if (!res.ok && !text.includes('EMAIL_EXISTS')) {
    throw new Error(`${res.status} ${url}\n${text.slice(0, 400)}`);
  }
  return text ? JSON.parse(text) : {};
}

/** Creates or overwrites a Firestore emulator document (REST fields). */
export async function putDoc(collection, id, fields) {
  const url = `${docs}/${collection}/${id}`;
  assertLocal(url);
  const res = await fetch(url, {
    method: 'PATCH',
    headers: { 'content-type': 'application/json', ...owner },
    body: JSON.stringify({ fields }),
  });
  if (!res.ok) throw new Error(`${res.status} ${collection}/${id}\n${(await res.text()).slice(0, 400)}`);
}

/** Deletes one document; a missing document is fine. */
export async function deleteDoc(collection, id) {
  const url = `${docs}/${collection}/${id}`;
  assertLocal(url);
  const res = await fetch(url, { method: 'DELETE', headers: owner });
  if (!res.ok && res.status !== 404) throw new Error(`${res.status} delete ${collection}/${id}`);
}

export const str = (v) => ({ stringValue: v });
export const bool = (v) => ({ booleanValue: v });
export const num = (v) => ({ doubleValue: v });
export const int = (v) => ({ integerValue: String(v) });
export const list = (values) => ({ arrayValue: { values } });
export const map = (fields) => ({ mapValue: { fields } });
