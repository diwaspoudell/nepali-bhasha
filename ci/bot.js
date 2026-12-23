// A pretend learner that taps through the mockup the way a person would. window.bot(kind) makes one move and says what it did.
// kinds: slow (misses about half), quick (gets everything), some (knows some Nepali, misses now and then)
window.makeBot = (kind, seed = 1) => {
  let r = seed * 7919; const rnd = () => (r = (r * 16807) % 2147483647) / 2147483647, hit = () => rnd() < { slow: .5, quick: 1, some: .85 }[kind];
  const q = s => document.querySelector("#screen " + s), all = s => [...document.querySelectorAll("#screen " + s)], tap = (e, what) => { if (!e) throw Error(kind + ": nothing to tap for " + what); e.click(); return what; };
  return () => {
    const { S, L, T, K } = window.peek(), at = location.hash.slice(1);
    if (at == "start") return tap(q(kind == "some" ? "[data-go=seat]" : "[data-a=new]"), "start");
    if (at == "seat") { if (q("[data-a=seatnext]")) return tap(q("[data-a=seatnext]"), "seat next"); const good = K.i < 3; return tap(all("[data-seat]")[K.opts.findIndex(o => !!o.ok == good)], "seat " + K.i + (good ? " right" : " wrong")); }
    if (at == "result") return tap(q("[data-go=brief]"), "result: " + q("h1").textContent);
    if (at == "home") { const b = q("[data-brief].cov, button[data-brief]"); if (q("[data-a=skip]")) return "HOME DONE | " + q(".grow").innerText?.replace(/\s+/g, " ").slice(0, 260); return tap(b, "HOME " + (q(".lt")?.textContent) + " | " + (q("p.pad")?.textContent || "") + " -> " + b.dataset.brief); }
    if (at == "brief") {
      if (!L.cur) return tap(q(".foot [data-go]"), "READY with: " + all(".rep [lang=ne]").map(e => e.textContent).join(" | "));
      const c = L.cur, n = `${L.n} p${window.peek().pace} ${c.k} ${c.id}${c.again ? " (again)" : ""}${L.note ? " ~" + L.note : ""}`;
      if (c.k == "meet") return tap(q("[data-a=met]"), n);
      if (c.k == "build") return tap(q("[data-a=part]") || q("[data-a=built]"), n + (q("[data-a=part]") ? " piece" : " done"));
      if (c.k == "ear") { if (c.show) return tap(q("[data-a=eared]"), ""); const g = hit(), o = c.o.find(x => (x == c.id) == g); return tap(q(`[data-ear=${o}]`), n + (g ? " right" : " WRONG")); }
      if (c.k == "fares") { if (c.miss) return tap(q("[data-a=farenext]"), ""); const g = hit(), o = c.o.find(x => (x == c.f) == g); return tap(q(`[data-fare="${o}"]`), n + (g ? " right" : " WRONG")); }
      if (!c.open) return tap(q("[data-a=show]"), ""); const g = hit(); return tap(q(`[data-g="${g ? (c.re ? 1 : 2) : 0}"]`), n + (g ? " had it" : " NOT YET"));
    }
    if (at == "taxi" || at == "dinner") {
      if (T.end) return tap(q("[data-go=after]"), `END ${at} ${T.lost ? "lost" : T.k == "taxi" ? T.fare + " from " + T.first + " floor " + T.floor : (T.fam ? "timi" : "tapai") + " warm " + T.warm + " rice " + T.rice} pat ${T.pat}`);
      if (T.busy) return "";
      if (at == "dinner") { const g = hit(), i = T.opts.findIndex(x => g ? x == 0 : x == 2); return tap(q(`[data-act="${T.opts[i]}"]`), "dinner " + T.i + ": " + q(`[data-act="${T.opts[i]}"]`).textContent); }
      if (T.phase == "catch") { const g = hit(), o = T.opts.find(x => (x == T.fare) == g); return tap(q(`[data-catch="${o}"]`), `hears ${T.fare}${g ? "" : " as " + o}`); }
      const b = all("[data-act]"), lab = b.map(e => e.textContent), find = re => b.find(e => re.test(e.textContent)); let e;
      if (T.phase == "where") e = kind == "slow" && rnd() < .3 ? b.at(-1) : b[0];
      else if (T.fare <= T.floor + 50 || T.pat < 2) e = (q(".deal") || b.at(-1)); else if (T.soft < 1) e = all(".rep[data-act]")[0]; else e = find(/turn away|look for another|find another/i) || all(".bid button")[kind == "slow" ? 0 : 1] || (T.soft < 2 ? all(".rep[data-act]")[0] : q(".deal"));
      return tap(e || b.at(-1), `taxi [${lab.join(" / ")}] -> ${(e || b.at(-1)).textContent}`);
    }
    if (at == "after") { if (q("[data-a=repair]")) return tap(q("[data-a=repair]"), "AFTER " + q(".num").textContent + " " + q(".sc p").textContent); return tap(q(".foot [data-go=home]"), "KEEP " + all(".in p").map(e => e.textContent).join(" · ") + " NEW " + all(".new button").map(e => e.textContent).join(" | ")); }
    throw Error("lost at " + at);
  };
};
