// Small helpers for the Maestro seed scripts (TAG-90): the local Firebase
// emulators' REST APIs only. Every URL is checked to be 127.0.0.1/localhost
// and the project to be demo-*. Nothing here reaches tashil-gift-dev,
// tashil-gift, Gemini or WAHA.
//
//   import { putDoc, str, num, ... } from './emulator_rest.mjs';

export const projectId = 'demo-tashil-branch';
export const host = '127.0.0.1';

if (!projectId.startsWith('demo-')) throw new Error('project must be demo-*');

export function assertLocal(url) {
  const { hostname } = new URL(url);
  if (hostname !== '127.0.0.1' && hostname !== 'localhost') {
    throw new Error(`Refusing non-local URL ${url}`);
  }
}

export const str = (v) => ({ stringValue: v });
export const bool = (v) => ({ booleanValue: v });
export const num = (v) => ({ doubleValue: v });
export const int = (v) => ({ integerValue: String(v) });
export const list = (values) => ({ arrayValue: { values } });
export const map = (fields) => ({ mapValue: { fields } });

const docUrl = (path) =>
  `http://${host}:8080/v1/projects/${projectId}/databases/(default)/documents/${path}`;

/** Writes (replaces) a Firestore document as the emulator owner. */
export async function putDoc(path, fields) {
  const url = docUrl(path);
  assertLocal(url);
  const res = await fetch(url, {
    method: 'PATCH',
    headers: { 'content-type': 'application/json', authorization: 'Bearer owner' },
    body: JSON.stringify({ fields }),
  });
  if (!res.ok) throw new Error(`${res.status} ${path}\n${(await res.text()).slice(0, 400)}`);
}

/** Deletes a Firestore document (no error when it is missing). */
export async function deleteDoc(path) {
  const url = docUrl(path);
  assertLocal(url);
  await fetch(url, { method: 'DELETE', headers: { authorization: 'Bearer owner' } });
}
