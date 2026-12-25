// Copies the pictures of the mockup into the app: one jpeg each, and film.json with where the mouth, eyes and depth sit in it.
// node tools/pictures.mjs, after design/people/5-pack.py has written new files.
import fs from "fs";
const from = "design/mockup/", to = "App/Resources/Film/", all = {}; globalThis.window = {}; globalThis.FILMS = window.FILMS = {};
for (const f of ["street-a", "street-b", "street-c", "kitchen", "places", "covers", "calls", "shots"]) (0, eval)(fs.readFileSync(from + f + ".js", "utf8"));
fs.rmSync(to, { recursive: true, force: true }); fs.mkdirSync(to, { recursive: true });
for (const [n, { s, ...rest }] of Object.entries(window.FILMS)) { fs.writeFileSync(`${to}${n}.jpg`, Buffer.from(s, "base64")); all[n] = { size: [rest.w, rest.h, rest.H], mouth: rest.m, eyes: rest.e, depth: rest.d, focus: rest.c ?? window.FILMS[n[0] + "-ask"]?.c }; }
fs.writeFileSync(to + "film.json", JSON.stringify(all)); console.log(Object.keys(all).length, "pictures");
