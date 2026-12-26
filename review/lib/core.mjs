// The review page's rules, apart from Vercel: try.mjs runs this same code
// against a folder, the functions in api/ run it against private blobs.
//
// Privacy, by design: a talk record holds text only. No names, no voice,
// no device, no address. Fields outside the list below are refused, and
// so is any text holding an @ or digits that look like a phone number.
// POST /api/talk only writes: no answer from it ever holds stored text.

import { randomBytes, timingSafeEqual } from "node:crypto";
import { PAGE_HTML } from "./page.mjs";

export const POINTS = ["understood", "fits", "natural", "address", "no_repeat", "teaches"];
const SIGNS = ["repeated", "didnt_understand", "silent", "thats_off"];
const MAX_BYTES = 40 * 1024;
const MAX_TURNS = 80;
const MAX_PER_DAY = 60;
const TALK_PATH = /^talks\/[A-Za-z0-9._-]+\/\d{4}-\d{2}-\d{2}-[A-Za-z0-9]+\.json$/;
export const OWNER_MARKS_TO_PROVE_JUDGE = 50;

const isObj = (v) => typeof v === "object" && v !== null && !Array.isArray(v);
const onlyKeys = (obj, keys) => Object.keys(obj).every((k) => keys.includes(k));
const isStr = (v, max) => typeof v === "string" && v.length <= max;

function looksPrivate(text) {
  if (text.includes("@")) return true;
  // A run of digits with phone-like separators: 9+ digits, or 7+ after a +.
  for (const m of text.matchAll(/\+?[\d०-९][\d०-९\s().-]{5,}[\d०-९]/g)) {
    const digits = m[0].replace(/[^\d०-९]/g, "").length;
    if (digits >= 9 || (m[0].startsWith("+") && digits >= 7)) return true;
  }
  return false;
}

function anyPrivate(value) {
  if (typeof value === "string") return looksPrivate(value);
  if (Array.isArray(value)) return value.some(anyPrivate);
  if (isObj(value)) return Object.values(value).some(anyPrivate);
  return false;
}

function validTurn(t) {
  if (!isObj(t) || !onlyKeys(t, ["heard", "means", "plan", "reply", "ms", "tries", "check", "signs", "first", "sound", "pause", "aim"])) return false;
  if (!isStr(t.heard, 1000) || !isStr(t.reply, 1000)) return false;
  if (t.means !== undefined && !isStr(t.means, 1000)) return false;
  if (t.plan !== undefined && !isStr(t.plan, 1000)) return false;
  if (t.ms !== undefined && !(typeof t.ms === "number" && t.ms >= 0 && t.ms <= 600000)) return false;
  for (const k of ["first", "sound", "pause"]) if (t[k] !== undefined && !(typeof t[k] === "number" && t[k] >= 0 && t[k] <= 600000)) return false;
  if (t.aim !== undefined && !isStr(t.aim, 300)) return false;
  if (t.tries !== undefined && !(Number.isInteger(t.tries) && t.tries >= 0 && t.tries <= 20)) return false;
  if (t.check !== undefined && !(Array.isArray(t.check) && t.check.length <= 20 && t.check.every((c) => isStr(c, 200)))) return false;
  if (t.signs !== undefined && !(Array.isArray(t.signs) && t.signs.every((s) => SIGNS.includes(s)))) return false;
  return true;
}

function validJudge(j, turnCount) {
  if (!isObj(j) || !onlyKeys(j, ["model", "version", "turns"])) return false;
  if (!isStr(j.model, 100) || !j.model || !isStr(j.version, 40) || !j.version) return false;
  if (!Array.isArray(j.turns) || j.turns.length !== turnCount) return false;
  return j.turns.every((v) => {
    if (!isObj(v) || !onlyKeys(v, ["points", "why", "instead"])) return false;
    if (!isObj(v.points) || !onlyKeys(v.points, POINTS)) return false;
    for (const p of POINTS) {
      const allowed = p === "teaches" ? ["yes", "no", "unsure", "none"] : ["yes", "no", "unsure"];
      if (!allowed.includes(v.points[p])) return false;
    }
    if (v.why !== undefined && !isStr(v.why, 500)) return false;
    if (v.instead !== undefined && !isStr(v.instead, 500)) return false;
    return true;
  });
}

export function validTalk(t) {
  if (!isObj(t) || !onlyKeys(t, ["app", "model", "prompt", "person", "goal", "level", "turns", "judge"])) return false;
  if (!(isStr(t.app, 40) && t.app) && !(typeof t.app === "number" && Number.isFinite(t.app))) return false;
  if (!isStr(t.model, 100) || !t.model) return false;
  if (!isStr(t.prompt, 40) || !/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(t.prompt)) return false;
  if (!isStr(t.person, 40) || !t.person) return false;
  if (!isStr(t.goal, 500)) return false;
  if (!isStr(t.level, 40)) return false;
  if (!Array.isArray(t.turns) || t.turns.length < 1 || t.turns.length > MAX_TURNS) return false;
  if (!t.turns.every(validTurn)) return false;
  if (t.judge !== undefined && !validJudge(t.judge, t.turns.length)) return false;
  if (anyPrivate(t)) return false;
  return true;
}

// The judge's overall call on one reply, for agreement with the owner:
// right when points 1-5 are yes and teaches isn't no; wrong on any no;
// unsure otherwise (kept out of the agreement count).
export function judgeCall(points) {
  if (!points) return null;
  const values = POINTS.map((p) => points[p]);
  if (values.includes("no")) return "wrong";
  if (POINTS.slice(0, 5).every((p) => points[p] === "yes")) return "right";
  return "unsure";
}

const json = (status, obj) => ({ status, type: "application/json", body: JSON.stringify(obj) });
const refuse = (status, error) => json(status, { ok: false, error });

function keyMatches(given, expected) {
  if (!given || !expected) return false;
  const a = Buffer.from(given);
  const b = Buffer.from(expected);
  return a.length === b.length && timingSafeEqual(a, b);
}

// The reading side answers only away from the production address: that
// address is open for the phone to write to, so the page and the reads
// live on a deployment address that Vercel's own sign-in protects, and
// answer 404 on the production host.
function onProductionHost(host, env) {
  const prod = (env.VERCEL_PROJECT_PRODUCTION_URL || "").replace(/^https?:\/\//, "").replace(/\/.*$/, "");
  // Fails closed: on Vercel without a known production address nothing can be read at all.
  if (!prod || !host) return Boolean(env.VERCEL);
  return host.toLowerCase() === prod.toLowerCase();
}

async function postTalk(req, { store, env, now }) {
  if (!env.APP_KEY) return refuse(503, "not_configured");
  if (!keyMatches(req.headers["x-app-key"], env.APP_KEY)) return refuse(401, "bad_key");
  if (Buffer.byteLength(req.body || "", "utf8") > MAX_BYTES) return refuse(413, "too_big");
  let talk;
  try {
    talk = JSON.parse(req.body);
  } catch {
    return refuse(400, "not_json");
  }
  if (!validTalk(talk)) return refuse(400, "not_a_talk");
  const date = now.toISOString().slice(0, 10);
  const todays = (await store.list("talks/")).filter((p) => p.split("/").pop().startsWith(`${date}-`));
  if (todays.length >= MAX_PER_DAY) return refuse(429, "enough_for_today");
  const path = `talks/${talk.prompt}/${date}-${randomBytes(8).toString("hex")}.json`;
  await store.put(path, JSON.stringify({ ...talk, receivedAt: now.toISOString() }));
  return json(201, { ok: true });
}

async function getTalks({ store }) {
  const paths = (await store.list("talks/")).filter((p) => p.endsWith(".json")).sort();
  const talks = [];
  for (const path of paths) {
    const raw = await store.get(path);
    if (!raw) continue;
    let talk;
    try {
      talk = JSON.parse(raw);
    } catch {
      continue;
    }
    let owner = {};
    const marksRaw = await store.get(`marks/${path.slice("talks/".length)}`);
    if (marksRaw) {
      try {
        owner = JSON.parse(marksRaw).marks || {};
      } catch {
        owner = {};
      }
    }
    // What a judge said later, apart from the talk itself: the newest judging counts.
    const judgedRaw = await store.get(`judged/${path.slice("talks/".length)}`);
    if (judgedRaw) {
      try {
        const judge = JSON.parse(judgedRaw).judge;
        if (validJudge(judge, talk.turns.length)) talk.judge = judge;
      } catch {
        // an unreadable verdict is no verdict
      }
    }
    // Judge and owner verdicts stay apart, side by side, never merged.
    talks.push({ id: path, ...talk, owner });
  }
  talks.sort((a, b) => String(b.receivedAt || "").localeCompare(String(a.receivedAt || "")));
  return json(200, { ok: true, talks });
}

async function postMark(req, { store, now }) {
  if (Buffer.byteLength(req.body || "", "utf8") > 4096) return refuse(413, "too_big");
  let mark;
  try {
    mark = JSON.parse(req.body);
  } catch {
    return refuse(400, "not_json");
  }
  if (!isObj(mark) || !onlyKeys(mark, ["talk", "turn", "verdict", "instead"])) return refuse(400, "not_a_mark");
  if (!isStr(mark.talk, 200) || !TALK_PATH.test(mark.talk)) {
    return refuse(400, "not_a_mark");
  }
  if (!Number.isInteger(mark.turn) || mark.turn < 0) return refuse(400, "not_a_mark");
  if (!["right", "wrong", "clear"].includes(mark.verdict)) return refuse(400, "not_a_mark");
  if (mark.instead !== undefined && !isStr(mark.instead, 500)) return refuse(400, "not_a_mark");
  if (mark.instead && looksPrivate(mark.instead)) return refuse(400, "not_a_mark");

  const raw = await store.get(mark.talk);
  if (!raw) return refuse(404, "no_such_talk");
  let talk;
  try {
    talk = JSON.parse(raw);
  } catch {
    return refuse(404, "no_such_talk");
  }
  if (mark.turn >= (talk.turns || []).length) return refuse(400, "no_such_turn");

  const marksPath = `marks/${mark.talk.slice("talks/".length)}`;
  let marks = {};
  const existing = await store.get(marksPath);
  if (existing) {
    try {
      marks = JSON.parse(existing).marks || {};
    } catch {
      marks = {};
    }
  }
  if (mark.verdict === "clear") delete marks[String(mark.turn)];
  else marks[String(mark.turn)] = { verdict: mark.verdict, instead: mark.instead || "", at: now.toISOString() };
  await store.put(marksPath, JSON.stringify({ talk: mark.talk, marks }));
  return json(200, { ok: true, owner: marks });
}

// A talk is judged after it came in, by a model that didn't write it. Its verdicts never touch the owner's marks.
async function postJudge(req, { store, now }) {
  if (Buffer.byteLength(req.body || "", "utf8") > MAX_BYTES) return refuse(413, "too_big");
  let given;
  try {
    given = JSON.parse(req.body);
  } catch {
    return refuse(400, "not_json");
  }
  if (!isObj(given) || !onlyKeys(given, ["talk", "judge"]) || !isStr(given.talk, 200) || !TALK_PATH.test(given.talk)) return refuse(400, "not_a_judging");
  const raw = await store.get(given.talk);
  if (!raw) return refuse(404, "no_such_talk");
  const turns = JSON.parse(raw).turns || [];
  if (!validJudge(given.judge, turns.length) || anyPrivate(given.judge)) return refuse(400, "not_a_judging");
  await store.put(`judged/${given.talk.slice("talks/".length)}`, JSON.stringify({ talk: given.talk, judge: given.judge, at: now.toISOString() }));
  return json(200, { ok: true });
}

export async function handle(route, req, ctx) {
  const { env } = ctx;
  try {
    if (route === "talk") {
      if (req.method !== "POST") return refuse(405, "write_only");
      return await postTalk(req, ctx);
    }
    // Everything that reads or marks: never on the open production host.
    if (onProductionHost(req.host, env)) return refuse(404, "not_found");
    if (route === "page") {
      if (req.method !== "GET") return refuse(405, "read_only");
      return { status: 200, type: "text/html; charset=utf-8", body: PAGE_HTML };
    }
    if (route === "talks") {
      if (req.method !== "GET") return refuse(405, "read_only");
      return await getTalks(ctx);
    }
    if (route === "mark") {
      if (req.method !== "POST") return refuse(405, "write_only");
      return await postMark(req, ctx);
    }
    if (route === "judge") {
      if (req.method !== "POST") return refuse(405, "write_only");
      return await postJudge(req, ctx);
    }
    return refuse(404, "not_found");
  } catch {
    return refuse(500, "something_broke");
  }
}
