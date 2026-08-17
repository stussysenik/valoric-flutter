import { mutation, query } from "./_generated/server";
import { v } from "convex/values";

function slugify(name: string): string {
  return name
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");
}

/// Get the full organization with members, projects, and outputs.
export const getFull = query({
  args: { orgId: v.id("organizations") },
  handler: async (ctx, { orgId }) => {
    const org = await ctx.db.get(orgId);
    if (!org) return null;

    const members = await ctx.db
      .query("members")
      .withIndex("by_org", (q) => q.eq("orgId", orgId))
      .collect();

    const projectsRaw = await ctx.db
      .query("projects")
      .withIndex("by_org", (q) => q.eq("orgId", orgId))
      .collect();

    const projects = await Promise.all(
      projectsRaw.map(async (p) => {
        const outputs = await ctx.db
          .query("outputs")
          .withIndex("by_project", (q) => q.eq("projectId", p._id))
          .collect();
        return { ...p, outputs };
      }),
    );

    return { ...org, members, projects };
  },
});

/// Get all organizations a user belongs to (with full data).
export const listForUser = query({
  args: { userId: v.id("users") },
  handler: async (ctx, { userId }) => {
    const memberships = await ctx.db
      .query("members")
      .withIndex("by_user", (q) => q.eq("userId", userId))
      .collect();

    const orgs = await Promise.all(
      memberships.map(async (m) => {
        const full = await ctx.db.get(m.orgId);
        if (!full) return null;
        const members = await ctx.db
          .query("members")
          .withIndex("by_org", (q) => q.eq("orgId", m.orgId))
          .collect();
        const projectsRaw = await ctx.db
          .query("projects")
          .withIndex("by_org", (q) => q.eq("orgId", m.orgId))
          .collect();
        const projects = await Promise.all(
          projectsRaw.map(async (p) => {
            const outputs = await ctx.db
              .query("outputs")
              .withIndex("by_project", (q) => q.eq("projectId", p._id))
              .collect();
            return { ...p, outputs };
          }),
        );
        return { ...full, members, projects };
      }),
    );

    return orgs.filter(Boolean);
  },
});

/// Create a new organization. The creator becomes the owner on the free tier.
export const create = mutation({
  args: {
    userId: v.id("users"),
    name: v.string(),
    slug: v.optional(v.string()),
  },
  handler: async (ctx, { userId, name, slug }) => {
    const user = await ctx.db.get(userId);
    if (!user) throw new Error("User not found");

    const now = Date.now();
    const orgSlug = slug ?? slugify(name);
    const orgId = await ctx.db.insert("organizations", {
      name,
      slug: orgSlug,
      planId: "free",
      hostingMode: "managed",
      createdAt: now,
      updatedAt: now,
    });

    await ctx.db.insert("members", {
      orgId,
      userId,
      email: user.email,
      role: "owner",
      joinedAt: now,
    });

    return orgId;
  },
});

/// Invite a member to the organization. Server-side seat limit enforcement.
export const inviteMember = mutation({
  args: {
    orgId: v.id("organizations"),
    email: v.string(),
    role: v.string(),
    actingUserId: v.id("users"),
  },
  handler: async (ctx, { orgId, email, role, actingUserId }) => {
    // Verify the acting user is a member with permission.
    const acting = await ctx.db
      .query("members")
      .withIndex("by_org_user", (q) =>
        q.eq("orgId", orgId).eq("userId", actingUserId),
      )
      .first();
    if (!acting || (acting.role !== "owner" && acting.role !== "admin")) {
      throw new Error("Only owners and admins can invite members");
    }

    // Check for existing member.
    const existing = await ctx.db
      .query("members")
      .withIndex("by_org", (q) => q.eq("orgId", orgId))
      .collect();
    if (existing.some((m) => m.email === email)) {
      throw new Error("Already a member");
    }

    // For free tier, enforce 1 seat.
    const org = await ctx.db.get(orgId);
    if (!org) throw new Error("Org not found");
    if (org.planId === "free" && existing.length >= 1) {
      throw new Error("Free tier limited to 1 seat. Upgrade to add more.");
    }
    if (org.planId === "pro" && existing.length >= 5) {
      throw new Error("Pro tier limited to 5 seats. Upgrade to add more.");
    }

    // Find or create user by email.
    let user = await ctx.db
      .query("users")
      .withIndex("by_email", (q) => q.eq("email", email))
      .first();
    if (!user) {
      const userId = await ctx.db.insert("users", {
        email,
        name: email.split("@")[0],
        createdAt: Date.now(),
      });
      user = await ctx.db.get(userId);
    }

    await ctx.db.insert("members", {
      orgId,
      userId: user!._id,
      email,
      role,
      joinedAt: Date.now(),
    });

    return { ok: true };
  },
});

/// Create a project in the organization.
export const createProject = mutation({
  args: {
    orgId: v.id("organizations"),
    name: v.string(),
  },
  handler: async (ctx, { orgId, name }) => {
    const now = Date.now();
    const id = await ctx.db.insert("projects", {
      orgId,
      name,
      createdAt: now,
      updatedAt: now,
    });
    // Update the org's updatedAt.
    await ctx.db.patch(orgId, { updatedAt: now });
    return id;
  },
});

/// Save (link) the IR JSON to a project.
export const saveIrJson = mutation({
  args: {
    projectId: v.id("projects"),
    irJson: v.string(),
  },
  handler: async (ctx, { projectId, irJson }) => {
    await ctx.db.patch(projectId, {
      irJson,
      updatedAt: Date.now(),
    });
  },
});

/// Upgrade the organization's plan.
export const upgradePlan = mutation({
  args: {
    orgId: v.id("organizations"),
    planId: v.string(),
  },
  handler: async (ctx, { orgId, planId }) => {
    await ctx.db.patch(orgId, { planId, updatedAt: Date.now() });
  },
});
