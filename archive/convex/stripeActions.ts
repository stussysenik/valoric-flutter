import { action, internalMutation, query } from "./_generated/server";
import { v } from "convex/values";

// Credit packages — matches Flutter CreditPackages (source of truth).
// $9 = 100 credits, $39 = 500 credits, $149 = 2000 credits.
export const PACKAGES: Record<
  string,
  { name: string; credits: number; priceCents: number; description: string }
> = {
  starter: {
    name: "Valoric Starter",
    credits: 100,
    priceCents: 900,
    description: "100 credits — 10 generations, perfect for trying Valoric",
  },
  pro: {
    name: "Valoric Pro",
    credits: 500,
    priceCents: 3900,
    description: "500 credits — 50 generations, for regular use",
  },
  team: {
    name: "Valoric Team",
    credits: 2000,
    priceCents: 14900,
    description: "2000 credits — 200 generations, for teams and agencies",
  },
};

/// Create a Stripe Checkout Session and record it in the database.
export const createCheckoutSession = action({
  args: {
    packageId: v.string(),
    userId: v.id("users"),
    customerEmail: v.string(),
    baseUrl: v.string(),
  },
  handler: async (ctx, { packageId, userId, customerEmail, baseUrl }) => {
    const pkg = PACKAGES[packageId];
    if (!pkg) throw new Error(`Unknown package: ${packageId}`);

    const secretKey = process.env.STRIPE_SECRET_KEY;
    if (!secretKey) {
      throw new Error("STRIPE_SECRET_KEY not configured");
    }

    // Build the request to Stripe's API directly (no SDK needed for creation).
    const body = new URLSearchParams({
      mode: "payment",
      customer_email: customerEmail,
      "line_items[0][price_data][currency]": "usd",
      "line_items[0][price_data][product_data][name]": pkg.name,
      "line_items[0][price_data][product_data][description]": pkg.description,
      "line_items[0][price_data][unit_amount]": String(pkg.priceCents),
      "line_items[0][quantity]": "1",
      success_url: `${baseUrl}/success?session_id={CHECKOUT_SESSION_ID}`,
      cancel_url: `${baseUrl}/pricing`,
      "metadata[packageId]": packageId,
      "metadata[credits]": String(pkg.credits),
      "metadata[userId]": userId,
    });

    const resp = await fetch("https://api.stripe.com/v1/checkout/sessions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${secretKey}`,
        "Content-Type": "application/x-www-form-urlencoded",
      },
      body,
    });

    if (!resp.ok) {
      const errText = await resp.text();
      throw new Error(`Stripe error ${resp.status}: ${errText}`);
    }

    const session = (await resp.json()) as { id: string; url: string };

    // Record the pending checkout session.
    await ctx.runMutation(internal.stripeActions.recordCheckoutSession, {
      stripeSessionId: session.id,
      userId,
      packageId,
      credits: pkg.credits,
      priceCents: pkg.priceCents,
      customerEmail,
    });

    return { url: session.url };
  },
});

/// Record a checkout session in the database (internal).
export const recordCheckoutSession = internalMutation({
  args: {
    stripeSessionId: v.string(),
    userId: v.id("users"),
    packageId: v.string(),
    credits: v.number(),
    priceCents: v.number(),
    customerEmail: v.string(),
  },
  handler: async (ctx, args) => {
    await ctx.db.insert("checkoutSessions", {
      stripeSessionId: args.stripeSessionId,
      userId: args.userId,
      packageId: args.packageId,
      credits: args.credits,
      priceCents: args.priceCents,
      status: "pending",
      customerEmail: args.customerEmail,
      createdAt: Date.now(),
    });
  },
});

/// Mark a checkout session as completed.
export const markCompleted = internalMutation({
  args: { stripeSessionId: v.string() },
  handler: async (ctx, { stripeSessionId }) => {
    const session = await ctx.db
      .query("checkoutSessions")
      .withIndex("by_stripe_id", (q) =>
        q.eq("stripeSessionId", stripeSessionId),
      )
      .first();
    if (session) {
      await ctx.db.patch(session._id, {
        status: "completed",
        completedAt: Date.now(),
      });
    }
  },
});

/// Mark a checkout session as expired.
export const markExpired = internalMutation({
  args: { stripeSessionId: v.string() },
  handler: async (ctx, { stripeSessionId }) => {
    const session = await ctx.db
      .query("checkoutSessions")
      .withIndex("by_stripe_id", (q) =>
        q.eq("stripeSessionId", stripeSessionId),
      )
      .first();
    if (session) {
      await ctx.db.patch(session._id, { status: "expired" });
    }
  },
});

/// Verify a checkout session.
export const verifySession = query({
  args: { stripeSessionId: v.string() },
  handler: async (ctx, { stripeSessionId }) => {
    return await ctx.db
      .query("checkoutSessions")
      .withIndex("by_stripe_id", (q) =>
        q.eq("stripeSessionId", stripeSessionId),
      )
      .first();
  },
});
