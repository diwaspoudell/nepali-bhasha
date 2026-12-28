"""The listening on stretches of fluent, free talk by real people.

python3 tools/listening/free.py <folder> [--only 12]

Fetches into <folder>, without an account, four open archives of AI4Bharat's
IndicVoices Nepali (CC BY 4.0; the full-length archives its dataset card
links to) and one piano track (Kevin MacLeod, CC BY 3.0), runs the model
the way run.py does, and writes design/meaning/VOICES.md. No sound is
committed anywhere; it stays in <folder>. Results already worked out are
kept in <folder>/free-cache.json, so the same command again gives the same
numbers. --only N hears the first N stretches again from the sound and
prints, writing nothing: the same answers again is the check.
Needs onnx-asr, onnxruntime, numpy and soundfile.

The stretches are the human-written verbatim segments of the extempore
(answering a prompt, no script) and conversation recordings, 1 to 8
seconds each, picked the same way every time with a cap per speaker.
Each stretch is heard in one of three conditions, counted apart: as
recorded (quiet), with piano music under it 15 dB softer than the voice,
and with another person's stretch at the same loudness at the same time
(two people at once). The last two are made here, not found; VOICES.md
says so. How much is right is counted by letter and by word against the
verbatim words a person wrote, with the app's own spelling folding
(cost.plain) and also without it.

Whether the model learned from IndicVoices: AI4Bharat's IndicConformer
was trained on IndicVoices, so yes, it may have learned from these very
recordings. The numbers are a floor for free talk, not a blind test.
"""
import collections, datetime, hashlib, json, pathlib, random, re, sys
import tarfile, urllib.request
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import cost as catching
import run as listening_run

ROOT = catching.ROOT
SEED = 20261226
ARCHIVES = ["v1_Nepali_valid", "v2_Nepali_valid", "v3_Nepali_valid",
            "v5_Nepali_train"]
BASE = "https://iv-release.objectstore.e2enetworks.net/dmu_release"
MUSIC = ("music.mp3",
         "https://incompetech.com/music/royalty-free/mp3-royaltyfree/"
         "Meditation%20Impromptu%2002.mp3")
CONDITIONS = ["quiet", "music", "two"]
WANT = 360          # stretches in all, a third in each condition
PER_SPEAKER = 20    # at most this many stretches from one person

# A stretch that answers one of the 19 scene moments, or a near one, is
# marked with its turn and kind. Narrow patterns on the written words,
# read by eye in VOICES.md; they mark, they do not judge.
TURNS = [
    ("namaste", "hello", r"^नमस्ते"),
    ("helo", "hello", r"^हेलो"),
    ("well", "fine", r"सन्चै (छ|छु|हुनुहुन्छ)|ठिकै छ|सबै ठिक"),
    ("ate", "yes", r"खाना खा(एँ|यो|इसक)"),
    ("ate", "notyet", r"खाना खा(एको|को) छैन|अहिलेसम्म खा(एको|को) छैन"),
    ("eat", "ok", r"^(हुन्छ|हस्|ल)([ ,।]|$)"),
    ("more", "no", r"पुग्यो|अघाएँ|पेट भरियो"),
    ("speak", "learning", r"नेपाली (सिक्दै|सिकिरहेको|सिक्न)"),
    ("ill", "care", r"औषधि खा|आराम गर|डाक्टर"),
    ("tea", "thing", r"(यो|त्यो) चिया"),
]


def fetch(folder):
    for name in ARCHIVES:
        path = folder / f"{name}.tgz"
        if not path.exists() or path.stat().st_size == 0:
            print(f"fetching {BASE}/{name}.tgz", flush=True)
            urllib.request.urlretrieve(f"{BASE}/{name}.tgz", path)
        done = folder / name
        if not (done / ".done").exists():
            done.mkdir(parents=True, exist_ok=True)
            with tarfile.open(path) as tar:
                tar.extractall(done, filter="data")
            (done / ".done").touch()
    name, address = MUSIC
    if not (folder / name).exists():
        print(f"fetching {address}", flush=True)
        urllib.request.urlretrieve(address, folder / name)


def clean(text):
    """Words the model could write: Devanagari, no digits, no Latin, no
    transcriber's tags like <uhh> or <laughter>."""
    return (bool(re.search(r"[ऀ-ॿ]", text))
            and not re.search(r"[0-9०-९A-Za-z<>]", text))


def pool(folder):
    """Every stretch that could be taken, the same list every time."""
    out = []
    for name in ARCHIVES:
        for meta in sorted((folder / name).rglob("*.json")):
            d = json.loads(meta.read_text(encoding="utf-8"))
            if d.get("scenario") not in ("Extempore", "Conversation"):
                continue
            wav = meta.with_suffix(".wav")
            if not wav.exists():
                continue
            for seg in d["verbatim"]:
                seconds = seg["end"] - seg["start"]
                text = seg["text"].strip()
                if 1.0 <= seconds <= 8.0 and clean(text):
                    out.append({
                        "id": f"{name}/{wav.stem}@{seg['start']:.2f}",
                        "archive": name, "file": str(wav),
                        "start": seg["start"], "end": seg["end"],
                        "speaker": d["speaker_id"], "gender": d["gender"],
                        "scenario": d["scenario"], "text": text,
                    })
    return sorted(out, key=lambda s: s["id"])


def choose(stretches):
    """WANT stretches, round-robin over speakers so nobody dominates,
    then a condition for each, all by a fixed seed."""
    rng = random.Random(SEED)
    by_speaker = collections.defaultdict(list)
    for s in stretches:
        by_speaker[s["speaker"]].append(s)
    for group in by_speaker.values():
        rng.shuffle(group)
    speakers = sorted(by_speaker)
    rng.shuffle(speakers)
    chosen, taken = [], collections.Counter()
    while len(chosen) < WANT:
        progressed = False
        for speaker in speakers:
            if len(chosen) >= WANT:
                break
            if taken[speaker] < min(PER_SPEAKER, len(by_speaker[speaker])):
                chosen.append(by_speaker[speaker][taken[speaker]])
                taken[speaker] += 1
                progressed = True
        if not progressed:
            break
    conditions = [CONDITIONS[i % 3] for i in range(len(chosen))]
    rng.shuffle(conditions)
    for stretch, condition in zip(chosen, conditions):
        stretch["condition"] = condition
        stretch["turn"] = next(
            ({"turn": turn, "kind": kind} for turn, kind, pattern in TURNS
             if re.search(pattern, stretch["text"])), None)
    return chosen


def _audio(path, start=None, end=None):
    import soundfile
    x, rate = soundfile.read(path, dtype="float32", always_2d=True)
    x = x.mean(axis=1)
    if start is not None:
        x = x[int(start * rate):int(end * rate)]
    if rate != 16000:
        at = np.arange(0, len(x), rate / 16000)
        x = np.interp(at, np.arange(len(x)), x).astype(np.float32)
    return x


def _rms(x):
    return float(np.sqrt((x.astype(np.float64) ** 2).mean())) or 1.0


_asr = _pieces = _music = None


def _start(folder):
    global _asr, _pieces, _music
    import onnx_asr
    _asr = onnx_asr.load_model("nemo-conformer-ctc",
                               str(pathlib.Path(folder) / "model"),
                               quantization="int8").asr
    _pieces = catching.Pieces()
    _music = _audio(str(pathlib.Path(folder) / MUSIC[0]))


def _heard(job):
    """One stretch through the model in its condition. 0.3 s of silence on
    both ends, as in 006 and 013."""
    stretch, other = job
    x = _audio(stretch["file"], stretch["start"], stretch["end"])
    pad = np.zeros(4800, dtype=np.float32)
    sound = np.concatenate([pad, x, pad])
    if stretch["condition"] == "music":
        seed = int.from_bytes(hashlib.sha256(
            stretch["id"].encode()).digest()[:8], "big")
        at = seed % max(1, len(_music) - len(sound))
        bed = _music[at:at + len(sound)]
        sound = sound + bed * (_rms(x) / (_rms(bed) * 10 ** (15 / 20)))
    elif stretch["condition"] == "two":
        y = _audio(other["file"], other["start"], other["end"])
        behind = np.zeros(len(sound), dtype=np.float32)
        behind[:min(len(y), len(behind))] += y[:len(behind)]
        sound = sound + behind * (_rms(x) / _rms(y))
    bands, n = _asr._preprocessor(sound[None],
                                  np.array([len(sound)], dtype=np.int64))
    logs, _ = _asr._encode(bands, n)
    logs = np.array(logs[0], dtype=np.float64)
    said, previous = [], -1
    for piece in logs.argmax(axis=1):
        if piece != previous and piece < len(_pieces.all):
            said.append(_pieces.all[piece])
        previous = piece
    return stretch["id"], "".join(said).replace("▁", " ").strip()


def bare(text, fold):
    text = re.sub(r"[।?!,.ऽ॥:;\"'()\[\]–—-]", " ", text)
    text = re.sub(r"\s+", " ", text).strip()
    return catching.plain(text) if fold else text


def distance(a, b):
    """Levenshtein distance between two lists (letters or words)."""
    row = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        new = [i]
        for j, y in enumerate(b, 1):
            new.append(min(row[j] + 1, new[-1] + 1, row[j - 1] + (x != y)))
        row = new
    return row[-1]


def score(stretches, heard):
    """Counts by group: stretches, exact, letter and word errors and
    totals, folded and raw."""
    groups = collections.defaultdict(collections.Counter)
    for s in stretches:
        said = heard[s["id"]]
        for fold in (True, False):
            ref, hyp = bare(s["text"], fold), bare(said, fold)
            tag = "" if fold else " raw"
            for group in ("all", s["condition"], s["scenario"].lower(),
                          f"{s['condition']} / {s['scenario'].lower()}",
                          s["gender"].lower()):
                g = groups[group + tag]
                if fold:
                    g["of"] += 1
                    g["exact"] += ref == hyp
                    g["seconds"] += round(s["end"] - s["start"])
                g["letters"] += len(ref.replace(" ", ""))
                g["letter_errors"] += distance(list(ref.replace(" ", "")),
                                                list(hyp.replace(" ", "")))
                g["words"] += len(ref.split())
                g["word_errors"] += distance(ref.split(), hyp.split())
    return groups


def pct(errors, of):
    return f"{100 * errors / of:.1f}%" if of else "—"


def main():
    folder = pathlib.Path(sys.argv[1])
    only = int(sys.argv[sys.argv.index("--only") + 1]) if "--only" in sys.argv else None
    folder.mkdir(parents=True, exist_ok=True)
    fetch(folder)
    everyone = pool(folder)
    stretches = choose(everyone)
    rng = random.Random(SEED + 1)
    others = {}
    for s in stretches:
        if s["condition"] == "two":
            pool_other = [o for o in everyone if o["speaker"] != s["speaker"]]
            others[s["id"]] = pool_other[rng.randrange(len(pool_other))]
    todo = stretches[:only] if only else stretches
    cache_path = folder / "free-cache.json"
    cache = {} if only else (json.loads(cache_path.read_text(encoding="utf-8"))
                             if cache_path.exists() else {})
    missing = [s for s in todo if s["id"] not in cache]
    if missing:
        listening_run._model(folder)
        jobs = [(s, others.get(s["id"])) for s in missing]
        with Pool(4, initializer=_start, initargs=(str(folder),)) as pool_:
            for i, (id_, said) in enumerate(
                    pool_.imap_unordered(_heard, jobs, chunksize=8), 1):
                cache[id_] = said
                if i % 60 == 0 or i == len(jobs):
                    print(f"{i} of {len(jobs)} stretches heard", flush=True)
                    if not only:
                        cache_path.write_text(
                            json.dumps(cache, ensure_ascii=False),
                            encoding="utf-8")
    if only:
        for s in todo:
            print(s["condition"], s["scenario"], f"{s['end']-s['start']:.1f}s",
                  "| written:", s["text"], "| heard:", cache[s["id"]])
        groups = score(todo, cache)
        g = groups["all"]
        print(f"{g['of']} stretches, {g['exact']} exact, letters "
              f"{pct(g['letter_errors'], g['letters'])} wrong, words "
              f"{pct(g['word_errors'], g['words'])} wrong")
        return

    groups = score(stretches, cache)
    speakers = {s["speaker"] for s in stretches}
    _, digest = listening_run._model(folder)
    detail = {"made": datetime.datetime.now(datetime.timezone.utc)
              .strftime("%Y-%m-%d %H:%M UTC"),
              "model_sha256": digest,
              "stretches": [dict(s, said=cache[s["id"]]) for s in stretches],
              "groups": {k: dict(v) for k, v in sorted(groups.items())}}
    (folder / "free-results.json").write_text(
        json.dumps(detail, ensure_ascii=False, indent=1), encoding="utf-8")

    def row(label, key):
        g, raw = groups[key], groups[key + " raw"]
        return (f"| {label} | {g['of']} | {g['exact']} | "
                f"{pct(g['letter_errors'], g['letters'])} | "
                f"{pct(g['word_errors'], g['words'])} | "
                f"{pct(raw['letter_errors'], raw['letters'])} | "
                f"{pct(raw['word_errors'], raw['words'])} |")

    marked = [s for s in stretches if s["turn"]]
    lines = [
        "# Real voices: free talk, heard by the listening",
        "",
        f"Made {detail['made']} by `tools/listening/free.py`. "
        f"{len(stretches)} stretches of 1 to 8 seconds "
        f"({groups['all']['seconds']} seconds in all) of fluent, free talk "
        f"by {len(speakers)} people, each heard once, in one of three "
        "conditions. What the model wrote down (\"said\") is scored by "
        "letter and by word against the verbatim words a person wrote. "
        "No sound is in this repository; it stays in the folder the "
        "command was given.",
        "",
        "## Where the voices come from",
        "",
        "- **IndicVoices, Nepali** (AI4Bharat), Creative Commons "
        "Attribution 4.0. The full-length archives its dataset card links "
        "to, fetched without an account: " +
        ", ".join(f"`{BASE}/{a}.tgz`" for a in ARCHIVES) + ". "
        "Extempore recordings (answering a prompt, no script) and "
        "conversation recordings only; read speech is left out. "
        "**The model may have learned from this**: AI4Bharat's "
        "IndicConformer was trained on IndicVoices, so these numbers are "
        "a floor for free talk, not a blind test.",
        "- **Music**: \"Meditation Impromptu 02\", Kevin MacLeod "
        "(incompetech.com), Creative Commons Attribution 3.0, mixed under "
        "the voice 15 dB softer. Made here, not found in the recording.",
        "- **Two people at once**: another person's stretch from the same "
        "collection at the same loudness, mixed here. Made, not found.",
        "- A podcast's own public feed (the Sushant Pradhan Podcast, "
        "Podbean) was looked at and not used: it carries no transcript, "
        "so there are no human-written words to score against, and "
        "scoring against another model's words would not be the test "
        "asked for. It needs the owner, or a transcript, to go further.",
        "",
        "## How much is right",
        "",
        "\"Wrong\" is errors over the written total (substitutions, "
        "insertions and deletions). Folded counts the app's own spelling "
        "folding (`cost.plain`: long and short i and u, the three s, the "
        "nasal mark) as the same; raw does not. Punctuation and the danda "
        "are dropped in both.",
        "",
        "| | stretches | exact | letters wrong, folded | words wrong, "
        "folded | letters wrong, raw | words wrong, raw |",
        "| --- | ---: | ---: | ---: | ---: | ---: | ---: |",
        row("all", "all"),
        row("quiet, as recorded", "quiet"),
        row("music under it", "music"),
        row("two people at once", "two"),
        row("extempore", "extempore"),
        row("conversation", "conversation"),
        row("quiet / extempore", "quiet / extempore"),
        row("quiet / conversation", "quiet / conversation"),
        row("music / extempore", "music / extempore"),
        row("music / conversation", "music / conversation"),
        row("two / extempore", "two / extempore"),
        row("two / conversation", "two / conversation"),
        row("women", "female"),
        row("men", "male"),
        row("gender marked other", "other"),
        "",
        f"Speakers: {len(speakers)} people, at most {PER_SPEAKER} "
        "stretches from one person. Stretches by archive: " +
        ", ".join(f"{a} {n}" for a, n in sorted(
            collections.Counter(s["archive"] for s in stretches).items())) +
        ".",
        "",
        "## Stretches that answer a scene moment",
        "",
        f"{len(marked)} of the {len(stretches)} stretches answer one of "
        "the 19 moments, or a near one, by the written words. Marked by "
        "narrow patterns in `free.py` and read by eye here; the archive, "
        "file and second say where to hear each one.",
        "",
        "| turn | kind | condition | where | written | heard |",
        "| --- | --- | --- | --- | --- | --- |",
    ]
    for s in sorted(marked, key=lambda s: (s["turn"]["turn"], s["id"])):
        lines.append(
            f"| {s['turn']['turn']} | {s['turn']['kind']} | "
            f"{s['condition']} | {s['id']} | {s['text']} | "
            f"{cache[s['id']]} |")
    lines += [
        "",
        "## What this does not show",
        "",
        "- Nobody here is a learner, nobody has an English accent, and "
        "the speakers are Nepali speakers in India (IndicVoices records "
        "in Indian districts), not relatives on a phone call from Nepal.",
        "- The music and the second voice are mixed in here at fixed "
        "levels; a real room, a television or a family talking over "
        "each other will differ.",
        "- The written words are a transcriber's verbatim, unchecked by "
        "anyone here; where the model and the transcriber disagree, "
        "either can be the one that's wrong.",
        f"- Model: the file `ci/model.sh` names, sha256 `{digest}`. "
        "The same command again gives the same numbers; "
        "`--only 12` hears the first twelve again from the sound.",
        "",
    ]
    out = ROOT / "design/meaning/VOICES.md"
    out.write_text("\n".join(lines), encoding="utf-8")
    g = groups["all"]
    print(f"{g['of']} stretches by {len(speakers)} people, {g['exact']} "
          f"exact, letters {pct(g['letter_errors'], g['letters'])} wrong, "
          f"words {pct(g['word_errors'], g['words'])} wrong (folded)")
    for condition in CONDITIONS:
        g = groups[condition]
        print(condition, f"{g['of']} stretches, letters "
              f"{pct(g['letter_errors'], g['letters'])} wrong, words "
              f"{pct(g['word_errors'], g['words'])} wrong")
    print(f"-> {out}")


if __name__ == "__main__":
    main()
