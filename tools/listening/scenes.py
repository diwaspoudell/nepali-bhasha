"""The scene lines and the camera words, tried the same way: the learner's
19 lines in design/scenes/scenes.js judged against each other, as the app
listens for all of them at once, and the words the camera can name
(Core/Sources/NepaliCore/Resources/things.json) against each other. Lines
voices.py already recorded are reused; the rest are recorded the same way
into the same folder. Writes design/listening/scenes.json.

python3 tools/listening/scenes.py <folder> [path to scenes.js]

Needs the same packages as voices.py and run.py. Computer voices aren't
learners, here either."""
import collections, json, pathlib, re, sys
from multiprocessing import Pool

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import cost as catching
import lines as course_lines
import run as listening_run
import voices

ROOT = course_lines.ROOT
KINDS = listening_run.KINDS


def scene_lines(path):
    text = pathlib.Path(path).read_text(encoding="utf-8")
    block = re.search(r"const L = \{.*?\n  \};", text, re.S).group(0)
    return [{"id": m.group(1), "ne": m.group(2), "ro": m.group(3)}
            for m in re.finditer(r'(\w+): \["([^"]+)", "([^"]+)",', block)]


def record(folder, lines, manifest):
    """Recordings for each line, reusing voices.py's where the line is the
    same, making the rest in recordings-extra/."""
    have = {}
    for rec in manifest["recordings"]:
        have.setdefault(rec["ne"], {})[
            (rec["voice"], str(rec["speaker"]), rec["speed"], rec["loud"])] = rec
    recordings, jobs, fresh = {}, {}, []
    for i, line in enumerate(lines):
        # नमस्ते। is नमस्ते said; the mark makes no sound
        spoken = line["ne"].rstrip("।?!")
        existing = have.get(line["ne"]) or have.get(spoken)
        if existing and len(existing) == 32:
            recordings[line["ne"]] = list(existing.values())
            continue
        fresh.append(line)
        mine = []
        for speaker in voices.SPEAKERS:
            for speed, speed_name in [(1.0, "normal"), (1.3, "slow")]:
                name = f"x{i:03d}-nepali-s{speaker}-{speed_name}"
                mine.append({"file": f"recordings-extra/{name}-quiet.wav",
                             "ne": line["ne"], "voice": "nepali", "speaker": speaker,
                             "speed": speed_name, "loud": False})
                jobs.setdefault((voices.NEPALI, speaker, speed_name), []).append(
                    (line["ne"], speaker, speed,
                     str(folder / "recordings-extra" / f"{name}-quiet.wav")))
        for voice_name in voices.ENGLISH:
            name = f"x{i:03d}-english-{voice_name.split('-')[1]}"
            mine.append({"file": f"recordings-extra/{name}-quiet.wav",
                         "ne": line["ne"], "voice": "english", "speaker": voice_name,
                         "speed": "normal", "loud": False})
            jobs.setdefault((voice_name,), []).append(
                (voices.respell(line["ro"]), None, 1.0,
                 str(folder / "recordings-extra" / f"{name}-quiet.wav")))
        recordings[line["ne"]] = mine
    if jobs:
        with Pool(4) as pool:
            for made in pool.imap_unordered(
                    voices._synth,
                    [(str(folder), name[0], texts) for name, texts in jobs.items()]):
                print(f"quiet: {len(made)} recordings", flush=True)
        # voices behind, from the other fresh lines in the same voice
        by_voice = {}
        for line in fresh:
            for rec in recordings[line["ne"]]:
                by_voice.setdefault((rec["voice"], str(rec["speaker"]), rec["speed"]),
                                    {})[line["ne"]] = rec
        loud_jobs = []
        for at, line in enumerate(fresh):
            loud = []
            for rec in recordings[line["ne"]]:
                peers = [p for ne, p in by_voice[(rec["voice"], str(rec["speaker"]),
                                                  rec["speed"])].items()
                         if ne != line["ne"]]
                behind = [str(folder / peers[(at + step) % len(peers)]["file"])
                          for step in (7, 13, 29)] if peers else []
                rec_loud = dict(rec, file=rec["file"].replace("-quiet.wav", "-loud.wav"),
                                loud=True)
                loud.append(rec_loud)
                loud_jobs.append((str(folder / rec["file"]),
                                  str(folder / rec_loud["file"]), behind))
            recordings[line["ne"]] += loud
        with Pool(4) as pool:
            for _ in pool.imap_unordered(voices._loud, loud_jobs, chunksize=64):
                pass
    return recordings


def judge_all(folder, name, lines, recordings, cache):
    candidates = {line["ne"] for line in lines}
    todo, seen = [], set()
    for line in lines:
        for rec in recordings[line["ne"]]:
            key = f"{name}:{rec['file']}"
            if key not in cache and key not in seen:
                seen.add(key)
                todo.append((str(folder), rec, sorted(candidates)))
    if todo:
        listening_run._model(folder)
        with Pool(4, initializer=listening_run._start, initargs=(str(folder),)) as pool:
            for i, (file, heard) in enumerate(
                    pool.imap_unordered(listening_run._heard, todo, chunksize=16), 1):
                cache[f"{name}:{file}"] = heard
                if i % 256 == 0 or i == len(todo):
                    print(f"{name}: {i} of {len(todo)} recordings heard", flush=True)
                    (folder / "costs-extra.json").write_text(
                        json.dumps(cache, ensure_ascii=False), encoding="utf-8")
    pieces = catching.Pieces()
    totals = {kind: collections.Counter() for kind in KINDS}
    out = []
    for line in lines:
        kinds = {kind: {"right": 0, "nothing": 0, "other": {}, "of": 0} for kind in KINDS}
        for rec in recordings[line["ne"]]:
            answer = listening_run._judge(
                {"unit": 0, "ne": line["ne"]}, rec,
                cache[f"{name}:{rec['file']}"], candidates, pieces)
            kind = f"{rec['voice']}-{'loud' if rec['loud'] else 'quiet'}"
            kinds[kind]["of"] += 1
            totals[kind][answer["answer"]] += 1
            totals[kind]["of"] += 1
            if answer["answer"] == "other":
                kinds[kind]["other"][answer["other"]] = \
                    kinds[kind]["other"].get(answer["other"], 0) + 1
            else:
                kinds[kind][answer["answer"]] += 1
        out.append(dict(line, kinds=kinds))
    return out, {kind: {answer: totals[kind][answer]
                        for answer in ("right", "nothing", "other", "of")}
                 for kind in KINDS}


def main():
    folder = pathlib.Path(sys.argv[1])
    scenes_path = sys.argv[2] if len(sys.argv) > 2 else ROOT / "design/scenes/scenes.js"
    manifest = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    scenes = scene_lines(scenes_path)
    things = [{"id": t["clip"], "ne": t["ne"], "ro": t["ro"], "en": t["en"]}
              for t in json.loads((ROOT / "Core/Sources/NepaliCore/Resources/things.json")
                                  .read_text(encoding="utf-8"))]
    recordings = record(folder, scenes + things, manifest)
    cache_path = folder / "costs-extra.json"
    cache = json.loads(cache_path.read_text(encoding="utf-8")) if cache_path.exists() else {}
    result = {}
    for name, lines in [("scenes", scenes), ("things", things)]:
        judged, totals = judge_all(folder, name, lines, recordings, cache)
        result[name] = judged
        result[f"{name}_totals"] = totals
        for kind in KINDS:
            t = totals[kind]
            print(name, kind, f"{t['right']} right, {t['nothing']} nothing, "
                              f"{t['other']} another line, of {t['of']}")
        for line in judged:
            k = line["kinds"]
            print(f"| {line['ne']} | {line['ro']} | {k['nepali-quiet']['right']}/12 | "
                  f"{k['nepali-loud']['right']}/12 | {k['english-quiet']['right']}/4 | "
                  f"{k['english-loud']['right']}/4 |")
    out = ROOT / "design/listening/scenes.json"
    out.write_text(json.dumps(result, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{len(scenes)} scene lines, {len(things)} camera words -> {out}")


if __name__ == "__main__":
    main()
