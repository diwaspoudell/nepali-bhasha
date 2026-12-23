// Works out which of a few Nepali lines someone said, on the page itself: nothing is sent anywhere.
// It compares the shape of the sound (13 numbers, 50 times a second) with stored voices saying each line.
const EAR = (() => {
  const SR = 16000, N = 512, HOP = 320, M = 26, K = 13;
  const mel = f => 1127 * Math.log(1 + f / 700), hz = m => 700 * (Math.exp(m / 1127) - 1);
  const edges = Array.from({ length: M + 2 }, (_, i) => hz(mel(90) + (mel(7000) - mel(90)) * i / (M + 1)) * N / SR);
  const win = Array.from({ length: N }, (_, i) => .54 - .46 * Math.cos(2 * Math.PI * i / (N - 1)));
  function fft(re, im) {
    for (let i = 1, j = 0; i < N; i++) { let b = N >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) { [re[i], re[j]] = [re[j], re[i]]; } }
    for (let s = 2; s <= N; s <<= 1) for (let k = 0; k < s / 2; k++) { const c = Math.cos(2 * Math.PI * k / s), d = -Math.sin(2 * Math.PI * k / s); for (let i = k; i < N; i += s) { const j = i + s / 2, a = re[j] * c - im[j] * d, b = re[j] * d + im[j] * c; re[j] = re[i] - a; im[j] = im[i] - b; re[i] += a; im[i] += b; } }
  }
  // sound at 16 kHz -> list of frames, silence cut from both ends; null when nothing was said
  function frames(x) {
    const F = [], E = [];
    for (let s = 0; s + N <= x.length; s += HOP) {
      const re = new Float32Array(N), im = new Float32Array(N); let e = 0; for (let i = 0; i < N; i++) { const v = x[s + i] - .97 * (x[s + i - 1] || 0); re[i] = v * win[i]; e += x[s + i] ** 2; }
      fft(re, im); const p = Array.from({ length: N / 2 }, (_, i) => re[i] ** 2 + im[i] ** 2), L = [];
      for (let m = 0; m < M; m++) { const [a, b, c] = [edges[m], edges[m + 1], edges[m + 2]]; let v = 1e-7; for (let i = Math.ceil(a); i < c; i++) v += p[i] * (i < b ? (i - a) / (b - a) : (c - i) / (c - b)); L.push(Math.log(v)); }
      F.push(Array.from({ length: K }, (_, k) => { let v = 0; for (let m = 0; m < M; m++) v += L[m] * Math.cos(Math.PI * k * (m + .5) / M); return v * (1 + 11 * Math.sin(Math.PI * k / 22)) / 20; })); E.push(Math.sqrt(e / N));
    }
    const top = [...E].sort((a, b) => b - a)[Math.floor(E.length * .05)] || 0, floor = [...E].sort((a, b) => a - b)[Math.floor(E.length * .1)] || 0, th = Math.max(floor + (top - floor) * .12, .004);
    let a = E.findIndex((e, i) => e > th && E[i + 1] > th), b = E.length - 1; while (b > 0 && !(E[b] > th && E[b - 1] > th)) b--; if (a < 0 || b - a < 8 || top < .008) return null;
    a = Math.max(0, a - 2); b = Math.min(E.length - 1, b + 2); const G = F.slice(a, b + 1).map(f => { f = [...f]; f[0] *= .35; return f; });
    for (let k = 0; k < K; k++) { let m = 0; for (const f of G) m += f[k]; m /= G.length; let s = 0; for (const f of G) s += (f[k] - m) ** 2; s = Math.sqrt(s / G.length) || 1; for (const f of G) f[k] = (f[k] - m) / (s * .5 + 1); }
    return G;
  }
  const slope = G => G.map((f, i) => { const a = G[Math.max(0, i - 2)], b = G[Math.min(G.length - 1, i + 2)]; return f.concat(f.map((_, k) => (b[k] - a[k]) * .8)); });
  function dtw(A, B) {
    const n = A.length, m = B.length, w = Math.max(12, Math.abs(n - m) + 8, Math.max(n, m) * .3); let P = new Float64Array(m + 1).fill(1e9), Q; P[0] = 0;
    for (let i = 1; i <= n; i++) { Q = new Float64Array(m + 1).fill(1e9); const c = i * m / n; for (let j = Math.max(1, Math.floor(c - w)); j <= Math.min(m, c + w); j++) { let d = 0; const a = A[i - 1], b = B[j - 1]; for (let k = 0; k < a.length; k++) d += (a[k] - b[k]) ** 2; d = Math.sqrt(d); Q[j] = Math.min(P[j - 1] + 2 * d, P[j] + d, Q[j - 1] + d); } P = Q; }
    return P[m] / (n + m);
  }
  // refs: { line: [frames, frames, ...] }; gives lines from nearest to furthest
  function rank(G, refs) { const q = slope(G); return Object.entries(refs).map(([t, R]) => { const d = R.map(r => dtw(q, slope(r))).sort((a, b) => a - b), n = Math.min(2, d.length); return [t, d.slice(0, n).reduce((a, b) => a + b) / n]; }).sort((a, b) => a[1] - b[1]); }
  const pack = G => [G.length, btoa(String.fromCharCode(...G.flat().map(v => Math.max(0, Math.min(255, Math.round(v * 32 + 128))))))];
  const open = ([n, s]) => { const b = atob(s); return Array.from({ length: n }, (_, i) => Array.from({ length: K }, (_, k) => (b.charCodeAt(i * K + k) - 128) / 32)); };
  function to16(x, r) { if (r == SR) return x; const k = r / SR, y = new Float32Array(Math.floor(x.length / k)); for (let i = 0; i < y.length; i++) { const a = Math.floor(i * k), b = Math.max(a + 1, Math.floor((i + 1) * k)); let s = 0; for (let j = a; j < b; j++) s += x[j]; y[i] = s / (b - a); } return y; }
  return { frames, rank, pack, open, to16 };
})();
