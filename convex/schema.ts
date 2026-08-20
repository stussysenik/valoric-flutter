import { defineSchema, defineTable } from "convex/server";
import { v } from "convex/values";

export default defineSchema({
  // ── Users ──────────────────────────────────────────────────────────────────
  users: defineTable({
    email: v.string(),
    name: v.string(),
    avatarUrl: v.optional(v.string()),
    createdAt: v.number(),
  }).index("by_email", ["email"]),

  // ── Organizations ──────────────────────────────────────────────────────────
  organizations: defineTable({
    name: v.string(),
    slug: v.string(),
    planId: v.string(), // 'free' | 'pro' | 'business' | 'managed'
    hostingMode: v.string(), // 'managed' | 'selfHosted'
    hostingDomain: v.optional(v.string()),
    hostingRegion: v.optional(v.string()),
    createdAt: v.number(),
    updatedAt: v.number(),
  }),

  // ── Members (seats) ────────────────────────────────────────────────────────
  members: defineTable({
    orgId: v.id("organizations"),
    userId: v.id("users"),
    email: v.string(),
    role: v.string(), // 'owner' | 'admin' | 'editor' | 'viewer'
    joinedAt: v.number(),
  })
    .index("by_org", ["orgId"])
    .index("by_user", ["userId"])
    .index("by_org_user", ["orgId", "userId"]),

  // ── Projects ───────────────────────────────────────────────────────────────
  projects: defineTable({
    orgId: v.id("organizations"),
    name: v.string(),
    irJson: v.optional(v.string()), // Valoric IR document
    createdAt: v.number(),
    updatedAt: v.number(),
  }).index("by_org", ["orgId"]),

  // ── Outputs (emitted assets) ───────────────────────────────────────────────
  outputs: defineTable({
    projectId: v.id("projects"),
    name: v.string(),
    emitTarget: v.string(), // 'html' | 'dart' | 'svg' | 'png' | 'three' | 'glb'
    status: v.string(), // 'draft' | 'review' | 'approved' | 'shipped'
    content: v.optional(v.string()),
    createdAt: v.number(),
  })
    .index("by_project", ["projectId"])
    .index("by_status", ["status"]),

  // ── Credit Transactions ────────────────────────────────────────────────────
  creditTransactions: defineTable({
    userId: v.id("users"),
    orgId: v.optional(v.id("organizations")),
    amount: v.number(), // positive = mint, negative = burn
    reason: v.string(),
    stripeSessionId: v.optional(v.string()),
    meta: v.optional(v.any()),
    createdAt: v.number(),
  })
    .index("by_user", ["userId"])
    .index("by_org", ["orgId"])
    .index("by_stripe_session", ["stripeSessionId"]),

  // ── Checkout Sessions ─────────────────────────────────────────────────────
  checkoutSessions: defineTable({
    stripeSessionId: v.string(),
    userId: v.id("users"),
    packageId: v.string(),
    credits: v.number(),
    priceCents: v.number(),
    status: v.string(), // 'pending' | 'completed' | 'expired'
    customerEmail: v.optional(v.string()),
    createdAt: v.number(),
    completedAt: v.optional(v.number()),
  })
    .index("by_stripe_id", ["stripeSessionId"])
    .index("by_user", ["userId"]),

  // ── Webhook Events ────────────────────────────────────────────────────────
  webhookEvents: defineTable({
    eventType: v.string(),
    stripeSessionId: v.string(),
    signatureValid: v.boolean(),
    creditsMinted: v.number(),
    processingTimeMs: v.number(),
    error: v.optional(v.string()),
    createdAt: v.number(),
  }).index("by_session", ["stripeSessionId"]),
});
