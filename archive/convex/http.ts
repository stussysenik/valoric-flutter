import { httpRouter } from "convex/server";
import { httpAction } from "./_generated/server";
import { internal } from "./_generated/api";
import Stripe from "stripe";

const http = httpRouter();

/// Log a webhook event to the database.
async function logWebhookEvent(
  ctx: any,
  args: {
    eventType: string;
    stripeSessionId: string;
    signatureValid: boolean;
    creditsMinted: number;
    processingTimeMs: number;
    error?: string;
  },
) {
  await ctx.runMutation(internal.webhookLogger.log, args);
}

/// Stripe webhook endpoint.
/// Receives events from Stripe when payments complete. Verifies the signature
/// and mints credits to the user's account.
http.route({
  path: "/stripe-webhook",
  method: "POST",
  handler: httpAction(async (ctx, request) => {
    const startTime = Date.now();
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
      const processingTimeMs = Date.now() - startTime;
      console.error("Webhook signature verification failed:", msg);
      await logWebhookEvent(ctx, {
        eventType: "unknown",
        stripeSessionId: "unknown",
        signatureValid: false,
        creditsMinted: 0,
        processingTimeMs,
        error: msg,
      });
      return new Response(`Webhook Error: ${msg}`, { status: 400 });
    }

    const sessionId =
      typeof event.data.object === "object" && "id" in event.data.object
        ? (event.data.object as { id: string }).id
        : "unknown";

    let creditsMinted = 0;
    let errorMsg: string | undefined;

    switch (event.type) {
      case "checkout.session.completed": {
        const session = event.data.object as Stripe.Checkout.Session;
        const userId = session.metadata?.userId;
        const creditsStr = session.metadata?.credits;

        if (!userId || !creditsStr) {
          errorMsg = "Missing metadata on checkout session";
          console.error(errorMsg, sessionId);
          break;
        }

        const credits = parseInt(creditsStr, 10);
        if (isNaN(credits) || credits <= 0) {
          errorMsg = `Invalid credits in metadata: ${creditsStr}`;
          console.error(errorMsg);
          break;
        }

        // Look up the pending session.
        const pending = await ctx.runQuery(internal.stripeActions.verifySession, {
          stripeSessionId: sessionId,
        });

        if (!pending) {
          errorMsg = "No pending checkout session found";
          console.warn(errorMsg, sessionId);
          break;
        }

        if (pending.status === "completed") {
          console.log("Session already processed", sessionId);
          break;
        }

        // Mark session as completed.
        await ctx.runMutation(internal.stripeActions.markCompleted, {
          stripeSessionId: sessionId,
        });

        // Mint credits to the user (idempotent on stripeSessionId).
        const result = await ctx.runMutation(internal.credits.mintCredits, {
          userId: userId as any,
          amount: credits,
          reason: `purchase_${pending.packageId}`,
          stripeSessionId: sessionId,
          meta: {
            packageId: pending.packageId,
            priceCents: pending.priceCents,
            customerEmail: pending.customerEmail,
          },
        });

        if (!result.alreadyMinted) {
          creditsMinted = credits;
          console.log(
            `Minted ${credits} credits for user ${userId} (session ${sessionId})`,
          );
        }
        break;
      }

      case "checkout.session.expired": {
        const session = event.data.object as Stripe.Checkout.Session;
        console.log("Checkout expired:", session.id);
        await ctx.runMutation(internal.stripeActions.markExpired, {
          stripeSessionId: session.id,
        });
        break;
      }

      default:
        console.log("Unhandled event type:", event.type);
    }

    await logWebhookEvent(ctx, {
      eventType: event.type,
      stripeSessionId: sessionId,
      signatureValid: true,
      creditsMinted,
      processingTimeMs: Date.now() - startTime,
      error: errorMsg,
    });

    if (errorMsg) {
      return new Response(errorMsg, { status: 400 });
    }
    return new Response("Received", { status: 200 });
  }),
});

export default http;
