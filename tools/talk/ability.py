#!/usr/bin/env python3
"""What a learner's line shows, and what the next talk makes room for. The same rules as Core/Sources/NepaliCore/Growth.swift, on the same file.
python3 tools/talk/ability.py                checks the file, the test lines and 192 made-up learners
python3 tools/talk/ability.py --trace        writes the learners that the Swift test goes through
python3 tools/talk/ability.py "आमा, के रे?"    what one line shows
"""
import itertools, json, pathlib, random, re, sys
R = pathlib.Path(__file__).resolve().parents[2]
C = json.loads((R / "Core/Sources/NepaliCore/Resources/abilities.json").read_text(encoding="utf-8"))
SPELL = str.maketrans({"ँ": "ं", "ी": "ि", "ू": "ु", "ई": "इ", "ऊ": "उ", "ऐ": "ए", "\u200d": None, "\u200c": None})
def norm(s): return re.sub(r"\s+", " ", re.sub(r"्र्?यौ", "र्यौ", s.translate(SPELL).replace("ऱ्", "र्"))).strip()
AB = {a["id"]: dict(a, lesson=l["id"], step=l["step"]) for l in C["lessons"] for a in l["abilities"]}
RX = {k: re.compile("(?:^|(?<= ))(?:" + norm(a["shows"]) + ")") for k, a in AB.items()}      # a pattern begins where a word begins
def parts(line): return [p for p in (norm(re.sub("[^\u0900-\u0963 ]", " ", x)) for x in re.split(r"[।?!…]+", line)) if p]      # "$" in a pattern is the end of a sentence
SHORT = {k: re.compile("(?:^|(?<= ))(?:" + norm(a["short"]) + ")") for k, a in AB.items() if a.get("short")}
def answering(en): return next((k for k, a in AB.items() if a.get("to") and re.search(a["to"], en, re.I)), "")
def shown(line, asked=""):
    """asked: what the person had just said, in English. "It's fine" says how you are only when that was the question."""
    now = answering(asked); return [k for k, r in RX.items() if any(r.search(p) or k == now and k in SHORT and SHORT[k].search(p) for p in parts(line))]

GAPS = [2, 4, 8, 16]      # talks, never days
REST = [4, 9, 19, 39]     # an aim that didn't come off is left alone for so many talks, each time longer: somebody who struggles gets on to something else
def blank(): return dict(n=0, a={}, tried={}, times={}, missed={})
def note(r, place, alone, helped=(), aim=None):
    """After a talk. place is who they talked to and what about: the second one has to differ."""
    if aim: r["tried"][aim] = r["n"]; r["times"][aim] = r["times"].get(aim, 0) + 1; r["missed"][aim] = 0 if aim in {*alone, *helped} else r["missed"].get(aim, 0) + 1
    for k in {*alone, *helped}:
        x = r["a"].setdefault(k, dict(state=0, places=[], last=0, gap=0))
        if k in alone:
            if place not in x["places"]: x["places"].append(place)
            x["gap"] = min(x["gap"] + 1, len(GAPS) - 1) if x["state"] >= 2 else 0; x["state"] = 3 if len(x["places"]) > 1 else 2
        else: x["state"] = max(x["state"], 1); x["gap"] = 0
        x["last"] = r["n"]
    r["n"] += 1; return r
at = lambda r, k: r["a"].get(k, {}).get("state", 0)      # 0 new, 1 with help, 2 alone, 3 alone in two places
def fading(r): return [k for k, x in r["a"].items() if x["state"] > 1 and r["n"] - x["last"] > GAPS[x["gap"]]]
def open_(r, k): return at(r, k) > 0 or r["missed"].get(k, 0) > 1      # two misses open what comes after it too, or somebody who struggles gets the same two aims for ever
def next_aim(r, wants=(), but=()):
    """Step 1 first, then the lessons of what the learner wants, then the rest in the course's order. Never one of `but`, unless nothing else is open."""
    want = [l for w in wants for l in C["wants"][w]]; order = {l["id"]: i for i, l in enumerate(C["lessons"])}; at_home = [k for k in AB if "with" not in AB[k]]
    def rank(k): a = AB[k]; return (a["step"] != 1, want.index(a["lesson"]) if a["lesson"] in want else 99, order[a["lesson"]])
    may = [k for k in at_home if k not in but and all(open_(r, n) for n in AB[k]["needs"])]; old = set(fading(r)); rested = lambda k: r["n"] - r["tried"].get(k, -99) > REST[min(max(r["missed"].get(k, 0), 1), len(REST)) - 1]
    ready = sorted([k for k in may if at(r, k) < 2], key=rank); again = sorted([k for k in may if at(r, k) == 2 or k in old], key=lambda k: r["a"][k]["last"])
    first, second = (again, ready) if r["n"] % 3 == 2 else (ready, again)       # every third talk belongs to something they've said before
    for pool in ([k for k in first if rested(k)], [k for k in second if rested(k)], first, second, may):
        if pool: return pool[0]

def check():
    bad = []; ok = lambda c, *w: None if c else bad.append(" ".join(map(str, w))); home = [k for k in AB if "with" not in AB[k]]
    for k, a in AB.items():
        for n in a["needs"]: ok(n in home, k, "needs what isn't there, or what nobody at home leads to:", n)
        ok(all(a["topics"]) and a["topics"] and a["can"] and not re.search("[\u0900-\u097f]", "".join(a["topics"]) + a["can"]), k, "has no English topic: Nepali there would feed an answer")
    checked = {x["ne"] for x in json.loads((R / "Core/Sources/NepaliCore/Resources/checked.json").read_text(encoding="utf-8"))}
    for k, a in AB.items():
        for l in a.get("offer", []): ok(l in checked and k in shown(l), k, "offers a line that isn't checked, or that doesn't do it:", l)
        ok("to" not in a or a.get("offer"), k, "is what somebody asks for, and has no line to offer")
    for x in C["small"]:
        ok(x["line"] in checked and any(re.search("(?:^|(?<= ))(?:" + norm(x["shows"]) + ")", p) for p in parts(x["line"])), x["id"], "is explained with a line that isn't checked, or hasn't got it")
    T = json.loads((R / "Core/Tests/NepaliCoreTests/Fixtures/abilities-lines.json").read_text(encoding="utf-8")); ok(set(T["shows"]) == set(AB), "no test line for", set(AB) - set(T["shows"]))
    for k, v in T["shows"].items():
        for t in v: ok(k in shown(t), "missed:", k, t, shown(t))
    for t, k in T["shows_not"]: ok(k not in shown(t), "wrongly:", k, t)
    kinds = {"quick": (.9, .1), "steady": (.6, .3), "struggling": (.25, .45)}; W = [()] + [c for n in (1, 2, 3) for c in itertools.combinations(C["wants"], n)]; talks = {k: [] for k in kinds}
    for (kind, (yes, some)), w in itertools.product(kinds.items(), W):
        rnd = random.Random(f"{kind}{w}"); r = blank(); last = None; first = {}
        while r["n"] < 900 and any(at(r, k) < 3 for k in home):
            k = next_aim(r, w, [last]); ok(k != last, "the same aim twice in a row", k); ok(all(open_(r, n) for n in AB[k]["needs"]), k, "came too early"); first.setdefault(AB[k]["lesson"], r["n"])
            x = rnd.random(); note(r, f"{k}{rnd.randrange(4)}", [k] if x < yes else [], [k] if yes <= x < yes + some else [], aim=k); last = k
        ok(all(k in r["tried"] for k in home), kind, w, "is never led to", [k for k in home if k not in r["tried"]])
        ok(sum(at(r, k) == 3 for k in home) >= (.8 if kind == "struggling" else .95) * len(home), kind, w, "is stuck on", [k for k in home if at(r, k) < 3]); talks[kind].append(max(first.values()))
    print("\n".join(bad[:40]) or f"fine: {len(C['lessons'])} lessons, {len(AB)} abilities, {sum(map(len, T['shows'].values()))} test lines, {len(T['shows_not'])} that show nothing, {len(W) * len(kinds)} made-up learners. Talks until the last lesson has begun: " + ", ".join(f"{k} {min(v)} to {max(v)}" for k, v in talks.items())); return bool(bad)
def trace():
    """Whole courses of a few made-up learners, step by step, for the test in Swift: the aim, what came of it (0 nothing, 1 with help, 2 alone) and where."""
    out = []
    for kind, (yes, some), w in (("quick", (.9, .1), []), ("steady", (.6, .3), ["food and cooking", "children"]), ("struggling", (.25, .45), ["health and feelings"])):
        rnd = random.Random(kind); r = blank(); last = None; s = []
        for _ in range(150):
            k = next_aim(r, w, [last]); x = rnd.random(); how = 2 if x < yes else 1 if x < yes + some else 0; place = str(rnd.randrange(4)); s.append([k, how, place])
            note(r, place, [k] if how == 2 else [], [k] if how == 1 else [], aim=k); last = k
        out.append({"wants": w, "steps": s, "states": {k: x["state"] for k, x in r["a"].items()}})
    (R / "Core/Tests/NepaliCoreTests/Fixtures/abilities-trace.json").write_text("[\n" + ",\n".join(json.dumps(x, ensure_ascii=False) for x in out) + "\n]\n", encoding="utf-8")
if __name__ == "__main__":
    if sys.argv[1:] == ["--trace"]: sys.exit(trace())
    sys.exit(check()) if len(sys.argv) < 2 else print(shown(" ".join(sys.argv[1:])))
