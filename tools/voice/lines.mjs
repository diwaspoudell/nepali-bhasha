// Every recorded line of the mother, the father, the learner's own voice and the whisper, for tools/voice/again.py.
import fs from "fs"; const D = new URL("../../design/", import.meta.url), win = (f, n) => new Function("window", fs.readFileSync(new URL("mockup/" + f, D), "utf8") + `\nreturn window.${n};`)({});
const all = {}; for (const x of [win("voice.js", "VOICE"), win("voice-family.js", "VOICE_FAMILY"), JSON.parse(fs.readFileSync(new URL("scenes/recorded.json", D)))]) for (const k of "mfyp") all[k] = [...new Set([...(all[k] || []), ...Object.keys(x[k] || {})])];
console.log(JSON.stringify(all));
