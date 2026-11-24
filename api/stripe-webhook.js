// Stripe webhook handler — Vercel serverless function.
//
// Verifies the signature over the RAW body, then mints a license key and its
// credit counter. The session id is the idempotency key: a redelivered event is
// a no-op, and `ses:` is written LAST so it acts as the commit marker.
//
// Env: STRIPE_SECRET_KEY, STRIPE_WEBHOOK_SECRET,
//      UPSTASH_REDIS_REST_URL, UPSTASH_REDIS_REST_TOKEN.

import Stripe from 'stripe';

import {
  CREDIT_PREFIX,
  LICENSE_PREFIX,
  SESSION_PREFIX,
  mintPayload,
  newLicenseKey,
} from './_lib/license.js';
import { redis } from './_lib/redis.js';

const stripe = new Stripe(process.env.STRIPE_SECRET_KEY ?? '', {
  apiVersion: '2026-07-29.dahlia',
});

async function rawBody(req) {
  const chunks = [];
  for await (const chunk of req) chunks.push(chunk);
  return Buffer.concat(chunks);
}

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'Method not allowed' });
  }

  const signature = req.headers['stripe-signature'];
  const secret = process.env.STRIPE_WEBHOOK_SECRET;
  if (!signature || !secret) {
    return res.status(400).json({ error: 'Missing signature or webhook secret' });
  }

  let event;
  try {
    event = stripe.webhooks.constructEvent(
      await rawBody(req),
      signature,
      secret,
    );
  } catch (error) {
    console.error('Webhook signature verification failed:', error.message);
    return res.status(400).json({ error: 'Webhook signature verification failed' });
  }

  if (event.type === 'checkout.session.expired') {
    return res.status(200).json({ received: true });
  }
  if (event.type !== 'checkout.session.completed') {
    return res.status(200).json({ received: true });
  }

  const session = event.data.object;
  const sessionId = session.id;

  try {
    const existing = await redis('GET', `${SESSION_PREFIX}${sessionId}`);
    if (existing) {
      // Stripe retried an event we already honoured. Do not mint twice.
      return res.status(200).json({ received: true });
    }

    const credits = Number(session.metadata?.credits ?? 0);
    const payload = mintPayload({
      email: session.customer_email,
      credits,
      sessionId,
    });
    const key = newLicenseKey();

    // ses: is written last: it is the commit marker for a retried delivery.
    await redis('SET', `${LICENSE_PREFIX}${key}`, JSON.stringify(payload));
    await redis('SET', `${CREDIT_PREFIX}${key}`, String(credits));
    await redis('SET', `${SESSION_PREFIX}${sessionId}`, key);

    console.log('Minted license', {
      sessionId,
      credits,
      package: session.metadata?.package,
    });
    return res.status(200).json({ received: true });
  } catch (error) {
    // A 500 makes Stripe retry; the session marker prevents a double mint.
    console.error('Mint failed:', error.message);
    return res.status(500).json({ error: 'Mint failed' });
  }
}

// Stripe needs the exact bytes it signed.
export const config = {
  api: {
    bodyParser: false,
  },
};
