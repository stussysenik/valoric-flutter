import assert from 'node:assert/strict';
import { test } from 'node:test';
import { newLicenseKey, mintPayload, consumeCredit } from './license.js';
import { licenseHandler, consumeHandler } from './handlers.js';

const fakeRedis = (seed = {}) => {
  const store = new Map(Object.entries(seed));
  const fn = async (cmd, key, ...rest) => {
    const n = Number(store.get(key) ?? 0);
    if (cmd === 'DECR') {
      store.set(key, String(n - 1));
      return n - 1;
    }
    if (cmd === 'INCR') {
      store.set(key, String(n + 1));
      return n + 1;
    }
    if (cmd === 'SET') {
      store.set(key, rest[0]);
      return 'OK';
    }
    if (cmd === 'GET') return store.get(key) ?? null;
    throw new Error(`unexpected command ${cmd}`);
  };
  return { fn, store };
};

test('license keys are unique, canonical and avoid ambiguous letters', () => {
  const seen = new Set();
  for (let i = 0; i < 1000; i++) {
    const key = newLicenseKey();
    assert.match(
      key,
      /^VLR-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}$/,
    );
    seen.add(key);
  }
  assert.equal(seen.size, 1000);
});

test('mint payload records the session for idempotency', () => {
  const payload = mintPayload({
    email: 'a@b.c',
    credits: 10,
    sessionId: 'cs_1',
    now: new Date('2026-11-25T00:00:00.000Z'),
  });
  assert.equal(payload.credits, 10);
  assert.equal(payload.status, 'active');
  assert.equal(payload.sessionId, 'cs_1');
  assert.equal(payload.created, '2026-11-25T00:00:00.000Z');
});

test('mint payload refuses a non-positive credit count', () => {
  assert.throws(
    () => mintPayload({ credits: 0, sessionId: 'cs_1' }),
    /positive integer/,
  );
});

test('consume decrements and reports the remainder', async () => {
  const { fn } = fakeRedis({ 'cred:VLR-7K3M-9QP2-XT4N': '10' });
  assert.equal(await consumeCredit(fn, 'VLR-7K3M-9QP2-XT4N'), 9);
});

test('consume refuses at zero and leaves the counter untouched', async () => {
  const { fn, store } = fakeRedis({ 'cred:VLR-7K3M-9QP2-XT4N': '0' });
  assert.equal(await consumeCredit(fn, 'VLR-7K3M-9QP2-XT4N'), -1);
  assert.equal(store.get('cred:VLR-7K3M-9QP2-XT4N'), '0');
});

test('two consumes at the last credit: one wins, one is refused', async () => {
  const { fn, store } = fakeRedis({ 'cred:VLR-7K3M-9QP2-XT4N': '1' });
  const results = await Promise.all([
    consumeCredit(fn, 'VLR-7K3M-9QP2-XT4N'),
    consumeCredit(fn, 'VLR-7K3M-9QP2-XT4N'),
  ]);
  assert.deepEqual(results.sort((a, b) => a - b), [-1, 0]);
  assert.equal(store.get('cred:VLR-7K3M-9QP2-XT4N'), '0');
});

const seeded = (overrides = {}) => {
  const key = 'VLR-7K3M-9QP2-XT4N';
  const payload = mintPayload({ credits: 10, sessionId: 'cs_1' });
  return {
    key,
    ...fakeRedis({
      [`ses:cs_1`]: key,
      [`lic:${key}`]: JSON.stringify(payload),
      [`cred:${key}`]: '10',
      ...overrides,
    }),
  };
};

test('license lookup reports pending before the webhook lands', async () => {
  const { fn } = fakeRedis();
  const response = await licenseHandler(
    { method: 'GET', query: { session_id: 'cs_1' } },
    fn,
  );
  assert.equal(response.status, 404);
  assert.equal(response.body.error, 'pending');
});

test('license lookup returns the key and credits after a mint', async () => {
  const { fn, key } = seeded();
  const response = await licenseHandler(
    { method: 'GET', query: { session_id: 'cs_1' } },
    fn,
  );
  assert.equal(response.status, 200);
  assert.deepEqual(response.body, { key, credits: 10, status: 'active' });
});

test('consume rejects an unknown key with 404', async () => {
  const { fn } = fakeRedis();
  const response = await consumeHandler(
    { method: 'POST', body: { key: 'VLR-7K3M-9QP2-XT4N' } },
    fn,
  );
  assert.equal(response.status, 404);
});

test('consume spends a credit and reports the remainder', async () => {
  const { fn, key } = seeded();
  const response = await consumeHandler(
    { method: 'POST', body: { key } },
    fn,
  );
  assert.equal(response.status, 200);
  assert.equal(response.body.remaining, 9);
});

test('consume refuses a revoked license', async () => {
  const key = 'VLR-7K3M-9QP2-XT4N';
  const payload = { ...mintPayload({ credits: 10, sessionId: 'cs_1' }), status: 'revoked' };
  const { fn } = seeded({ [`lic:${key}`]: JSON.stringify(payload) });
  const response = await consumeHandler({ method: 'POST', body: { key } }, fn);
  assert.equal(response.status, 403);
});
