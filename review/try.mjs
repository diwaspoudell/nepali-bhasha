// Runs the whole review project on this computer: a folder stands in for
// the private blob store, 30 made-up talks go in over HTTP, and every
// refusal is checked. No packages, no network beyond localhost.
//   node review/try.mjs

import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import { handle, judgeCall } from "./lib/core.mjs";
import { getStore } from "./lib/store.mjs";

const dir = fs.mkdtempSync(path.join(os.tmpdir(), "review-try-"));
const env = {
  APP_KEY: "try-key-not-a-real-one",
  VERCEL_PROJECT_PRODUCTION_URL: "review-production.example",
  REVIEW_STORE_DIR: dir,
};
const store = getStore(env);
const routes = { "/": "page", "/api/talk": "talk", "/api/talks": "talks", "/api/mark": "mark", "/api/judge": "judge" };

const server = http.createServer(async (req, res) => {
  const route = routes[new URL(req.url, "http://x").pathname];
  let body = "";
  for await (const chunk of req) body += chunk;
  const answer = route
    ? await handle(route, { method: req.method, host: req.headers.host, headers: req.headers, body },
        { store, env, now: new Date() })
    : { status: 404, type: "application/json", body: '{"ok":false}' };
  res.statusCode = answer.status;
  res.setHeader("content-type", answer.type);
  res.end(answer.body);
});
await new Promise((r) => server.listen(0, "127.0.0.1", r));
const port = server.address().port;

function call(method, pathName, { host = "review-try.local", key, body } = {}) {
  return new Promise((resolve, reject) => {
    const req = http.request(
      { host: "127.0.0.1", port, path: pathName, method,
        headers: { host, "content-type": "application/json", ...(key ? { "x-app-key": key } : {}) } },
      (res) => {
        let text = "";
        res.on("data", (c) => (text += c));
        res.on("end", () => resolve({ status: res.statusCode, text,
          json: (() => { try { return JSON.parse(text); } catch { return null; } })() }));
      },
    );
    req.on("error", reject);
    req.end(body === undefined ? undefined : typeof body === "string" ? body : JSON.stringify(body));
  });
}

let checks = 0;
const failures = [];
function check(name, ok, detail = "") {
  checks++;
  if (!ok) failures.push(`${name}${detail ? ` — ${detail}` : ""}`);
  console.log(`${ok ? "ok" : "FAIL"} ${name}${ok ? "" : ` ${detail}`}`);
}

// Made-up talks. The Nepali here is invented test text, not course lines
// and not checked by anyone who grew up with Nepali.
function madeUpTalk(n) {
  const turns = [0, 1, 2].map((i) => ({
    heard: `Learner line ${n}-${i}`,
    means: `what the phone took it to mean ${n}-${i}`,
    plan: `English plan ${n}-${i}`,
    reply: `Made-up reply ${n}-${i}`,
    ms: 900 + i,
    tries: i === 2 ? 2 : 1,
    check: i === 2 ? ["repeated"] : [],
    signs: i === 2 ? ["repeated"] : [],
  }));
  const points = (bad) => ({
    understood: "yes", fits: "yes", natural: bad ? "no" : "yes",
    address: "yes", no_repeat: bad ? "no" : "yes", teaches: "none",
  });
  return {
    app: "21", model: "made-up-model", prompt: "talk-1",
    person: n % 2 ? "buwa" : "aama", goal: "say how the day went", level: "beginner",
    turns,
    judge: {
      model: "made-up-judge", version: "judge-2",
      turns: turns.map((_, i) => ({
        points: points(i === 2),
        ...(i === 2 ? { why: "said the same thing twice", instead: "Made-up better reply" } : {}),
      })),
    },
  };
}

try {
  // 30 talks in, through the production host the phone would use.
  let accepted = 0;
  for (let n = 0; n < 30; n++) {
    const r = await call("POST", "/api/talk",
      { host: env.VERCEL_PROJECT_PRODUCTION_URL, key: env.APP_KEY, body: madeUpTalk(n) });
    if (r.status === 201 && r.json.ok && !r.text.includes("Made-up reply")) accepted++;
  }
  check("30 made-up talks accepted on the production host, no stored text back", accepted === 30, `${accepted}/30`);

  const stored = await store.list("talks/");
  check("each talk is one blob under talks/<version>/<date>-<random>.json",
    stored.length === 30 && stored.every((p) => /^talks\/talk-1\/\d{4}-\d{2}-\d{2}-[0-9a-f]{16}\.json$/.test(p)),
    stored[0] || "none");

  // Refusals.
  const good = madeUpTalk(99);
  const refusals = [
    ["wrong app key", { key: "nope", body: good }, 401],
    ["no app key", { body: good }, 401],
    ["not JSON", { key: env.APP_KEY, body: "{no" }, 400],
    ["more than 40 KB", { key: env.APP_KEY, body: { ...good, goal: "x".repeat(41 * 1024) } }, 413],
    ["more than 80 turns", { key: env.APP_KEY,
      body: { ...good, judge: undefined, turns: Array.from({ length: 81 }, () => good.turns[0]) } }, 400],
    ["a field that isn't in the list", { key: env.APP_KEY, body: { ...good, device: "a phone" } }, 400],
    ["a turn field that isn't in the list", { key: env.APP_KEY,
      body: { ...good, turns: [{ ...good.turns[0], voice: "clip" }] } }, 400],
    ["text with an @", { key: env.APP_KEY, body: { ...good, goal: "write to a@example.com" } }, 400],
    ["digits like a phone number", { key: env.APP_KEY,
      body: { ...good, turns: [{ ...good.turns[0], heard: "call 555 010 2233" }, ...good.turns.slice(1)] } }, 400],
    ["a sign that isn't one of the four", { key: env.APP_KEY,
      body: { ...good, turns: [{ ...good.turns[0], signs: ["rude"] }, ...good.turns.slice(1)] } }, 400],
    ["judge verdicts that don't match the turns", { key: env.APP_KEY,
      body: { ...good, judge: { ...good.judge, turns: good.judge.turns.slice(1) } } }, 400],
    ["a judge point that isn't yes/no/unsure", { key: env.APP_KEY,
      body: { ...good, judge: { ...good.judge, turns: good.judge.turns.map((v, i) =>
        i ? v : { ...v, points: { ...v.points, natural: "maybe" } }) } } }, 400],
  ];
  for (const [name, opts, want] of refusals) {
    const r = await call("POST", "/api/talk", opts);
    check(`refused: ${name}`, r.status === want && !r.text.includes("Made-up reply"), `got ${r.status}`);
  }

  const readBack = await call("GET", "/api/talk", { key: env.APP_KEY });
  check("GET /api/talk reads nothing back",
    readBack.status === 405 && !readBack.text.includes("Made-up reply"), `got ${readBack.status}`);

  // The reading side: 404 on the production host, there on a protected one.
  for (const [method, pathName] of [["GET", "/"], ["GET", "/api/talks"], ["POST", "/api/mark"], ["POST", "/api/judge"]]) {
    const r = await call(method, pathName,
      { host: env.VERCEL_PROJECT_PRODUCTION_URL, body: method === "POST" ? {} : undefined });
    check(`${method} ${pathName} is 404 on the production host`, r.status === 404, `got ${r.status}`);
  }
  const page = await call("GET", "/");
  check("the page is served away from the production host",
    page.status === 200 && page.text.includes("What the model got right and wrong") &&
    page.text.includes("unproven") && page.text.includes("They") &&
    page.text.includes("Download every turn"), `got ${page.status}`);

  const listed = await call("GET", "/api/talks");
  const talks = listed.json?.talks || [];
  check("talks come back with judge verdicts apart from owner marks",
    listed.status === 200 && talks.length === 30 &&
    talks.every((t) => t.judge?.version === "judge-2" && t.owner && !("owner" in t.judge)),
    `${talks.length} talks`);

  // Owner marks: set, change, clear; bad ones refused.
  const first = talks[0];
  let r = await call("POST", "/api/mark",
    { body: { talk: first.id, turn: 2, verdict: "wrong", instead: "What they'd really say" } });
  check("owner can mark a reply wrong with what they'd really say",
    r.status === 200 && r.json.owner["2"].verdict === "wrong", `got ${r.status}`);
  r = await call("POST", "/api/mark", { body: { talk: first.id, turn: 0, verdict: "right" } });
  check("owner can mark a reply right", r.status === 200 && r.json.owner["0"].verdict === "right");
  r = await call("POST", "/api/mark", { body: { talk: first.id, turn: 0, verdict: "clear" } });
  check("a mark can be cleared", r.status === 200 && !r.json.owner["0"]);
  for (const [name, body, want] of [
    ["a talk that isn't there", { talk: "talks/talk-1/2026-01-01-abcdef.json", turn: 0, verdict: "right" }, 404],
    ["a turn past the end", { talk: first.id, turn: 99, verdict: "right" }, 400],
    ["a verdict that isn't right or wrong", { talk: first.id, turn: 0, verdict: "fine" }, 400],
    ["an @ in what they'd really say", { talk: first.id, turn: 0, verdict: "wrong", instead: "a@example.com" }, 400],
    ["a path out of the store", { talk: "talks/../marks/x.json", turn: 0, verdict: "right" }, 400],
  ]) {
    const bad = await call("POST", "/api/mark", { body });
    check(`mark refused: ${name}`, bad.status === want, `got ${bad.status}`);
  }

  // Agreement is computable from what the page gets, judge vs owner apart.
  const after = (await call("GET", "/api/talks")).json.talks;
  const marked = after.find((t) => t.id === first.id);
  check("the owner's mark survives beside the judge's verdict",
    marked.owner["2"].verdict === "wrong" &&
    judgeCall(marked.judge.turns[2].points) === "wrong" &&
    judgeCall(marked.judge.turns[0].points) === "right");

  // A judge comes later, and never touches the owner's marks.
  const verdict = { ...marked.judge, model: "a later judge", version: "judge-2" };
  r = await call("POST", "/api/judge", { body: { talk: first.id, judge: verdict } });
  const again = (await call("GET", "/api/talks")).json.talks.find((t) => t.id === first.id);
  check("a later judging takes the place of the first, the owner's mark stays",
    r.status === 200 && again.judge.version === "judge-2" && again.owner["2"].verdict === "wrong", `got ${r.status}`);
  r = await call("POST", "/api/judge", { body: { talk: first.id, judge: { ...verdict, turns: verdict.turns.slice(1) } } });
  check("judging refused: not one verdict per reply", r.status === 400, `got ${r.status}`);
  check("on Vercel, without a known production address, nothing is read",
    (await handle("talks", { method: "GET", host: "x.vercel.app", headers: {}, body: "" }, { store, env: { VERCEL: "1" }, now: new Date() })).status === 404);

  // 60 a day: seed the folder to the cap, the next talk is refused.
  const today = new Date().toISOString().slice(0, 10);
  for (let n = 0; n < 30; n++) {
    await store.put(`talks/talk-1/${today}-seed${String(n).padStart(4, "0")}.json`,
      JSON.stringify({ ...madeUpTalk(n), receivedAt: new Date().toISOString() }));
  }
  r = await call("POST", "/api/talk", { key: env.APP_KEY, body: madeUpTalk(100) });
  check("the 61st talk of a day is refused", r.status === 429, `got ${r.status}`);
} finally {
  server.close();
  fs.rmSync(dir, { recursive: true, force: true });
}

if (failures.length) {
  console.log(`\nreview try: ${failures.length} of ${checks} checks FAILED`);
  process.exit(1);
}
console.log(`\nreview try: all ${checks} checks passed`);
