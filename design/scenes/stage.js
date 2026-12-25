// How a learner's stage is worked out, and how it picks the next scene. The reasons are in README.md. No screen, no clock and no days
// in here, so node test.mjs can play hundreds of learners through it.
const STAGE = (() => {
  // What the course wants people to be able to do, the lines it takes (one of each group), and what has to be there first
  const CAN = {
    hello: { can: "say hello", lines: [["namaste"]], needs: [] },
    well: { can: "say how you are", lines: [["fine"]], needs: ["hello"] },
    askwell: { can: "ask how someone is", lines: [["how"]], needs: ["hello"] },
    ate: { can: "say you've eaten", lines: [["ate"]], needs: ["well"] },
    day: { can: "talk about your day", lines: [["busy"]], needs: ["ate"] },
    past: { can: "say what you did", lines: [["out"]], needs: ["day"] },
    offer: { can: "answer when someone serves you", lines: [["okay"], ["full"]], needs: ["ate"] },
    taste: { can: "praise the food", lines: [["tasty"]], needs: ["ate"] },
    like: { can: "say what you like", lines: [["like", "nothot"]], needs: ["ate"] },
    learning: { can: "say you're learning Nepali", lines: [["learning"]], needs: ["well"] },
    name: { can: "say what something is", lines: [["tea"]], needs: ["well"] },
    care: { can: "help someone who isn't well", lines: [["what"], ["med"], ["take"]], needs: ["well"] },
    kid: { can: "chat with a child", lines: [["hikid"], ["doing"], ["playing"]], needs: ["well"] },
  };
  const home = {}; for (const [id, c] of Object.entries(CAN)) for (const x of c.lines.flat()) home[x] = id; // which ability a line belongs to
  const SPEED = { relaxed: 2, steady: 3, fast: 5 }; // new lines in one scene. A judgement, no study gives a number
  const blank = () => ({ l: {}, n: 0, seen: [], speed: "steady" });
  const of = (r, line) => r.l[line] ||= { heard: 0, lost: 0, said: 0, places: [], slips: 0, last: -9, gap: 1, quiet: 0 }; // said: 0 never, 1 with help, 2 alone

  // One thing that happened inside a scene. Never a quiz, never the learner's own opinion of themselves
  function note(r, { line, what, scene }) { const x = of(r, line); if (what == "alone" && x.whispered == r.n) what = "second"; if (what == "helped") x.whispered = r.n; const good = () => { x.last = r.n; };
    if (what == "alone") { x.heard++; x.said = 2; if (!x.places.includes(scene)) x.places.push(scene); x.gap = Math.min(16, x.last < 0 ? 1 : x.gap * 2); x.slips = 0; x.quiet = 0; good(); } // right line, first go, nothing whispered
    else if (what == "second") { x.heard++; x.said = Math.max(1, x.said); x.gap = 1; x.quiet = 0; good(); }       // right without a whisper, but not at once
    else if (what == "helped") { x.said = Math.max(1, x.said); x.gap = 1; x.quiet = 0; good(); }                    // said it after someone whispered it
    else if (what == "built") { x.heard++; if (!x.said) x.quiet = 1; x.said = Math.max(1, x.said); x.gap = 1; good(); }  // put together silently: knows it, but nobody has heard it yet
    else if (what == "meant") x.heard++;                                                              // knew what they wanted to answer
    else if (what == "lost") x.lost++;                                                                // couldn't follow, or answered something else
    else if (what == "slip") { x.gap = 1; if (++x.slips > 1 && x.said == 2) { x.said = 1; x.slips = 0; } }  // another line than the one that fits. Once is nothing, twice brings the help back
    
    /* "silent" and "unsure" change nothing: a quiet moment or a noisy room says nothing about anyone */ return r; }

  const at = x => !x ? 0 : x.said == 2 ? (x.places.length > 1 ? 4 : 3) : x.said ? 2 : x.heard > x.lost ? 1 : 0; // new, follows it, with help, alone, alone somewhere new
  // An ability is only as far along as the line of it that's furthest behind
  const level = (r, id) => Math.min(...CAN[id].lines.map(g => Math.max(...g.map(k => at(r.l[k]))))), follows = (r, id) => level(r, id) > 0, quiet = (r, id) => { const l = CAN[id].lines.flat().map(k => r.l[k]).filter(x => x?.said); return l.length > 0 && l.every(x => x.quiet); };
  const old = (r, line) => at(r.l[line]) > 1 && r.n - r.l[line].last > r.l[line].gap, fading = (r, id) => CAN[id].lines.flat().some(k => old(r, k));
  const help = (r, line) => { const l = at(r.l[line]); return l < 2 ? "whisper" : l == 2 || old(r, line) ? "cue" : "none"; }; // what's there from the start of a turn: a line nobody has given you yet is always whispered

  // Everything that's new for this learner in a scene, counted in lines
  const fresh = (r, s) => new Set(s.turns.filter(t => Math.max(...t.say.map(k => at(r.l[k]))) < 2).map(t => t.say[0])).size;
  // How much someone follows and how much they say decide two different things: how much there is to follow in the scene, and whether
  // they answer or have to lead. Both on a scale of one to three
  const ears = r => { const n = Object.keys(CAN).filter(id => follows(r, id)).length; return n < 2 ? 1 : n < 5 ? 2 : 3; }, mouth = r => { const n = Object.keys(CAN).filter(id => level(r, id) > 2).length; return n < 2 ? 1 : n < 4 ? 2 : 3; };
  function next(r, scenes) { const max = SPEED[r.speed], last = r.seen.at(-1);
    const all = scenes.map(s => { const ids = [...new Set(s.turns.map(t => home[t.say[0]]))], open = ids.filter(id => level(r, id) < 2), mute = ids.filter(id => level(r, id) == 1), move = ids.filter(id => level(r, id) == 3 && !CAN[id].lines.flat().some(k => r.l[k]?.places.includes(s.id))), old = ids.filter(id => fading(r, id)), n = fresh(r, s);
      const ok = open.every(id => CAN[id].needs.every(k => level(r, k) > 0 || ids.includes(k))), times = r.seen.filter(x => x == s.id).length;
      return { s, n, open, mute, move, old, ok, fits: ok && n <= max, score: (n && n <= max ? 2 + n : n ? 0 : -1) + mute.length + move.length + old.length - Math.abs(s.listen - ears(r)) - 1.6 * Math.abs(s.lead - mouth(r)) - 3 * times - (s.like == (last || "first") ? 4 : 0) - s.order * .01 }; });
    let list = all.filter(x => x.fits); if (!list.some(x => x.n)) list.push(...all.filter(x => x.ok && x.n && !x.fits && x.s.id != last).sort((a, b) => a.n - b.n).slice(0, 1).map(x => ({ ...x, over: 1, score: x.score + 6 }))); // all that fits is known: the smallest step above it, so a slower speed never shuts anything away
    if (!list.some(x => x.s.id != last)) { const o = all.filter(x => x.ok && x.s.id != last); list = o.length ? o.sort((a, b) => a.n - b.n).slice(0, 1) : all.filter(x => x.ok); } // nobody ever runs into a wall
    return list.sort((a, b) => (a.s.id == last) - (b.s.id == last) || b.score - a.score).map(x => ({ id: x.s.id, fresh: x.n, over: x.over, why: x.mute.length ? ["mute", x.mute] : x.open.length ? ["new", x.open] : x.move.length ? ["move", x.move] : x.old.length ? ["old", x.old] : ["again", [...new Set(x.s.turns.map(t => home[t.say[0]]))]] })); }
  const done = (r, id) => { r.seen.push(id); r.n++; return r; };

  // The first visit gets harder until it's clear where someone stands. Following and speaking are watched apart
  const climb = () => ({ lost: 0, mute: 0, still: 0 });
  const step = (c, what) => { c.still = what == "silent" ? c.still + 1 : 0; if (what == "lost") c.lost++; else if (["alone", "second", "built", "meant", "helped"].includes(what)) c.lost = 0; if (what == "alone" || what == "second" || what == "built") c.mute = 0; else if (what != "silent" && what != "unsure") c.mute++; return { stop: c.lost > 1, listenOnly: c.mute > 1, ask: c.still > 1 }; }; // ask: would they rather answer without talking?
  const kind = r => { const ids = ["hello", "well", "ate", "day", "past"], f = ids.filter(i => follows(r, i)).length, s = ids.filter(i => level(r, i) > 2).length; return Object.values(r.l).every(x => !x.heard && !x.said && !x.lost) ? "unheard" : ids.some(i => quiet(r, i)) ? "quiet" : f < 2 ? "start" : s >= 4 ? "quick" : f - s > 1 ? "listener" : "some"; }; // only picks the sentence on the screen, never the scene
  return { CAN, SPEED, home, blank, note, at, level, follows, quiet, fading, help, fresh, next, ears, mouth, done, climb, step, kind };
})();
if (typeof module != "undefined" && module) module.exports = STAGE;
