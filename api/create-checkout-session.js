// Stripe Checkout Session creator — Vercel serverless function.
//
// Creates a hosted Stripe Checkout page for credit purchases.
// Called from the Flutter web store when user clicks "Buy Credits".
//
// Environment variables (set in Vercel dashboard):
//   STRIPE_SECRET_KEY      — Stripe secret key (sk_live_... or sk_test_...)
//   STRIPE_PUBLISHABLE_KEY — Stripe publishable key (pk_live_... or pk_test_...)
//   NEXT_PUBLIC_SITE_URL   — Your site URL (e.g., https://valoric.dev)

import Stripe from 'stripe';

const stripe = new Stripe(process.env.STRIPE_SECRET_KEY ?? '', {
  apiVersion: '2026-07-29.dahlia',
});

// Credit package definitions — must match the Flutter app.
const PACKAGES = {
  starter: {
    name: 'Valoric Starter',
    credits: 10,
    priceCents: 900,
    description: '10 generations — perfect for trying Valoric',
  },
  pro: {
    name: 'Valoric Pro',
    credits: 50,
    priceCents: 3900,
    description: '50 generations — for regular use',
  },
  team: {
    name: 'Valoric Team',
    credits: 200,
    priceCents: 14900,
    description: '200 generations — for teams and agencies',
  },
};

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'Method not allowed' });
  }

  try {
    const { packageId, customerEmail } = req.body;

    const pkg = PACKAGES[packageId];
    if (!pkg) {
      return res.status(400).json({ error: `Unknown package: ${packageId}` });
    }

    const baseUrl = process.env.NEXT_PUBLIC_SITE_URL ?? 'http://localhost:3000';

    // Create a Stripe Checkout Session.
    const session = await stripe.checkout.sessions.create({
      mode: 'payment',
      customer_email: customerEmail,
      line_items: [
        {
          price_data: {
            currency: 'usd',
            product_data: {
              name: pkg.name,
              description: pkg.description,
            },
            unit_amount: pkg.priceCents,
          },
          quantity: 1,
        },
      ],
      success_url: `${baseUrl}/success?session_id={CHECKOUT_SESSION_ID}`,
      cancel_url: `${baseUrl}/#options`,
      metadata: {
        package: packageId,
        credits: String(pkg.credits),
      },
    });

    return res.status(200).json({ url: session.url });
  } catch (error) {
    console.error('Stripe checkout error:', error);
    return res.status(500).json({ error: 'Failed to create checkout session' });
  }
}
