// Turns the drawings in design/mockup/art.js into vector images for the app: node design/export-art.mjs
import fs from "fs";
const here = new URL(".", import.meta.url).pathname, out = here + "../App/Resources/Assets.xcassets/";
const a = new Function(fs.readFileSync(here + "mockup/content.js", "utf8") + fs.readFileSync(here + "mockup/art.js", "utf8") + ";return {HERO,trailArt,stall,face,ROOM,FLAG}")();
const info = { info: { author: "xcode", version: 1 } };
fs.rmSync(out, { recursive: true, force: true }); fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(out + "Contents.json", JSON.stringify(info));
const put = (n, svg) => {
  const [, , , w, h] = svg.match(/viewBox="([\d.-]+) ([\d.-]+) ([\d.]+) ([\d.]+)"/);
  svg = svg.replace(/<text[\s\S]*?<\/text>/g, "").replace(/ (class|aria-hidden|preserveAspectRatio)="[^"]*"/g, "").replace("<svg ", `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" `)
    .replace(/#([0-9a-fA-F]{6})([0-9a-fA-F]{2})"/g, (m, c, al, i, s) => `#${c}" ${/fill="$/.test(s.slice(0, i)) ? "fill" : "stroke"}-opacity="${(parseInt(al, 16) / 255).toFixed(2)}"`);
  fs.mkdirSync(`${out}${n}.imageset`); fs.writeFileSync(`${out}${n}.imageset/${n}.svg`, svg);
  fs.writeFileSync(`${out}${n}.imageset/Contents.json`, JSON.stringify({ images: [{ filename: n + ".svg", idiom: "universal" }], ...info, properties: { "preserves-vector-representation": true } }));
};
put("hero", a.HERO); put("trail", a.trailArt(0));
for (const m of ["ok", "glad", "hmm"]) { put("stall-" + m, a.stall(m)); for (const p of ["didi", "dai", "grandma", "friend"]) put(`${p}-${m}`, a.face(p, m)); }
const col = (n, l, d) => { const c = (h) => ({ "color-space": "srgb", components: Object.fromEntries(["red", "green", "blue"].map((k, i) => [k, "0x" + h.substr(1 + i * 2, 2)]).concat([["alpha", "1.000"]])) });
  fs.mkdirSync(`${out}${n}.colorset`); fs.writeFileSync(`${out}${n}.colorset/Contents.json`, JSON.stringify({ colors: [{ idiom: "universal", color: c(l) }, { idiom: "universal", appearances: [{ appearance: "luminosity", value: "dark" }], color: c(d) }], ...info })); };
[["LaunchBlue", "#2646A8", "#2646A8"], ["AccentColor", "#D4152F", "#FF7387"], ["Crimson", "#D4152F", "#D4152F"], ["CrimsonDeep", "#A50C22", "#A50C22"], ["Lake", "#12398F", "#A9BEFF"], ["OnLake", "#FFFFFF", "#12152A"], ["Ink", "#171A2B", "#F1F3FC"], ["Soft", "#575C75", "#AEB4CF"], ["Ground", "#FFFFFF", "#12152A"], ["Panel", "#EDF1FD", "#1F2442"], ["Rule", "#D3DAF0", "#363D63"], ["Good", "#1C7A48", "#6FDBA0"], ["GoodPanel", "#DDF5E6", "#12392A"], ["Off", "#A64300", "#FFB37A"], ["OffPanel", "#FFE9D6", "#44260F"], ["RidgePanel", "#CBD7FF", "#1C2350"], ["PeakLight", "#8FA0F0", "#8FA0F0"], ["PeakDark", "#4A59B8", "#4A59B8"], ["Letter", "#B9C6F2", "#3B4680"]].forEach(c => col(...c));
fs.mkdirSync(out + "AppIcon.appiconset"); 
fs.writeFileSync(out + "AppIcon.appiconset/Contents.json", JSON.stringify({ images: [{ filename: "icon.png", idiom: "universal", platform: "ios", size: "1024x1024" }], ...info }));
fs.writeFileSync(here + "icon.svg", `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400"><path d="M0 0h400v400H0z" fill="#2646A8"/><path d="M-10 300Q100 240 210 280T410 250V410H-10Z" fill="#A9A6E2"/><g transform="translate(-112 -78) scale(1.360)">${a.HERO.match(/<g transform="translate\(-8 -30\)">(<g>[\s\S]*?<\/g>)/)[1]}</g><path d="M-10 350Q110 300 220 332T410 306V410H-10Z" fill="#2C6E4B"/><g transform="translate(108 356) scale(2.900)">${a.FLAG}</g></svg>`);
if (process.argv[2]) fs.copyFileSync(process.argv[2], out + "AppIcon.appiconset/icon.png");
