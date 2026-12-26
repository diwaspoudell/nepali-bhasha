"""python3 tools/talk/export.py: what the app needs for a free talk, out of design/talk and this folder.
Core/Sources/NepaliCore/Resources/talk.json: the people, the prompts, how family says things, words of the home, and what check.py looks for.
Core/Sources/NepaliCore/Resources/words.txt: every word check.py knows, in its plain spelling, with whom a verb form speaks of. WORDS=<file from lexicon.py> makes it anew; without it the old one stays.
Core/Tests/NepaliCoreTests/Fixtures/talk.json: what this side makes of a few talks, so that the app has to give the same."""
import json, os, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import check, free, sounds, two, words
from words import plain

R = pathlib.Path(__file__).resolve().parents[2]; C = R / "Core/Sources/NepaliCore/Resources"; W = lambda p, d: p.write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
BITS = {t: 1 << i for i, t in enumerate(["1", "1p", "2l", "2m", "2h", "3l", "3m", "3h", "imp", "x"])}
people = {k: {**{x: v[x] for x in ("says", "who", "how", "others", "true")}, "role": two.TO[k][0], "to": two.TO[k][1], "show": two.SHOW[k]} for k, v in free.PEOPLE.items() if isinstance(v, dict)}
W(C / "talk.json", {"version": free.VERSION, "people": people, "places": [{**p, "opens": [{"ne": a, "ro": sounds.latin(a), "en": b} for a, b in p["opens"]]} for p in json.loads((R / "design/talk/places.json").read_text(encoding="utf-8"))], "says": free.SAYS, "rules": two.cut(free.PEOPLE["rules"]), "plan": two.PLAN, "levels": two.LEVELS, "say": two.SAY, "easy": two.EASY, "pick": two.PICK, "lost": two.LOST.pattern, "again": two.AGAIN, "dull": sorted(two.DULL),
    "phrases": two.P, "glossary": two.G, "hindi": sorted(check.HINDI), "book": sorted(check.BOOK), "stems": sorted(check.STEMS), "helps": list(check.HELPS), "tails": [plain(x) for x in check.TAILS], "third": check.THIRD, "small": sorted(check.SMALL), "keep": sorted(sounds.KEEP)})
if os.environ.get("WORDS"):
    lex = check.load(os.environ["WORDS"]); (C / "words.txt").write_text("\n".join(w + (f"\t{sum(BITS[t] for t in check.FORMS[w]):x}" if w in check.FORMS else "") for w in sorted(lex) if w and " " not in w) + "\n", encoding="utf-8")
lex = {l.split("\t")[0] for l in (C / "words.txt").read_text(encoding="utf-8").splitlines()}
lines = [b for _, b in two.P] + [r for f in sorted((R / "design/talk/tries").glob("*.json")) for m in json.loads(f.read_text(encoding="utf-8"))["talk"] if m["role"] == "assistant" for r in [m["content"], *m.get("others", [])]]
talks = [json.loads(f.read_text(encoding="utf-8")) for f in sorted((R / "design/talk/tries").glob("*.json"))]
def faults(d): return [[check.check(m["content"], d["talk"][:i], "2m", lex), i] for i, m in enumerate(d["talk"]) if m["role"] == "assistant"]
W(R / "Core/Tests/NepaliCoreTests/Fixtures/talk.json", {
    "sounds": [[l, sounds.say(l), sounds.latin(l)] for l in dict.fromkeys(lines)],
    "plain": [[l, plain(l)] for l in lines[:40]],
    "talks": [{"who": d["who"], "level": d["level"], "turns": [{k: m.get(k) for k in ("role", "content", "means", "en")} for m in d["talk"]], "faults": [{"at": i, "weight": sum(w for w, _ in f), "what": [y for _, y in f]} for f, i in faults(d)],
               "plans": [two.planning(d["who"], d["talk"][:i], d["level"]) for i in (1, 9, 23) if i <= len(d["talk"])], "says": [two.saying(d["who"], d["talk"][:i], d["talk"][i]["en"], d["level"]) for i in (1, 9, 23) if i < len(d["talk"])]} for d in talks]})
print("words.txt", len(lex), "words;", len(lines), "lines compared")
