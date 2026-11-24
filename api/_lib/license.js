// Pure entitlement rules for the billing API. Every function here takes its
// dependencies explicitly, so the money loop is testable with no Stripe account
// and no Redis instance — the same standard the Dart kernel holds itself to.

import { randomBytes } from 'node:crypto';

// Crockford base32: I, L, O and U are omitted so a key read aloud is unambiguous.
const ALPHABET = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

export const LICENSE_PREFIX = 'lic:';
export const CREDIT_PREFIX = 'cred:';
export const SESSION_PREFIX = 'ses:';

export function newLicenseKey(bytes = randomBytes(12)) {
  const group = (start) =>
    Array.from(bytes.slice(start, start + 4))
      .map((b) => ALPHABET[b % ALPHABET.length])
      .join('');
  return `VLR-${group(0)}-${group(4)}-${group(8)}`;
}

export function mintPayload({ email, credits, sessionId, now = new Date() }) {
  if (!Number.isInteger(credits) || credits <= 0) {
    throw new Error('credits must be a positive integer');
  }
  if (!sessionId) throw new Error('sessionId is required');
  return {
    email: email ?? null,
    credits,
    sessionId,
    created: now.toISOString(),
    status: 'active',
  };
}

// DECR is atomic per command. The compensating INCR makes an over-spend
// self-healing: a process killed between the two leaves the counter negative,
// and the next attempt restores it and refuses. No Lua, no lock.
export async function consumeCredit(redisFn, key) {
  const counter = `${CREDIT_PREFIX}${key}`;
  const remaining = Number(await redisFn('DECR', counter));
  if (remaining < 0) {
    await redisFn('INCR', counter);
    return -1;
  }
  return remaining;
}
