// node design/setup/test.mjs [folder of the course]: the same path as path.py for every set of answers, and how well the mockup's word matcher fills the fields
import fs from "fs"; import { execFileSync } from "child_process"; const D = new URL("../mockup/", import.meta.url), rd = f => fs.readFileSync(new URL(f, D), "utf8");
const S = new Function("module", rd("course.js") + rd("setup.js") + ";return SETUP")(undefined), now = Date.UTC(2026, 11, 25, 9), dir = process.argv[2] || new URL(".", import.meta.url).pathname;
if (fs.existsSync(dir + "/path.py")) {
  const py = `import sys,json,itertools;sys.path.insert(0,${JSON.stringify(dir)});from path import *\nw=[()]+[p for k in (1,2,3) for p in itertools.permutations(TOPICS,k)]\nfor p,a,h,x,d,k,t in itertools.product(("family","travel"),("adult","child"),("calls","visits","both"),w,(None,2,10,20),("nothing","a few words"),("timi","not sure")):\n r=path(p,a,h,x,d,k,t);print(json.dumps([[p,a,h,x,d,k,t],r["units"],r["form"],r["open_as"],r["ready"],r["start"],r["dinner_after"]]))`;
  let n = 0, bad = []; for (const l of execFileSync("python3", ["-c", py], { maxBuffer: 1e9 }).toString().trim().split("\n")) { const [[purpose, first, how, wants, weeks, knows, say], ...r] = JSON.parse(l), m = S.path({ purpose, first, how, wants, weeks, knows, say }); n++; if (JSON.stringify([m.units, m.form, m.open, m.ready, m.start, m.dinner]) != JSON.stringify(r)) bad.push([l, m.units]); }
  console.log(`paths: ${n} sets of answers, ${bad.length} differ from path.py`); if (bad.length) { console.log(bad[0]); process.exitCode = 1; }
}
const mon = d => new Date(d).getUTCMonth() + 1;
function run(samples, label) { let ok = 0, fields = 0, right = 0, same = 0; const miss = [];
for (const c of samples) {
  let a = S.blank(), q, n = 0; while ((q = S.next(a)) && n++ < 6) { a.asked.push(q.field); const said = c.say[q.vague ? "vague" : q.field] ?? "not sure"; a = S.understand(said, a, q.field, now).a; }
  const w = c.want, bad = [], eq = (k, x, y) => { fields++; JSON.stringify(x ?? null) == JSON.stringify(y ?? null) ? right++ : bad.push(`${k}: ${JSON.stringify(x)} for ${JSON.stringify(y)}`); };
  eq("people", a.people.length ? a.people : null, w.people); eq("how", a.how, w.how); eq("wants", a.wants, w.wants); eq("knows", a.knows, w.knows); eq("purpose", a.purpose, w.purpose);
  const d = a.date, D = w.date; eq("date", d && { what: d.what, at: D?.weeks != null ? S.weeksTo(d, now) : mon(d.on) }, D && { what: D.what, at: D.weeks ?? D.month }); if (n > 5) bad.push("asked more than five"); if (!bad.length) ok++; else miss.push(`${c.n} ${c.kind}: ${bad.join("; ")}`);
  const goal = { ...S.blank(), ...w, date: D ? { ...D, on: new Date(now + (D.weeks != null ? D.weeks * 7 : ((D.month - 13 + 12) % 12) * 30 + 15) * 864e5).toISOString() } : null }; if (JSON.stringify(S.path(S.answers(a, now)).units) == JSON.stringify(S.path(S.answers({ ...goal, people: w.people || [] }, now)).units)) same++;
}
console.log(`${label}: ${ok} of ${samples.length} conversations filled without a mistake, ${right} of ${fields} fields right, the same path in ${same}`); if (process.argv.includes("-v")) console.log(miss.join("\n")); }
run(JSON.parse(fs.readFileSync(new URL("samples.json", import.meta.url))), "stand-in");
if (fs.existsSync(new URL("samples-2.json", import.meta.url))) run(JSON.parse(fs.readFileSync(new URL("samples-2.json", import.meta.url))), "stand-in, second set");
const PEOPLE = { "My father-in-law": "partner's father", "my mother in law": "partner's mother", "My husbands mom": "partner's mother", "My brother-in-law": "sibling or cousin my age", "in-laws": "partner's mother, partner's father", "my dad": "my father", "My partner's father and my grandma": "partner's father, grandmother", "My uncle and aunt": "uncle, aunt", "my wife": "partner" };
for (const [t, w] of Object.entries(PEOPLE)) { const g = S.understand(t, S.blank(), "people", now).a.people.map(p => p.who).join(", "); if (g != w) { console.log("WRONG", t, "->", g); process.exitCode = 1; } }
