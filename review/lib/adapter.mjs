// Vercel's side of each function: read the body (with a hard cap), hand
// the plain request to core.mjs, write its answer back. Nothing is cached.

import { handle } from "./core.mjs";
import { getStore } from "./store.mjs";

export function makeHandler(route) {
  return async (req, res) => {
    let body = "";
    let tooBig = false;
    for await (const chunk of req) {
      body += chunk;
      if (body.length > 1024 * 1024) {
        tooBig = true;
        break;
      }
    }
    const answer = tooBig
      ? { status: 413, type: "application/json", body: '{"ok":false,"error":"too_big"}' }
      : await handle(
          route,
          { method: req.method, host: req.headers.host, headers: req.headers, body },
          { store: getStore(), env: process.env, now: new Date() },
        );
    res.statusCode = answer.status;
    res.setHeader("content-type", answer.type);
    res.setHeader("cache-control", "no-store");
    res.setHeader("x-robots-tag", "noindex, nofollow");
    res.end(answer.body);
  };
}
