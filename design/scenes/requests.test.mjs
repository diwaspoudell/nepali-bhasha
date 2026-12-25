// node design/scenes/requests.test.mjs: the hundred invented requests in requests.json hold together, and every id they name is real.
// These are the test set for a learner asking for a situation in English: abilities and lines are picked only by id, never written new.
import fs from "fs"; import { createRequire } from "module"; const q = createRequire(import.meta.url), G = q("./stage.js"), C = q("./scenes.js");
let bad = 0; const no = (t, ...x) => { if (bad++ < 15) console.log("WRONG", t, ...x); process.exitCode = 1; };
const R = JSON.parse(fs.readFileSync(new URL("requests.json", import.meta.url)));
const KINDS = { "clear": 45, "vague": 12, "odd": 8, "too much at once": 8, "not there yet": 15, "not for us": 7, "giving orders": 5 };
const WHO = ["older woman", "older man", "child", "stranger", null];
const FIELDS = ["n", "said", "kind", "abilities", "mustNot", "lines", "who", "covered", "missing"];
// what covered each kind may claim: a clear request is there, a vague or too-big one only in part, what isn't there or isn't for us is not covered
const COVERED = { "clear": ["yes"], "vague": ["partly"], "odd": ["partly", "no"], "too much at once": ["partly"], "not there yet": ["no"], "not for us": ["no"], "giving orders": ["partly", "no"] };

if (!Array.isArray(R) || R.length != 100) no("not a hundred requests", Array.isArray(R) && R.length);
const seen = new Set(), count = {};
for (const [i, r] of (Array.isArray(R) ? R : []).entries()) {
  const at = `request ${i + 1}`;
  if (JSON.stringify(Object.keys(r)) != JSON.stringify(FIELDS)) { no("fields are not the agreed ones", at, Object.keys(r)); continue; }
  if (r.n != i + 1) no("n is not its place in the list", at, r.n);
  if (typeof r.said != "string" || !r.said.trim()) no("nothing was said", at);
  else {
    const key = r.said.toLowerCase().replace(/[^a-z0-9 ]/g, "").replace(/\s+/g, " ").trim();
    if (seen.has(key)) no("the same request stands there twice", at, r.said); seen.add(key);
    if (/[ऀ-ॿ]/.test(r.said)) no("Nepali in the learner's words that the course didn't give", at);
  }
  if (!(r.kind in KINDS)) no("a kind nobody agreed", at, r.kind); else count[r.kind] = (count[r.kind] || 0) + 1;
  for (const [field, all] of [["abilities", G.CAN], ["mustNot", G.CAN], ["lines", C.L]]) {
    if (!Array.isArray(r[field])) { no(field + " is not a list", at); continue; }
    for (const id of r[field]) if (!(id in all)) no("an id that doesn't exist", at, field, id);
    if (new Set(r[field]).size != r[field].length) no(field + " names one twice", at);
  }
  if (Array.isArray(r.abilities) && Array.isArray(r.mustNot)) {
    if (!r.mustNot.length) no("nothing it must not pick, so a wrong pick would pass", at);
    for (const id of r.mustNot) if (r.abilities.includes(id)) no("must both pick and not pick", at, id);
  }
  // a line in the scene belongs to one of the abilities that should match, never to one that must not
  if (Array.isArray(r.lines) && Array.isArray(r.abilities)) for (const id of r.lines)
    if (id in C.L && !r.abilities.includes(G.home[id])) no("a line whose ability should not match", at, id, G.home[id]);
  if (!WHO.includes(r.who)) no("who is nobody agreed", at, r.who);
  if (!["yes", "partly", "no"].includes(r.covered)) no("covered is not yes, partly or no", at, r.covered);
  else if (r.kind in COVERED && !COVERED[r.kind].includes(r.covered)) no("covered doesn't fit the kind", at, r.kind, r.covered);
  if (typeof r.missing != "string") no("missing is not words", at);
  else if (r.covered == "yes" ? r.missing != "" : !r.missing.trim()) no("covered and missing don't fit", at, r.covered, JSON.stringify(r.missing));
  else if (/[ऀ-ॿ]/.test(r.missing)) no("Nepali in what's missing", at);
  if (r.covered == "yes" && !(r.abilities.length && r.lines.length)) no("covered, but no ability or no line", at);
  if (r.covered == "no" && (r.abilities.length || r.lines.length)) no("not covered, yet abilities or lines are picked", at);
  if (r.covered == "partly" && !(r.abilities.length && r.lines.length)) no("partly covered, but nothing there to build from", at);
}
for (const [kind, least] of Object.entries(KINDS)) if ((count[kind] || 0) < least) no("too few of a kind", kind, count[kind] || 0, "of", least);
console.log(bad ? `${bad} wrong` : `ok: 100 requests (${Object.entries(count).map(([k, v]) => `${v} ${k}`).join(", ")}), every id exists`);
