// Turns the mockup's checked content, voices and rules into what the app and its tests use.
// node tools/export.mjs   (needs ffmpeg for the sound fixtures; without it the old ones stay)
import fs from "fs"; import { execFileSync } from "child_process";
const D = "design/mockup/", R = "Core/Sources/NepaliCore/Resources/", X = "Core/Tests/NepaliCoreTests/Fixtures/", read = f => fs.readFileSync(D + f, "utf8");
const C = new Function(read("content.js") + "\nreturn { COVERS, TRAIL, SEAT, LOST, SYL, ITEMS, CAN, SHARES, HUND, TAXI, BUYS, WHAT, TELL, HERE, WELL, WHERE, WHERE2, TASTY, PAID, DEAR, FAIR, WANT, RICE, FOOD, MORE, HELLO, DINNER, LENS, FILM, BOOK, CREDIT, say };")();
const EAR = new Function(read("ear.js") + "\nreturn EAR;")();
const L = x => ({ ne: x.ne, ro: x.ro, en: x.en }), split = s => s.split(" ").reduce((a, x, i) => (i % 2 ? a.at(-1).push(x) : a.push([x]), a), []);
const content = {
  items: Object.entries(C.ITEMS).map(([id, i]) => ({ id, scene: i.sit, family: i.fam, level: i.lv, ne: i.ne, ro: i.ro, en: i.en, ask: i.say, need: i.need, ...(i.w ? { pieces: i.w } : {}), ...(i.note ? { note: i.note } : {}), ...(C.SYL[id] ? { sounds: split(C.SYL[id]) } : {}), ...(i.fares ? { fares: i.fares } : {}) })),
  covers: Object.entries(C.COVERS).map(([id, c]) => ({ id, word: c.w, ro: c.ro, title: c.t, line: c.s, paper: c.g, ink: c.i, playable: !!c.go })),
  seat: C.SEAT.map(s => ({ asked: L(s.q), answer: L(s.a), other: L(s.b) })), can: C.CAN, want: C.WANT, shares: C.SHARES, hundreds: Object.fromEntries(Object.entries(C.HUND)), moods: C.TAXI.mood, buys: C.BUYS.map(b => ({ ne: b[0], en: b[1], price: b[2] })),
  lines: Object.fromEntries([["what", C.WHAT], ["tell", C.TELL], ["here", C.HERE], ["well", C.WELL], ["where", C.WHERE], ["where2", C.WHERE2], ["tasty", C.TASTY], ["paid", C.PAID], ["dear", C.DEAR], ["fair", C.FAIR], ["rice", C.RICE], ["food", C.FOOD], ["more", C.MORE], ["hello", C.HELLO], ["warm", C.DINNER.warm], ["cool", C.DINNER.cool], ["lost", C.LOST], ...["open", "soft1", "soft2", "no", "rude", "back", "yes", "gone"].map(k => ["taxi." + k, C.TAXI[k]])].map(([k, v]) => [k, L(v)])),
  things: C.LENS.map(x => ({ ...L(x), sentence: L(x.f) })), film: C.FILM, phrasebook: C.BOOK.map(b => ({ ...L(b), keys: b.k.split(" ") })), credit: C.CREDIT };
fs.writeFileSync(R + "content.json", JSON.stringify(content, null, 1));

// voices: one file each, and the shapes that speech is compared with
const V = new Function("window", read("voice.js") + "\nreturn window.VOICE;")({}), clips = {}; fs.rmSync(R + "voices", { recursive: true, force: true }); fs.mkdirSync(R + "voices");
const role = { y: "you", d: "driver", m: "mother", p: "passenger" }; for (const [k, name] of Object.entries(role)) { clips[name] = {}; Object.entries(V[k]).forEach(([t, b], i) => { const f = `${name}-${i}.mp3`; fs.writeFileSync(`${R}voices/${f}`, Buffer.from(b, "base64")); clips[name][t] = f; }); }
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
    const k = rules.plan().k; rules.T({ met: [], slip: {} }); steps.push({ op: "evening", expect: { plan: k } }); let miss = 0;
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

// speech: a few recordings, the frames made from them, and which line they are nearest to
try {
  const say = ["कति?", "महँगो", "दाइ", "पुग्यो", "अलि महँगो भयो दाइ।"], refs = Object.fromEntries(Object.keys(V.ear).slice(0, 14).concat(say).map(t => [t, V.ear[t].map(EAR.open)])), out = [];
  say.forEach((t, n) => { const f = `heard-${n}.pcm`; execFileSync("ffmpeg", ["-loglevel", "error", "-y", "-i", `${R}voices/${clips.you[t]}`, "-ac", "1", "-ar", "16000", "-f", "s16le", X + f]); const b = fs.readFileSync(X + f), pcm = Float32Array.from({ length: b.length / 2 }, (_, i) => b.readInt16LE(i * 2) / 32768), G = EAR.frames(pcm), R1 = EAR.rank(G, refs); out.push({ file: f, line: t, count: G.length, first: G[0], middle: G[G.length >> 1], rank: R1.slice(0, 4) }); });
  fs.writeFileSync(X + "speech.json", JSON.stringify({ lines: Object.keys(refs), cases: out })); console.log(out.map(o => [o.line, o.count, o.rank[0][0], o.rank[0][1].toFixed(2), o.rank[1][1].toFixed(2)].join(" ")).join("\n"));
} catch (e) { console.log("sound fixtures unchanged:", e.message.slice(0, 200)); }
console.log(content.items.length, "items", traces.reduce((a, t) => a + t.length, 0), "steps");
