// Pure request handlers. They take the request shape and an injected Redis
// function, and return {status, body} — no HTTP server, no socket, no Stripe.
// The Vercel files in api/ are thin adapters over these.

import { consumeCredit, CREDIT_PREFIX, LICENSE_PREFIX, SESSION_PREFIX } from './license.js';

const KEY_PATTERN = /^VLR-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}$/;

const result = (status, body) => ({ status, body });

export async function licenseHandler(req, redisFn) {
  if (req.method !== 'GET') return result(405, { error: 'Method not allowed' });

  const sessionId = req.query?.session_id;
  if (sessionId) {
    const key = await redisFn('GET', `${SESSION_PREFIX}${sessionId}`);
    if (!key) return result(404, { error: 'pending' });
    const raw = await redisFn('GET', `${LICENSE_PREFIX}${key}`);
    if (!raw) return result(404, { error: 'pending' });
    const payload = JSON.parse(raw);
    return result(200, {
      key,
      credits: payload.credits,
      status: payload.status,
    });
  }

  const key = req.query?.key;
  if (!key || !KEY_PATTERN.test(key)) {
    return result(400, { error: 'session_id or key is required' });
  }
  const raw = await redisFn('GET', `${LICENSE_PREFIX}${key}`);
  if (!raw) return result(404, { error: 'unknown key' });
  const payload = JSON.parse(raw);
  const remaining = Number(await redisFn('GET', `${CREDIT_PREFIX}${key}`) ?? 0);
  return result(200, { remaining, status: payload.status });
}

export async function consumeHandler(req, redisFn) {
  if (req.method !== 'POST') return result(405, { error: 'Method not allowed' });

  const key = req.body?.key;
  if (!key || !KEY_PATTERN.test(key)) {
    return result(400, { error: 'a valid key is required' });
  }

  const raw = await redisFn('GET', `${LICENSE_PREFIX}${key}`);
  if (!raw) return result(404, { error: 'unknown key' });
  const payload = JSON.parse(raw);
  if (payload.status !== 'active') {
    return result(403, { error: 'license is revoked' });
  }

  const remaining = await consumeCredit(redisFn, key);
  if (remaining < 0) return result(402, { error: 'no credits' });
  return result(200, { remaining });
}
