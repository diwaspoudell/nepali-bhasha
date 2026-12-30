"""python3 tools/talk/export.py: what the app needs for a free talk, out of design/talk and this folder.
Core/Sources/NepaliCore/Resources/talk.json: the people, the prompts, how family says things, words of the home, and what check.py looks for.
Core/Sources/NepaliCore/Resources/words.txt: every word check.py knows, in its plain spelling, with whom a verb form speaks of. WORDS=<file from lexicon.py> makes it anew; without it the old one stays.
Core/Tests/NepaliCoreTests/Fixtures/talk.json: what this side makes of a few talks, so that the app has to give the same."""
import datetime, json, os, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import agent, answers, bank, check, english, free, one, sounds, teacher, two, words
from words import plain

R = pathlib.Path(__file__).resolve().parents[2]; C = R / "Core/Sources/NepaliCore/Resources"; W = lambda p, d: p.write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
BITS = {t: 1 << i for i, t in enumerate(["1", "1p", "2l", "2m", "2h", "3l", "3m", "3h", "imp", "x"])}
people = {k: {**{x: v[x] for x in ("says", "who", "how", "others", "always", "wants")}} for k, v in free.PEOPLE.items() if k in agent.NAME}
W(C / "talk.json", {"version": free.VERSION, "people": people, "places": [{**p, "opens": [{"ne": a, "ro": sounds.latin(a), "en": b} for a, b in p["opens"]]} for p in json.loads((R / "design/talk/places.json").read_text(encoding="utf-8"))], "says": free.SAYS, "rules": free.PEOPLE["rules"], "one": one.rule(), "spoken": one.SPOKEN, "should": one.SHOULD, "enter": two.ENTER, "day": agent.DAY, "areas": free.PEOPLE["areas"], "remember": agent.REMEMBER, "pass": agent.PASS, "aims": teacher.AIMS, "names": agent.NAME, "bonds": free.PEOPLE["bonds"], "calls": free.PEOPLE["calls"], "levels": two.LEVELS, "acts": one.ACTS, "misses": answers.RULES, "missHints": answers.HINTS, "noPeople": sorted(answers.PLACES), "howto": two.HOWTO.pattern, "howtoNe": two.HOWTO_NE.pattern, "means": two.MEANS.pattern, "lost": two.LOST.pattern, "past": agent.PAST.pattern, "hush": agent.HUSH.pattern, "back": agent.BACK, "odd": agent.ODD.pattern, "plain": sorted({two.STEM(w) for w in check.PLAIN}), "yes": one.YES.pattern, "feel": one.FEEL.pattern, "slip": teacher.SLIP.pattern, "goes": one.GOES.pattern, "doer": one.DOER.pattern, "dull": sorted(two.DULL),
    "glossary": two.G, "hindi": sorted(check.HINDI), "book": sorted(check.BOOK), "stems": sorted(check.STEMS), "helps": list(check.HELPS), "tails": [plain(x) for x in check.TAILS], "ends": list(check.TAILS), "third": check.THIRD, "later": check.LATER.pattern, "small": sorted(check.SMALL), "happens": sorted(check.HAPPENS), "besides": [plain(x) for x in check.ELSE], "sounds": {"keep": sorted(sounds.KEEP), "not": sorted(sounds.NOT), "both": sorted(sounds.BOTH), "after": sorted(sounds.AFTER), "maybe": sorted(sounds.MAYBE), "give": list(sounds.GIVE), "endings": sounds.ENDINGS}})
(C / "said.json").write_text(sounds.DATA.read_text(encoding="utf-8"), encoding="utf-8")
if os.environ.get("WORDS"):
    keys = english.keys(); (C / "english.txt").write_text("\n".join(sorted(keys)) + "\n", encoding="utf-8"); check.KEYS = keys
    lex = check.load(os.environ["WORDS"], english=keys); (C / "words.txt").write_text("\n".join(w + (f"\t{sum(BITS[t] for t in check.FORMS[w]):x}" if w in check.FORMS else "") for w in sorted(lex) if w and " " not in w) + "\n", encoding="utf-8")
lex = {l.split("\t")[0] for l in (C / "words.txt").read_text(encoding="utf-8").splitlines()}
lines = [b for _, b in two.P] + [r for f in sorted((R / "design/talk/tries").glob("talk-*.json")) for m in json.loads(f.read_text(encoding="utf-8"))["talk"] if m["role"] == "assistant" for r in [m["content"], *m.get("others", [])]]
talks = [json.loads(f.read_text(encoding="utf-8")) for f in sorted((R / "design/talk/tries").glob("talk-*.json"))]
def faults(d): return [[check.check(m["content"], d["talk"][:i], "2m", lex, m.get("en") or ""), i] for i, m in enumerate(d["talk"]) if m["role"] == "assistant"]
SLIPS = json.loads((R / "tools/talk/slips.json").read_text(encoding="utf-8")); HARD = json.loads((R / "tools/talk/heard-wrong.json").read_text(encoding="utf-8"))["readings"].keys()
HEAD = {"when": "Saturday, 26 December, evening", "day": [], "wants": [], "aim": "ask about yesterday", "bond": "my mother", "calls": {"aama": "मामु"}}
W(R / "Core/Tests/NepaliCoreTests/Fixtures/talk.json", {
    "sounds": [[l, sounds.say(l), sounds.latin(l)] for l in dict.fromkeys([*lines, *(b for _, b, _ in bank.ALL), *HARD])],
    "plain": [[l, plain(l)] for l in lines[:40]],
    "english": [[w, english.key(w)] for w in "टेन्सन बिजी विकेन्ड ब्याट्री मोबाइल फेसबुक म्यासेज अपोइन्टमेन्ट कंप्युटर क्लास सिँगिङ ऐन एयरपोर्ट ट्याक्सीमा रेस्टुरेन्ट".split()], "reading": one.reading("aama", talks[0]["talk"][:9], "", HEAD), "drawn": [[w, f"2026-12-{d:02}", *agent.drawn(w, datetime.date(2026, 12, d))] for w in agent.NAME for d in (1, 9, 26, 27)], "slips": [[l, teacher.slip(l)] for l in SLIPS["slips"] + SLIPS["fine"]],
    "close": [[a, b, round(agent.close(a, b), 4)] for a, b in (("I watered the roof greens.", "I watered the spinach on the roof. (It's normal.)"), ("I bought ginger.", "How much sweet turmeric did I buy? (It's slightly odd.)"), ("", "x"))], "again": [[t, en, check.again(en, [{"role": "assistant", "en": e, "means": m} for e, m in t])] for t, en in (([["Fix the radio first.", "I can't sleep"], ["That radio needs work.", "I'm learning to swim"]], "Maybe the radio helps."), ([["Fix the radio first.", "the radio is broken"], ["That radio needs work.", "I'll fix it"]], "Maybe the cat helps."), ([["The dog barks.", "the dog is loud"], ["Feed the dog.", "the dog is hungry"]], "That dog again!"))],
    "misses": [[m, e, answers.miss(m, e)] for m, e in json.loads((R / "tools/talk/answers.json").read_text(encoding="utf-8"))],
    "spoken": [[t, one.spoken(t)] for t in ("Oh no, dear! Your *new* shoes?", "Well, sit down (please), my dear.", "I’ll say “yes”, sweetie.", "Oh, the rent. Ah well!", "That is a dear thing, child.", "Hmm… let me see.", "You should wear a warm shawl. Maybe you need to rest?", "Go. You must take a blanket.", "You should not go.")],
    "talks": [{"who": d["who"], "level": d["level"], "turns": [{k: m.get(k) for k in ("role", "content", "means", "en")} for m in d["talk"]], "faults": [{"at": i, "weight": sum(w for w, _ in f), "what": [y for _, y in f]} for f, i in faults(d)],
               "notes": [one.note(d["talk"][:i + 1], None, ["You told them (yesterday): x"] if i == 2 else ()) for i, m in enumerate(d["talk"]) if m["role"] == "user"]} for d in talks]})
print("words.txt", len(lex), "words;", len(lines), "lines compared")
