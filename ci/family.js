// A pretend learner for the family course. step() does one thing and says what it did.
window.makeFamilyBot = (kind = "quick", says = {}) => { let n = 0; const $ = s => document.querySelector(s), tap = e => { e.dispatchEvent(new PointerEvent("pointerup", { bubbles: true })); e.click(); };
  return () => { n++; const { U, view } = peek(), right = kind == "quick" ? true : kind == "some" ? n % 5 : n % 2;
    if (view == "welcome") { tap($('[data-f="begin"]')); return "WELCOME"; }
    if (view == "talk") { const q = $(".now h1").textContent, t = says[q] ?? "I'm not sure"; $("#sayin").value = t; $("#sayform").requestSubmit(); return `ASKED ${q} SAID ${t}`; }
    if (view == "got") { const t = $(".under2").innerText; tap($('[data-f="make"]')); return "UNDERSTOOD " + t; }
    if (view == "path") { const b = (says.day && $('.next [data-f="day"]')) || $('.next .big[data-f="play"]') || $('.next [data-f="skip"]'); const t = $(".grow").innerText; if (!b) return "END " + t; tap(b); return "PATH " + b.textContent; }
    if (view == "did") { const t = $(".under2").innerText, b = (!says.day && $('.foot [data-f="play"]')) || $(".foot button"); tap(b); return "DID " + t; }
    if (!U || U.m == "wait" || U.m == "note" || U.busy || U.done) return "";
    if (U.m == "tap" || U.m == "panel") { const t = $("#ui").innerText; tap($('[data-a="tap"]')); return "TAP " + t; }
    if (U.m == "term") { const t = $("#ui").innerText; tap($('[data-term]')); return "TERM " + t; }
    if (U.m == "pick") { const o = U.opts, i = right ? (U.right ?? 0) : o.length - 1; const t = $("#cap").innerText + " | " + U.q + " | " + o.join(" / "); tap(document.querySelectorAll("[data-opt]")[Math.min(i, o.length - 1)]); return "PICK " + t; }
    if (U.m == "make") { if (!U.build) { tap($('[data-a="usebuild"]')); return ""; } if (U.show && U.first) { const t = $("#ui").innerText; tap($('[data-a="hide"]')); return "NEW " + t; } if (U.show) return ""; const want = U.t.tiles[U.used.length], good = U.order.findIndex((x, i) => x[0] == want[0] && !U.used.includes(i)), bad = U.order.findIndex((x, i) => x[0] != want[0] && !U.used.includes(i)), i = right || bad < 0 || U.tries > 3 ? good : bad; const t = U.used.length ? "" : "MAKE " + $("#cap").innerText + " | " + (U.t.cue || U.t.en); tap($(`[data-tile="${i}"]`)); return t; }
    return ""; }; };
