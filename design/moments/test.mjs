// node design/moments/test.mjs [-v]: pretend learners swipe through the first call for some days, and the rules have to hold
import fs from "fs"; const D = new URL("../mockup/", import.meta.url), M = new Function("module", fs.readFileSync(new URL("moments.js", D), "utf8") + ";return MOMENTS")(undefined);
const DEAL = [["namaste", "sanchai_q", "sanchai_a"], ["bye", "hajur"], ["hello", "ni"]], ALL = DEAL.flat(), CALL = { call: DEAL.flat().slice(0, 5), again: ALL, cold: ALL }, S = M.script(DEAL, Array(5).fill(0), [0, 0]), show = process.argv.includes("-v"); let bad = 0, runs = 0;
const no = (t, who) => { if (bad++ < 12) console.log("WRONG", who, t); process.exitCode = 1; };
const SEC = M.SEC;
function play({ name, skill, skip, visits, seed = 1 }) { // visits: [day, seconds to spare]
  let r = seed * 7919; const rnd = () => (r = r * 48271 % 2147483647) / 2147483647, st = M.blank(), said = {}, days = {}; let now = 1e12, out = []; runs++;
  for (const [day, spare] of visits) { now = Math.max(now + 36e5, 1e12 + day * 864e5); M.begin(st, 20000 + day, now); let left = spare, n = 0, prev = "", line = [];
    while (left > 0 && n++ < 400) { const m = M.next(st, S, 20000 + day), id = m.k + (m.id || m.f || (m.i ?? "")); if (JSON.stringify(M.next(st, S, 20000 + day)) != JSON.stringify(m)) no("asking twice gives two answers", name); if (m.k == "end") { line.push("END"); break; }
      if (m.k == "recall" && !st.lines[m.id]) no("asks for " + m.id + " before it was taught", name); if (CALL[m.k]) for (const x of CALL[m.k]) if (!st.lines[x]) no(m.k + " comes before " + x, name); if (m.k == "recall" && id == prev && Object.keys(st.lines).length > 1) no("the same line twice running", name);
      if (m.k == "cold" && line.some(x => /recall|teach|again/.test(x))) no("a review just before the call without help", name);
      const sw = rnd() < skip, how = sw ? "skip" : ["recall", "call", "again", "cold"].includes(m.k) ? (rnd() < skill ? 2 : rnd() < .5 ? 1 : 0) : "seen", before = JSON.stringify(Object.fromEntries(Object.entries(st.lines).map(([k, l]) => [k, [l.s, l.good]])));
      const need = SEC[m.k] - (m.got || 0); if (!sw && need > left + 15) { if (CALL[m.k]) m.got = (m.got || 0) + left; line.push("(left at " + id + ")"); now += left * 1e3; st.last = now; break; } left -= sw ? 2 : need; now += (sw ? 2 : need) * 1e3; // closed in the middle: the rules only hear how far a call got
      M.done(st, S, m, how, 20000 + day, now, CALL[m.k] && !sw ? CALL[m.k].map(x => [x, rnd() < skill ? 2 : rnd() < .5 ? 1 : 0]) : []);
      if (sw && JSON.stringify(Object.fromEntries(Object.entries(st.lines).map(([k, l]) => [k, [l.s, l.good]]))) != before) no("swiping past " + id + " changed what a line counts for", name); prev = id; line.push(sw ? id + "~" : id); }
    if (n > 390) no("no end in sight on day " + day, name); out.push(`  day ${day}, ${spare} s: ${line.length} moments. ${line.join(" ")}`); }
  if (show && seed == 1) console.log(name + "\n" + out.join("\n") + `\n  passed: ${st.passed ? "day " + (st.passed - 20000) : "no"}`); return { st, out };
}
const one = play({ name: "one spare minute, five times a day", skill: .9, skip: .05, visits: [0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 3, 3, 4, 5].map(d => [d, 60]) }), ten = play({ name: "ten minutes, then the next day", skill: .95, skip: 0, visits: [[0, 660], [1, 300], [2, 120], [4, 60]] }), slow = play({ name: "struggling, ten minutes a day", skill: .45, skip: .05, visits: [0, 1, 2, 3, 4, 5].map(d => [d, 600]) }), swiper = play({ name: "swipes past everything", skill: 1, skip: 1, visits: [[0, 60], [1, 60]] }), half = play({ name: "swipes past half", skill: .8, skip: .5, visits: [0, 1, 2, 3].map(d => [d, 300]) });
if (Object.values(swiper.st.lines).some(l => l.s || l.good)) no("someone who only swiped knows a line", "swiper"); if (!ten.st.passed) no("a good learner didn't pass on the second day", "ten"); if (!one.st.passed) no("a minute at a time never gets there", "one");
for (let seed = 1; seed <= 400; seed++) play({ name: "random " + seed, skill: (seed * 37 % 100) / 100, skip: (seed * 53 % 80) / 100, seed, visits: Array.from({ length: 12 }, (_, i) => [i * (1 + seed % 3) >> 1, [20, 60, 180, 600][(i + seed) % 4]]) });
console.log(runs, "learners,", bad, "broken rules");
