// Copies the pictures that the scenes need into the app: one jpeg each, and film.json with where the mouth, eyes and depth sit in it.
// node tools/pictures.mjs, after design/people/5-pack.py has written new files or a scene has got another picture.
import fs from "fs";
const from = "design/", to = "App/Resources/Film/", all = {}, C = JSON.parse(fs.readFileSync("Core/Sources/NepaliCore/Resources/scenes.json")); globalThis.window = {}; globalThis.FILMS = window.FILMS = {};
for (const f of ["mockup/calls", "mockup/shots", "scenes/people-2", "scenes/people-3"]) (0, eval)(fs.readFileSync(from + f + ".js", "utf8"));
const need = [...new Set([C.first, ...C.list].flatMap(s => Object.values(s.pics)).concat("tea-near"))];
fs.rmSync(to, { recursive: true, force: true }); fs.mkdirSync(to, { recursive: true });
for (const n of need) { const { s, ...rest } = window.FILMS[n] || (() => { throw Error("no picture " + n); })(); fs.writeFileSync(`${to}${n}.jpg`, Buffer.from(s, "base64")); all[n] = { size: [rest.w, rest.h, rest.H], mouth: rest.m, eyes: rest.e, depth: rest.d, focus: rest.c }; }
fs.writeFileSync(to + "film.json", JSON.stringify(all)); console.log(need.length, "pictures", need.join(" "));
