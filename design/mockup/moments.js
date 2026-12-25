// Which short moment comes next. A call is cut into moments of 10 to 60 seconds, one thing in each, and these rules put them in
// order. No screens in here, so node design/moments/test.mjs can play whole weeks of it. Why it works this way: design/moments/README.md
const MOMENTS = (() => {
  const CAP = 4, PASS = 2, STUCK = 3, SPACE = [2, 5], GAP = [1, 1, 2, 4, 9, 21, 45], BREAK = 10 * 6e4, NEVER = 1e9, SEC = { hello: 15, ask: 10, word: 8, hear: 40, piece: 12, form: 8, teach: 25, recall: 15, swap: 12, call: 60, again: 75, cold: 70, rest: 5, listen: 30, end: 5 }; // roughly how long each takes
  // // a new line returns after 2 more moments, then after 5, then on another day
  // CAP: a line is asked for at most four times in one day, with more help each time it slips, and then it waits for tomorrow.
  // PASS: what is swiped past twice in one day waits for tomorrow too. STUCK: three such lines, and nothing new is started that day
  // the six steps of a call, in the course's order. The questions about the learner stand where their answer first matters
  const script = (deal, pieces, swaps) => [{ k: "hello" }, { k: "ask", f: "people" }, { k: "word" }, { k: "hear" }, ...pieces.map((_, i) => ({ k: "piece", i })), { k: "form" }, { k: "ask", f: "knows" }, ...deal[0].map(id => ({ k: "teach", id })), { k: "rest", i: 0 },
    { k: "ask", f: "how" }, ...deal[1].map(id => ({ k: "teach", id })), ...swaps.map((_, i) => ({ k: "swap", i })), { k: "call" }, { k: "rest", i: 1 }, { k: "ask", f: "wants" }, ...deal[2].map(id => ({ k: "teach", id })), { k: "again" }, { k: "ask", f: "date" }];
  const blank = () => ({ n: 0, at: 0, lines: {}, back: [], idle: 0, hold: 0, holdDay: 0, last: 0, day: 0, cold: 0, tries: 0, passed: 0, open: null, lastId: "" });
  const GATE = ["rest", "call", "again"], key = m => m.k + (m.id ?? m.i ?? m.f ?? "");
  const least = (M, f) => Object.entries(M.lines).filter(([id, l]) => f(l, id)).sort((a, b) => a[1].after - b[1].after || a[1].seen - b[1].seen).map(x => x[0]);
  /** Someone opens the app. After a break the lines most likely to be fading come first: three at once, any others between new things. */
  function begin(M, day, now) {
    if (day != M.day) for (const l of Object.values(M.lines)) l.t = l.p = l.miss = 0; // yesterday's misses are forgiven
    const away = M.last && (day != M.day || now - M.last > BREAK); if (away && !(M.open?.got && (M.open.k != "cold" || day == M.day))) { M.open = null; /* a call that was left in the middle goes on at the same turn */ M.idle = 0; M.lastId = ""; if (!cold(M, day)) bring(M, day); }
    if (away) M.came = M.n; M.day = day; M.last = now; return away;
  }
  function bring(M, day) { const due = Object.entries(M.lines).filter(([, l]) => !tired(l) && (l.day <= day || l.after < NEVER)).sort((a, b) => a[1].s - b[1].s || a[1].seen - b[1].seen); due.forEach(([, l], i) => l.after = Math.min(l.after, M.n + (i < 3 ? 0 : 2 * i))); }
  const tired = l => l.t >= CAP || l.p >= PASS, stuck = M => Object.values(M.lines).filter(l => l.t >= CAP && !l.last).length >= STUCK;
  const cold = (M, day) => M.cold && !M.passed && day >= M.cold;
  function next(M, S, day, answered = () => false) {
    if (M.open) return M.open; const put = m => (M.open = m);
    if (cold(M, day)) return put({ k: "cold" }); // before anything that could give its lines away
    const recall = (id, x = {}) => put({ k: "recall", id, turn: M.lines[id].turn || 0, help: Math.min(2, M.lines[id].miss || 0), ...x });
    while (M.more?.length) { const id = M.more.shift(); if (M.lines[id]) return recall(id, { extra: 1 }); }
    if (M.idle >= 3) return put({ k: "listen" }); // three swiped past: something to hear, which asks nothing
    while (S[M.at]?.k == "ask" && answered(S[M.at].f)) M.at++;
    const due = least(M, (l, id) => l.after <= M.n && id != M.lastId); if (due.length) return recall(due[0]);
    const back = M.back.filter(x => x.day <= day), b = back.find(x => x.after <= M.n); if (b) return put(b.m);
    const m = S[M.at], open = least(M, (l, id) => l.after < NEVER && !l.good && id != M.lastId), teach = M.back.some(x => x.m.k == "teach");
    // nothing new on a day when three lines won't stick. A call waits until its lines were taught, and tried if they still can be today
    const may = m && !(["call", "again"].includes(m.k) ? M.hold > M.n || M.holdDay > day : false) && !(GATE.includes(m.k) && (open.length || teach)) && !(["teach", "call", "again"].includes(m.k) && stuck(M));
    if (may) return put(m); if (open.length) return recall(open[0]); const other = back.find(x => key(x.m) != M.lastKey); if (other) return put(other.m);
    const wait = least(M, (l, id) => l.after < NEVER && id != M.lastId); if (wait.length) return recall(wait[0]); // when only the line just said is left, it waits for tomorrow
    return put({ k: "end" }); // every day ends
  }
  /** A moment is over. how: 2 without help, 1 with help, 0 missed, "seen" for one that asks for no Nepali, "skip" for one swiped past. */
  function done(M, S, m, how, day, now, slips = []) {
    M.n++; M.last = now; M.day = day; M.open = null; M.lastKey = key(m); const mine = M.back.findIndex(x => key(x.m) == key(m)), old = mine >= 0 ? M.back.splice(mine, 1)[0] : null, step = () => { if (!old && S[M.at] && key(S[M.at]) == key(m)) M.at++; }, l = M.lines[m.id];
    if (m.k == "end") { M.more = least(M, () => true).sort((a, b) => M.lines[a].seen - M.lines[b].seen).slice(0, 5); return; }
    if (how == "skip") { // never counts for a line, and never costs anything
      M.idle = m.k == "listen" ? 0 : M.idle + 1; const p = (old && old.day == day ? old.p : 0) + 1, again = n => { step(); M.back.push({ m, after: M.n + n, p, day: p >= PASS ? day + 1 : day }); };
      if (m.k == "listen") M.lastId = ""; else if (m.k == "recall") { M.lastId = m.id; l.seen = M.n; if (m.extra) return; l.p = (l.p || 0) + 1; l.after = tired(l) ? NEVER : M.n + 3; l.day = Math.min(l.day, day + 1); } else if (m.k == "teach") again(3); else if (["call", "again"].includes(m.k)) { M.passed0 = M.passDay == day ? M.passed0 + 1 : 1; M.passDay = day; M.hold = M.n + 3; if (M.passed0 >= PASS) M.holdDay = day + 1; } else if (m.k == "cold") { M.cold = day + 1; bring(M, day); } else if (["hear", "piece", "swap"].includes(m.k) && !old) again(4); else step(); return; }
    M.idle = 0; if (m.k == "listen") { M.lastId = ""; return; } step(); if (m.k == "piece" && !how && !old) M.back.push({ m: { ...m, again: 1 }, after: M.n + 3, p: 0, day }); // a piece that was misheard comes round once more
    const fresh = id => M.lines[id] ||= { s: 0, good: 0, tries: 0, turn: 0, met: day, day: day + 1, after: NEVER, seen: 0, t: 0, p: 0, miss: 0 };
    if (m.k == "teach") { Object.assign(fresh(m.id), { after: M.n + SPACE[0], seen: M.n }); M.lastId = m.id; }
    if (m.k == "recall") { l.tries++; if (!m.extra) l.t = (l.t || 0) + 1; l.last = how; l.miss = how == 2 && !m.help ? 0 : how ? Math.max(0, (l.miss || 0) - (how == 1 && m.help ? 1 : 0)) : (l.miss || 0) + 1; l.seen = M.n; l.turn = (l.turn || 0) + 1; M.lastId = m.id; if (m.extra) return; /* going on after the day's end is welcome, but it can't do another day's work */
      if (how == 2) { l.good++; if (l.on != day) { l.on = day; l.s = Math.min(7, l.s + 1); } l.after = l.met == day && l.good < 2 ? M.n + SPACE[1] : NEVER; l.day = day + GAP[Math.min(GAP.length - 1, l.s - 1)]; } else { l.after = M.n + (how ? 4 : 2); l.day = day + 1; if (!how) l.s = Math.max(0, l.s - 1); } if (tired(l)) l.after = NEVER; }
    if (["call", "again", "cold"].includes(m.k)) for (const [id, g] of slips) if (id) { const x = fresh(id); if (g == 2) { x.good++; x.seen = M.n; if (x.on != day) { x.on = day; x.s = Math.min(7, x.s + 1); x.day = day + GAP[Math.min(GAP.length - 1, x.s - 1)]; } x.after = NEVER; } else { x.after = tired(x) ? NEVER : M.n + 1; x.day = day + 1; } }
    if (m.k == "again") M.cold = day + 1; if (m.k == "cold") { M.tries++; if (slips.every(x => x[1] > 0) || M.tries > 2) M.passed = day; else M.cold = day + 1; }
  }
  return { SEC, script, blank, begin, next, done, cold, BREAK, NEVER, GAP };
})();
if (typeof module != "undefined") module.exports = MOMENTS;
