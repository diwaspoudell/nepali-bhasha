"""The listening model's numbers for quiet stretches of fluent talk.

python3 tools/listening/logs.py <folder> <out-folder>
python3 tools/listening/logs.py --check <out-folder> <folder>

<folder> holds the IndicVoices archives and the model, as in free.py
(fetched there if missing). For each stretch this saves what the model
answers at every moment -- the `logs` of free.py's `_heard`, one row per
moment, 257 columns (the 256 pieces of Core's pieces.txt, then silence),
as float16 -- in `numpy.savez_compressed` files of at most 20 MB in
<out-folder>, with one index.jsonl: group, id, archive, who, seconds,
scenario, the words a person wrote, what greedy reading of the numbers
says, and which file and key hold the numbers. No sound is saved.

Three groups, no speaker in two of them, all from free.py's four
archives:
- `old`: the 120 quiet stretches of free.py (its seed, its archives),
  by 93 speakers.
- `try` (275) and `sealed` (120): every other stretch in the pool by
  the 60 speakers who are not in `old` -- 395 in all, split by speaker
  so `sealed` holds exactly 120, with the scenario and gender mix and
  the speaker count scaled from the 395 (seeded search, same split
  every run). Some of these stretches are ones
  free.py heard with music under them or another voice at once; here
  they are heard as recorded, quiet. No per-speaker cap: taking all
  395 is the point, and the largest speaker has 32.

--check reads the numbers back: counts per group, no speaker in two
groups, no stretch twice, every file at most 20 MB, and greedy reading
of the `old` numbers gives back the text free.py wrote (free-cache.json
in <folder>) for all 120. Needs onnx-asr, onnxruntime, numpy,
soundfile.
"""
import collections, json, pathlib, random, sys
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import cost as catching
import free
import run as listening_run

SEED = 20261227
SEALED = 120
CHUNK_BYTES = 12_000_000  # raw float16; compressed stays under 20 MB


def sealed_speakers(rest, rng):
    """Speakers whose stretches add up to exactly SEALED, with the mix
    scaled from the whole rest: extempore share, female share and
    speaker count, and no speaker over 18 stretches. A seeded
    hill-climb over speaker flips; the same split every run."""
    per = {}
    for s in rest:
        d = per.setdefault(s["speaker"], collections.Counter())
        d["n"] += 1
        d[s["scenario"]] += 1
        d[s["gender"]] += 1
    speakers = sorted(per)
    scale = SEALED / len(rest)
    want = {"Extempore": round(scale * sum(d["Extempore"]
                                           for d in per.values())),
            "Female": round(scale * sum(d["Female"]
                                        for d in per.values())),
            "speakers": round(scale * len(speakers))}

    def cost(tot, ext, fem, cnt, big):
        return (10 * abs(tot - SEALED) + abs(ext - want["Extempore"])
                + abs(fem - want["Female"]) / 2
                + 2 * abs(cnt - want["speakers"]) + big)

    def sums(inside):
        return (sum(per[x]["n"] for x in inside),
                sum(per[x]["Extempore"] for x in inside),
                sum(per[x]["Female"] for x in inside), len(inside),
                sum(max(0, per[x]["n"] - 18) for x in inside))

    best = None
    for _ in range(40):
        inside = set(rng.sample(speakers, want["speakers"]))
        cur = sums(inside)
        cur_cost = cost(*cur)
        for _ in range(20000):
            speaker = rng.choice(speakers)
            sign = -1 if speaker in inside else 1
            d = per[speaker]
            cand = (cur[0] + sign * d["n"],
                    cur[1] + sign * d["Extempore"],
                    cur[2] + sign * d["Female"], cur[3] + sign,
                    cur[4] + sign * max(0, d["n"] - 18))
            cand_cost = cost(*cand)
            if cand_cost < cur_cost or rng.random() < 0.001:
                inside.symmetric_difference_update({speaker})
                cur, cur_cost = cand, cand_cost
        if best is None or cur_cost < best[0]:
            best = (cur_cost, cur, set(inside))
    assert best[1][0] == SEALED, f"no speaker split makes {SEALED}"
    print(f"sealed: {best[1][0]} stretches, {best[1][1]} extempore, "
          f"{best[1][2]} female, {best[1][3]} speakers")
    return best[2]


def groups(folder):
    """The three groups of stretches, speakers apart."""
    free.fetch(folder)
    everyone = free.pool(folder)
    free_chosen = free.choose([dict(s) for s in everyone])
    old = [s for s in free_chosen if s["condition"] == "quiet"]
    assert len(old) == 120, len(old)
    old_speakers = {s["speaker"] for s in old}
    rest = [s for s in everyone if s["speaker"] not in old_speakers]
    print(f"pool {len(everyone)} stretches; old {len(old)} by "
          f"{len(old_speakers)} speakers; rest {len(rest)} by "
          f"{len({s['speaker'] for s in rest})} speakers")
    rng = random.Random(SEED)
    sealed_by = sealed_speakers(rest, rng)
    out = {"old": old,
           "sealed": [s for s in rest if s["speaker"] in sealed_by],
           "try": [s for s in rest if s["speaker"] not in sealed_by]}
    # A fixed order inside each group, by the seed, so the index is not
    # sorted by archive.
    for group in ("try", "sealed"):
        rng.shuffle(out[group])
    seen = {}
    for group, stretches in out.items():
        for s in stretches:
            assert seen.setdefault(s["speaker"], group) == group, \
                f"speaker in two groups: {s['speaker']}"
    ids = [s["id"] for stretches in out.values() for s in stretches]
    assert len(ids) == len(set(ids)), "a stretch in two groups"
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
    folder.mkdir(parents=True, exist_ok=True)
    out.mkdir(parents=True, exist_ok=True)
    picked = groups(folder)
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
            "scenario": s["scenario"], "gender": s["gender"],
            "text": s["text"],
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
    assert len({r["id"] for r in rows}) == len(rows), "a stretch twice"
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
    assert counts == {"try": 275, "sealed": 120, "old": 120}, counts
    print("check green")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
