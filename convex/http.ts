import { httpRouter } from "convex/server";
import { httpAction } from "./_generated/server";
import { internal } from "./_generated/api";
import Stripe from "stripe";

const http = httpRouter();

/// Stripe webhook endpoint.
/// Receives events from Stripe when payments complete. Verifies the signature
/// and mints credits to the user's account.
http.route({
  path: "/stripe-webhook",
  method: "POST",
  handler: httpAction(async (ctx, request) => {
    const secretKey = process.env.STRIPE_SECRET_KEY;
    const webhookSecret = process.env.STRIPE_WEBHOOK_SECRET;

    if (!secretKey || !webhookSecret) {
      console.error("Stripe keys not configured");
      return new Response("Webhook not configured", { status: 500 });
    }

    const sig = request.headers.get("stripe-signature");
    if (!sig) {
      return new Response("Missing stripe-signature", { status: 400 });
    }

    const body = await request.text();

    // Verify the webhook signature.
    let event: Stripe.Event;
    try {
      const stripe = new Stripe(secretKey, {
        apiVersion: "2026-07-29.dahlia" as Stripe.LatestApiVersion,
      });
      event = stripe.webhooks.constructEvent(body, sig, webhookSecret);
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : "Unknown error";
      console.error("Webhook signature verification failed:", msg);
      return new Response(`Webhook Error: ${msg}`, { status: 400 });
    }

    switch (event.type) {
      case "checkout.session.completed": {
        const session = event.data.object as Stripe.Checkout.Session;
        const userId = session.metadata?.userId;
        const creditsStr = session.metadata?.credits;
        const sessionId = session.id;

        if (!userId || !creditsStr) {
          console.error("Missing metadata on checkout session", sessionId);
          return new Response("Missing metadata", { status: 400 });
        }

        const credits = parseInt(creditsStr, 10);
        if (isNaN(credits) || credits <= 0) {
          console.error("Invalid credits in metadata", creditsStr);
          return new Response("Invalid credits", { status: 400 });
        }

        // Look up the pending session.
        const pending = await ctx.runQuery(internal.stripe.verifySession, {
          stripeSessionId: sessionId,
        });

        if (!pending) {
          console.warn("No pending checkout session found for", sessionId);
          return new Response("Session not found", { status: 404 });
        }

        if (pending.status === "completed") {
          console.log("Session already processed", sessionId);
          return new Response("Already processed", { status: 200 });
        }

        // Mark session as completed.
        await ctx.runMutation(internal.stripe.markCompleted, {
          stripeSessionId: sessionId,
        });

        // Mint credits to the user.
        await ctx.runMutation(internal.credits.mintCredits, {
          userId: userId as any,
          amount: credits,
          reason: `purchase_${pending.packageId}`,
          meta: {
            stripeSessionId: sessionId,
            packageId: pending.packageId,
            priceCents: pending.priceCents,
            customerEmail: pending.customerEmail,
          },
        });

        console.log(
          `Minted ${credits} credits for user ${userId} (session ${sessionId})`,
        );
        break;
      }

      case "checkout.session.expired": {
        const session = event.data.object as Stripe.Checkout.Session;
        console.log("Checkout expired:", session.id);
        await ctx.runMutation(internal.stripe.markExpired, {
          stripeSessionId: session.id,
        });
        break;
      }

      default:
        console.log("Unhandled event type:", event.type);
    }

    return new Response("Received", { status: 200 });
  }),
});

export default http;
