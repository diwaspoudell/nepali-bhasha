"""The listening on recordings of real people, judged the way the app judges.

python3 tools/listening/real.py <folder> [--only 12]

Fetches three collections that download without an account into <folder>
(FLEURS Nepali test, OpenSLR SLR54 one of its sixteen zips, OpenSLR SLR43),
the model the way run.py does, and writes design/listening/real.json: counts
by collection, never one number over all of them. Costs already worked out
are kept in <folder>/real-costs.json, so the same command again gives the
same numbers. --only N does the first N recordings of each collection and
prints, writing nothing. Needs onnx-asr, onnxruntime, numpy and soundfile.
No recording is committed anywhere; they stay in <folder>.

Each recording's written words stand in for the line the learner was asked
for, with the limits as they are (cost.py). Four tests, each in quiet and
with three other people of the same collection behind it, 10 dB softer:

- right line: the words that were said, among 18 other sentences or phrases
  of a similar length from the same collection. Right, nothing, or another.
- wrong line let through: the same 18 others and one more, the words that
  were said not among the 19. How often does one of them pass?
- nearly right: the wanted line differs from what was said in one word, or
  only in the verb's ending. How often does it pass as right?
- the scene lines: the 19 learner lines in design/scenes/scenes.js, one of
  them wanted in turn. How often does a recording of something else pass?

Whether the model learned from a collection stands in design/listening/
REAL.md. In short: the IndicVoices paper says its model was trained only on
IndicVoices, and the released model's card names no training data at all,
so for these three it is "can't tell", and they are counted apart.
"""
import collections, datetime, hashlib, json, pathlib, random, re, sys
import tarfile, urllib.request, zipfile
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import cost as catching
import run as listening_run

ROOT = catching.ROOT
SEED = 20261225
CONDITIONS = ["quiet", "behind"]
TESTS = ["right", "wrong", "nearly", "scene"]

# name, where it downloads from, licence in its own words, whether the
# model learned from it (REAL.md has the pages behind each answer)
COLLECTIONS = {
    "fleurs": {
        "label": "FLEURS, Nepali test",
        "licence": "CC BY 4.0",
        "model_seen": "can't tell",
    },
    "slr54": {
        "label": "OpenSLR SLR54, one zip of sixteen",
        "licence": "Attribution-ShareAlike 4.0 International",
        "model_seen": "can't tell",
    },
    "slr43": {
        "label": "OpenSLR SLR43",
        "licence": "Attribution-ShareAlike 4.0 (CC BY-SA 4.0)",
        "model_seen": "can't tell",
    },
}
DOWNLOADS = [
    ("fleurs/test.tsv",
     "https://huggingface.co/datasets/google/fleurs/resolve/main/data/ne_np/test.tsv"),
    ("fleurs/test.tar.gz",
     "https://huggingface.co/datasets/google/fleurs/resolve/main/data/ne_np/audio/test.tar.gz"),
    ("slr54/utt_spk_text.tsv", "https://www.openslr.org/resources/54/utt_spk_text.tsv"),
    ("slr54/asr_nepali_0.zip", "https://www.openslr.org/resources/54/asr_nepali_0.zip"),
    ("slr43/ne_np_female.zip", "https://www.openslr.org/resources/43/ne_np_female.zip"),
]


def _whole(path):
    """A download that stopped early looks like a file; only trust one
    whose archive opens."""
    try:
        if path.suffix == ".zip":
            with zipfile.ZipFile(path) as z:
                return z.testzip() is None
        if path.name.endswith(".tar.gz"):
            with tarfile.open(path) as tar:
                return bool(tar.getmembers())
    except Exception:
        return False
    return path.exists() and path.stat().st_size > 0


def fetch(folder):
    for rel, address in DOWNLOADS:
        path = folder / rel
        if not _whole(path):
            path.parent.mkdir(parents=True, exist_ok=True)
            part = path.with_name(path.name + ".part")
            for attempt in range(3):
                print(f"fetching {address}", flush=True)
                urllib.request.urlretrieve(address, part)
                if _whole(part):
                    part.replace(path)
                    break
            else:
                raise SystemExit(f"{address} didn't download whole")
    fleurs = folder / "fleurs"
    if not (fleurs / "test").exists():
        with tarfile.open(fleurs / "test.tar.gz") as tar:
            tar.extractall(fleurs, filter="data")
    for rel in ["slr54/asr_nepali_0.zip", "slr43/ne_np_female.zip"]:
        path = folder / rel
        done = path.with_suffix(".done")
        if not done.exists():
            with zipfile.ZipFile(path) as z:
                z.extractall(path.parent)
            done.touch()


def clean(text):
    """Words the model could write: Devanagari, no digits, no Latin."""
    return bool(re.search(r"[ऀ-ॿ]", text)) and not re.search(r"[0-9०-९A-Za-z]", text)


def recordings(folder):
    """The recordings to judge, chosen the same way every time. Each is a
    dict: collection, id, speaker (or None), gender, text, path."""
    out = []
    # FLEURS test: a seeded sample of the clean recordings (the whole test
    # is long sentences, slow to judge and least like our lines). No
    # speaker labels; gender is given.
    fleurs = []
    for line in (folder / "fleurs/test.tsv").read_text(encoding="utf-8").splitlines():
        cols = line.split("\t")
        if len(cols) < 7 or not clean(cols[3]):
            continue
        path = folder / "fleurs/test" / cols[1]
        if path.exists():
            fleurs.append({"collection": "fleurs", "id": cols[1][:-4],
                           "speaker": None, "gender": cols[6].lower(),
                           "text": cols[3].strip(), "path": str(path)})
    random.Random(SEED + 1).shuffle(fleurs)
    out += sorted(fleurs[:240], key=lambda r: r["id"])
    # SLR54: from the one zip fetched, by length, so one-word and longer
    # phrases are there in numbers the collection itself is short of.
    have = {p.stem: p for p in (folder / "slr54").rglob("*.flac")}
    rows = []
    for line in (folder / "slr54/utt_spk_text.tsv").read_text(encoding="utf-8").splitlines():
        cols = line.split("\t")
        if len(cols) == 3 and cols[0] in have and clean(cols[2]):
            rows.append({"collection": "slr54", "id": cols[0], "speaker": cols[1],
                         "gender": "unknown", "text": cols[2].strip(),
                         "path": str(have[cols[0]])})
    rng = random.Random(SEED)
    by_length = collections.defaultdict(list)
    for row in sorted(rows, key=lambda r: r["id"]):
        by_length[min(len(row["text"].split()), 4)].append(row)
    for words, want in [(1, 9999), (2, 200), (3, 200), (4, 200)]:
        group = by_length[words][:]
        rng.shuffle(group)
        out += sorted(group[:want], key=lambda r: r["id"])
    # SLR43: women reading for text-to-speech, the same count from each.
    index = next((folder / "slr43").rglob("line_index.tsv"))
    wavs = {p.stem: p for p in (folder / "slr43").rglob("*.wav")}
    by_speaker = collections.defaultdict(list)
    for line in index.read_text(encoding="utf-8").splitlines():
        cols = line.split("\t")
        if len(cols) >= 2 and cols[0] in wavs and clean(cols[1]):
            by_speaker[cols[0].split("_")[1]].append(
                {"collection": "slr43", "id": cols[0],
                 "speaker": cols[0].split("_")[1], "gender": "female",
                 "text": cols[1].strip(), "path": str(wavs[cols[0]])})
    for speaker in sorted(by_speaker):
        group = sorted(by_speaker[speaker], key=lambda r: r["id"])
        rng.shuffle(group)
        out += sorted(group[:12], key=lambda r: r["id"])
    return out


def scene_lines():
    text = (ROOT / "design/scenes/scenes.js").read_text(encoding="utf-8")
    block = re.search(r"const L = \{(.*?)\n  \};", text, re.S).group(1)
    return re.findall(r': \["([^"]+)"', block)


def rng_for(recording):
    seed = hashlib.sha256(
        f"{SEED}/{recording['collection']}/{recording['id']}".encode()).digest()
    return random.Random(int.from_bytes(seed[:8], "big"))


ENDING_SWAPS = [("छु", "छौ"), ("छौ", "छु"), ("छन्", "छ"), ("छ", "छन्"),
                ("एँ", "यौ"), ("यौ", "एँ"), ("हुन्छ", "हुन्न"), ("हो", "हैन")]


def nearly_right(text, pool, rng):
    """The wanted line differs from what was said in one word, or only in
    the verb's ending: the mistake a learner makes. Returns (line, kind)."""
    words = text.split()
    for old, new in ENDING_SWAPS:
        if words[-1].strip("।?!,.") == old:
            return " ".join(words[:-1] + [new]), "verb ending"
    for old, new in ENDING_SWAPS[:6]:
        if words[-1].endswith(old) and len(words[-1]) > len(old):
            return " ".join(words[:-1] + [words[-1][:-len(old)] + new]), "verb ending"
    # one word changed for another word of about the same length
    at = rng.randrange(len(words))
    choices = sorted({w for t in pool for w in t.split()
                      if abs(len(w) - len(words[at])) <= 2
                      and catching.plain(w) != catching.plain(words[at])})
    if not choices:
        return None, None
    changed = words[:]
    changed[at] = rng.choice(choices)
    return " ".join(changed), "one word"


def candidates(recording, pool):
    """The 18 others of a similar length, one more for the wrong-line test,
    and the nearly-right line. Deterministic for each recording."""
    rng = rng_for(recording)
    words = len(recording["text"].split())
    mine = catching.plain(recording["text"])
    similar = []
    for spread in range(0, 100):
        similar = [t for t in pool
                   if abs(len(t.split()) - words) <= spread
                   and catching.plain(t) != mine]
        if len(similar) >= 19:
            break
    others = rng.sample(sorted(similar), 19)
    nearly, kind = nearly_right(recording["text"], pool, rng)
    return others, nearly, kind


def background(recording, all_recordings):
    """Three other people of the same collection, to stand behind it."""
    rng = rng_for(recording)
    pool = [r for r in all_recordings
            if r["collection"] == recording["collection"]
            and r["id"] != recording["id"]
            and (recording["speaker"] is None
                 or r["speaker"] != recording["speaker"])]
    return [r["path"] for r in rng.sample(sorted(pool, key=lambda r: r["id"]), 3)]


_asr = _pieces = None


def _start(folder):
    global _asr, _pieces
    import onnx_asr
    _asr = onnx_asr.load_model("nemo-conformer-ctc", str(pathlib.Path(folder) / "model"),
                               quantization="int8").asr
    _pieces = catching.Pieces()


def _audio(path):
    import soundfile
    x, rate = soundfile.read(path, dtype="float32", always_2d=True)
    x = x.mean(axis=1)
    if rate != 16000:
        at = np.arange(0, len(x), rate / 16000)
        x = np.interp(at, np.arange(len(x)), x).astype(np.float32)
    return x


def _heard(job):
    """One recording in quiet and with voices behind, and what every line
    it could be costs in each. 0.3 s of silence on both ends, as in 006;
    the voices behind together are 10 dB softer than the recording."""
    recording, lines, behind_paths = job
    x = _audio(recording["path"])
    pad = np.zeros(4800, dtype=np.float32)
    quiet = np.concatenate([pad, x, pad])
    behind = np.zeros(len(quiet), dtype=np.float32)
    for path in behind_paths:
        other = _audio(path)
        behind[:min(len(other), len(behind))] += other[:len(behind)]
    rms = lambda v: float(np.sqrt((v.astype(np.float64) ** 2).mean())) or 1.0
    behind *= rms(x) / (rms(behind[len(pad):len(pad) + len(x)]) * np.sqrt(10))
    heard = {}
    for condition, sound in [("quiet", quiet), ("behind", quiet + behind)]:
        bands, n = _asr._preprocessor(sound[None], np.array([len(sound)], dtype=np.int64))
        logs, _ = _asr._encode(bands, n)
        logs = np.array(logs[0], dtype=np.float64)
        trace = catching.Trace(logs, pieces=len(_pieces.all) + 1)
        costs = {}
        for line in lines:
            c = catching.cost(line, trace, _pieces)
            if c is not None:
                costs[line] = [round(c[0], 4), round(c[1], 4)]
        said, previous = [], -1
        for piece in logs.argmax(axis=1):
            if piece != previous and piece < len(_pieces.all):
                said.append(_pieces.all[piece])
            previous = piece
        heard[condition] = {"silence": round(trace.silence, 4),
                            "said": "".join(said).replace("▁", " ").strip(),
                            "costs": costs}
    return f"{recording['collection']}/{recording['id']}", heard


def judge(heard, wanted, among, pieces):
    costs = {line: tuple(v) for line, v in heard["costs"].items()
             if line == wanted or line in among}
    trace = catching.Trace(np.empty((0, len(pieces.all) + 1)), pieces=len(pieces.all) + 1)
    trace.moments, trace.silence = 1, heard["silence"]
    return catching.judge(trace, wanted, among, pieces, costs=costs)


def _spread(examples, keep=200):
    ordered = sorted(examples, key=lambda e: (e["collection"], e["condition"],
                                              e["test"], e["said"],
                                              e["passed_as"]))
    if len(ordered) <= keep:
        return ordered
    step = len(ordered) / keep
    return [ordered[int(i * step)] for i in range(keep)]


def length_group(text):
    words = len(text.split())
    return "1 word" if words == 1 else "2-3 words" if words <= 3 else "more words"


def main():
    folder = pathlib.Path(sys.argv[1])
    only = int(sys.argv[sys.argv.index("--only") + 1]) if "--only" in sys.argv else None
    folder.mkdir(parents=True, exist_ok=True)
    fetch(folder)
    scenes = scene_lines()
    assert len(scenes) == 19, scenes
    chosen = recordings(folder)
    pools = {}
    for name in COLLECTIONS:
        pools[name] = sorted({r["text"] for r in chosen if r["collection"] == name})
    if only:
        chosen = [r for name in COLLECTIONS
                  for r in [x for x in chosen if x["collection"] == name][:only]]
    everyone = recordings(folder) if only else chosen
    plans = {}
    for i, recording in enumerate(chosen):
        others, nearly, kind = candidates(recording, pools[recording["collection"]])
        lines = sorted({recording["text"], nearly, *others, *scenes} - {None})
        plans[f"{recording['collection']}/{recording['id']}"] = {
            "recording": recording, "others": others, "nearly": nearly,
            "nearly_kind": kind, "scene_wanted": scenes[i % len(scenes)],
            "lines": lines,
            "behind": background(recording, everyone),
        }
    cache_path = folder / "real-costs.json"
    cache = {} if only else (json.loads(cache_path.read_text(encoding="utf-8"))
                             if cache_path.exists() else {})
    # a line with no cost cannot be said in that time; remember which lines
    # were asked, so a missing cost is not asked again for ever
    todo = [key for key, plan in plans.items()
            if key not in cache
            or cache[key].get("lines") != plan["lines"]]
    if todo:
        listening_run._model(folder)
        jobs = [(plans[key]["recording"], plans[key]["lines"], plans[key]["behind"])
                for key in todo]
        with Pool(4, initializer=_start, initargs=(str(folder),)) as pool:
            for i, (key, heard) in enumerate(pool.imap_unordered(_heard, jobs, chunksize=1), 1):
                heard["lines"] = plans[key]["lines"]
                cache[key] = heard
                if i % 64 == 0 or i == len(jobs):
                    print(f"{i} of {len(jobs)} recordings heard", flush=True)
                    if not only:
                        cache_path.write_text(json.dumps(cache, ensure_ascii=False),
                                              encoding="utf-8")
    pieces = catching.Pieces()
    counts = collections.defaultdict(collections.Counter)
    examples = []
    for key in sorted(plans):
        plan, recording = plans[key], plans[key]["recording"]
        for condition in CONDITIONS:
            heard = cache[key][condition]
            answers = {
                "right": judge(heard, recording["text"], plan["others"][:18], pieces),
                "wrong": judge(heard, plan["others"][0],
                               plan["others"][1:], pieces),
            }
            # the scene test is a recording of something else: one that
            # really says a scene line doesn't count in it
            if catching.plain(recording["text"].strip("।?!,. ")) not in {
                    catching.plain(s.strip("।?!,. ")) for s in scenes}:
                answers["scene"] = judge(
                    heard, plan["scene_wanted"],
                    [s for s in scenes if s != plan["scene_wanted"]], pieces)
            if plan["nearly"]:
                answers["nearly"] = judge(heard, plan["nearly"],
                                          plan["others"][:18], pieces)
            for test, (answer, other, _clearly) in answers.items():
                passed = answer != "nothing"
                outcome = answer if test == "right" else (
                    "passed" if passed else "nothing")
                for group in [recording["collection"],
                              f"{recording['collection']} / {length_group(recording['text'])}",
                              f"{recording['collection']} / {recording['gender']}"]:
                    counts[(group, condition, test)][outcome] += 1
                    counts[(group, condition, test)]["of"] += 1
                if test == "nearly":
                    counts[(recording["collection"], condition,
                            f"nearly ({plan['nearly_kind']})")][outcome] += 1
                    counts[(recording["collection"], condition,
                            f"nearly ({plan['nearly_kind']})")]["of"] += 1
                if test in ("wrong", "scene") and passed:
                    examples.append({
                        "collection": recording["collection"], "condition": condition,
                        "test": test, "said": recording["text"],
                        "passed_as": other if answer == "other" else
                        (plan["others"][0] if test == "wrong" else plan["scene_wanted"]),
                        "heard_as": heard["said"]})
            if only:
                print(key, condition, recording["text"], "->",
                      {t: a[0] for t, a in answers.items()}, "|", heard["said"])
    if only:
        return
    speakers = {name: len({r["speaker"] for r in chosen
                           if r["collection"] == name and r["speaker"]})
                for name in COLLECTIONS}
    _, digest = listening_run._model(folder)
    results = {
        "made": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC"),
        "model_sha256": digest,
        "limits": {"wanted": catching.LIMIT, "others": catching.LIMIT_FOR_OTHERS},
        "collections": {name: dict(info,
                                   recordings=sum(1 for r in chosen
                                                  if r["collection"] == name),
                                   speakers_labelled=speakers[name])
                        for name, info in COLLECTIONS.items()},
        "counts": {f"{group} / {condition} / {test}": dict(counter)
                   for (group, condition, test), counter in sorted(counts.items())},
        # a spread over collections, conditions and tests, not the first
        # 200 in plan order, and the same spread every run
        "wrong_lines_that_passed": _spread(examples),
    }
    out = ROOT / "design/listening/real.json"
    out.write_text(json.dumps(results, ensure_ascii=False, indent=1), encoding="utf-8")
    for name, info in results["collections"].items():
        print(name, info["recordings"], "recordings,",
              info["speakers_labelled"], "labelled speakers")
    for condition in CONDITIONS:
        for name in COLLECTIONS:
            row = []
            for test in TESTS:
                c = counts[(name, condition, test)]
                key = "right" if test == "right" else "passed"
                row.append(f"{test} {c[key]}/{c['of']}")
            print(name, condition, ", ".join(row))
    print(f"-> {out} ({out.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
