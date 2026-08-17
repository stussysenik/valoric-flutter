// Stripe webhook handler — Vercel serverless function.
//
// Receives events from Stripe when payments complete. Confirms the checkout
// session and mints credits to the user's account.
//
// In a full deployment, this would update a database. For the MVP, we return
// 200 so Stripe stops retrying. The frontend polls for credit updates.

import Stripe from 'stripe';

const stripe = new Stripe(process.env.STRIPE_SECRET_KEY ?? '', {
  apiVersion: '2026-07-29.dahlia',
});

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'Method not allowed' });
  }

  const sig = req.headers['stripe-signature'];
  const webhookSecret = process.env.STRIPE_WEBHOOK_SECRET;

  if (!sig || !webhookSecret) {
    return res.status(400).json({ error: 'Missing signature or webhook secret' });
  }

  try {
    const event = stripe.webhooks.constructEvent(
      req.body,
      sig,
      webhookSecret,
    );

    switch (event.type) {
      case 'checkout.session.completed': {
        const session = event.data.object;
        // Payment succeeded — in production, look up the user by
        // session.customer_email and mint credits.
        console.log('Payment succeeded:', {
          sessionId: session.id,
          customerEmail: session.customer_email,
          metadata: session.metadata,
        });
        // TODO: Mint credits to user account in database.
        break;
      }
      case 'checkout.session.expired': {
        // User didn't complete payment in time.
        console.log('Checkout expired:', event.data.object.id);
        break;
      }
      default:
        console.log('Unhandled event type:', event.type);
    }

    return res.status(200).json({ received: true });
  } catch (error) {
    console.error('Webhook error:', error);
    return res.status(400).json({ error: 'Webhook signature verification failed' });
  }
}

// Vercel needs the raw body for signature verification.
export const config = {
  api: {
    bodyParser: false,
  },
};
