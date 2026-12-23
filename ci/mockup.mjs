// Walks the mockup in real Chrome at phone and desktop size, and traces a letter with the mouse.
import puppeteer from "puppeteer-core";
import fs from "fs";
fs.mkdirSync("pictures", { recursive: true });
const all = [], launch = async () => { const b = await puppeteer.launch({ executablePath: "/usr/bin/google-chrome", args: ["--no-sandbox"], protocolTimeout: 20000 }); all.push(b); return b; }, errs = [];
setTimeout(() => { console.log("ERRORS stuck", errs); process.exit(1); }, 90000);
const base = "http://localhost:8123/index.html", wait = t => new Promise(r => setTimeout(r, t));
const page = async (w, h, dark) => { const p = await (await launch()).newPage(); p.on("pageerror", e => errs.push(e.message)); await p.setViewport({ width: w, height: h, deviceScaleFactor: 1, isMobile: w < 600, hasTouch: w < 600 }); if (dark) await p.emulateMediaFeatures([{ name: "prefers-color-scheme", value: "dark" }]); return p; };
const wide = () => [...document.querySelectorAll("#phone *")].filter(e => !e.closest("svg,.map,.cam,.room") && e.getBoundingClientRect().right > innerWidth + 1).map(e => e.className || e.tagName).slice(0, 5);
const views = "start why check ridge trail lesson talk win practice hunt hands write diary outside words people".split(" ");
await Promise.all([[393, 750], [360, 600, 1], [1280, 860]].map(async ([w, h, d]) => {
  const p = await page(w, h, d);
  for (const v of views) { console.log(w, v); await p.goto(`${base}?${v}#${v}`); await p.evaluate(() => document.fonts.ready); await wait(v == "win" ? 1400 : 250); if (w < 600) { const o = await p.evaluate(wide); if (o.length) errs.push(`${w} ${v} too wide: ${o}`); } if (w != 1280 || ["start", "talk"].includes(v)) await p.screenshot({ path: `pictures/${w}-${v}.jpg`, type: "jpeg", quality: 70 }); }
}));
{ // trace: follow the letter's own middle line, then a wrong stroke
  const p = await page(393, 750); await p.goto(base + "?t#write"); await p.evaluate(() => document.fonts.ready); await wait(400);
  const rows = await p.evaluate(() => { const c = document.querySelector("#cv"), r = c.getBoundingClientRect(), k = c.width / r.width, d = c.getContext("2d").getImageData(0, 0, c.width, c.height).data, out = []; for (let y = 6; y < r.height; y += 11) { let s = null; for (let x = 0; x <= r.width; x++) { const on = x < r.width && d[((y * k | 0) * c.width + (x * k | 0)) * 4 + 3] > 120; if (on && s == null) s = x; if (!on && s != null) { if (x - s > 8) out.push([r.left + s + Math.min(12, (x - s) / 2), r.left + x - Math.min(12, (x - s) / 2), r.top + y]); s = null; } } } return out; });
  for (const [a, z, y] of rows) { await p.mouse.move(a, y); await p.mouse.down(); await p.mouse.move(z, y, { steps: 3 }); await p.mouse.up(); }
  await p.click("[data-a=wdone]"); const good = await p.$eval(".fb h3", e => e.textContent); await p.screenshot({ path: "pictures/trace.jpg", type: "jpeg" });
  await p.goto(base + "?u#write"); await wait(300); const box = await (await p.$("#cv")).boundingBox(); await p.mouse.move(box.x + 20, box.y + 20); await p.mouse.down(); await p.mouse.move(box.x + 300, box.y + box.height - 20, { steps: 8 }); await p.mouse.up(); await p.click("[data-a=wdone]"); const bad = await p.$eval(".fb h3", e => e.textContent);
  console.log("TRACE right:", good, "| wrong:", bad); if (good != "That's it" || bad == "That's it") errs.push("tracing");
}
{ // turn the dial by dragging, talk through the stall
  const p = await page(393, 750); await p.goto(base + "?v#talk"); await wait(300);
  for (let i = 0; i < 4; i++) { await p.click("[data-reply='0']"); await wait(1100); } await p.screenshot({ path: "pictures/talk-end.jpg", type: "jpeg" });
  await p.click(".v [data-go=win]"); await wait(1300); console.log("WIN", await p.$eval("#alt", e => e.textContent));
}
console.log("ERRORS", errs); await Promise.all(all.map(b => b.close())); process.exit(errs.length ? 1 : 0);
