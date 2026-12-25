"""Measures every recorded line: how loud it is, whether it starts or ends abruptly, and how far it sits above the rooms.
python tools/sound.py [folder of clips]     needs numpy and ffmpeg"""
import sys, glob, subprocess, os, math
import numpy as np
SR = 22050
def load(f): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32)
db = lambda x: 20 * math.log10(max(x, 1e-6))
def biquad(x, kind, f, q=.7):
    from math import cos, sin, pi
    w = 2 * pi * min(f, SR * .45) / SR; c = cos(w); al = sin(w) / (2 * q); a0 = 1 + al
    b = {"low": ((1 - c) / 2, 1 - c, (1 - c) / 2), "high": ((1 + c) / 2, -(1 + c), (1 + c) / 2), "band": (al, 0, -al)}[kind]
    X = np.fft.rfft(x); z = np.exp(-1j * np.linspace(0, pi, len(X))); return np.fft.irfft(X * (b[0] + b[1] * z + b[2] * z * z) / (a0 - 2 * c * z + (1 - al) * z * z), len(x))
def speechband(x): return biquad(biquad(x, "high", 300), "low", 4000)  # where a phone speaker and an ear for words both live
def rms(x): return float(np.sqrt(np.mean(np.square(x))))
def active(x, n=int(SR * .02)):
    e = np.array([rms(x[i:i + n]) for i in range(0, len(x) - n, n)]); on = e > e.max() * .1; return e, on
def rooms():
    r = np.random.default_rng(1); n = SR * 14; N = lambda k, f, v, q=.7: biquad(r.uniform(-1, 1, n), k, f, q) * v
    def engine(f, v): t = np.arange(n) / SR; ph = np.cumsum((f + 3 * np.sin(t * 7 * 2 * np.pi)) / SR); return biquad(2 * (ph % 1) - 1, "low", 170) * v
    return {"street": N("high", 5200, .012) + N("low", 240, .1) + engine(29, .05), "kitchen": N("band", 900, .012, 1.5) + N("high", 6400, .005), "cabin": N("low", 420, .13) + N("band", 1500, .012), "ride": N("low", 300, .13) + engine(41, .05) + N("high", 5200, .008), "yard": N("low", 500, .03)}
def measure(f):
    x = load(f); e, on = active(x); i = np.flatnonzero(on); s = speechband(x); se, _ = active(s)
    return dict(file=os.path.basename(f), seconds=len(x) / SR, loud=db(float(np.sqrt(np.mean(e[on] ** 2)))), band=db(float(np.sqrt(np.mean(se[on[:len(se)]] ** 2)))), peak=db(float(abs(x).max())), lead=i[0] * .02, tail=(len(e) - 1 - i[-1]) * .02, first=db(float(abs(x[:int(SR * .01)]).max())), last=db(float(abs(x[-int(SR * .01):]).max())))
if __name__ == "__main__":
    d = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "../Core/Sources/NepaliCore/Resources/voices")
    M = [measure(f) for f in sorted(glob.glob(d + "/*.mp3"))]; groups = {}
    for m in M: groups.setdefault(m["file"].split("-")[0], []).append(m)
    R = {k: db(rms(speechband(v))) for k, v in rooms().items()}
    print("rooms, loudness where speech is (dBFS):", {k: round(v, 1) for k, v in R.items()})
    for g, a in groups.items():
        L = [m["loud"] for m in a]; print(f"{g:10} {len(a):4} clips  loudness {min(L):6.1f} to {max(L):6.1f}, middle {np.median(L):6.1f}  loudest sample {max(m['peak'] for m in a):5.1f}  shortest lead {min(m['lead'] for m in a):.2f}s  shortest tail {min(m['tail'] for m in a):.2f}s")
        print("           above the rooms:", {k: f"{min(m['band'] for m in a) - v:.0f} to {max(m['band'] for m in a) - v:.0f} dB" for k, v in R.items()})
    odd = [m for m in M if m["first"] > -35 or m["last"] > -35 or m["lead"] < .02 or m["tail"] < .02]
    print(f"{len(odd)} clips start or end abruptly:"); [print("  ", m["file"], {k: round(v, 2) for k, v in m.items() if k != "file"}) for m in odd[:40]]
