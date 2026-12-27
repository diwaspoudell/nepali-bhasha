// node design/scenes/test.mjs [-v]: invented learners play the first visit and thirty scenes, and the rules have to hold for each of them
import fs from "fs"; import { createRequire } from "module"; const q = createRequire(import.meta.url), G = q("./stage.js"), C = q("./scenes.js"), v = process.argv.includes("-v");
let bad = 0, seed = 7; const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647, no = (t, ...x) => { if (bad++ < 15) console.log("WRONG", t, ...x); process.exitCode = 1; }, is = (t, a, b) => JSON.stringify(a) == JSON.stringify(b) || no(t, a, "for", b);
const ONE = C.first.turns.map(t => t.say[0]);

// what each learner does when a turn comes: help is what the scene gives from the start
const P = {
  beginner: { first: id => id == "ate" ? "alone" : "lost", later: (id, h, k) => h == "whisper" ? "helped" : k(id) > 1 ? "alone" : "second" },
  struggling: { first: id => id == "ate" ? "helped" : "lost", later: (id, h) => h == "whisper" ? (rnd() < .5 ? "helped" : "lost") : rnd() < .4 ? "helped" : "slip" },
  silent: { first: () => "silent", later: () => "silent" },
  noisy: { first: () => "unsure", later: () => "unsure" },
  listener: { first: id => id == "ate" ? "alone" : "meant", later: (id, h) => h == "whisper" ? "helped" : "alone" },
  quick: { first: () => "alone", later: (id, h) => h == "whisper" ? "helped" : "alone" },
  overclaims: { first: id => id == "ate" ? "alone" : "lost", later: (id, h) => h == "whisper" ? "helped" : rnd() < .5 ? "slip" : "second" }, // says they follow, and then picks an answer that doesn't fit
  muted: { first: id => ["ate", "fine"].includes(id) ? "built" : "lost", later: () => "built" },
};
function first(p, r = G.blank()) { const c = G.climb(); let n = 0; for (const id of ONE) { let w = p.first(id), s = G.step(c, w); n++; if (s.listenOnly && w == "alone") no("asked to speak after two that didn't come", id); G.note(r, { line: id, what: w, scene: "first" }); if (s.stop) break; } r.n++; return [r, n]; }
function play(p, r, n, speed) { const log = [], times = {}; for (let i = 0; i < n; i++) { if (speed) r.speed = speed(i); const o = G.next(r, C.list); if (!o.length) { no("nothing left to play"); break; } const s = C.list.find(x => x.id == o[0].id), max = G.SPEED[r.speed]; if (o[0].id == r.seen.at(-1)) no("the same scene twice in a row", o[0].id); log.push({ id: s.id, fresh: o[0].fresh, max, options: o.length, over: o[0].over, why: o[0].why }); for (const t of s.turns) { const k = t.say[0]; times[k] ||= 0; const h = G.help(r, k), w = p.later(k, h, id => times[id]); times[k]++; if (h == "none" && G.at(r.l[k]) < 3) no("help was gone too early", k); if (h != "whisper" && !(k in r.l)) no("asked for a line nobody had said", k); G.note(r, { line: k, what: w, scene: s.id }); } G.done(r, s.id); } return log; }
const story = {}; for (const k in P) { const [r, n] = first(P[k]), kind = G.kind(r), one = G.next(r, C.list)[0]; const log = play(P[k], r, 30); story[k] = { r, n, kind, one, log }; if (v) console.log(k.padEnd(11), "first visit", n, kind.padEnd(8), "then", log.slice(0, 7).map(x => x.id).join(" "), JSON.stringify(Object.fromEntries(Object.keys(G.CAN).map(id => [id, G.level(r, id)])))); }

is("a beginner is let go after three lines", story.beginner.n, 3); is("a beginner starts at the kitchen table", story.beginner.one.id, "tea"); is("whoever follows more than they say gets much to follow and little to say", [story.listener.one.id, story.listener.kind], ["dinner", "listener"]);
is("whoever can do it all sees all four lines", story.quick.n, 4); is("and doesn't start at the beginning", ["tea", "paper", "dinner"].includes(story.quick.one.id), false); is("silent people are asked if they'd rather not talk", (() => { const c = G.climb(); G.step(c, "silent"); return G.step(c, "silent").ask; })(), true); is("claiming more than you know changes nothing", [story.overclaims.n, story.overclaims.one.id], [story.beginner.n, story.beginner.one.id]);
for (const k of ["silent", "noisy"]) { const r = story[k].r; is(k + " holds nothing against anyone", Object.values(r.l).every(x => !x.lost && !x.slips), true); is(k + " still gets different scenes", new Set(story[k].log.map(x => x.id)).size > 1, true); is(k + " is never told they can do something", Object.keys(G.CAN).some(id => G.level(r, id)), false); }
is("on mute nothing counts as spoken aloud", Object.keys(G.CAN).some(id => G.level(story.muted.r, id) > 2), false); is("a quick learner has met every scene", new Set(story.quick.log.map(x => x.id)).size, C.list.length); is("and does everything alone in the end", Object.keys(G.CAN).filter(id => G.level(story.quick.r, id) < 3 && id != "past" && id != "day"), []);
is("someone who struggles never gets shut out", story.struggling.log.every(x => x.options > 0), true); is("the first three scenes differ between a beginner and a quick learner", story.beginner.log.slice(0, 3).map(x => x.id).join() == story.quick.log.slice(0, 3).map(x => x.id).join(), false);

for (const k of ["silent", "noisy"]) is(k + " isn't called a beginner", story[k].kind, "unheard");

// speed: how much is new, and it can change in the middle without losing anything
{ const at = s => { const [r] = first(P.quick); r.speed = s; return G.next(r, C.list)[0]; }; is("faster means more new lines at once", [at("relaxed").fresh, at("steady").fresh, at("fast").fresh].every((x, i, a) => !i || x >= a[i - 1]), true); is("and another scene", new Set([at("relaxed").id, at("steady").id, at("fast").id]).size > 1, true); if (v) console.log("speeds", at("relaxed"), at("steady"), at("fast"));
  const [r] = first(P.quick); play(P.quick, r, 3); const before = JSON.stringify(r.l); r.speed = "relaxed"; G.next(r, C.list); is("changing speed forgets nothing", JSON.stringify(r.l), before); const log = play(P.quick, r, 12, i => i < 6 ? "relaxed" : "fast"); for (const x of log) if (x.fresh > x.max && !x.over) no("more new than the speed allows", x); }
// an ability is as far along as its weakest line
{ const r = G.blank(); G.note(r, { line: "what", what: "alone", scene: "ill" }); is("one line of three isn't the whole ability", [G.level(r, "care"), G.help(r, "med")], [0, "whisper"]); }
// one ability is only learned when it worked somewhere it wasn't met before
{ const r = G.blank(); G.note(r, { line: "namaste", what: "alone", scene: "tea" }); G.note(r, { line: "namaste", what: "alone", scene: "tea" }); is("twice in the same scene isn't learned yet", G.level(r, "hello"), 3); G.note(r, { line: "namaste", what: "alone", scene: "shop" }); is("in another scene it is", G.level(r, "hello"), 4); G.note(r, { line: "namaste", what: "slip", scene: "shop" }); is("one slip is nothing", G.level(r, "hello"), 4); G.note(r, { line: "namaste", what: "slip", scene: "shop" }); is("two bring the help back", [G.level(r, "hello"), G.help(r, "namaste")], [2, "cue"]); }
// a line that was whispered a moment ago isn't "alone" a moment later
{ const r = G.blank(); r.n = 3; G.note(r, { line: "okay", what: "helped", scene: "dinner" }); G.note(r, { line: "okay", what: "alone", scene: "dinner" }); is("whispered and then said, in one scene", G.at(r.l.okay), 2); r.n = 4; G.note(r, { line: "okay", what: "alone", scene: "dinner" }); is("said the next time", G.at(r.l.okay), 3); }
// what worked comes back later and later, counted in scenes
{ const r = G.blank(), waits = []; let since = 0; for (let i = 0; i < 80; i++) { if (i == 0 || G.fading(r, "hello")) { waits.push(since); since = 0; G.note(r, { line: "namaste", what: "alone", scene: "s" + i }); } r.n++; since++; } is("comes back after", waits.slice(1, 6), [2, 3, 5, 9, 17]); }
// lines and words hold together
for (const s of [C.first, ...C.list]) for (const t of s.turns) { for (const x of t.say) C.L[x] || no("no line", x); if (t.them && !C.T[t.them]) no("no line of theirs", t.them); if (t.back && !C.T[t.back]) no("no answer", t.back); for (const x of t.say) if (!G.home[x]) no("no ability", x); if (!t.cue) no("nothing to go by", s.id); if (new Set(t.means).size != 3) no("three different meanings", s.id); }
// every sentence stands in the course, whole
const course = JSON.stringify(JSON.parse(fs.readFileSync(new URL("../../Core/Sources/NepaliCore/Resources/course.json", import.meta.url)))); const DINNER = "पुग्यो, पुग्यो। कस्तो छ? पिरो छ? अलिकति थप है? अलिकति!"; // from the course's dinner visit, which is researched like the rest but isn't handed to the app yet
for (const [k, [ne]] of [...Object.entries(C.L), ...Object.entries(C.T)]) for (const x of ne.match(/[^।?!]+[।?!]?/g)) if (!(course + DINNER).includes(x.trim().replace(/[।?!]$/, ""))) no("not one of the course's lines", k, x);
const src = fs.readFileSync(new URL("scenes.js", import.meta.url), "utf8"); if (/\b(?:day \d|today's lesson|tomorrow|streak)\b/i.test(src.replace(/"[^"]*"/g, x => /[\u0900-\u097f]/.test(x) ? "" : x).replace(/Lots of work today\?|not so well today|herself today/g, ""))) no("a word about days");
// nothing is in here without a reason and a source, and nothing that learners may already have in their record ever goes away or changes its name
const W = JSON.parse(fs.readFileSync(new URL("proof.json", import.meta.url))), HERE = { lines: C.L, theirs: C.T, scenes: Object.fromEntries([["first", 1], ...C.list.map(s => [s.id, 1])]), abilities: G.CAN };
for (const [part, all] of Object.entries(HERE)) { for (const k in all) { const w = W[part][k]; if (!w) no("no reason and no source in proof.json", part, k); else if (!w.source || !(w.why || w.in?.length)) no("a reason or a source is missing", part, k); if (w && "checked" in w && w.spoken == null && w.checked) no("checked by whom, and where was it heard?", k); } for (const k in W[part]) if (!(k in all)) no("this id is gone, and somebody may have it in their record", part, k); }
for (const k in C.L) if (W.lines[k] && W.lines[k].teaches != G.home[k]) no("teaches something else than proof.json says", k);
console.log(bad ? `${bad} wrong` : `ok: ${Object.keys(P).length} learners, ${C.list.length} scenes, every rule holds`);
