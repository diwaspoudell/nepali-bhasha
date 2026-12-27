"""python3 tools/talk/copies.py [talk.json ...]: do they make it up, or copy it? Run before every build that changes the talk; it fails when a limit is passed.
Every reply of four words or more is held against every example the model is given. LIMIT: at most 1 in 20 may have 70% of its words in one run from an example, and none may be an example word for word.
It also shows which talks were about something that no example, fact or place mentions, because only those show how the talk does on its own."""
import json, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import free, two
from words import plain

R = pathlib.Path(__file__).resolve().parents[2]; D = R / "design/talk"; ws = lambda s: [plain(w) for w in re.findall(r"[\u0900-\u0963\u0970-\u097f\u200d]+", s)]
given = [ws(b) for _, b in two.P] + [ws(x) for l in (D / "exchanges.txt").read_text(encoding="utf-8").splitlines() if l and l[0] != "#" for x in l.split("|")[1:2]] + [ws(l[0]) for p in json.loads((D / "places.json").read_text(encoding="utf-8")) for l in p["opens"]]
english = two.bag(" ".join([a for a, _ in two.P] + [x for v in free.PEOPLE.values() if isinstance(v, dict) and "always" in v for x in v["always"] + v["wants"]] + [b for p in json.loads((D / "places.json").read_text(encoding="utf-8")) for b in (p["goal"], p["where"], *(o[1] for o in p["opens"]))] + [x for v in two.SHOW.values() for _, x, _ in v]))


def run(a, b):
    """The longest run of words that a and b share."""
    best = 0; row = [0] * (len(b) + 1)
    for x in a:
        new = [0] * (len(b) + 1)
        for j, y in enumerate(b): new[j + 1] = row[j] + 1 if x == y else 0
        best = max(best, *new); row = new
    return best


files = [pathlib.Path(f) for f in sys.argv[1:]] or [f for f in sorted((D / "tries").glob("*.json"))]; n = much = same = 0
for f in files:
    d = json.loads(f.read_text(encoding="utf-8")); talks = [v["talk"] for v in d["visits"]] if "visits" in d else [d["talk"]]
    for t in talks:
        for m in t:
            q = ws(m["content"])
            if m["role"] != "assistant" or len(q) < 4: continue
            n += 1; s = max(run(q, g) / len(q) for g in given); much += s >= .7; same += q in given
            if s >= .7: print(f"  {f.name}: {m['content']}")
        new = two.bag(" ".join(m.get("means") or "" for m in t)) - two.DULL - english; print(f"{f.name}: words of the learner that nothing given mentions: {len(new)}, like {', '.join(sorted(w for w in new if len(w) > 4)[:8])}")
print(f"{n} replies, {same} word for word, {much} mostly from an example"); sys.exit(1 if same or much > n / 20 else 0)
