// GET /api/license — either ?session_id=cs_... (success page) or ?key=VLR-...
// (builder header). The success page polls this because Stripe redirects the
// buyer before the webhook has necessarily landed.

import { licenseHandler } from './_lib/handlers.js';
import { redis } from './_lib/redis.js';

export default async function handler(req, res) {
  const { status, body } = await licenseHandler(req, redis);
  return res.status(status).json(body);
}
