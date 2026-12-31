"""python3 tools/talk/recall.py: what the app's memory begins with, and what it's tested against. Needs EmbeddingGemma 2 (MEANING) and the small model (SAYS), so it isn't part of export.py.
Core/Sources/NepaliCore/Resources/recall.json: sixty everyday lines as numbers, and what's true for each person of the family, in English, in Nepali and as numbers. The Nepali is only for finding: nobody says or sees it.
Core/Tests/NepaliCoreTests/Fixtures/memory.json: a few memories and lines, and what this side finds."""
import base64, json, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import free, memory, one, two

R = pathlib.Path(__file__).resolve().parents[2]
LIFE = dict(l.split(" | ") for l in (R / "design/talk/life.txt").read_text(encoding="utf-8").splitlines() if l and l[0] != "#")
def small(v):
    """A number between -1 and 1 in one byte. The length is made one again after reading."""
    import numpy as np; return base64.b64encode(np.clip(np.round(v / np.abs(v).max() * 127), -127, 127).astype(np.int8).tobytes()).decode()
def big(t):
    import numpy as np; v = np.frombuffer(base64.b64decode(t), np.int8).astype(float); return v / np.linalg.norm(v)


if __name__ == "__main__":
    m = memory.Meaning(); m.any = [big(small(v)) for v in m.any]; of = m.of; m.of = lambda t: big(small(of(t)))
    life = {w: [{"en": e, "ne": n, "v": small(m.keep(n, e))} for e in free.PEOPLE[w]["life"] + free.PEOPLE[w]["wants"] for n in [LIFE[e]]] for w in ("aama", "buwa")}
    out = {"model": "embeddinggemma-2-text-270m", "ask": "task: search result | query: ", "keep": "title: none | text: ", "floor": memory.FLOOR, "words": memory.WORDS, "hub": memory.HUB, "spread": memory.SPREAD, "plain": sorted(memory.PLAIN), "ends": memory.END.pattern[1:-2].split("|"), "asks": memory.ASKS.pattern, "thinks": memory.THINKS.pattern, "own": memory.OWN.pattern, "today": memory.TODAY.pattern, "mine": memory.MINE.pattern, "old": memory.OLD.pattern, "lifeFloor": memory.LIFE, "heard": memory.HEARD.pattern, "others": memory.OTHERS, "nothing": memory.NOTHING, "any": [small(v) for v in m.any], "life": life}
    (R / "Core/Sources/NepaliCore/Resources/recall.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    d = json.loads((R / "tools/talk/memories.json").read_text(encoding="utf-8")); s = memory.Memory(m); kept, asked = [], []
    for k in d["kept"]: s.add(k["en"], k.get("ne", ""), k.get("by", ""), k.get("knows") or ["aama"], "", "", k.get("secret", False)); s.all[-1]["id"] = k["id"]; kept.append({"id": k["id"], "en": k["en"], "ne": k.get("ne", ""), "by": k.get("by", ""), "knows": k.get("knows") or ["aama"], "secret": k.get("secret", False), "v": small(s.all[-1]["v"])})
    for q in d["asked"]: w = q.get("who", "aama"); got = s.find(q["line"], w); asked.append({"line": q["line"], "who": w, "v": small(m.ask(q["line"])), "words": memory.words(q["line"]), "found": [x["id"] for x in got], "score": got[0]["score"] if got else 0, "own": [x["id"] for x in s.find(q["line"], w, own=True, floor=memory.FLOOR - 1.5)]})
    (R / "Core/Tests/NepaliCoreTests/Fixtures/memory.json").write_text(json.dumps({"kept": kept, "asked": asked}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8"); print(len(kept), len(asked), sum(bool(a["found"]) for a in asked))
