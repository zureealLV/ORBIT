// Imported .osk archives live in this browser only.
//
// The local build serves a machine-wide default skin from /api/skins/default; a static deployment
// has no such endpoint, so an imported skin used to disappear on every reload. Keep the archive in
// IndexedDB so the skin survives a refresh without uploading anything to a server.

const DB_NAME = 'orbit-skins';
const STORE = 'archives';
const KEY = 'imported';

export interface StoredSkin {
  bytes: ArrayBuffer;
  name: string;
  savedAt: number;
}

function open(): Promise<IDBDatabase> {
  return new Promise((resolve, reject) => {
    const request = indexedDB.open(DB_NAME, 1);
    request.onupgradeneeded = () => {
      const db = request.result;
      if (!db.objectStoreNames.contains(STORE)) db.createObjectStore(STORE);
    };
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error ?? new Error('无法打开本地皮肤存储'));
  });
}

async function run<T>(mode: IDBTransactionMode, action: (store: IDBObjectStore) => IDBRequest): Promise<T> {
  const db = await open();
  try {
    return await new Promise<T>((resolve, reject) => {
      const tx = db.transaction(STORE, mode);
      const request = action(tx.objectStore(STORE));
      request.onsuccess = () => resolve(request.result as T);
      request.onerror = () => reject(request.error ?? new Error('本地皮肤存储失败'));
    });
  } finally {
    db.close();
  }
}

export async function saveImportedSkin(bytes: ArrayBuffer, name: string): Promise<void> {
  const record: StoredSkin = { bytes, name, savedAt: Date.now() };
  await run<void>('readwrite', store => store.put(record, KEY));
}

export function loadImportedSkin(): Promise<StoredSkin | undefined> {
  return run<StoredSkin | undefined>('readonly', store => store.get(KEY));
}

export async function clearImportedSkin(): Promise<void> {
  await run<void>('readwrite', store => store.delete(KEY));
}

export function skinsAvailable(): boolean {
  return typeof indexedDB !== 'undefined';
}
