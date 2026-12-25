// node tools/gaps.mjs [--json] [--plan <file>]: where the course runs out for invented learners, and what is missing there.
// Plain Node, no packages. The same report every time: every invented learner has a fixed seed, and nothing here reads a clock.
// docs/GAPS.md is this report as it stands: node tools/gaps.mjs > docs/GAPS.md
//
// How to read it. The learner kinds are the ones in design/scenes/test.mjs, played the same way (the first visit, then always
// the rules' first choice of scene, always the first fitting line). Speed stays fixed for a whole run. "Runs out" means a
// scene would bring nothing new (no line below "with help") and nothing in another place (no ability said alone in one place
// that this scene could take somewhere new). It does not mean the learner can do everything: the levels at that point stand
// in the table, and scenes can still come back for fading lines. People are counted by voice in scenes.js: the same voice is
// the same person. The first visit is not counted as a scene, but it is a place, so an ability met there and in one scene
// can still reach the last step.
//
// --plan takes a file that describes planned lessons (headings and text). For each gap it then says whether the plan mentions
// the gap's words, and under which heading. A mention is not proof that the plan fills the gap; that judgement stays with a
// person. Without --plan, the plan is not checked and the report says so.
import fs from "fs";
import { createRequire } from "module";
const q = createRequire(import.meta.url), G = q("../design/scenes/stage.js"), C = q("../design/scenes/scenes.js");
const course = JSON.parse(fs.readFileSync(new URL("../Core/Sources/NepaliCore/Resources/course.json", import.meta.url), "utf8"));
const args = process.argv.slice(2), asJson = args.includes("--json");
const planAt = args.indexOf("--plan"), planFile = planAt >= 0 ? args[planAt + 1] : null;
if (planAt >= 0 && !planFile) { console.error("--plan needs a file"); process.exit(1); }
const plan = planFile ? fs.readFileSync(planFile, "utf8") : null;

// The kinds from design/scenes/test.mjs. If they change there, change them here.
const kinds = (rnd) => ({
  beginner: { first: (id) => id == "namaste" ? "alone" : "lost", later: (id, h, k) => h == "whisper" ? "helped" : k(id) > 1 ? "alone" : "second" },
  struggling: { first: (id) => id == "namaste" ? "helped" : "lost", later: (id, h) => h == "whisper" ? (rnd() < .5 ? "helped" : "lost") : rnd() < .4 ? "helped" : "slip" },
  silent: { first: () => "silent", later: () => "silent" },
  noisy: { first: () => "unsure", later: () => "unsure" },
  listener: { first: (id) => id == "namaste" ? "alone" : "meant", later: (id, h) => h == "whisper" ? "helped" : "alone" },
  quick: { first: () => "alone", later: (id, h) => h == "whisper" ? "helped" : "alone" },
  overclaims: { first: (id) => id == "namaste" ? "alone" : "lost", later: (id, h) => h == "whisper" ? "helped" : rnd() < .5 ? "slip" : "second" },
  muted: { first: (id) => ["namaste", "fine"].includes(id) ? "built" : "lost", later: () => "built" },
});
const KIND = Object.keys(kinds(() => 0)), SPEED = Object.keys(G.SPEED), CAP = 200, LONG = 30, MANY = 500;
const rng = (seed) => { let s = seed % 2147483647 || 1; return () => (s = s * 16807 % 2147483647) / 2147483647; };
const abilitiesOf = (s) => [...new Set(s.turns.map((t) => G.home[t.say[0]]))];
const linesOf = (s) => [...new Set(s.turns.flatMap((t) => t.say))];
// A scene takes an ability somewhere new when it is said alone in one place, and not yet alone in this scene.
const moveLeft = (r, s) => abilitiesOf(s).some((id) => G.level(r, id) == 3 && !G.CAN[id].lines.flat().some((k) => r.l[k]?.places.includes(s.id)));
const anythingLeft = (r) => C.list.some((s) => G.fresh(r, s) > 0 || moveLeft(r, s));

function play(kind, speed, seed, most, stopAtRunsOut = true) {
  const p = kinds(rng(seed))[kind], r = G.blank(); r.speed = speed;
  const climb = G.climb();
  for (const t of C.first.turns) { const w = p.first(t.say[0]), z = G.step(climb, w); G.note(r, { line: t.say[0], what: w, scene: "first" }); if (z.stop) break; }
  r.n++;
  const times = {}, pairs = new Set(), order = [];
  let runsOut = null, lastNew = 0, lastMove = 0;
  for (let i = 1; i <= most; i++) {
    pairs.add(`${G.ears(r)}/${G.mouth(r)}`);
    if (!anythingLeft(r) && runsOut == null) { runsOut = i - 1; if (stopAtRunsOut) break; }
    const pick = G.next(r, C.list)[0], s = C.list.find((x) => x.id == pick.id);
    if (pick.fresh > 0) lastNew = i;
    if (moveLeft(r, s)) lastMove = i;
    order.push(s.id);
    for (const t of s.turns) {
      const k = t.say[0]; times[k] ||= 0;
      const w = p.later(k, G.help(r, k), (id) => times[id]); times[k]++;
      G.note(r, { line: k, what: w, scene: s.id });
    }
    G.done(r, s.id);
  }
  return { r, runsOut, lastNew, lastMove, pairs: [...pairs], order,
    levels: Object.fromEntries(Object.keys(G.CAN).map((id) => [id, G.level(r, id)])) };
}

// 1. Where it runs out, for each kind at each speed.
const runsOut = [];
for (const [ki, kind] of KIND.entries()) for (const [si, speed] of SPEED.entries()) {
  const x = play(kind, speed, 1000 + ki * 100 + si, CAP);
  runsOut.push({ kind, speed, scenes: x.runsOut, cap: CAP, lastNew: x.lastNew, lastMove: x.lastMove, levels: x.levels, pairs: x.pairs });
}

// 2. Abilities with too few scenes or too few people.
const abilities = Object.entries(G.CAN).map(([id, c]) => {
  const scenes = C.list.filter((s) => abilitiesOf(s).includes(id));
  return { id, can: c.can, needs: c.needs, lines: c.lines,
    scenes: scenes.map((s) => s.id), people: [...new Set(scenes.map((s) => s.who.voice))],
    levels: scenes.map((s) => `${s.listen}/${s.lead}`),
    inFirstVisit: abilitiesOf(C.first).includes(id),
    places: scenes.length + (abilitiesOf(C.first).includes(id) ? 1 : 0) };
});

// 4. Wants, and the scenes that serve them. Which abilities serve a want is a judgement, written here so it can be argued
// with: a scene serves a want when it holds a learner's line of one of those abilities, and the lines are named.
const SERVES = {
  "everyone at home": { abilities: ["askwell", "well"], why: "asking how someone is, and answering; nobody asks after the rest of the house" },
  "showing my life": { abilities: ["day", "past", "name", "like"], why: "talking about your day, what you did, what something is, what you like" },
  "food and cooking": { abilities: ["ate", "offer", "taste", "like"], why: "having eaten, answering when served, praising food, saying what you like" },
  "their week and mine": { abilities: ["day", "past"], why: "talking about your day and what you did; asking about theirs has no line at all" },
  "health and feelings": { abilities: ["care", "askwell", "well"], why: "helping someone who isn't well, asking how someone is, saying how you are" },
  "children": { abilities: ["kid"], why: "chatting with a child" },
  "visits and plans": { abilities: [], why: "no ability is about a visit or a plan; their side asks when you're coming, and the learner has no answer line" },
};
const wants = course.wants.map((w) => {
  const serves = SERVES[w.id] || { abilities: [], why: "not mapped here" };
  const scenes = C.list.map((s) => ({ id: s.id, lines: linesOf(s).filter((k) => serves.abilities.includes(G.home[k])) }))
    .filter((s) => s.lines.length);
  return { id: w.id, text: w.text, abilities: serves.abilities, why: serves.why, scenes };
});

// 5. Five hundred invented learners: every kind and speed in turn, fixed seeds, thirty scenes each. A want is dealt to each
// in turn as well, only so an unserved want can be counted in the same learners; that is an even split, not a forecast.
const learners = [];
for (let i = 0; i < MANY; i++) {
  const kind = KIND[i % KIND.length], speed = SPEED[i % SPEED.length], want = course.wants[i % course.wants.length].id;
  learners.push({ kind, speed, want, ...play(kind, speed, 5000 + i * 7919, LONG, false) });
}
const heldBack = {};
for (const x of learners) for (const [id, c] of Object.entries(G.CAN)) {
  const level = G.level(x.r, id);
  if (level == 0 || level == 4) continue; // never started says nothing about a line; done is done
  // In each group of lines the best one stands for the group; the weakest group holds the ability back.
  const groups = c.lines.map((g) => g.map((k) => [k, G.at(x.r.l[k])]).sort((a, b) => b[1] - a[1])[0]);
  const weakest = Math.min(...groups.map(([, at]) => at));
  for (const [line, at] of groups) if (at == weakest) {
    heldBack[line] ||= { line, ability: id, learners: 0, atLevel: {}, scenes: C.list.filter((s) => linesOf(s).includes(line)).map((s) => s.id) };
    heldBack[line].learners++; heldBack[line].atLevel[level] = (heldBack[line].atLevel[level] || 0) + 1;
  }
}
const lines = Object.values(heldBack).sort((a, b) => b.learners - a.learners || a.line.localeCompare(b.line));

// 3. Listen/lead pairs that learners reach, and whether a scene has exactly that pair.
const pairs = [];
for (let listen = 1; listen <= 3; listen++) for (let lead = 1; lead <= 3; lead++) {
  const pair = `${listen}/${lead}`;
  pairs.push({ listen, lead,
    scenes: C.list.filter((s) => s.listen == listen && s.lead == lead).map((s) => s.id),
    reachedByKinds: runsOut.filter((x) => x.pairs.includes(pair)).map((x) => `${x.kind} at ${x.speed}`),
    reachedBy500: learners.filter((x) => x.pairs.includes(pair)).length });
}

// The gaps, most learners stopped first. Each count says what it counts; the mix of kinds is even, so the order is a guide
// to where a new scene helps most, not a count of real people.
const WORDS = { // words a plan would use if it filled this gap
  hello: ["hello", "greet"], well: ["how you are", "well"], askwell: ["ask how", "everyone at home"],
  ate: ["eaten", "food", "cooking"], day: ["usual day", "routine", "your day", "recap"], past: ["story", "what you did", "ever"],
  offer: ["serving", "offer", "helping", "kitchen"], taste: ["food", "cooking", "praise"], like: ["like", "think", "better"],
  learning: ["learning"], name: ["what something is", "look at this"], care: ["wrong", "health", "isn't well", "medicine"],
  kid: ["child", "children"], "visits and plans": ["visit", "plan", "coming", "if"], "their week and mine": ["story", "usual day", "week", "recap"],
};
const gaps = [];
const early = learners.filter((x) => x.runsOut != null && x.runsOut <= 10).length;
gaps.push({ gap: "The course runs out of new lines almost at once", learners: early,
  counted: `of the ${MANY} who have nothing new and nowhere new left after ten scenes or fewer (the rest who run out take longer, and silent and noisy learners never do, because nothing is ever learned)`,
  fulfil: "A new scene has to bring lines or an ability the course does not have yet, with a person the learner already knows, at the listen and lead levels learners actually reach.",
  words: ["lesson", "scene"] });
// Abilities in one scene with one person are one structural gap, not seven: the same learners are stopped by each of them,
// and one new scene with a different person can carry several at once. They are named, with their counts, in the gap itself.
const thin = abilities.filter((a) => a.scenes.length == 1 && a.people.length == 1 && !a.inFirstVisit);
if (thin.length) gaps.push({ gap: `${thin.length} abilities stand in one scene with one person each, so none of them can reach the last step: ` +
    thin.map((a) => `“${a.can}” (${a.scenes[0]})`).join(", "),
  learners: learners.filter((x) => thin.some((a) => x.levels[a.id] == 3)).length,
  counted: `of the ${MANY} who end ${LONG} scenes saying at least one of them alone in its one place, with no second place to make it theirs`,
  fulfil: "A new scene has to let the learner do at least one of these with a different person in a different place, so it can be said alone somewhere new.",
  words: [...new Set(thin.flatMap((a) => WORDS[a.id] || []))] });
const nowhere = abilities.filter((a) => a.scenes.length == 0);
if (nowhere.length) gaps.push({ gap: nowhere.map((a) => `“${a.can}”`).join(" and ") + " are met in the first visit and in no scene",
  learners: learners.filter((x) => nowhere.some((a) => x.levels[a.id] > 0 && x.levels[a.id] < 4)).length,
  counted: `of the ${MANY} who start at least one of them in the first visit and can take it no further in ${LONG} scenes`,
  fulfil: "A new scene has to let the learner " + nowhere.map((a) => a.can).join(" and ") + " with someone they know, more than once and in more than one place.",
  words: [...new Set(nowhere.flatMap((a) => WORDS[a.id] || []))] });
for (const w of wants) {
  if (w.scenes.length) continue;
  gaps.push({ gap: `Wanting to talk about ${w.text} has no scene`, learners: learners.filter((x) => x.want == w.id).length,
    counted: `of the ${MANY} dealt that want in an even split; none of them is served a scene for it`,
    fulfil: `A new scene has to be about ${w.text}, with lines the learner can say about it, not only lines they hear.`,
    words: WORDS[w.id] || [w.text] });
}
for (const p of pairs) {
  if (!p.reachedBy500 || p.scenes.length) continue;
  gaps.push({ gap: `No scene fits listen ${p.listen}, lead ${p.lead}`, learners: p.reachedBy500,
    counted: `of the ${MANY} who reach listen ${p.listen}, lead ${p.lead} in ${LONG} scenes and are offered a scene made for other levels`,
    fulfil: `A new scene has to ask for listen ${p.listen} and lead ${p.lead}: that much to follow, and ${p.lead == 1 ? "answering rather than leading" : p.lead == 2 ? "taking some of the lead" : "leading"}.`,
    words: [] });
}
// The line that holds people up where a second place already exists: the others are the one-scene gap above, counted again.
const lineGap = lines.find((l) => abilities.find((a) => a.id == l.ability).places >= 2);
if (lineGap) gaps.push({ gap: `The line “${C.L[lineGap.line][2]}” (${lineGap.line}) holds “${G.CAN[lineGap.ability].can}” back, although it stands in ${lineGap.scenes.length} scene${lineGap.scenes.length == 1 ? "" : "s"}`,
  learners: lineGap.learners, counted: `of the ${MANY} whose weakest line in that ability it is after ${LONG} scenes (${lineGap.atLevel[2] || 0} still with help, ${lineGap.atLevel[3] || 0} alone in one place)`,
  fulfil: `A new scene has to need “${C.L[lineGap.line][2]}” again, with a different person, so it is met somewhere it was not learned.`,
  words: WORDS[lineGap.ability] || [] });

const headings = plan ? plan.split("\n").filter((l) => /^#{2,3} /.test(l)).map((l) => l.replace(/^#+ /, "").trim()) : [];
for (const g of gaps) {
  g.plan = plan == null ? { checked: false }
    : { checked: true, mentions: headings.filter((h) => g.words.some((w) => h.toLowerCase().includes(w.toLowerCase()))) };
}
gaps.sort((a, b) => b.learners - a.learners || a.gap.localeCompare(b.gap));
const top = gaps.slice(0, 10);

const report = { course: course.version, scenes: C.list.map((s) => s.id), abilities: Object.keys(G.CAN).length,
  planChecked: plan != null, runsOut, abilityScenes: abilities, pairs, wants, heldBack: lines, gaps: top };

if (asJson) { console.log(JSON.stringify(report, null, 2)); process.exit(0); }

const out = [];
out.push("# Where the course runs out", "");
out.push(`Course ${course.version}: ${C.list.length} scenes (${C.list.map((s) => s.id).join(", ")}), ${Object.keys(G.CAN).length} abilities. ` +
  "Invented learners only, fixed seeds, so this report is the same every time it is made: `node tools/gaps.mjs`.", "");
out.push("The learner kinds are the ones in `design/scenes/test.mjs`, played the same way: the first visit, then always the rules' first " +
  "choice of scene and the first fitting line, at one fixed speed. “Runs out” means nothing new and nothing in another place is left; " +
  "it does not mean the learner can do everything, and the levels at that point stand in the table. People are counted by voice: the " +
  "same voice is the same person. The first visit is not a scene, but it is a place.", "");
out.push("## 1. Where it runs out", "");
out.push("| Learner | Speed | Scenes before nothing new or in another place is left | Last scene with something new | Last scene that took an ability somewhere new | Levels then |",
  "| --- | --- | --- | --- | --- | --- | --- |");
for (const x of runsOut) out.push(`| ${x.kind} | ${x.speed} | ${x.scenes ?? `not in ${x.cap}`} | ${x.lastNew || "—"} | ${x.lastMove || "—"} | ` +
  `${Object.entries(x.levels).map(([id, l]) => `${id} ${l}`).join(", ")} |`);
out.push("", "Levels: 0 new, 1 follows it, 2 with help, 3 alone, 4 alone somewhere new.", "");
out.push("## 2. Abilities with too few scenes", "");
out.push("| Ability | Scenes | People | Listen/lead | In the first visit |", "| --- | --- | --- | --- | --- |");
for (const a of abilities) out.push(`| ${a.id} — ${a.can} | ${a.scenes.length}${a.scenes.length ? ` (${a.scenes.join(", ")})` : ""} | ${a.people.length} | ${a.levels.join(", ") || "—"} | ${a.inFirstVisit ? "yes" : "no"} |`);
out.push("", "One scene or one person is not enough: the last step needs a second place, so an ability in one scene and not in the first visit can never reach it.", "");
out.push("## 3. Levels without a scene", "");
out.push("| Listen | Lead | Scenes at exactly that pair | Reached by | Of 500 invented learners |", "| --- | --- | --- | --- | --- |");
for (const p of pairs) out.push(`| ${p.listen} | ${p.lead} | ${p.scenes.join(", ") || "none"} | ${p.reachedByKinds.join(", ") || "—"} | ${p.reachedBy500} |`);
out.push("", "A pair with a scene that nobody reaches is not a gap yet, and a pair nobody reaches needs no scene: only a reached pair with no scene stands in the gaps below.", "");
out.push("## 4. Wants without a scene", "");
for (const w of wants) out.push(`- **${w.text}** (${w.id}): ${w.scenes.length
  ? w.scenes.map((s) => `${s.id} (${s.lines.join(", ")})`).join("; ") : "no scene"}. ${w.why}.`);
out.push("", "Which abilities serve a want is a judgement, written in `tools/gaps.mjs` so it can be argued with. A scene serves a want when it holds a learner's line of one of those abilities; the lines stand in brackets.", "");
out.push("## 5. Lines that hold people up", "");
out.push(`${MANY} invented learners, every kind and speed in turn, fixed seeds, ${LONG} scenes each. After that, for every ability a learner has ` +
  "started and not finished, the weakest line in it: the best line of the weakest group. Learners who never start an ability say nothing about its lines and are not counted for it.", "");
out.push("| Line | Ability | Learners held back | Of those, follows it (level 1) | With help (level 2) | Alone in one place (level 3) | Scenes it stands in |", "| --- | --- | --- | --- | --- | --- | --- |");
for (const l of lines) out.push(`| ${l.line} — ${C.L[l.line][2]} | ${l.ability} | ${l.learners} | ${l.atLevel[1] || 0} | ${l.atLevel[2] || 0} | ${l.atLevel[3] || 0} | ${l.scenes.join(", ") || "none"} |`);
out.push("", "Read the split, not only the total: a line that stands in one scene holds back everyone who starts it, because the last step " +
  "needs a second place, so the differences between those lines are only who started them. The kinds decide the rest: nobody who is silent or " +
  "in a noisy room is counted, and the learners still at “with help” after thirty scenes are the struggling, overclaiming and muted kinds. " +
  "A line that is never the first fitting line in its turn never stands here at all, however hard it is.", "");
out.push("## The gaps, most learners stopped first", "");
out.push("The mix of kinds is even and wants are dealt evenly, so the order says where a new scene helps most among invented learners, not how many real people it stops.", "");
top.forEach((g, i) => {
  out.push(`${i + 1}. **${g.gap}.** ${g.learners} ${g.counted}. ${g.fulfil} ` +
    (g.plan.checked
      ? g.plan.mentions.length ? `In the plan file it is mentioned under: ${g.plan.mentions.join("; ")}.` : "In the plan file nothing mentions it."
      : "The plan for later lessons was not checked here: give it with `--plan <file>`."), "");
});
console.log(out.join("\n"));
