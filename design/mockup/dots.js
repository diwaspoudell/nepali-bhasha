// Pictures as printed dots, the way a two-ink book cover would carry them. No faces, no outlines.
const V3 = { len: a => Math.hypot(...a), norm: a => { const l = Math.hypot(...a) || 1; return a.map(v => v / l); }, dot: (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2], sub: (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]], cross: (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]] };
const cyl = (p, c, r, h) => { const d = Math.hypot(p[0] - c[0], p[2] - c[2]) - r, y = Math.abs(p[1] - c[1] - h / 2) - h / 2; return Math.min(Math.max(d, y), 0) + Math.hypot(Math.max(d, 0), Math.max(y, 0)) - .015; };
const cup = (p, c, r, h, t) => Math.max(cyl(p, c, r, h), -cyl(p, [c[0], c[1] + t, c[2]], r - t, h + .3));
const box = (p, c, b, a) => { const x = p[0] - c[0], z = p[2] - c[2], q = [Math.abs(x * Math.cos(a) + z * Math.sin(a)) - b[0], Math.abs(p[1] - c[1]) - b[1], Math.abs(z * Math.cos(a) - x * Math.sin(a)) - b[2]]; return Math.hypot(...q.map(v => Math.max(v, 0))) + Math.min(Math.max(...q), 0) - .01; };
const ell = (p, c, r) => { const q = [(p[0] - c[0]) / r[0], (p[1] - c[1]) / r[1], (p[2] - c[2]) / r[2]], k = Math.hypot(...q); return (k - 1) * Math.min(...r); };
const tor = (p, c, R, r) => { const x = Math.hypot(p[0] - c[0], p[1] - c[1]) - R; return Math.hypot(x, p[2] - c[2]) - r; };
const smin = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k / 4; };
const SCENES = {
  table: { eye: [0, 2.5, -4.300], at: [0, .42, .1], f: 1.950, light: [-.7, .9, -.5], floor: .62, d: p => Math.min(cup(p, [-.62, 0, -.55], .32, .52, .05), tor(p, [-1.02, .27, -.55], .17, .045), box(p, [.62, .1, -.35], [.5, .09, .34], .35), cyl(p, [-.52, 0, .95], .2, .85), smin(cyl(p, [-.52, .85, .95], .075, .4), cyl(p, [-.52, .7, .95], .19, .16), .2), cup(p, [.72, 0, .95], .58, .09, .06)) },
  thali: { eye: [0, 4.200, -1.900], at: [0, 0, .02], f: 2.100, light: [-.8, .7, .1], floor: .14, d: p => Math.min(cup(p, [0, 0, 0], 1.3, .1, .07), cup(p, [-.52, .07, .52], .33, .24, .05), cup(p, [.22, .07, .78], .33, .24, .05), cup(p, [.8, .07, .2], .33, .24, .05), ell(p, [-.12, .03, -.42], [.6, .34, .5])) },
  glass: { eye: [0, 1.900, -4], at: [0, .72, 0], f: 2.400, light: [-.8, .5, -.4], floor: .2, d: p => Math.min(cup(p, [0, .06, 0], .46, 1.250, .05), cyl(p, [0, 0, 0], .78, .05), cyl(p, [0, .12, 0], .4, .9)) },
  mound: { eye: [0, 2.300, -4.200], at: [0, .42, 0], f: 2.200, light: [-.8, .6, -.2], floor: .16, d: p => Math.min(cup(p, [0, 0, 0], 1.3, .1, .07), ell(p, [0, .05, 0], [.95, .85, .9])) },
  bust: { eye: [0, .55, -4.500], at: [0, .28, 0], f: 1.900, light: [-.9, .55, -.35], floor: -1, d: p => smin(smin(ell(p, [0, .95, 0], [.43, .57, .48]), cyl(p, [0, 0, .05], .2, .5), .25), ell(p, [0, -.75, .1], [1.120, .85, .5]), .3) }
};
function tracer(s) {
  const w = V3.norm(V3.sub(s.at, s.eye)), u = V3.norm(V3.cross([0, 1, 0], w)), v = V3.cross(w, u), L = V3.norm(s.light), at = (o, d, t) => [o[0] + d[0] * t, o[1] + d[1] * t, o[2] + d[2] * t];
  const map = p => s.floor < 0 ? s.d(p) : Math.min(s.d(p), p[1]);
  const shade = (x, y) => { // x, y: -1..1 of the picture's half width, y up
    const d = V3.norm([0, 1, 2].map(i => u[i] * x + v[i] * y + w[i] * s.f)); let t = 0, h = 1;
    for (let i = 0; i < 90 && h > .002 && t < 14; i++) { h = map(at(s.eye, d, t)); t += h * .9; }
    if (t >= 14) return 0;
    const p = at(s.eye, d, t), e = .003, m = map(p), n = V3.norm([map([p[0] + e, p[1], p[2]]) - m, map([p[0], p[1] + e, p[2]]) - m, map([p[0], p[1], p[2] + e]) - m]);
    let sh = 1, q = .03; for (let i = 0; i < 26 && q < 4; i++) { const g = map(at(at(p, n, .02), L, q)); sh = Math.min(sh, 9 * g / q); if (sh < .02) break; q += Math.max(g, .03); }
    const flat = s.floor >= 0 && p[1] < .008, l = Math.max(0, V3.dot(n, L)) * Math.max(0, sh), fall = Math.max(0, 1 - Math.hypot(p[0], p[2]) / 4.200);
    return flat ? s.floor * (.25 + .75 * Math.max(0, Math.min(1, sh))) * fall : .1 + .95 * l + .06 * n[1];
  };
  const spot = p => { const r = V3.sub(p, s.eye), z = V3.dot(r, w); return [V3.dot(r, u) / z * s.f, V3.dot(r, v) / z * s.f]; };
  return { shade, spot };
}
const TR = Object.fromEntries(Object.entries(SCENES).map(([k, s]) => [k, tracer(s)]));
const glow = (x, y, cx, cy, r) => Math.max(0, 1 - Math.hypot(x - cx, y - cy) / r) ** 1.300;
// what each cover carries under its word: x, y in half widths, y down from the middle
const ART = {
  taxi: (x, y) => Math.min(1, glow(x, y, -.5, .5, .46) * 1.250 + glow(x, y, .5, .5, .46) * 1.250 + Math.max(0, .5 - Math.abs(y - 1.050 - x * x * .05) * 1.600) * (y > .78 ? 1 : 0)),
  dinner: (x, y) => TR.thali.shade(x * .98, -(y - .52)), tea: (x, y) => TR.glass.shade(x, -(y - .42)), third: (x, y) => TR.mound.shade(x, -(y - .5)),
  intro: (x, y) => { const a = Math.hypot(x + .32, y - .52), b = Math.hypot(x - .32, y - .52); return a < .54 && b < .54 ? 1 : a < .54 ? .25 + .5 * (.54 - x - .32) * .6 : b < .54 ? .25 + .5 * (.54 + x - .32) * .6 : 0; },
  clinic: (x, y) => { const r = Math.hypot(x, y - .5); return Math.max(0, .95 - r * 1.050) * (.55 + .45 * Math.cos(r * 21)); },
  table: (x, y) => TR.table.shade(x, -y), bust: (x, y) => TR.bust.shade(x, -y) + .05
};
function dots(cv, art, cell) {
  const r = cv.getBoundingClientRect(), k = Math.min(2, devicePixelRatio || 1), W = r.width, H = r.height, x = cv.getContext("2d"); if (!W || !x) return;
  cv.width = W * k; cv.height = H * k; x.scale(k, k); x.fillStyle = getComputedStyle(cv).color; x.beginPath();
  const c = cell || Math.max(1.700, W / 74), a = Math.PI / 4, n = Math.ceil((W + H) / c / 1.400);
  for (let i = -n; i <= n; i++) for (let j = -n; j <= n; j++) {
    const px = W / 2 + (i * Math.cos(a) - j * Math.sin(a)) * c, py = H / 2 + (i * Math.sin(a) + j * Math.cos(a)) * c; if (px < -c || py < -c || px > W + c || py > H + c) continue;
    const s = Math.max(0, Math.min(1, art((px - W / 2) / (W / 2), (py - H / 2) / (W / 2)))), R = c * .72 * Math.sqrt(s); if (R < c * .09) continue;
    x.moveTo(px + R, py); x.arc(px, py, R, 0, 7);
  }
  x.fill();
}
