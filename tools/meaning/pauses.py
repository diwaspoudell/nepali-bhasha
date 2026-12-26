"""Does the microphone wait until someone has finished? Computer voices with a pause in the middle, at several loudnesses and in several rooms, through the rule of build 20 and through the one the app has now
(Core's Endpoint, the same numbers).

python3 tools/meaning/pauses.py <folder>          <folder> holds voice.onnx and voice.json: Piper's ne_NP-google-medium. Needs numpy and piper-tts. **A simulation**: a real iPhone hears differently."""
import pathlib, sys

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "listening"))
import voices  # noqa: E402

SAID = ["घरमै खाएर आएँ|अनि बिहानैदेखि अफिसमा थिएँ", "कपडा धोएँ अनि घर सफा गरेँ|त्यसपछि साथीलाई भेट्न गएँ", "खाएर आएको", "हजुर|आज त अलि थाकेको छु|तर ठिकै छु", "छैन"] # | is a pause of 0.7 seconds
N = 743; DT = N / 16000 # what the app gets at once


def build20(ls):
    peak = quiet = heard = 0.; room = 1.
    for l in ls:
        heard += DT
        if heard < .3: room = min(room, l)
        peak = max(peak, l); quiet = 0 if l > max(.012, min(room * 2.5, peak * .5), peak * .16) else quiet + DT
        if (peak > .02 and quiet > .8 and heard > .9) or heard > 7 or (peak < .02 and heard > 4): break
    return heard, peak > .008


def now(ls):
    peak = quiet = heard = loud = 0.; room = 1.
    for l in ls:
        heard += DT; room = min(room, l) if heard < .5 else min(max(room, 1e-5) * 1.01, l) if l > room else l
        peak = max(peak * .998, l); line = max(.0008, min(room * 2, peak * .4) if peak > room * 5 else room * 2.5, peak * .1)
        if l > line: loud += DT; quiet = 0
        else: quiet += DT
        if (loud > .12 and quiet > (1.7 if loud > 2.5 else 1.3)) or heard > 20 or (loud <= .12 and heard > 6 and quiet > .3): break
    return heard, loud > .12


def loudness(x): return [float(np.sqrt(np.mean(x[i:i + N]**2))) for i in range(0, len(x) - N, N)]


def main(folder):
    from piper import PiperVoice
    from piper.config import SynthesisConfig
    v = PiperVoice.load(f"{folder}/voice.onnx", config_path=f"{folder}/voice.json"); rng = np.random.default_rng(2)
    said = [[voices._resample(np.concatenate([c.audio_float_array for c in v.synthesize(p, SynthesisConfig(speaker_id=s))]), v.config.sample_rate) for p in t.split("|")] for t in SAID for s in (3, 13)]
    for name, rule in (("build 20", build20), ("now", now)):
        print(name)
        for gain in (.5, .1, .03, .01):
            for noise in (.0002, .002, .01):
                if noise > gain * .08: continue
                cut = late = deaf = 0
                for n, parts in enumerate(said):
                    x = [np.zeros(4800 if n % 2 else 800)]
                    for i, p in enumerate(parts): x += [np.zeros(11200)] * (i > 0) + [p]
                    x = np.concatenate(x); end = len(x) / 16000; x = np.concatenate([x, np.zeros(16000 * 8)]) * gain
                    at, voice = rule(loudness(x + rng.normal(0, noise, len(x)))); cut += at < end - .15; late += at > end + 2; deaf += not voice
                print(f"  voice {gain:<5} room {noise:<6} cut short {cut}/{len(said)}, waits over 2 seconds {late}, says nobody spoke {deaf}")
        for noise in (.0002, .002, .01): print(f"  nobody speaks, room {noise:<6} ends after {rule(loudness(rng.normal(0, noise, N * 400)))[0]:.1f} s, says someone spoke: {rule(loudness(rng.normal(0, noise, N * 400)))[1]}")


if __name__ == "__main__": main(sys.argv[1])
