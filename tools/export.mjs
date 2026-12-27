// Turns the mockup's checked content, voices and rules into what the app and its tests use.
// node tools/export.mjs   (needs ffmpeg for the sound fixtures; without it the old ones stay)
import fs from "fs"; import { execFileSync } from "child_process"; import { createRequire } from "module";
const D = "design/mockup/", R = "Core/Sources/NepaliCore/Resources/", X = "Core/Tests/NepaliCoreTests/Fixtures/", read = f => fs.readFileSync(D + f, "utf8");
const C = new Function(read("content.js") + "\nreturn { COVERS, TRAIL, SEAT, LOST, SYL, ITEMS, CAN, SHARES, HUND, TAXI, BUYS, WHAT, TELL, HERE, WELL, WHERE, WHERE2, TASTY, PAID, DEAR, FAIR, WANT, RICE, FOOD, MORE, HELLO, DINNER, TERMS, HOSTS, OWN, SCORE, HOME, LENS, FILM, BOOK, CREDIT, say };")();
const EAR = new Function(read("ear.js") + "\nreturn EAR;")();
const L = x => ({ ne: x.ne, ro: x.ro, en: x.en }), split = s => s.split(" ").reduce((a, x, i) => (i % 2 ? a.at(-1).push(x) : a.push([x]), a), []);
const content = {
  items: Object.entries(C.ITEMS).map(([id, i]) => ({ id, scene: i.sit, family: i.fam, level: i.lv, ne: i.ne, ro: i.ro, en: i.en, ask: i.say, need: i.need, ...(i.w ? { pieces: i.w } : {}), ...(i.note ? { note: i.note } : {}), ...(C.SYL[id] ? { sounds: split(C.SYL[id]) } : {}), ...(i.fares ? { fares: i.fares } : {}) })),
  covers: Object.entries(C.COVERS).map(([id, c]) => ({ id, word: c.w, ro: c.ro, title: c.t, line: c.s, paper: c.g, ink: c.i, playable: !!c.go })),
  seat: C.SEAT.map(s => ({ asked: L(s.q), answer: L(s.a), other: L(s.b) })), can: C.CAN, want: C.WANT, shares: C.SHARES, hundreds: Object.fromEntries(Object.entries(C.HUND)), moods: C.TAXI.mood, buys: C.BUYS.map(b => ({ ne: b[0], en: b[1], price: b[2] })),
  lines: Object.fromEntries([["what", C.WHAT], ["tell", C.TELL], ["here", C.HERE], ["well", C.WELL], ["where", C.WHERE], ["where2", C.WHERE2], ["tasty", C.TASTY], ["paid", C.PAID], ["dear", C.DEAR], ["fair", C.FAIR], ["rice", C.RICE], ["food", C.FOOD], ["more", C.MORE], ["hello", C.HELLO], ["warm", C.DINNER.warm], ["cool", C.DINNER.cool], ["lost", C.LOST], ...["open", "soft1", "soft2", "no", "rude", "back", "yes", "gone"].map(k => ["taxi." + k, C.TAXI[k]])].concat(Object.entries(C.HOME).map(([k, v]) => ["own." + k, v])).map(([k, v]) => [k, L(v)])),
  terms: Object.entries({ host: C.HOSTS, ...C.TERMS }).map(([key, q]) => ({ key, ask: q.ask, hint: q.hint, ...(q.again ? { again: q.again } : {}), ...(q.skip ? { skip: q.skip } : {}), ...(q.none ? { none: q.none } : {}), canType: !!q.type, ...({ mother: { item: "aama", english: "mother" }, father: { item: "buba", english: "father" }, driver: { item: "dai", english: "brother" } })[key], options: q.opts.map(o => ({ id: o.id, ne: o.ne || "", ro: o.ro || "", ...(o.en ? { en: o.en } : {}), sounds: o.s ? split(o.s) : [], also: (o.also || "").split(" ").filter(Boolean) })) })),
  own: C.OWN, score: C.SCORE,
  things: C.LENS.map(x => ({ ...L(x), sentence: L(x.f) })), film: C.FILM, phrasebook: C.BOOK.map(b => ({ ...L(b), keys: b.k.split(" ") })), credit: C.CREDIT };
fs.writeFileSync(R + "content.json", JSON.stringify(content, null, 1));

// voices: one file each, and the shapes that speech is compared with
const V = new Function("window", read("voice.js") + "\nreturn window.VOICE;")({}), clips = {}; fs.rmSync(R + "voices", { recursive: true, force: true }); fs.mkdirSync(R + "voices");
const F = new Function("window", read("voice-family.js") + "\nreturn window.VOICE_FAMILY;")({}); for (const k of Object.keys(F)) V[k] = { ...V[k], ...F[k] }; // the calls bring a father's voice, and more lines for the others
const N = JSON.parse(fs.readFileSync("design/scenes/recorded.json")); for (const k of "fmksyp") V[k] = { ...V[k], ...N[k] }; // and the scenes a child and a shopkeeper
const EARLIER = { ...V.y }; // Core's tests go on with the recordings that the shapes and the listening's answers were made from
const A = JSON.parse(fs.readFileSync("design/voices/again.json")); for (const k of "mfyp") for (const l of Object.keys(V[k])) if (A[k]?.[l]) V[k][l] = A[k][l]; else throw Error("say it again with tools/voice/again.py: " + k + " " + l); // all of them said again on 27 December, in the voices the owner picked and read the Nepali way
const role = { y: "you", d: "driver", m: "mother", p: "passenger", f: "father", k: "child", s: "shop" }; for (const [k, name] of Object.entries(role)) { clips[name] = {}; Object.entries(V[k]).forEach(([t, b], i) => { const f = `${name}-${i}.mp3`; fs.writeFileSync(`${R}voices/${f}`, Buffer.from(b, "base64")); clips[name][t] = f; }); }
fs.writeFileSync(R + "voices.json", JSON.stringify({ clips, shapes: V.ear }));

// the rules, played by the mockup's own code: the Swift version has to give the same answers
const app = read("app.js"), cut = (a, b) => { const i = app.indexOf(a), j = app.indexOf(b, i); if (i < 0 || j < 0) throw Error("missing " + a); return app.slice(i, j); };
const rules = new Function("ITEMS", "localStorage", `let T = null; const plural = (n, w) => n + " " + w + (n == 1 ? "" : "s"), S0 = 0;` + cut("const KEY", "/* ---- sound").replace(/real = \(\) => .*?, blank/, "real = () => 20000, blank") + cut("function plan()", "const tonightDone") + `
  return { S: () => S, reset() { S = blank(); T = null; }, st, grade, pace, leap, pick, mayMeet, meet, owned, plan, dueNow, nextDue, openN, today, T: v => v === undefined ? T : (T = v) };`)(C.ITEMS, { getItem: () => null, setItem() {} });
const ids = Object.keys(C.ITEMS), fams = [...new Set(Object.values(C.ITEMS).map(i => i.fam))].filter(f => f != "ear"), traces = [];
for (let seed = 1; seed <= 12; seed++) {
  let s = seed * 7919; const r = () => (s = (s * 48271) % 2147483647) / 2147483647, skill = [.95, .55, .8, .3][seed % 4], steps = []; rules.reset(); const S = rules.S();
  if (seed > 8) { const lvl = seed % 2 ? 3 : 4; for (const id of ids) if (C.ITEMS[id].lv < (lvl > 3 ? 2 : 1) && !C.ITEMS[id].fares) S.mem[id] = { s: 2, miss: 0, n: 0, due: 20000, guess: 1 }; steps.push({ op: "guess", n: lvl }); }
  for (let v = 0; v < 14; v++) {
    const k = rules.plan().k; rules.T({ k, met: [], slip: {} }); steps.push({ op: "evening", expect: { plan: k } }); let miss = 0;
    for (let i = 0; i < 9; i++) {
      const can = fams.map(f => rules.pick(f)).filter(id => id && C.ITEMS[id].sit == k); if (!can.length) break; const id = can[r() * can.length | 0], first = !rules.st(id), T = rules.T(), g = first ? 1 : r() < skill ? 2 : r() < .5 ? 1 : 0;
      if (first) { rules.grade(id, 1, 1, 0); rules.meet(id); } else { rules.grade(id, g, g == 2 ? (rules.st(id) < 2 ? 2 : 3) : 2); if (g) delete T.slip[id]; else { T.slip[id] = 1; miss++; } }
      steps.push({ op: "answer", id, g, expect: { s: ids.map(x => rules.st(x)).join(""), due: S.mem[id].due - rules.today(), pace: rules.pace(), leap: rules.leap(), pick: fams.map(f => rules.pick(f) || ""), may: ids.map(x => rules.mayMeet(x) ? 1 : 0).join("") } });
    }
    const good = miss < 2; if (!S.done.includes(k)) S.done.push(k); S.bad = good ? "" : k; S.log.push({ d: rules.today(), k, good }); rules.T(null); const next = rules.nextDue() - rules.today();
    steps.push({ op: "end", k, good, expect: { owned: [0, 1, 2].map(rules.owned), open: rules.openN(), next } }); const days = v % 5 == 4 ? next + 6 : next; S.skip += days; steps.push({ op: "days", n: days, expect: { due: rules.dueNow() } });
  }
  traces.push(steps);
}
fs.writeFileSync(X + "rules.json", JSON.stringify({ ids, families: fams, traces }));

// the scenes, played by the mockup's own code with invented learners: every line, question and choice in order
const scenes = new Function("C", "EARS", "Math", "log", `const { ITEMS, SEAT, SYL, HUND, TAXI, WHAT, TELL, HERE, WELL, WHERE, WHERE2, TASTY, PAID, DEAR, FAIR, WANT, RICE, FOOD, MORE, HELLO, DINNER, TERMS, HOSTS, OWN, SCORE, HOME, say } = C, VO = null, l = (ne, ro, en) => ({ ne, ro, en }), price = n => l(say(n)[0] + "।", say(n)[1] + ".", n + "."), localStorage = { getItem: () => null, setItem() {} };
  let T = null, U, C2, bot; const plural = (n, w) => n + " " + w + (n == 1 ? "" : "s"), wait = async () => {}, speak = async t => { if (t == HERE.ne) log(["says", t]); }, no = () => {}, fx = no, ui = no, cap = no, dev = String, mix = String, ambience = no, voice = no, go = no, $ = () => ({}), Pic = { pose: no, to: no }, Stage = { MA: { rest: { look: [0, 0, 0] } } }, A = p => p, esc = t => t, rnd = n => Math.random() * n | 0;
  const shuffle = a => a.map(v => [Math.random(), v]).sort((a, b) => a[0] - b[0]).map(v => v[1]), strip = t => t.replace(/[।?,!.]/g, "");
  const said = h => { h = (T?.msg ? T.msg + " " : "") + (h || ""); if (T) T.msg = ""; return h; };
  const slotOf = key => key == "driver" ? "driver" + T.drv : key, termAsk = key => key == "host" ? C.HOSTS : { ...C.TERMS[key], ask: fam(C.TERMS[key].ask), hint: fam(C.TERMS[key].again && S.terms[key] != null ? C.TERMS[key].again : C.TERMS[key].hint) };
  const askTerm = async key => { const slot = slotOf(key), have = S.terms[slot]; if (have != null && (have != "?" || T.asked1?.[slot])) { S.terms[key] = have; return; } (T.asked1 ||= {})[slot] = 1; const q = termAsk(key), v = bot.term([...q.opts.map(o => o.id), ...(q.skip ? ["?"] : []), ...(q.none ? ["-"] : []), ...(q.type ? ["Sanu Maa", "राजु बुवा"] : [])]); log(["term", key, q.ask, q.hint, q.opts.map(o => o.id).join("|"), v]); S.terms[slot] = S.terms[key] = v; };
  const says = async p => { log(["says", ...[].concat(p).map(x => x.ne)]); }, pickOne = async (q, o, x = {}) => { const i = bot.pick(q, o, T); log(["pick", q, o.join("|"), said(x.hint), i]); return o[i]; }, choose = async (rows, o = {}) => { if (rows.length < 2 && !o.always) return rows[0]; const i = bot.choose(rows); log(["choose", rows.map(r => r.label + "/" + r.note).join("|"), i]); return rows[i]; }, tap = async (t, o = {}) => { log(["tap", t, said(o.hint)]); };
  const make = async (t, o = {}) => { const r = bot.make(t, o); log(["make", t.id || "", t.ne, t.cue || "", o.first ? 1 : 0, said(o.hint), (t.bits || []).map(b => b[0]).join("|"), t.tiles.map(x => x[0]).join("|"), t.lead || "", (o.alts || []).map(a => a.id).join(","), r.g, r.as?.id || ""]); return r; };
  ` + cut("const KEY", "/* ---- sound").replace(/real = \(\) => .*?, blank/, "real = () => 20000, blank") + cut("const tilesOf", "function decoys") + cut("const newBits", "/* ---- the taxi rank") + cut("const r50", "/* ---- the evening ends") + cut("function finish()", "const verdict") + cut("function plan()", "const tonightDone") + `
  return { S: () => S, plan, today, nextDue, async seat(b) { bot = b; await seat(A); }, async play(k, b) { bot = b; T = k == "taxi" ? newTaxi() : newDinner(); if (k == "taxi") await taxi(A); else await dinner(A); await ending(A); return k == "taxi" ? [T.fare, T.floor, T.drv, T.lost ? 1 : 0] : [T.warm, T.rice, T.fam ? 1 : 0]; }, state: () => Object.keys(ITEMS).map(id => st(id)).join("") };`);
const lcg = seed => { let s = seed; return () => (s = (s * 48271) % 2147483647) / 2147483647; }, plays = [];
for (let seed = 1; seed <= 16; seed++) {
  const inside = lcg(seed * 104729), mind = lcg(seed * 7919), skill = [.95, .55, .8, .25][seed % 4], out = []; let steps = [];
  const M = Object.create(Math); M.random = inside; const G = scenes(C, V.ear, M, x => steps.push(x));
  const bot = { make(t, o) { const r = mind(), g = o.first ? 1 : r < skill ? 2 : r < skill + (1 - skill) / 2 ? 1 : 0, as = o.alts?.length && !o.first && mind() < .07 ? o.alts[mind() * o.alts.length | 0] : null; return { g, as }; }, pick(q, o, T) { if (q == "How much will you pay?") return mind() * o.length | 0; const right = q == "What did he say?" ? o.indexOf(T.fare) : o.indexOf(C.SEAT.find(s => steps.at(-1).includes(s.q.ne)).q.en); return mind() < skill + .1 ? right : mind() * o.length | 0; }, choose: r => mind() * r.length | 0, term: v => v[mind() * v.length | 0] };
  if (seed > 10) { await G.seat(bot); out.push({ scene: "seat", steps, level: G.S().lvl, state: G.state() }); }
  for (let v = 0; v < 7; v++) { steps = []; const k = G.plan().k, end = await G.play(k, bot); out.push({ scene: k, day: G.today(), steps, end, state: G.state() }); G.S().skip += G.nextDue() - G.today(); }
  plays.push({ seed: seed * 104729, evenings: out });
}
fs.writeFileSync(X + "scenes.json", JSON.stringify(plays)); console.log("scenes", plays.flatMap(p => p.evenings).length, "steps", plays.flatMap(p => p.evenings).reduce((a, e) => a + e.steps.length, 0), "family", plays.flatMap(p => p.evenings).filter(e => e.scene == "dinner" && e.end[2]).length, "lost", plays.flatMap(p => p.evenings).filter(e => e.scene == "taxi" && e.end[3]).length);

// the course: the questions, the words for relatives, the rules that order the path, and the calls
const stub = {}, never = () => {}, COURSE = new Function(read("course.js") + "\nreturn COURSE;")(), SETUP = new Function("COURSE", "module", read("setup.js") + "\nreturn SETUP;")(COURSE);
const state = { terms: {}, skip: 0 }, log = []; let day = 20000, U = null; // a stand-in for the page, which writes down what a call asks of it
const K = { V: {}, VIEWS: {}, I: {}, TERMS: C.TERMS, mix: String, esc: String, ne: String, ear: never, open: never, toast: never, save: never, fx: never, draw: never, go: never, hudText: never, FAST: () => 1, wait: async () => {}, today: () => day, plural: (n, w) => n + " " + w + (n == 1 ? "" : "s"), list: a => a.length < 2 ? a.join("") : a.slice(0, -1).join(", ") + " and " + a.at(-1), shuffle: a => [...a], known: t => !!V.ear[t]?.length, S: state, VO: V,
  wordsOf: (n, r) => { const f = t => t.replace(/[।?,!.]/g, "").split(/\s+/).filter(Boolean), b = f(r); return f(n).map((x, i) => [x, b[i] || ""]); }, Pic: { to: never, pose: p => log.push(["pose", p]) }, setU: u => { if (u.m == "note") log.push(["note", u.t]); }, cap: c => log.push(["cap", c ? c.ne : "", c ? c.en : ""]), says: async (p, pose) => { log.push(["says", p.ne, p.en, pose]); }, speak: async (t, r = "y", o = {}) => { log.push(["speak", t, r, o.slow ? 1 : 0]); }, crackle: async t => { log.push(["crackle", t]); },
  tap: async (t, o = {}) => { log.push(["tap", t, o.hint || ""]); }, panel: async () => { log.push(["page"]); }, term: async k => { log.push(["term", K.TERMS.call.ask, K.TERMS.call.opts.map(o => o.id).join("|")]); return bot.word; }, pickOne: async (q, o) => { log.push(["pick", q, o.join("|")]); return o[bot.pick(q, o)]; }, make: async (t, o) => { const g = bot.make(t, o); log.push(["make", t.ne, t.cue || "", o.first ? 1 : 0, o.hint || "", t.tiles.map(x => x[0]).join("|"), t.secret || "", g]); return { g }; } };
const FAM = new Function("window", "K", "COURSE", "SETUP", "NOTES", "document", read("family.js") + "\nreturn window.FAMILY(K);")({}, K, COURSE, SETUP, {}, { addEventListener: never, querySelector: () => null }), X2 = FAM.data; let bot;
const named = o => ({ id: o.id, ne: o.ne, ro: o.ro, ...(o.en ? { en: o.en } : {}), sounds: o.s ? split(o.s) : [], also: (o.also || "").split(" ").filter(Boolean) }), field = k => COURSE.setup.fields.find(f => f.id == k);
const line = x => ({ ...(x.id ? { id: x.id } : {}), ne: x.ne, ro: x.ro, en: x.en, ...(x.kind ? { kind: x.kind } : {}), ...(x.who ? { who: x.who } : {}) });
const who = [...field("people").values.relation.map(w => ({ who: w })), { who: "someone else", none: 1 }].map(p => { const a = X2.askWord({ ...p, age: "adult" }); return { id: p.none ? "nobody" : p.who, label: p.none ? "an older relative" : X2.LABEL[p.who], ...(p.none ? { age: "adult" } : SETUP.ageOf(p.who) ? { age: SETUP.ageOf(p.who) } : {}), face: X2.MALE.includes(p.who) ? "man" : X2.SHE.includes(p.who) ? "woman" : "either", clue: SETUP.CLUES[p.none ? "someone else" : p.who], ask: a.ask, hint: a.hint, words: a.opts.map(named) }; });
const texts = o => Object.entries(o).map(([id, text]) => ({ id, text }));
fs.writeFileSync(R + "course.json", JSON.stringify({
  version: COURSE.version, steps: COURSE.steps.map((s, i) => ({ name: i == COURSE.steps.length - 1 ? "Without help" : s.step, what: s.what.split(/[.:]/)[0] })), first: COURSE.rules.new.start, recall: COURSE.rules.recall, ready: X2.READY, men: [...new Set(X2.HIS)],
  units: COURSE.units.map(u => ({ n: u.n, title: u.title, can: u.can, say: u.say.map(line), hear: u.hear.map(line), call: u.call.map(line), again: u.again.map(line), point: u.grammar.point, note: u.grammar.note, ...(u.sound ? { sound: { words: u.sound.words, note: u.sound.note } } : {}), swaps: (X2.SWAP[u.n] || []).map(s => ({ ask: s.q, options: s.o, right: s.r, why: s.why })) })),
  asks: Object.fromEntries(["people", "how", "wants", "date", "knows", "purpose"].map(k => [k, { ask: k == "purpose" ? "What would you like Nepali for?" : field(k).ask, vague: field(k).if_vague || "", chips: X2.chips[k] }])), who,
  wants: texts(X2.WANT), knows: texts(X2.KNOWS), purposes: texts(X2.PURPOSE), topics: SETUP.TOPICS, notReady: SETUP.NOT_READY }, null, 1));
fs.copyFileSync("design/setup/samples.json", R + "answers.json"); // conversations with the right answers, for trying Apple's model on an iPhone

// the path for a thirtieth of all possible answers, and whole courses of the first call played by the mockup's own code
const some = [], tops = Object.keys(SETUP.TOPICS), lists = [[]]; for (const a of tops) { lists.push([a]); for (const b of tops) if (b != a) { lists.push([a, b]); for (const c of tops) if (c != a && c != b) lists.push([a, b, c]); } }
let count = 0; for (const purpose of ["family", "work"]) for (const first of ["adult", "child"]) for (const how of ["calls", "visits", "both"]) for (const wants of lists) for (const weeks of [null, 2, 10, 20]) if (count++ % 31 == 0) { const p = SETUP.path({ purpose, first, how, wants, weeks }); some.push({ first, how, wants: wants.map(w => tops.indexOf(w)), weeks, units: p.units, why: p.units.map(u => p.why[u]) }); }
const courses = [];
for (const [k, [who1, word, skill]] of [["my mother", "aama", 1], ["grandfather", "baje", 1], ["partner's father", "Ramesh Ji", 1], ["aunt", "?", 1], ["friend", "didi", .6], [null, "aama", .4]].entries()) {
  const mind = lcg((k + 3) * 7919), sittings = []; Object.assign(state, { setup: { ...SETUP.blank(), people: who1 ? [{ who: who1, age: "adult" }] : [] }, callword: null, prog: {} });
  bot = { word, pick: (q, o) => q.startsWith("When they speak") ? k % 3 : 0, make: (t, o) => o.first || mind() < skill ? 2 : mind() < .5 ? 1 : 0 };
  for (let i = 0; i < 6; i++) { log.length = 0; const T = X2.start(1, i); await X2.FLOW[i](p => p, COURSE.units[0]); sittings.push({ log: structuredClone(log), said: T.said.map(s => [s[0] || "", s[2]]) }); }
  const u = COURSE.units[0], L = x => { const f = X2.fill(x); return [f.ne, f.ro, f.en, f.more, f.typed ? f.bare : f.ne]; }; // how each line reads for this learner
  courses.push({ who: who1, word, sittings, lines: { say: u.say.filter(x => x.kind != "term").map(x => L(X2.hello(x))), call: [...u.call, ...u.again].flatMap(X2.parts).map(L), whole: [...u.call, ...u.again].map(L), pieces: X2.pieces(u).map(L), deal: X2.deal(u).map(a => a.map(x => x.id)) } });
}
fs.writeFileSync(X + "course.json", JSON.stringify({ topics: tops, paths: some, courses })); console.log(some.length, "paths", courses.length, "courses,", courses.flatMap(c => c.sittings).reduce((n, s) => n + s.log.length, 0), "steps");

// the scenes, and what the rules make of invented learners, step for step
{ const q = createRequire(import.meta.url), G = q("../design/scenes/stage.js"), Z = q("../design/scenes/scenes.js"), text = o => Object.fromEntries(Object.entries(o).map(([k, [ne, ro, en]]) => [k, { ne, ro, en }])), scene = s => ({ id: "first", title: "", where: "", listen: 1, lead: 1, order: 0, open: [], ...s, who: { ...s.who, voice: role[s.who.voice] }, asks: !!s.asks, turns: s.turns.map(t => ({ ...t, grave: !!t.grave, camera: !!t.camera, re: t.re || {}, sad: t.sad || [], skip: t.skip || [], asks: t.asks || [], as: t.as || {} })) });
  fs.writeFileSync(R + "scenes.json", JSON.stringify({ can: Object.entries(G.CAN).map(([id, c]) => ({ id, ...c })), speed: G.SPEED, lines: text(Z.L), theirs: text(Z.T), first: scene(Z.first), list: Z.list.map(scene) }, null, 1)); execFileSync("node", ["tools/plays.mjs", X + "plays.json"], { stdio: "inherit" }); }

// speech: a few recordings, the frames made from them, and which line they are nearest to
try {
  const say = ["कति?", "महँगो", "दाइ", "पुग्यो", "अलि महँगो भयो दाइ।"], refs = Object.fromEntries(Object.keys(V.ear).slice(0, 14).concat(say).map(t => [t, V.ear[t].map(EAR.open)])), out = [];
  say.forEach((t, n) => { const f = `heard-${n}.pcm`; execFileSync("ffmpeg", ["-loglevel", "error", "-y", "-i", "-", "-ac", "1", "-ar", "16000", "-f", "s16le", X + f], { input: Buffer.from(EARLIER[t], "base64") }); const b = fs.readFileSync(X + f), pcm = Float32Array.from({ length: b.length / 2 }, (_, i) => b.readInt16LE(i * 2) / 32768), G = EAR.frames(pcm), R1 = EAR.rank(G, refs); out.push({ file: f, line: t, count: G.length, first: G[0], middle: G[G.length >> 1], rank: R1.slice(0, 4) }); });
  fs.writeFileSync(X + "speech.json", JSON.stringify({ lines: Object.keys(refs), cases: out })); console.log(out.map(o => [o.line, o.count, o.rank[0][0], o.rank[0][1].toFixed(2), o.rank[1][1].toFixed(2)].join(" ")).join("\n"));
} catch (e) { console.log("sound fixtures unchanged:", e.message.slice(0, 200)); }
console.log(content.items.length, "items", traces.reduce((a, t) => a + t.length, 0), "steps");
