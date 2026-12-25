// node tools/call.mjs [out]: the few recordings and words the call mockup needs, from the big files of the main mockup.
// With a folder, it also puts everything the page needs next to each other there, ready to serve or to publish.
import fs from "fs"; const R = new URL("../", import.meta.url), M = new URL("design/mockup/", R), D = new URL("design/call/", R), run = (f, k) => { const w = {}; new Function("window", fs.readFileSync(new URL(f, M), "utf8"))(w); return w[k]; };
const F = run("voice-family.js", "VOICE_FAMILY"), course = JSON.parse(fs.readFileSync(new URL("Core/Sources/NepaliCore/Resources/course.json", R)));
const who = course.who.filter(w => ["partner's mother", "partner's father", "my mother", "my father", "grandmother", "grandfather", "aunt", "uncle", "nobody"].includes(w.id)).map(w => ({ id: w.id, label: w.label, face: w.face, ask: w.ask, hint: w.hint, words: w.words.map(x => ({ id: x.id, ne: x.ne, ro: x.ro, en: x.en })) }));
const hello = ["नमस्ते।", ...new Set(who.flatMap(w => w.words.map(x => `नमस्ते ${x.ne}।`)))], mine = [...hello, "सन्चै छु।", "सन्चै हुनुहुन्छ?", "खाएँ।", "हेलो"], hers = ["हेलो?", "नमस्ते।", "सन्चै छु।", "सन्चै छौ?", "हुन्छ।", "राम्ररी बस है।", "खाना खायौ?", "के खायौ?"];
const V = { y: {}, p: {}, m: {}, f: {}, ear: {} }, miss = []; for (const [r, L] of [["y", mine], ["p", mine], ["m", hers], ["f", hers], ["ear", mine]]) for (const t of L) F[r][t] ? V[r][t] = F[r][t] : miss.push(r + " " + t);
if (miss.length) { console.log("missing:", miss.join(", ")); process.exitCode = 1; }
const text = "// Made by tools/call.mjs. Computer-made voices, not checked by a native speaker.\nwindow.CALL = " + JSON.stringify({ who, V }) + ";\n", at = new URL("voices.js", D); if (!fs.existsSync(at) || fs.readFileSync(at, "utf8") != text) fs.writeFileSync(at, text);
if (process.argv[2]) { const o = process.argv[2]; fs.mkdirSync(o, { recursive: true }); for (const f of ["index.html", "call.css", "call.js", "voices.js"]) fs.copyFileSync(new URL(f, D), o + "/" + f); for (const f of ["film.js", "ear.js", "calls.js", "shots.js"]) fs.copyFileSync(new URL(f, M), o + "/" + f); }

const broken = ;
