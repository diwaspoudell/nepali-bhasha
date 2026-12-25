// node tools/plays.mjs out.json [learners] [scenes each] [seed]: invented learners go through design/scenes/stage.js, and every step is written down.
// The Swift rules have to give the same answers (StageTests). For a big run: write a file, then PLAYS=<its full path> swift test --filter Stage, in Core.
import fs from "fs"; import { createRequire } from "module";
const q = createRequire(import.meta.url), G = q("../design/scenes/stage.js"), C = q("../design/scenes/scenes.js"), [out, many = 40, long = 14, from = 1] = process.argv.slice(2);
if (!out) { console.log("where to?"); process.exit(1); }
const ALL = ["alone", "second", "helped", "built", "meant", "lost", "slip", "silent", "unsure"], ids = Object.keys(G.CAN), lines = Object.keys(C.L);
// each kind of learner: how likely each thing is, first when a line is whispered and then when it isn't
const KINDS = [{ alone: 9, second: 1 }, { alone: 5, second: 2, slip: 2, helped: 2, meant: 1 }, { helped: 4, lost: 4, slip: 3, silent: 2 }, { meant: 6, lost: 1, helped: 2 }, { built: 7, slip: 1, lost: 1 }, { silent: 1 }, { unsure: 1 }, Object.fromEntries(ALL.map(k => [k, 1]))];
const plays = []; for (let n = 0; n < +many; n++) {
  let s = (+from + n) * 7919 % 2147483647; const rnd = () => (s = s * 48271 % 2147483647) / 2147483647, bag = o => { let x = rnd() * Object.values(o).reduce((a, b) => a + b, 0); for (const k in o) if ((x -= o[k]) < 0) return k; return Object.keys(o)[0]; };
  let mind = KINDS[n % KINDS.length]; const r = G.blank(), c = G.climb(), first = []; if (n % 5 == 1) r.speed = "relaxed"; if (n % 5 == 2) r.speed = "fast";
  for (const t of C.first.turns) { const what = bag(mind), z = G.step(c, what); G.note(r, { line: t.say[0], what, scene: "first" }); first.push([t.say[0], what, z.stop, z.listenOnly, z.ask]); if (z.stop) break; } r.n++;
  const play = { first, kind: G.kind(r), rounds: [] };
  for (let i = 0; i < +long; i++) { if (rnd() < .15) r.speed = ["relaxed", "steady", "fast"][rnd() * 3 | 0]; if (rnd() < .1) mind = KINDS[rnd() * KINDS.length | 0]; // people change
    const list = G.next(r, C.list), pick = list[rnd() < .75 ? 0 : rnd() * list.length | 0], scene = C.list.find(x => x.id == pick.id), round = { speed: r.speed, next: list.map(o => [o.id, o.fresh, !!o.over, o.why[0], o.why[1].join()]), play: pick.id, help: lines.map(k => G.help(r, k)[0]).join(""), notes: [] };
    for (const t of scene.turns) { const line = t.say[rnd() * t.say.length | 0], tries = rnd() < .25 ? 2 : 1; for (let j = 0; j < tries; j++) { const what = G.help(r, line) == "whisper" && mind.alone ? "helped" : bag(mind); G.note(r, { line, what, scene: scene.id }); round.notes.push([line, what]); } }
    G.done(r, scene.id); Object.assign(round, { level: ids.map(x => G.level(r, x)).join(""), quiet: ids.map(x => +G.quiet(r, x)).join(""), fading: ids.map(x => +G.fading(r, x)).join(""), ears: G.ears(r), mouth: G.mouth(r), kind: G.kind(r) }); play.rounds.push(round); }
  plays.push(play); }
fs.writeFileSync(out, JSON.stringify({ ids, lines, plays })); console.log(plays.length, "learners,", plays.reduce((a, p) => a + p.rounds.length, 0), "scenes,", plays.flatMap(p => p.rounds).reduce((a, x) => a + x.notes.length, 0), "answers");
