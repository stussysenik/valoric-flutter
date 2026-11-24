// POST /api/consume { key } — spends one credit. The builder calls this only
// after a generation parses, so a refusal or a failed call costs the buyer
// nothing.

import { consumeHandler } from './_lib/handlers.js';
import { redis } from './_lib/redis.js';

export default async function handler(req, res) {
  const { status, body } = await consumeHandler(req, redis);
  return res.status(status).json(body);
}
