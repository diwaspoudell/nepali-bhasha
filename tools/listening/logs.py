"""The listening model's numbers for quiet stretches of fluent talk.

python3 tools/listening/logs.py <folder> <out-folder> [--archives a,b,c]
python3 tools/listening/logs.py --check <out-folder> <folder>

<folder> holds the IndicVoices archives and the model, as in free.py
(fetched there if missing). For each stretch this saves what the model
answers at every moment -- the `logs` of free.py's `_heard`, one row per
moment, 257 columns (the 256 pieces of Core's pieces.txt, then silence),
as float16 -- in `numpy.savez_compressed` files of at most 20 MB in
<out-folder>, with one index.jsonl: group, id, archive, who, seconds,
scenario, the words a person wrote, what greedy reading of the numbers
says, and which file and key hold the numbers. No sound is saved.

Three groups, no speaker in two of them:
- `old`: the 120 quiet stretches of free.py (its seed, its archives).
- `try`: 360 quiet stretches, and `sealed`: 120 more, picked like
  free.py (1 to 8 seconds, extempore and conversation, round-robin
  over speakers, at most 20 from one person) with another seed, from
  speakers who are in none of free.py's 360 stretches. That needs
  archives beyond free.py's four, named with --archives (the same
  IndicVoices Nepali archives, fetched the same way); with only
  free.py's four every speaker is already in its 360, and this stops
  and says so instead of quietly reusing people.
- `try` and `sealed` speakers are split apart before picking, so no
  speaker is in both.

--check reads the numbers back: counts per group, no speaker in two
groups, every file at most 20 MB, and greedy reading of the `old`
numbers gives back the text free.py wrote (free-cache.json in
<folder>) for all 120. Needs onnx-asr, onnxruntime, numpy, soundfile.
"""
import collections, json, pathlib, random, sys
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import cost as catching
import free
import run as listening_run

SEED = 20261227
WANT = {"try": 360, "sealed": 120}
PER_SPEAKER = 20
CHUNK_BYTES = 12_000_000  # raw float16; compressed stays under 20 MB


def pick(stretches, want, rng):
    """free.choose's round-robin over speakers, without conditions."""
    by_speaker = collections.defaultdict(list)
    for s in stretches:
        by_speaker[s["speaker"]].append(s)
    for group in by_speaker.values():
        rng.shuffle(group)
    speakers = sorted(by_speaker)
    rng.shuffle(speakers)
    chosen, taken = [], collections.Counter()
    while len(chosen) < want:
        progressed = False
        for speaker in speakers:
            if len(chosen) >= want:
                break
            if taken[speaker] < min(PER_SPEAKER, len(by_speaker[speaker])):
                chosen.append(by_speaker[speaker][taken[speaker]])
                taken[speaker] += 1
                progressed = True
        if not progressed:
            break
    return chosen


def groups(folder, archives):
    """The three groups of stretches, speakers apart, or a plain stop."""
    free.ARCHIVES = list(free.ARCHIVES)
    original = free.ARCHIVES
    free.fetch(folder)
    everyone = free.pool(folder)
    free_chosen = free.choose([dict(s) for s in everyone])
    old = [s for s in free_chosen if s["condition"] == "quiet"]
    assert len(old) == 120, len(old)
    used_speakers = {s["speaker"] for s in free_chosen}

    if archives != original:
        free.ARCHIVES = archives
        free.fetch(folder)
        everyone = free.pool(folder)
    fresh = [s for s in everyone if s["speaker"] not in used_speakers]
    fresh_speakers = sorted({s["speaker"] for s in fresh})
    print(f"pool {len(everyone)} stretches; free.py used "
          f"{len(used_speakers)} speakers; fresh {len(fresh)} stretches "
          f"by {len(fresh_speakers)} speakers")
    if len(fresh) < sum(WANT.values()):
        raise SystemExit(
            f"only {len(fresh)} stretches by speakers outside free.py's "
            f"360; {sum(WANT.values())} are wanted. Name more archives "
            "with --archives.")

    # Split fresh speakers between try and sealed before picking, in
    # proportion to what each group needs, so nobody is in both.
    rng = random.Random(SEED)
    speakers = list(fresh_speakers)
    rng.shuffle(speakers)
    pool_of = collections.Counter(s["speaker"] for s in fresh)
    side, pooled = {}, collections.Counter()
    for speaker in speakers:
        group = min(WANT, key=lambda g: pooled[g] / WANT[g])
        side[speaker] = group
        pooled[group] += pool_of[speaker]
    out = {"old": old}
    for group, want in WANT.items():
        mine = [s for s in fresh if side[s["speaker"]] == group]
        out[group] = pick(mine, want, rng)
        if len(out[group]) != want:
            raise SystemExit(f"{group}: picked {len(out[group])} of "
                             f"{want} from {len(mine)} stretches")
    seen = {}
    for group, stretches in out.items():
        for s in stretches:
            assert seen.setdefault(s["speaker"], group) == group, \
                f"speaker in two groups: {s['speaker']}"
    return out


_asr = _pieces = None


def _start(folder):
    global _asr, _pieces
    import onnx_asr
    _asr = onnx_asr.load_model("nemo-conformer-ctc",
                               str(pathlib.Path(folder) / "model"),
                               quantization="int8").asr
    _pieces = catching.Pieces()


def greedy(logs, pieces):
    said, previous = [], -1
    for piece in np.asarray(logs).argmax(axis=1):
        if piece != previous and piece < len(pieces.all):
            said.append(pieces.all[piece])
        previous = piece
    return "".join(said).replace("▁", " ").strip()


def _heard(stretch):
    """One quiet stretch: 0.3 s of silence on both ends, as in free.py,
    and the model's answer for every moment, as float16."""
    x = free._audio(stretch["file"], stretch["start"], stretch["end"])
    pad = np.zeros(4800, dtype=np.float32)
    sound = np.concatenate([pad, x, pad])
    bands, n = _asr._preprocessor(sound[None],
                                  np.array([len(sound)], dtype=np.int64))
    logs, _ = _asr._encode(bands, n)
    return stretch["id"], np.array(logs[0], dtype=np.float16)


def main():
    if sys.argv[1] == "--check":
        return check(pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3]))
    folder, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    archives = list(free.ARCHIVES)
    if "--archives" in sys.argv:
        archives = sys.argv[sys.argv.index("--archives") + 1].split(",")
    folder.mkdir(parents=True, exist_ok=True)
    out.mkdir(parents=True, exist_ok=True)
    picked = groups(folder, archives)
    for group in ("try", "sealed", "old"):
        stretches = picked[group]
        print(group, len(stretches), "stretches by",
              len({s["speaker"] for s in stretches}), "speakers")
    listening_run._model(folder)
    pieces = catching.Pieces()
    order = [(group, s) for group in ("try", "sealed", "old")
             for s in picked[group]]
    index, chunk, chunk_bytes, chunk_no = [], {}, 0, 0

    def flush():
        nonlocal chunk, chunk_bytes, chunk_no
        if not chunk:
            return
        name = f"logs-{chunk_no:02d}.npz"
        np.savez_compressed(out / name, **chunk)
        size = (out / name).stat().st_size
        print(name, len(chunk), "stretches,", size, "bytes")
        assert size <= 20_000_000, name
        for row in index:
            if row["file"] is None:
                row["file"] = name
        chunk, chunk_bytes, chunk_no = {}, 0, chunk_no + 1

    jobs = [s for _, s in order]
    with Pool(4, initializer=_start, initargs=(str(folder),)) as pool_:
        heard = dict(pool_.imap_unordered(_heard, jobs, chunksize=8))
    for i, (group, s) in enumerate(order):
        logs = heard[s["id"]]
        key = f"{i:04d}"
        chunk[key] = logs
        chunk_bytes += logs.nbytes
        index.append({
            "group": group, "id": s["id"], "archive": s["archive"],
            "who": s["speaker"], "seconds": round(s["end"] - s["start"], 3),
            "scenario": s["scenario"], "text": s["text"],
            "said": greedy(logs, pieces), "file": None, "key": key,
            "moments": int(logs.shape[0]), "columns": int(logs.shape[1]),
        })
        if chunk_bytes >= CHUNK_BYTES:
            flush()
    flush()
    with open(out / "index.jsonl", "w", encoding="utf-8") as f:
        for row in index:
            f.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(len(index), "rows ->", out / "index.jsonl")
    return check(out, folder)


def check(out, folder):
    rows = [json.loads(line) for line in
            (out / "index.jsonl").read_text(encoding="utf-8").splitlines()]
    counts = collections.Counter(r["group"] for r in rows)
    print("rows", len(rows), dict(counts))
    seen = {}
    for r in rows:
        assert seen.setdefault(r["who"], r["group"]) == r["group"], \
            f"speaker in two groups: {r['who']}"
    print("speakers per group",
          {g: len({r['who'] for r in rows if r['group'] == g})
           for g in counts}, "none in two groups")
    pieces = catching.Pieces()
    cache = json.loads((folder / "free-cache.json").read_text("utf-8"))
    files = {}
    same = 0
    for r in rows:
        if r["file"] not in files:
            size = (out / r["file"]).stat().st_size
            assert size <= 20_000_000, (r["file"], size)
            files[r["file"]] = np.load(out / r["file"])
        logs = files[r["file"]][r["key"]]
        assert logs.dtype == np.float16, logs.dtype
        assert logs.shape == (r["moments"], r["columns"]), r["id"]
        said = greedy(logs, pieces)
        assert said == r["said"], (r["id"], said, r["said"])
        if r["group"] == "old":
            same += said == cache[r["id"]]
    print(f"old: greedy reading gives back free.py's text for {same} "
          f"of {counts['old']}")
    assert same == counts["old"] == 120
    assert counts == {"try": 360, "sealed": 120, "old": 120}, counts
    print("check green")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
