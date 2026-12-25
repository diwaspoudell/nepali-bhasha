"""The listening model on each recording voices.py made, judged the way the
app judges: was it the line asked for, another line, or nothing? Each line is
judged against all lines of its unit and the units before it. Writes
design/listening/results.json.

python3 tools/listening/run.py <folder> [--only 20]

Needs onnx-asr, onnxruntime and numpy. The model is fetched into
<folder>/model with the address and hash in ci/model.sh, and checked against
that hash; vocab.txt comes from the same place. Costs already worked out are
kept in <folder>/costs.json, so running it again only does what is new.
--only N does the first N recordings again from the sound and prints the
answers, writing nothing: the same answers again is the check."""
import collections, datetime, hashlib, json, pathlib, re, sys, urllib.request, wave
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import cost as catching
import lines as course_lines

ROOT = course_lines.ROOT
KINDS = ["nepali-quiet", "nepali-loud", "english-quiet", "english-loud"]
_asr = _pieces = None


def _model(folder):
    """The model ci/model.sh names, fetched and checked by its hash."""
    script = (ROOT / "ci/model.sh").read_text(encoding="utf-8")
    found = re.search(r"get App/Resources/Listening/nepali\.onnx ([0-9a-f]{64}) \\\n\s+(\S+)", script)
    digest, address = found.group(1), found.group(2)
    model_dir = folder / "model"
    model_dir.mkdir(parents=True, exist_ok=True)
    model = model_dir / "model.int8.onnx"
    if not model.exists() or hashlib.sha256(model.read_bytes()).hexdigest() != digest:
        urllib.request.urlretrieve(address, model)
    if hashlib.sha256(model.read_bytes()).hexdigest() != digest:
        raise SystemExit(f"{model} isn't the file ci/model.sh expects")
    vocab = model_dir / "vocab.txt"
    if not vocab.exists():
        urllib.request.urlretrieve(address.rsplit("/", 1)[0] + "/vocab.txt", vocab)
    return model_dir, digest


def _start(folder):
    global _asr, _pieces
    import onnx_asr
    _asr = onnx_asr.load_model("nemo-conformer-ctc", str(pathlib.Path(folder) / "model"),
                               quantization="int8").asr
    _pieces = catching.Pieces()


def _heard(job):
    """One recording through the model, and what every line it could be costs.
    The model's own length for its answer counts a subsampling this model
    doesn't have, so the moments are the answer's own length, as in the app."""
    folder, recording, candidates = job
    with wave.open(str(pathlib.Path(folder) / recording["file"]), "rb") as wav:
        x = np.frombuffer(wav.readframes(wav.getnframes()), dtype="<i2").astype(np.float32) / 32768
    bands, n = _asr._preprocessor(x[None], np.array([len(x)], dtype=np.int64))
    logs, _ = _asr._encode(bands, n)
    logs = np.array(logs[0], dtype=np.float64)
    trace = catching.Trace(logs, pieces=len(_pieces.all) + 1)
    costs = {}
    for line in candidates:
        c = catching.cost(line, trace, _pieces)
        if c is not None:
            costs[line] = [round(c[0], 4), round(c[1], 4)]
    # what it would write down, greedily, for looking at by eye
    said, previous = [], -1
    for piece in logs.argmax(axis=1):
        if piece != previous and piece < len(_pieces.all):
            said.append(_pieces.all[piece])
        previous = piece
    return recording["file"], {"silence": round(trace.silence, 4),
                                "said": "".join(said).replace("▁", " ").strip(),
                                "costs": costs}


def _judge(entry, recording, heard, candidates, pieces):
    costs = {line: tuple(v) for line, v in heard["costs"].items() if line in candidates}
    trace = catching.Trace(np.empty((0, len(pieces.all) + 1)), pieces=len(pieces.all) + 1)
    trace.moments, trace.silence = 1, heard["silence"]
    answer, other, clearly = catching.judge(trace, entry["ne"], candidates, pieces, costs=costs)
    ranked = sorted(costs.items(), key=lambda kv: (kv[1][0], kv[0]))
    return {"unit": entry["unit"], "ne": entry["ne"], "file": recording["file"],
            "voice": recording["voice"], "speaker": recording["speaker"],
            "speed": recording["speed"], "loud": recording["loud"],
            "answer": answer, "other": other, "clearly": clearly,
            "said": heard["said"], "silence": heard["silence"],
            "mine": costs.get(entry["ne"]),
            "best": [ranked[0][0], ranked[0][1][0], ranked[0][1][1]] if ranked else None}


def main():
    folder = pathlib.Path(sys.argv[1])
    only = int(sys.argv[sys.argv.index("--only") + 1]) if "--only" in sys.argv else None
    manifest = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    entries = course_lines.entries()
    pieces = catching.Pieces()
    candidates = {unit: set(course_lines.candidates(unit))
                  for unit in range(1, max(e["unit"] for e in entries) + 1)}
    first_unit, last_unit = {}, {}
    for entry in entries:
        first_unit.setdefault(entry["ne"], entry["unit"])
        last_unit[entry["ne"]] = entry["unit"]

    recordings = manifest["recordings"][:only] if only else manifest["recordings"]
    cache_path = folder / "costs.json"
    cache = {} if only else (json.loads(cache_path.read_text(encoding="utf-8"))
                             if cache_path.exists() else {})
    todo = [r for r in recordings if r["file"] not in cache]
    if todo:
        _model(folder)
        jobs = [(str(folder), r, sorted(candidates[last_unit[r["ne"]]])) for r in todo]
        with Pool(4, initializer=_start, initargs=(str(folder),)) as pool:
            for i, (file, heard) in enumerate(pool.imap_unordered(_heard, jobs, chunksize=16), 1):
                cache[file] = heard
                if i % 512 == 0 or i == len(jobs):
                    print(f"{i} of {len(jobs)} recordings heard", flush=True)
                    if not only:
                        cache_path.write_text(json.dumps(cache, ensure_ascii=False),
                                              encoding="utf-8")

    if only:
        counts = collections.Counter()
        for recording in recordings:
            entry = {"unit": first_unit[recording["ne"]], "ne": recording["ne"]}
            answer = _judge(entry, recording, cache[recording["file"]],
                            candidates[entry["unit"]], pieces)
            counts[answer["answer"]] += 1
            print(recording["file"], recording["ne"], "->", answer["answer"],
                  answer["other"] or "")
        print(dict(counts))
        return

    by_line = collections.defaultdict(list)
    for recording in manifest["recordings"]:
        by_line[recording["ne"]].append(recording)
    # the app judges against the say lines only (Course.lines(upTo:)), a
    # narrower set than this run's; those totals too, for comparison
    say_candidates = {}
    for unit in candidates:
        say_candidates[unit] = {e["ne"] for e in entries
                                if e["unit"] <= unit and "say" in e["sources"]}
    app_totals = {kind: collections.Counter() for kind in KINDS}
    answers, line_results = [], []
    totals = {kind: collections.Counter() for kind in KINDS}
    for entry in entries:
        kinds = {}
        for kind in KINDS:
            kinds[kind] = {"right": 0, "nothing": 0, "other": {}, "of": 0}
        speeds = {}
        for recording in by_line[entry["ne"]]:
            answer = _judge(entry, recording, cache[recording["file"]],
                            candidates[entry["unit"]], pieces)
            answers.append(answer)
            kind = f"{recording['voice']}-{'loud' if recording['loud'] else 'quiet'}"
            if entry["ne"] in say_candidates[entry["unit"]]:
                app_answer = _judge(entry, recording, cache[recording["file"]],
                                    say_candidates[entry["unit"]], pieces)
                app_totals[kind][app_answer["answer"]] += 1
                app_totals[kind]["of"] += 1
            kinds[kind]["of"] += 1
            totals[kind][answer["answer"]] += 1
            totals[kind]["of"] += 1
            if answer["answer"] == "other":
                kinds[kind]["other"][answer["other"]] = \
                    kinds[kind]["other"].get(answer["other"], 0) + 1
            else:
                kinds[kind][answer["answer"]] += 1
            if recording["voice"] == "nepali":
                key = f"{recording['speed']}-{'loud' if recording['loud'] else 'quiet'}"
                speeds.setdefault(key, collections.Counter())[answer["answer"]] += 1
                speeds[key]["of"] += 1
        line_results.append(dict(entry, kinds=kinds,
                                 nepali_by_speed={k: dict(v) for k, v in sorted(speeds.items())}))
    _, digest = _model(folder)
    results = {
        "made": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC"),
        "model_sha256": digest,
        "limits": {"wanted": catching.LIMIT, "others": catching.LIMIT_FOR_OTHERS},
        "judged_against": "all lines of the unit and the units before it",
        "recordings": len(manifest["recordings"]),
        "totals": {kind: dict(totals[kind]) for kind in KINDS},
        "app_candidates_totals": {kind: dict(app_totals[kind]) for kind in KINDS},
        "lines": line_results,
        "answers": answers,
    }
    out = ROOT / "design/listening/results.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(results, ensure_ascii=False, indent=1), encoding="utf-8")
    for kind in KINDS:
        t = totals[kind]
        print(kind, f"{t['right']} right, {t['nothing']} nothing, "
                    f"{t['other']} another line, of {t['of']}")
    print(f"{len(line_results)} lines, {len(answers)} answers -> {out}")


if __name__ == "__main__":
    main()
