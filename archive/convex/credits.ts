import { mutation, query, internalMutation } from "./_generated/server";
import { v } from "convex/values";

/// Cost of each operation, in credits.
export const CreditCost = {
  generate: 10,
  exportHtml: 2,
  exportDart: 3,
  eval: 1,
  mcpCall: 1,
} as const;

export function costFor(op: string): number {
  switch (op) {
    case "generate":
      return CreditCost.generate;
    case "export_html":
      return CreditCost.exportHtml;
    case "export_dart":
      return CreditCost.exportDart;
    case "eval":
      return CreditCost.eval;
    case "mcp_call":
      return CreditCost.mcpCall;
    default:
      return 1;
  }
}

/// Get current credit balance for a user.
export const getBalance = query({
  args: { userId: v.id("users") },
  handler: async (ctx, { userId }) => {
    const txs = await ctx.db
      .query("creditTransactions")
      .withIndex("by_user", (q) => q.eq("userId", userId))
      .collect();
    return txs.reduce((sum, t) => sum + t.amount, 0);
  },
});

/// Get full transaction history for a user (newest first).
export const getTransactions = query({
  args: { userId: v.id("users") },
  handler: async (ctx, { userId }) => {
    const txs = await ctx.db
      .query("creditTransactions")
      .withIndex("by_user", (q) => q.eq("userId", userId))
      .collect();
    return txs.sort((a, b) => b.createdAt - a.createdAt);
  },
});

/// Check if a user can afford an operation.
export const canAfford = query({
  args: { userId: v.id("users"), operation: v.string() },
  handler: async (ctx, { userId, operation }) => {
    const txs = await ctx.db
      .query("creditTransactions")
      .withIndex("by_user", (q) => q.eq("userId", userId))
      .collect();
    const balance = txs.reduce((sum, t) => sum + t.amount, 0);
    return balance >= costFor(operation);
  },
});

/// Burn credits for an operation. Server-side balance check — the client
/// cannot bypass this. Throws if insufficient.
export const burn = mutation({
  args: {
    userId: v.id("users"),
    operation: v.string(),
    meta: v.optional(v.any()),
  },
  handler: async (ctx, { userId, operation, meta }) => {
    const cost = costFor(operation);
    const txs = await ctx.db
      .query("creditTransactions")
      .withIndex("by_user", (q) => q.eq("userId", userId))
      .collect();
    const balance = txs.reduce((sum, t) => sum + t.amount, 0);
    if (balance < cost) {
      throw new Error(
        `Insufficient credits: need ${cost}, have ${balance}`,
      );
    }
    await ctx.db.insert("creditTransactions", {
      userId,
      amount: -cost,
      reason: operation,
      meta: meta ?? null,
      createdAt: Date.now(),
    });
    return { ok: true, newBalance: balance - cost };
  },
});

/// Mint credits (public — used by tests and manual adjustments).
export const mint = mutation({
  args: {
    userId: v.id("users"),
    amount: v.number(),
    reason: v.string(),
    meta: v.optional(v.any()),
  },
  handler: async (ctx, { userId, amount, reason, meta }) => {
    if (amount <= 0) throw new Error("Mint amount must be positive");
    await ctx.db.insert("creditTransactions", {
      userId,
      amount,
      reason,
      meta: meta ?? null,
      createdAt: Date.now(),
    });
  },
});

/// Mint credits (internal — idempotent, used by the Stripe webhook).
/// If stripeSessionId is provided and already recorded, returns existing
/// transaction instead of minting again (safe for webhook retries).
export const mintCredits = internalMutation({
  args: {
    userId: v.id("users"),
    amount: v.number(),
    reason: v.string(),
    stripeSessionId: v.optional(v.string()),
    meta: v.optional(v.any()),
  },
  handler: async (ctx, { userId, amount, reason, stripeSessionId, meta }) => {
    if (amount <= 0) throw new Error("Mint amount must be positive");
    if (stripeSessionId) {
      const existing = await ctx.db
        .query("creditTransactions")
        .withIndex("by_stripe_session", (q) =>
          q.eq("stripeSessionId", stripeSessionId),
        )
        .first();
      if (existing) {
        return { ok: true, alreadyMinted: true, transactionId: existing._id };
      }
    }
    const transactionId = await ctx.db.insert("creditTransactions", {
      userId,
      amount,
      reason,
      stripeSessionId: stripeSessionId ?? null,
      meta: meta ?? null,
      createdAt: Date.now(),
    });
    return { ok: true, alreadyMinted: false, transactionId };
  },
});
