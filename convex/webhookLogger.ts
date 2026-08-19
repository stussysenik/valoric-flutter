import { internalMutation } from "./_generated/server";
import { v } from "convex/values";

/// Log a webhook event (internal — called from the HTTP webhook handler).
export const log = internalMutation({
  args: {
    eventType: v.string(),
    stripeSessionId: v.string(),
    signatureValid: v.boolean(),
    creditsMinted: v.number(),
    processingTimeMs: v.number(),
    error: v.optional(v.string()),
  },
  handler: async (ctx, args) => {
    await ctx.db.insert("webhookEvents", {
      eventType: args.eventType,
      stripeSessionId: args.stripeSessionId,
      signatureValid: args.signatureValid,
      creditsMinted: args.creditsMinted,
      processingTimeMs: args.processingTimeMs,
      error: args.error ?? null,
      createdAt: Date.now(),
    });
  },
});

/// Query recent webhook events (newest first).
export const recent = internalMutation({
  args: { limit: v.optional(v.number()) },
  handler: async (ctx, { limit }) => {
    const events = await ctx.db
      .query("webhookEvents")
      .order("desc")
      .collect();
    return events.slice(0, limit ?? 50);
  },
});
