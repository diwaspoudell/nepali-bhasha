"""Says every recorded line of the app again: with the voices the owner picked on 27 December, and with every word read as Nepali speakers say it.

python3 tools/voice/again.py <folder with mother.onnx, father.safetensors, father-graph.onnx and the listening model in model/> [--say file.json out/]

The mother is Piper's ne_NP google voice, speaker 15, at its own height, the father paudelapil/nepali_tts's rasa_Male (tools/voice/father.py), both as in
App/Services/Speaker.swift. Each line is said five times, the listening model writes down what it hears, and the clearest one stays. They go to
design/voices/again.json, which tools/export.mjs lays over the older recordings. --say makes other lines ({"m": [...], "f": [...]}) into sound files instead.
Needs onnxruntime, onnx-asr, numpy and ffmpeg."""
import base64, json, pathlib, subprocess, sys, tempfile, unicodedata, wave
from multiprocessing import Pool
import numpy as np
ROOT = pathlib.Path(__file__).resolve().parents[2]; sys.path[:0] = [str(ROOT / "tools/talk"), str(ROOT / "tools/listening")]
import cost, sounds
F, OUT, TRIES = pathlib.Path(sys.argv[1]), ROOT / "design/voices/again.json", 5
PIPER = {c: i for c, i in zip("_^$ !,.?abcdehijklmnopstuwŋɔɖəɛɟɡɪɾʈʊʌˈː", [0, 1, 2, 3, 4, 8, 10, 13, 14, 15, 16, 17, 18, 20, 21, 22, 23, 24, 25, 26, 27, 28, 31, 32, 33, 35, 44, 54, 56, 59, 61, 64, 66, 74, 92, 98, 100, 102, 120, 122])}
RASA = {c: i for i, c in enumerate(["_", " ", "!", '"', ",", ".", ":", "?", *"abcdehijklmnoprstuwz", "ã", "õ", "ĩ", "ŋ", "ũ", *"ɔɖəɛɟɡɪɲɳɾʂʃʈʊʋʌʰʲˈˌː", "\u0303", "ẽ"])}
# speaker, how much higher than its own voice: the learner's own lines and the whisper keep theirs
WHO = {"m": ("mother", 15, 1.0), "f": ("father", None, 1.0), "y": ("mother", 8, 1.12), "p": ("mother", 3, 1.08)}
_open = {}


def _session(name):
    import onnxruntime as ort
    if name not in _open: o = ort.SessionOptions(); o.intra_op_num_threads = 1; _open[name] = ort.InferenceSession(str(F / name), o, providers=["CPUExecutionProvider"])
    return _open[name]


def numbers(line, father):
    s = sounds.say(line); s += "" if s[-1] in ".?!" else "."
    if father: return [0] + [x for c in unicodedata.normalize("NFC", s) if c in RASA for x in (RASA[c], 0)]
    extra = {"ʰ": json.loads((F / "mother.onnx.json").read_text())["phoneme_id_map"]["ʰ"][0], "\u0303": json.loads((F / "mother.onnx.json").read_text())["phoneme_id_map"]["\u0303"][0]}
    return [1] + [x for c in unicodedata.normalize("NFD", s) if c in PIPER or c in extra for x in (0, PIPER.get(c, extra.get(c)))] + [0, 2]


def say(role, line):
    """The line as sound, and its rate."""
    name, speaker, higher = WHO[role]; father = name == "father"; n = numbers(line, father)
    feed = {"input": np.array([n]), "input_lengths": np.array([len(n)]), "scales": np.array([.667, 1, .8] if father else [.5, higher, .333], np.float32)}
    if speaker is not None: feed["sid"] = np.array([speaker])
    return _session("father-graph.onnx" if father else "mother.onnx").run(None, feed)[0].squeeze(), 24000 if father else 22050 * higher


def heard(x, rate):
    """What the listening model writes down. The model's own length for its answer is half of what it is, so every moment counts, as in the app."""
    if "asr" not in _open:
        import onnx_asr, onnxruntime as ort
        o = ort.SessionOptions(); o.intra_op_num_threads = 1; _open["asr"] = onnx_asr.load_model("nemo-conformer-ctc", str(F / "model"), quantization="int8", sess_options=o).asr; _open["pieces"] = cost.Pieces().all
    x = np.interp(np.arange(int(len(x) / rate * 16000)) / 16000, np.arange(len(x)) / rate, x); x = np.concatenate([np.zeros(4000), x / abs(x).max() * .5, np.zeros(4000)]).astype(np.float32)
    a, p = _open["asr"], _open["pieces"]; bands, n = a._preprocessor(x[None], np.array([len(x)], dtype=np.int64)); best = np.array(a._encode(bands, n)[0][0]).argmax(1)
    return "".join(p[i] for i, before in zip(best, [-1, *best]) if i != before and i < len(p)).replace("▁", " ").strip()


def apart(a, b):
    a, b = (cost.plain("".join(c for c in s if c not in " ।,?!."))for s in (a, b)); d = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        last, d[0] = d[0], i
        for j, y in enumerate(b, 1): last, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, last + (x != y))
    return d[-1] / max(len(a), 1)


def mp3(x, rate, path):
    with tempfile.NamedTemporaryFile(suffix=".wav") as t:
        with wave.open(t.name, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(int(rate)); w.writeframes((x / abs(x).max() * .8 * 32767).astype("<i2").tobytes())
        cut = "silenceremove=start_periods=1:start_threshold=-46dB:start_silence=0.05,areverse,silenceremove=start_periods=1:start_threshold=-46dB:start_silence=0.12,areverse"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", t.name, "-af", cut + ",loudnorm=I=-17:TP=-2,aresample=22050", "-ac", "1", "-b:a", "48k", path], check=True)


def best(job):
    role, line = job; np.random.seed(None); tries = [say(role, line) for _ in range(TRIES)]; wrong = [apart(line, heard(*t)) for t in tries]; mid = sorted(len(t[0]) for t in tries)[TRIES // 2]
    i = min(range(TRIES), key=lambda i: (round(wrong[i], 2), abs(len(tries[i][0]) - mid)))  # the clearest, and of those the one that's neither rushed nor dragged
    with tempfile.NamedTemporaryFile(suffix=".mp3") as t: mp3(*tries[i], t.name); return role, line, base64.b64encode(pathlib.Path(t.name).read_bytes()).decode(), wrong[i]


if __name__ == "__main__":
    if "--say" in sys.argv: want, to = json.loads(pathlib.Path(sys.argv[3]).read_text()), pathlib.Path(sys.argv[4])
    else: want, to = json.loads(subprocess.run(["node", str(ROOT / "tools/voice/lines.mjs")], capture_output=True, text=True, check=True).stdout), None
    have = json.loads(OUT.read_text(encoding="utf-8")) if OUT.exists() and not to else {}; jobs = [(r, t) for r in WHO for t in want.get(r, []) if to or t not in have.get(r, {})]; print(len(jobs), "lines to say", flush=True)
    with Pool(3) as pool:
        for n, (r, t, b, w) in enumerate(pool.imap(best, jobs)):
            if to: to.mkdir(parents=True, exist_ok=True); (to / f"{r}-{want[r].index(t) + 1}.mp3").write_bytes(base64.b64decode(b))
            else: have.setdefault(r, {})[t] = b; n % 20 or OUT.write_text(json.dumps(have, ensure_ascii=False, indent=0), encoding="utf-8")
            if w > .15 or to: print(r, t, "heard with", round(w * 100), "% of the letters wrong", flush=True)
    if not to: OUT.parent.mkdir(exist_ok=True); OUT.write_text(json.dumps(have, ensure_ascii=False, indent=0), encoding="utf-8"); print("done")
