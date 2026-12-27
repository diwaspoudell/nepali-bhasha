// Where every piece of Nepali writing comes from: node tools/lines.mjs [--check|--write]
// Plain Node 20+, no packages, no network. Reads the tracked text files in App,
// Widget, Shared, Core, design/call, design/mockup and design/scenes. --write writes docs/LINES.md.
// --check fails when a line that is in neither list is missing from docs/LINES.md,
// or when docs/LINES.md still lists one that no longer stands anywhere, and says which.
//
// A piece is a run of Nepali writing inside a string, a comment, a data file or code:
// Nepali words with the spaces and marks between them, stopping where English starts.
// A line put together from parts keeps a {…} where a part is filled in at run time
// (a ${…} in JavaScript, a \(…) in Swift).
//
//   course   word for word somewhere in the course list
//            (Core/Sources/NepaliCore/Resources/course.json, notes and sound pieces
//            included), or one of its lines with the learner's own word for a relative
//            in the place the course gives for it ({elder} and the like, or the word
//            the line was written with, swapped for another word on offer, or {…})
//   earlier  the same, in the first lessons (content.json, things.json, answers.json
//            in the same folder)
//   neither  stands nowhere but where it was found
//
// Spaces, commas and the full stop (। or .) don't make a line different. Everything
// else does: छौ and हुनुहुन्छ are two lines, and so are a line and the same line
// with a question mark. Listening shapes (`ear`, `shapes`) are not recordings.
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const RES = "Core/Sources/NepaliCore/Resources";
const DEV = /[\u0900-\u097f]/;
const read = (f) => fs.readFileSync(path.join(root, f), "utf8");
const readJSON = (f) => JSON.parse(read(f));

export const norm = (s) => s.replace(/[\s,।.]/g, "");
const spaced = (s) => s.replace(/[,।.]/g, "").replace(/\s+/g, " ").trim();
const sentences = (s) => s.split(/(?<=[।?!])\s+/).map((x) => x.trim()).filter((x) => DEV.test(x));
const escRe = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

// ---- pieces of Nepali writing inside a longer string ----
export function segments(text) {
  const out = [];
  let i = 0;
  const isDev = (c) => c !== undefined && DEV.test(c);
  const placeholder = (j) => {
    const m = /^\{(?:\w+|…)\}/.exec(text.slice(j));
    return m ? m[0].length : 0;
  };
  while (i < text.length) {
    let start = -1;
    if (isDev(text[i])) start = i;
    else if (text[i] === "-" && isDev(text[i + 1])) start = i;
    else if (placeholder(i) && (isDev(text[i + placeholder(i)]) ||
        /^\s/.test(text[i + placeholder(i)] || "") && isDev(text.slice(i + placeholder(i)).trimStart()[0])))
      start = i;
    if (start < 0) {
      const next = /[\u0900-\u097f{]|-[\u0900-\u097f]/.exec(text.slice(i + 1));
      i = next ? i + 1 + next.index : text.length;
      continue;
    }
    let j = start, last = start;
    while (j < text.length) {
      const p = placeholder(j);
      if (p) { j += p; last = j; continue; }
      const c = text[j];
      if (isDev(c)) { j++; last = j; continue; }
      if ("?!।".includes(c) && isDev(text[j - 1])) { j++; last = j; continue; }
      if (" \t,।?!…·-".includes(c)) { j++; continue; }
      if (c === "." && /^\s*(?:[\u0900-\u097f]|\{(?:\w+|…)\})/.test(text.slice(j + 1))) { j++; continue; }
      break;
    }
    const piece = text.slice(start, last).trim();
    if (/[\u0900-\u0963\u0966-\u097f]/.test(piece)) out.push(piece);
    i = Math.max(j, start + 1);
  }
  return out;
}

// ---- the two lists a line can come from ----
const courseJSON = readJSON(`${RES}/course.json`);
const earlierJSONs = ["content.json", "things.json", "answers.json"].map((n) => readJSON(`${RES}/${n}`));

const terms = new Set();
for (const who of courseJSON.who || [])
  for (const w of who.words || []) {
    if (w.ne) terms.add(w.ne);
    for (const a of w.also || []) if (DEV.test(a)) terms.add(a);
  }
for (const obj of earlierJSONs)
  for (const t of obj.terms || [])
    for (const o of t.options || []) if (o.ne) terms.add(o.ne);
const termAlt = [...terms].sort((a, b) => b.length - a.length).map(escRe).join("|");

// Every piece of Nepali writing in a data file, and the lines that hold a place
// for the learner's word (a {…} place, or a word on offer standing in the line).
function collect(obj) {
  const set = new Set(), patterns = [];
  const walk = (x, key) => {
    if (Array.isArray(x)) { for (const v of x) walk(v, key); return; }
    if (x && typeof x === "object") {
      for (const [k, v] of Object.entries(x)) { if (DEV.test(k)) add(k); walk(v, k); }
      return;
    }
    if (typeof x === "string" && DEV.test(x)) {
      add(x);
      if (key === "ne") for (const s of [x, ...sentences(x)]) {
        if (s.includes("{")) patterns.push(s);
        else if ([...terms].some((t) => new RegExp(`(^|[\\s,।?!])${escRe(t)}($|[\\s,।?!])`).test(s)))
          patterns.push(s);
      }
    }
  };
  const add = (x) => { for (const p of segments(x)) set.add(norm(p)); };
  walk(obj, "");
  return { set, patterns: [...new Set(patterns)] };
}

function patternRes(patterns) {
  return patterns
    .filter((p) => DEV.test(p.replace(/\{[^}]+\}/g, "")))
    .map((p) => {
      const s = spaced(p);
      let rx = "", at = 0;
      const places = [];
      for (const m of s.matchAll(/\{(?:\w+|…)\}/g)) places.push([m.index, m.index + m[0].length]);
      for (const t of terms)
        for (const m of s.matchAll(new RegExp(`(?<=^|\\s)${escRe(t)}(?=$|\\s|[?!])`, "g")))
          places.push([m.index, m.index + t.length]);
      places.sort((a, b) => a[0] - b[0]);
      for (const [a, b] of places) {
        if (a < at) continue;
        rx += escRe(s.slice(at, a)) + `(?:${termAlt}|\\{…\\})`;
        at = b;
      }
      return new RegExp("^" + rx + escRe(s.slice(at)) + "$");
    });
}

const course = collect(courseJSON);
const earlierParts = earlierJSONs.map(collect);
const earlier = {
  set: new Set(earlierParts.flatMap((p) => [...p.set])),
  patterns: earlierParts.flatMap((p) => p.patterns),
};
const courseRes = patternRes(course.patterns);
const earlierRes = patternRes(earlier.patterns);

const classified = new Map();
export function classify(text) {
  if (classified.has(text)) return classified.get(text);
  const where = classifyFresh(text);
  classified.set(text, where);
  return where;
}
function classifyFresh(text) {
  if (course.set.has(norm(text))) return "course";
  const s = spaced(text);
  if (courseRes.some((r) => r.test(s))) return "course";
  if (earlier.set.has(norm(text))) return "earlier";
  if (earlierRes.some((r) => r.test(s))) return "earlier";
  return "neither";
}

// ---- every piece in the tree ----
const DIRS = ["App", "Widget", "Shared", "Core", "design/call", "design/mockup", "design/scenes"];
const TEXT = /\.(swift|js|mjs|json|html|css|txt|xcprivacy|metal|h)$/;
// What the listening may hear from someone, and never says, teaches or shows. It has its own rules: design/meaning/PLAN.md
// The same for a free talk: its examples for the model and its list of words stand in design/talk, where they're marked unchecked.
const HEARD = /^Core\/(Sources\/NepaliCore\/((Meaning|Talk|Sounds)\.swift|Resources\/((meaning|ways|talk)\.json|words\.txt))|Tests\/NepaliCoreTests\/((Meaning|Talk)Tests\.swift|Fixtures\/(meaning|talk)\.json))$/;
function tracked() {
  const r = spawnSync("git", ["-C", root, "ls-files", "-z", "--", ...DIRS],
    { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 });
  if (r.error || r.status !== 0) throw new Error("git ls-files failed");
  return r.stdout.split("\0").filter((f) => f && TEXT.test(f) && !HEARD.test(f));
}

// A part filled in at run time becomes {…}, so the line around it stays one piece.
const filled = (s) => s.replace(/\$\{[^{}]*\}/g, "{…}").replace(/\\\([()]*\)/g, "{…}")
  .replace(/\\\((?:[^()]|\([^()]*\))*\)/g, "{…}");

export function scan() {
  const found = [];
  for (const file of tracked()) {
    read(file).split("\n").forEach((raw, i) => {
      for (const text of segments(filled(raw)))
        found.push({ file, line: i + 1, text, where: classify(text) });
    });
  }
  return found;
}

// ---- recordings: the three lists the job names ----
// voices.json clips, design/mockup/voice-family.js, design/call/voices.js (its V).
// Each is a speaker -> line -> recording map; `ear`/`shapes` are listening shapes.
function jsObject(file) {
  const s = read(file);
  return JSON.parse(s.slice(s.indexOf("=") + 1).trim().replace(/;$/, ""));
}
export function recordings() {
  const out = [];
  const add = (file, map) => {
    for (const [speaker, lines] of Object.entries(map || {})) {
      if (speaker === "ear" || speaker === "shapes") continue;
      for (const text of Object.keys(lines)) out.push({ file, speaker, text });
    }
  };
  add(`${RES}/voices.json`, readJSON(`${RES}/voices.json`).clips);
  add("design/mockup/voice-family.js", jsObject("design/mockup/voice-family.js"));
  add("design/call/voices.js", jsObject("design/call/voices.js").V);
  return out;
}

// A line is covered by a recording when the recording's words are the line's,
// with the learner's word in its place where the line holds a place for it.
const variantCache = new Map();
function variants(text) {
  if (variantCache.has(text)) return variantCache.get(text);
  const out = new Set([norm(text)]);
  const s = spaced(text);
  const held = [...terms].filter((t) =>
    new RegExp(`(?<=^|\\s)${escRe(t)}(?=$|\\s|[?!])`).test(s));
  if (s.includes("{") || held.length)
  for (const t of terms) {
    out.add(norm(s.replace(/\{(?:\w+|…)\}/g, t)));
    for (const u of terms)
      if (held.includes(u) && u !== t)
        out.add(norm(s.replace(new RegExp(`(?<=^|\\s)${escRe(u)}(?=$|\\s|[?!])`, "g"), t)));
  }
  variantCache.set(text, out);
  return out;
}

// ---- Latin spelling and English meaning: one line, one of each ----
// Structured ne/ro/en triples in the lists and the screens. Generated copies
// (design/mockup/course.js, the test fixtures) are the same lines again, so
// they are left out here; the count above still reads them.
function triples() {
  const out = [];
  const fromJSON = (obj, file) => {
    const walk = (x) => {
      if (Array.isArray(x)) return x.forEach(walk);
      if (!x || typeof x !== "object") return;
      if (typeof x.ne === "string" && DEV.test(x.ne))
        out.push({ file, ne: x.ne, ro: x.ro, en: x.en });
      Object.values(x).forEach(walk);
    };
    walk(obj);
  };
  fromJSON(courseJSON, `${RES}/course.json`);
  earlierJSONs.forEach((o, i) => fromJSON(o, `${RES}/${["content.json", "things.json", "answers.json"][i]}`));
  const js = /ne:\s*"([^"]*)",\s*ro:\s*"([^"]*)"(?:,\s*en:\s*"([^"]*)")?/g;
  const swift = /ne:\s*"([^"]*)",\s*ro:\s*"([^"]*)",\s*en:\s*"([^"]*)"/g;
  const positional = /\bl\("([^"]*)",\s*"([^"]*)",\s*"([^"]*)"\)/g;
  for (const file of tracked()) {
    if (!/\.(js|swift)$/.test(file) || file === "design/mockup/course.js" ||
        file.startsWith("Core/Tests/") || /voice(-family)?\.js$/.test(file) ||
        file === "design/call/voices.js") continue;
    const s = read(file);
    for (const re of [js, swift, positional])
      for (const m of s.matchAll(re))
        if (DEV.test(m[1])) out.push({ file, ne: m[1], ro: m[2], en: m[3] });
  }
  return out;
}

const cleanRo = (s) => s && s.trim().replace(/[.,?!।]+$/, "").replace(/\s+/g, " ").toLowerCase();
const cleanEn = (s) => s && s.trim().replace(/\.+$/, "").replace(/\s+/g, " ").toLowerCase();

function twoWays() {
  const byLine = new Map();
  for (const t of triples()) {
    const key = norm(t.ne);
    if (!byLine.has(key)) byLine.set(key, { ne: t.ne, ro: new Map(), en: new Map() });
    const e = byLine.get(key);
    if (cleanRo(t.ro)) e.ro.set(cleanRo(t.ro), t.ro.trim());
    if (cleanEn(t.en)) e.en.set(cleanEn(t.en), t.en.trim());
  }
  return [...byLine.values()].filter((e) => e.ro.size > 1 || e.en.size > 1)
    .sort((a, b) => a.ne.localeCompare(b.ne));
}

// ---- the report ----
const RECORDING_FILES = new Set([`${RES}/voices.json`, "design/mockup/voice-family.js",
  "design/call/voices.js", "design/mockup/voice.js"]);
function seenHeard(locations) {
  let seen = false, heard = false;
  for (const { file } of locations) {
    if (RECORDING_FILES.has(file)) heard = true;
    else if (/^(App|Widget|Shared|design)\//.test(file) ||
        (file.startsWith("Core/Sources/") && !file.endsWith("pieces.txt"))) seen = true;
  }
  return seen && heard ? "seen and heard" : seen ? "seen" : heard ? "heard" : "neither";
}

export function report() {
  const found = scan();
  const counts = { course: 0, earlier: 0, neither: 0 };
  const neither = new Map();
  for (const f of found) {
    counts[f.where]++;
    if (f.where !== "neither") continue;
    if (!neither.has(f.text)) neither.set(f.text, []);
    neither.get(f.text).push(f);
  }
  const recs = recordings();
  const recorded = new Set(recs.map((r) => norm(r.text)));
  const used = new Set();
  for (const f of found) if (!RECORDING_FILES.has(f.file))
    for (const v of variants(f.text)) used.add(v);
  const unused = [...new Map(recs.filter((r) => !used.has(norm(r.text)))
    .map((r) => [norm(r.text), r])).values()].sort((a, b) => a.text.localeCompare(b.text));
  const callLines = [...new Map(found
    .filter((f) => f.file === "design/call/call.js")
    .map((f) => [norm(f.text), f])).values()]
    .filter((f) => ![...variants(f.text)].some((v) => recorded.has(v)))
    .sort((a, b) => a.text.localeCompare(b.text));
  return { found, counts, neither, recs, unused, callLines, two: twoWays() };
}

const cell = (s) => String(s).replace(/\|/g, "\\|").replace(/\n/g, " ");

export function markdown(r = report()) {
  const lines = [];
  lines.push("# Where every Nepali line comes from", "");
  lines.push("Made by `node tools/lines.mjs --write`. Don't edit it by hand: change the",
    "line, or the list it should come from, and make it again.", "");
  lines.push("Every piece of Nepali writing in `App`, `Widget`, `Shared`, `Core`,",
    "`design/call`, `design/mockup` and `design/scenes` (tracked text files), counted where it stands:",
    "a line in a list and the same line on a screen are two pieces. A line put",
    "together from parts keeps a `{…}` where a part is filled in at run time. What the listening may",
    "only hear (`Meaning.swift`, `meaning.json`, `ways.json`) isn't counted: the app never says or shows it.",
    "Nor is what a free talk is made from (`talk.json`, `words.txt`): it stands in `design/talk`, unchecked, and the model makes up its own lines from it.", "");
  lines.push("| Where it comes from | Pieces |", "| --- | ---: |",
    `| course list (\`course.json\`) | ${r.counts.course} |`,
    `| earlier lessons (\`content.json\`, \`things.json\`, \`answers.json\`) | ${r.counts.earlier} |`,
    `| neither | ${r.counts.neither} |`, "");
  lines.push("Course and earlier include a line with the learner's own word for a",
    "relative in the place the list gives for it. Spaces, commas and the full stop",
    "don't make a line different; everything else does.", "");
  lines.push(`## Neither list: ${r.neither.size} lines`, "");
  lines.push("Every line that stands in neither list, once, with everywhere it stands.",
    "\"Seen or heard\" is by where it stands: a screen, the app or the course code",
    "is seen, a recording list is heard, tests, fixtures and the listening model's",
    "pieces are neither. A line built at run time from parts (a fare, a swapped",
    "word) can stand here and still be the one people hear.", "");
  lines.push("| Line | Seen or heard | Where |", "| --- | --- | --- |");
  for (const [text, locs] of [...r.neither.entries()].sort((a, b) => a[0].localeCompare(b[0])))
    lines.push(`| ${cell(text)} | ${seenHeard(locs)} | ${locs.map((l) => `\`${l.file}:${l.line}\``).join("<br>")} |`);
  lines.push("", `## Two spellings or two meanings: ${r.two.length} lines`, "");
  lines.push("One Nepali line should have one Latin spelling and one English meaning.",
    "These have two or more, among the structured `ne`/`ro`/`en` triples in the",
    "lists and the screens (generated copies and test fixtures left out).",
    "A trailing full stop or question mark in the spelling doesn't count.", "");
  lines.push("| Line | Latin spellings | English meanings |", "| --- | --- | --- |");
  for (const e of r.two)
    lines.push(`| ${cell(e.ne)} | ${[...e.ro.values()].map(cell).join("<br>")} | ${[...e.en.values()].map(cell).join("<br>")} |`);
  lines.push("", `## Recordings no line uses: ${r.unused.length}`, "");
  lines.push(`Of ${r.recs.length} recordings in \`voices.json\`, \`voice-family.js\` and`,
    "`design/call/voices.js` (listening shapes are not recordings), these lines",
    "stand nowhere else as a line, with any word for a relative in the place.",
    "A line built at run time from parts can still use one.", "");
  lines.push("| Recording line | List | Voice |", "| --- | --- | --- |");
  for (const u of r.unused) lines.push(`| ${cell(u.text)} | \`${u.file}\` | ${u.speaker} |`);
  lines.push("", `## Family-call lines with no recording: ${r.callLines.length}`, "");
  lines.push("Lines standing in `design/call/call.js` that no recording in the three",
    "lists covers, with any word for a relative in the place.", "");
  lines.push("| Line | Where |", "| --- | --- |");
  for (const f of r.callLines) lines.push(`| ${cell(f.text)} | \`${f.file}:${f.line}\` |`);
  lines.push("");
  return lines.join("\n");
}

// The neither lines docs/LINES.md lists, read back from its table.
function listed() {
  const s = read("docs/LINES.md");
  const section = s.split(/^## Neither list:.*$/m)[1]?.split(/^## /m)[0] || "";
  const out = new Set();
  for (const line of section.split("\n")) {
    const m = /^\| (.+?) \| (?:seen and heard|seen|heard|neither) \|/.exec(line);
    if (m) out.add(m[1].replace(/\\\|/g, "|"));
  }
  return out;
}

function main() {
  const mode = process.argv[2] || "";
  if (mode === "--write") {
    fs.mkdirSync(path.join(root, "docs"), { recursive: true });
    fs.writeFileSync(path.join(root, "docs/LINES.md"), markdown());
    console.log("docs/LINES.md written");
    return;
  }
  const r = report();
  if (mode === "--check") {
    let have;
    try { have = listed(); } catch { have = new Set(); }
    const missing = [...r.neither.keys()].filter((t) => !have.has(t));
    const stale = [...have].filter((t) => !r.neither.has(t));
    for (const t of missing) console.log(`neither line not in docs/LINES.md: ${t} (${r.neither.get(t)[0].file}:${r.neither.get(t)[0].line})`);
    for (const t of stale) console.log(`docs/LINES.md lists a line that stands nowhere now: ${t}`);
    if (missing.length || stale.length) { process.exitCode = 1; return; }
    console.log(`lines: ${r.counts.course} course, ${r.counts.earlier} earlier, ${r.counts.neither} neither (${r.neither.size} lines, all in docs/LINES.md)`);
    return;
  }
  console.log(`course ${r.counts.course}, earlier ${r.counts.earlier}, neither ${r.counts.neither} pieces, ${r.neither.size} neither lines`);
  for (const [text, locs] of [...r.neither.entries()].sort((a, b) => a[0].localeCompare(b[0])))
    console.log(`${text}  ${locs[0].file}:${locs[0].line}${locs.length > 1 ? ` (+${locs.length - 1} more)` : ""}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
