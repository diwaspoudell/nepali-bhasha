// A pretend learner that taps through the mockup the way a person would. window.step() makes one move and says what it did.
// kinds: slow (gets about half of it wrong), quick (gets everything), some (knows some Nepali, slips now and then)
window.makeBot = (kind, seed = 1) => {
  let r = seed * 7919; const rnd = () => (r = (r * 16807) % 2147483647) / 2147483647, hit = () => rnd() < { slow: .5, quick: 1, some: .85 }[kind];
  const q = s => document.querySelector("#screen " + s), all = s => [...document.querySelectorAll("#screen " + s)], tap = (e, what) => { if (!e) throw Error(kind + ": nothing to tap for " + what); e.click(); return what; }; let plan = null, slip = 0;
  return () => {
    const { S, T, U, C, view, pace } = window.peek(), n = `p${pace} `;
    if (view == "start") return tap(q(kind == "some" ? "[data-go=seat]" : "[data-a=new]"), "start");
    if (view == "home") { if (q("[data-a=skip]")) return "HOME DONE | " + q(".grow").textContent.replace(/\s+/g, " ").slice(0, 200); const b = q(".grow > [data-go]"); return tap(b, "HOME " + q(".lt").textContent + " | " + (q("p.pad")?.textContent || "") + " -> " + b.dataset.go); }
    if (view == "after") return tap(q(".foot button"), "AFTER " + q(".res").textContent + " | " + all(".own1").map(e => e.textContent).join(" · "));
    if (!U || U.m == "wait") return "";
    if (U.m == "term") { // some types their own word, the others pick: a different one for each seed, and "not sure yet" now and then
      const b = all("[data-term]"), host = U.key == "host" && window.HOST && q(`[data-term="${window.HOST}"]`); if (host) { host.click(); return `${n}TERM host ${window.HOST}`; } if (kind == "some" && q("#termin") && U.key != "driver") { const input = q("#termin"); input.value = { mother: "Sanu Maa", father: "राजु बुवा" }[U.key]; q("#termform").requestSubmit(); return `${n}TERM ${U.key} typed ${input.value}`; }
      const e = b[(seed + (kind == "slow" ? 1 : 0)) % b.length]; return tap(e, `${n}TERM ${U.key} ${e.textContent}`); }
    if (U.m == "tap") return tap(q("[data-a=tap]"), "- " + (U.hint || "") + " [" + U.label + "]");
    if (U.m == "pick") { const right = U.nums && T?.phase == "catch" ? U.opts.indexOf(T.fare) : U.nums ? rnd() * U.opts.length | 0 : U.opts.indexOf(SEATQ()), g = U.nums && T?.phase != "catch" ? 1 : hit(), i = g ? right : (right + 1) % U.opts.length; return tap(all("[data-opt]")[i], `${n}${U.q} ${U.opts[i]}${g ? "" : " WRONG"}`); }
    if (U.m == "choose") { const f = U.rows.map(x => x.f); let k = T.k == "dinner" ? "stop" : T.fare <= T.floor + 50 || T.pat < 2 ? "yes" : f.includes("name") && T.pat < 3 ? "name" : T.soft < 1 ? "soft" : f.includes("walk") ? "walk" : f.includes("offer") && T.used.filter(x => x == "offer").length < 2 ? "offer" : f.includes("soft") && T.pat > 2 ? "soft" : "yes"; if (!f.includes(k)) k = f.at(-1); return tap(all("[data-opt]")[f.indexOf(k)], `${n}choose [${U.rows.map(x => x.label + (x.note ? "*" : "")).join(" / ")}] ${k}`); }
    if (U.m == "make") {
      if (U.done || U.busy) return ""; if (!U.build) return tap(q("[data-a=usebuild]"), "build instead"); if (q("[data-a=hide]")) return tap(q("[data-a=hide]"), `${n}NEW ${U.t.ne} “${U.t.en}” ${U.hint || ""}`);
      const at = U.used.length, want = U.t.tiles[at][0], i = U.order.findIndex((x, j) => x[0] == want && !U.used.includes(j)); if (i < 0) throw Error("no tile " + want + " for " + U.t.ne);
      if (!U.used.length && plan != U) { plan = U; slip = hit() ? 0 : 1 + (rnd() < .5); } if (slip > 0 && U.tries < 3) { slip--; const w = U.order.findIndex((x, j) => x[0] != want && !U.used.includes(j)); if (w >= 0) return tap(q(`[data-tile="${w}"]`), `${n}${U.t.cue || U.t.ne}: slips`); }
      return tap(q(`[data-tile="${i}"]`), at + 1 == U.t.tiles.length ? `${n}${U.t.id || "-"} ${U.t.cue || ""}: ${U.t.ne} (${U.tries} misses)` : "");
    } return "";
  };
  function SEATQ() { return window.seatQ?.() || (SEAT.find(x => x.q.ne == window.peek().C?.parts[0].ne) || SEAT[0]).q.en; }
};
