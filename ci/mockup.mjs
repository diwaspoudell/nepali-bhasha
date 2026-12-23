// Walks the mockup in real Chrome at phone and desktop size and plays every path through both scenes.
import puppeteer from "puppeteer-core";
import fs from "fs";
fs.mkdirSync("pictures", { recursive: true });
const all = [], errs = [], launch = async () => { const b = await puppeteer.launch({ executablePath: "/usr/bin/google-chrome", args: ["--no-sandbox"], protocolTimeout: 20000 }); all.push(b); return b; };
setTimeout(() => { console.log("ERRORS stuck", errs); process.exit(1); }, 150000);
const base = "http://localhost:8123/index.html", wait = t => new Promise(r => setTimeout(r, t));
const page = async (w, h, dark, stub) => { const p = await (await launch()).newPage(); p.on("pageerror", e => errs.push(e.message)); await p.setViewport({ width: w, height: h, deviceScaleFactor: 1, isMobile: w < 600, hasTouch: w < 600 }); if (dark) await p.emulateMediaFeatures([{ name: "prefers-color-scheme", value: "dark" }]); if (stub) await p.evaluateOnNewDocument(m => { window.claude = { use: async () => ({ json: async () => { if (m == "fail") throw { code: "rate_limited" }; return { id: m }; } }) }; }, stub); return p; };
const wide = () => [...document.querySelectorAll("#phone *")].filter(e => !e.closest("svg,.cam,.shelf") && (e.getBoundingClientRect().right > innerWidth + 1 || (e.scrollWidth > e.clientWidth + 2 && getComputedStyle(e).display != "inline" && !["INPUT"].includes(e.tagName)))).map(e => e.className || e.tagName).slice(0, 5);
const bad = async (p, at) => { const t = await p.evaluate(() => document.querySelector("#screen").innerHTML.match(/.{0,40}(undefined|NaN|\[object).{0,30}/)?.[0]); if (t) errs.push(at + ": " + t); };
const click = async (p, s) => { const ok = await p.evaluate(s => { const e = document.querySelector("#screen " + s) || document.querySelector(s); e?.click(); return !!e; }, s); if (!ok) throw Error("missing " + s); };
const views = "start seat result home brief taxi dinner after lens film book outside".split(" ");
await Promise.all([[393, 750], [360, 600, 1], [1280, 860]].map(async ([w, h, d]) => {
  const p = await page(w, h, d);
  for (const v of views) { await p.goto(`${base}?${v}#${v}`); await p.evaluate(() => document.fonts.ready); await wait(350); if (w < 600) { const o = await p.evaluate(wide); if (o.length) errs.push(`${w} ${v} too wide: ${o}`); } await bad(p, v); if (w != 1280 || ["start", "taxi"].includes(v)) await p.screenshot({ path: `pictures/${w}-${v}.jpg`, type: "jpeg", quality: 72 }); }
}));
const shot = (p, n) => p.screenshot({ path: `pictures/${n}.jpg`, type: "jpeg", quality: 72 });
await Promise.all([
  (async () => { // the whole evening, as someone would play it
    const p = await page(393, 750); await p.goto(base); await wait(300); await click(p, "[data-go=seat]"); await click(p, "[data-a=hro]"); await wait(300); await shot(p, "seat-help"); await click(p, "[data-a=hen]"); await click(p, "[data-seat='0']"); await bad(p, "seat");
    for (let i = 0; i < 9 && await p.$("#screen [data-seat], #screen [data-a=seatnext]"); i++) { if (await p.$("#screen [data-a=seatnext]")) { await wait(300); await shot(p, "seat-back"); await click(p, "[data-a=seatnext]"); } else await click(p, i % 3 == 2 ? "[data-a=lost]" : "[data-seat='1']"); await bad(p, "seat " + i); }
    console.log("RESULT", await p.$eval("#screen h1", e => e.textContent)); await shot(p, "result-play"); await click(p, "[data-go=home]"); await click(p, "[data-brief=taxi]"); await click(p, "[data-a=show]"); await wait(300); await shot(p, "brief-open"); await click(p, "[data-a=notyet]");
    for (let i = 0; i < 12 && await p.$("#screen [data-a=show]"); i++) { await click(p, "[data-a=show]"); await bad(p, "brief"); await click(p, "[data-a=had]"); } await shot(p, "brief-end"); await click(p, "[data-go=taxi]");
    for (const [i, s] of ["ask", "soft", "walk"].entries()) { await click(p, `[data-rep=${s}]`); await wait(1150); await shot(p, "taxi-" + (i + 1)); } await click(p, "[data-go=after]"); await click(p, "[data-a=repair]"); await wait(300); await shot(p, "after-open"); await click(p, "[data-go=home]"); await wait(200); await shot(p, "home-done"); await p.evaluate(() => { document.querySelector(".grow").scrollTop = 1e4; document.querySelector(".shelf").scrollLeft = 420; }); await wait(200); await shot(p, "home-low");
  })(),
  (async () => { // every fare the bargain can reach
    const p = await page(393, 750), out = [];
    for (const a of ["ask", "meter", "eng"]) for (const b of ["soft", "firm", "ok"]) for (const c of b == "ok" ? [""] : ["stay", "walk", "ok", "rude"]) { await p.goto(`${base}?x=${a + b + c}#taxi`); await p.evaluate(() => { const s = setTimeout; window.setTimeout = (f, t) => s(f, Math.min(t, 5)); }); for (const s of [a, b, c].filter(Boolean)) { await click(p, `[data-rep=${s}]`); await wait(45); await bad(p, a + b + c); } const n = await p.$eval(".num", e => e.textContent); await click(p, "[data-go=after]"); await bad(p, "after " + a + b + c); out.push(`${a}/${b}/${c}: ${n} | ${await p.$eval(".sc p", e => e.textContent)}`); }
    console.log("FARES\n" + out.map(x => "FARE " + x).join("\n"));
  })(),
  (async () => { const p = await page(393, 750), out = [];
    for (const a of ["well", "formal", "timi"]) for (const b of ["home", "app", "boast"]) for (const c of ["little", "enough", "no"]) { await p.goto(`${base}?y=${a + b + c}#dinner`); await p.evaluate(() => { const s = setTimeout; window.setTimeout = (f, t) => s(f, Math.min(t, 5)); }); for (const s of [a, b, c]) { await click(p, `[data-rep=${s}]`); await wait(45); await bad(p, a + b + c); } out.push(await p.$eval(".num", e => e.textContent) + ":" + a + b + c); if (a + b + c == "wellhomeenough") await shot(p, "dinner-end"); await click(p, "[data-go=after]"); await bad(p, "after"); if (a + b + c == "timiboastno") { await click(p, "[data-a=repair]"); await shot(p, "dinner-after"); } }
    console.log("FAMILY", out.filter(x => x.startsWith("तिमी")).join(" ")); })(),
  (async () => { // your own words, answered by the live model (stubbed here), working and failing
    for (const m of ["soft", "none", "fail"]) { const p = await page(393, 750, 0, m); await p.goto(base + "?o#taxi"); await wait(200); await click(p, "[data-rep=ask]"); await wait(1000); await p.type("#ownin", "<b>too much</b>"); await p.evaluate(() => document.querySelector("#own").requestSubmit()); await wait(1100); console.log("OWN", m, await p.$eval(".num", e => e.textContent), await p.$eval(".he", e => e.textContent.slice(0, 40)), await p.$eval("#toast", e => e.textContent)); await bad(p, "own"); if (await p.$(".you b")) errs.push("own text not escaped"); if (m == "none") await shot(p, "own"); } })(),
  (async () => { const p = await page(393, 750); await p.goto(base + "?l#lens"); await wait(300); await click(p, "[data-hot='2']"); await click(p, "[data-hot='0']"); await wait(350); await shot(p, "lens-hit"); for (let i = 1; i < 4; i++) { await click(p, "[data-a=lensnext]"); await click(p, `[data-hot='${i}']`); } await click(p, "[data-a=lensnext]"); await wait(300); await shot(p, "lens-end"); await p.goto(base + "?f#film"); await click(p, "[data-a=rec]"); await click(p, "[data-a=rec]"); await wait(250); await shot(p, "film-two"); await p.goto(base + "?b#book"); await p.type("#find", "too expensive"); await shot(p, "book-find"); console.log("FIND", await p.$eval("#hits .row", e => e.textContent)); })()
].map(x => x.catch(e => errs.push(e.message))));
console.log("ERRORS", errs); await Promise.all(all.map(b => b.close())); process.exit(errs.length ? 1 : 0);
