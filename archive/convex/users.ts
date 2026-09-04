import { mutation, query } from "./_generated/server";
import { v } from "convex/values";

/// Sign in (or up). No password — the account is the identity.
/// A real auth layer (Clerk, magic link) replaces this.
export const signIn = mutation({
  args: { email: v.string(), name: v.string() },
  handler: async (ctx, { email, name }) => {
    const existing = await ctx.db
      .query("users")
      .withIndex("by_email", (q) => q.eq("email", email))
      .first();
    if (existing) return existing.id;
    const now = Date.now();
    const id = await ctx.db.insert("users", {
      email,
      name,
      createdAt: now,
    });
    // Mint 3 free trial credits for new users.
    await ctx.db.insert("creditTransactions", {
      userId: id,
      amount: 3,
      reason: "free_trial",
      createdAt: now,
    });
    return id;
  },
});

export const me = query({
  args: { userId: v.id("users") },
  handler: async (ctx, { userId }) => {
    return await ctx.db.get(userId);
  },
});
