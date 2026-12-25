"""Answers said by computer voices, written down by the app's listening model, and judged by the app's rules.

python3 tools/meaning/spoken.py <folder> <answers.json> [--again] [--misses]

<folder> holds model/model.int8.onnx and model/vocab.txt (tools/listening/run.py fetches them) and voice.onnx with voice.json: Piper's ne_NP-google-medium.
answers.json is a list of {"turn", "kind", "ne"}; kind "nonsense" makes no sense there. Each answer is said by speakers 5 and 10, which nothing here was built on,
in quiet and with three other voices 10 dB softer behind it. What the model wrote is kept in <folder>/said.json; --again says it all again.
Needs onnx-asr, onnxruntime, piper-tts and numpy. **Computer voices aren't people.** No sound is kept."""
import collections, hashlib, json, pathlib, sys
from multiprocessing import Pool

import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "listening")]
import cost, meaning, voices  # noqa: E402

SPEAKERS, BEHIND = (5, 10), (1, 9, 15)


def start(folder, texts):
    global V, ASR, PIECES, SAY, T
    import onnx_asr, onnxruntime
    from piper import PiperVoice
    from piper.config import SynthesisConfig
    o = onnxruntime.SessionOptions(); o.intra_op_num_threads = 1
    V = PiperVoice.load(f"{folder}/voice.onnx", config_path=f"{folder}/voice.json"); SAY = SynthesisConfig; T = texts
    ASR = onnx_asr.load_model("nemo-conformer-ctc", f"{folder}/model", quantization="int8", sess_options=o).asr; PIECES = cost.Pieces()


def say(text, speaker):
    return voices._resample(np.concatenate([c.audio_float_array for c in V.synthesize(text, SAY(speaker_id=speaker))]), V.config.sample_rate)


def written(x):
    f, n = ASR._preprocessor(x[None].astype(np.float32), np.array([len(x)], dtype=np.int64)); logs = np.array(ASR._encode(f, n)[0][0]); out, last = [], -1
    for p in logs.argmax(1):
        if p != last and p < len(PIECES.all): out.append(PIECES.all[p])
        last = p
    return "".join(out).replace("▁", " ").strip()


def job(a):
    text, speaker, loud = a; r = np.random.default_rng(int(hashlib.md5(text.encode()).hexdigest()[:8], 16) + speaker)
    x = say(text, speaker); pad = np.zeros(4800, np.float32); x = np.concatenate([pad, x, pad])
    if loud:
        b = np.zeros(len(x), np.float32)
        for s in BEHIND: y = say(T[r.integers(len(T))], s); b += np.tile(y, len(x) // len(y) + 1)[:len(x)]
        x = x + b * np.sqrt(np.mean(x**2) / np.mean(b**2)) * 10 ** -0.5
    return text, speaker, loud, written(x * 0.4 + r.normal(0, 0.001, len(x)).astype(np.float32))


def main(folder, answers, *flags):
    rows = json.loads(pathlib.Path(answers).read_text(encoding="utf-8")); keep = pathlib.Path(folder) / "said.json"
    texts = sorted({r["ne"] for r in rows}); have = {} if "--again" in flags or not keep.exists() else {(t, s, l): w for t, s, l, w in json.loads(keep.read_text(encoding="utf-8"))}
    need = [(t, s, l) for t in texts for s in SPEAKERS for l in (0, 1) if (t, s, l) not in have]
    if need:
        with Pool(4, start, (folder, texts)) as p: have |= {(t, s, l): w for t, s, l, w in p.map(job, need, chunksize=8)}
        keep.write_text(json.dumps([[*k, w] for k, w in have.items()], ensure_ascii=False), encoding="utf-8")
    rules = meaning.Rules(json.loads((meaning.ROOT / "Core/Sources/NepaliCore/Resources/meaning.json").read_text(encoding="utf-8")))
    for loud in (0, 1):
        c, odd = collections.Counter(), []
        for r in rows:
            fits = r["kind"] not in ("none", "nonsense")
            for s in SPEAKERS:
                w = have[r["ne"], s, loud]; g = rules.kind(r["turn"], w); c["fit" if fits else "off"] += 1
                if g: c["understood" if fits else "taken"] += 1; c["kind"] += g == r["kind"]
                elif fits: odd.append((r["turn"], r["kind"], r["ne"], w))
                c["heard"] += fits and bool(w)
        print(f"{'voices behind' if loud else 'quiet':14} understood {c['understood']}/{c['fit']} ({c['understood'] / c['fit']:.0%}), the right kind {c['kind'] / c['fit']:.0%}, something written down {c['heard'] / c['fit']:.0%}, nonsense taken {c['taken']}/{c['off']} ({c['taken'] / max(1, c['off']):.0%})")
        if "--misses" in flags and not loud:
            for o in odd: print("  ", *o, sep=" | ")


if __name__ == "__main__": main(*sys.argv[1:])
