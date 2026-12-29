"""The memory of the family, kept by the app and not by the model. The owner on 28 December: "context is stored in the app as conversation evolves. llm is fed what is relevant to the conversation", "we need to have proper RAG and agent context storage", "dont pre-feed the answers".

Kept: every line as it was said, with who said it, who was there, when, and in which talk; and what is true for a person (their home, their life, their days). Nothing is boiled down by a model, so nothing gets changed on the way.
Found: by meaning (EmbeddingGemma 2 Text 270M, 165 MB, the same runtime as Gemma; a line takes some 10 to 40 ms) and by the words the two share, rare ones counting more. Both together put what fits first; below the floor nothing is given.
Who may know what is a rule here and never left to a model: a memory holds the names of those who know it, and a search only sees the memories of the one who's asking.
Given to the model: who the person is and what the two call each other, always. After that only what was found for this line, and the last few turns."""
import json, math, os, pathlib, re, sys, time
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import agent, check, free, one, two

MODEL = os.environ.get("MEANING", "/tmp/eg/eg.litertlm"); FLOOR = float(os.environ.get("FLOOR", "4")); WORDS = 2.0; HUB = 0.6
SPREAD = 0.018    # how far memories lie apart for everyday lines, measured on three sets: 0.016 to 0.019

END = re.compile(r"(हरूको|हरूले|हरूलाई|हरू|बाट|लाई|को|का|की|ले|मा|सँग|नै|पनि)$")
stem = lambda w: END.sub("", w) if len(w) > 4 else w


def words(s):
    """The words of a line that say what it's about. Nepali endings go, and a word counts as the same when one starts with the other and that's at least three letters."""
    return [w for w in (stem(x) for x in re.findall(r"[a-z']+|[\u0900-\u0963]+", s.lower())) if len(w) > 2 and w not in two.DULL and w not in PLAIN]


PLAIN = {stem(w) for w in "मलाई तिमी तपाईं हजुर गर्नु गर्छु गरेको भयो थियो छैन भएको आज हिजो भोलि अस्ति धेरै अलि राम्रो केही कति कहिले कहाँ किन कस्तो आमा बुवा बुबा त्यो त्यस एउटा अनि तर भन्नु भनेको hers their them about what when like want time day thing today yesterday आइतबार सोमबार मंगलबार बुधबार बिहीबार शुक्रबार शनिबार sunday monday tuesday wednesday thursday friday saturday told थिएँ थिए थियौ थिएन हुन्छ हुन्थ्यो भनेकी भनेँ भनेका भन्नुभयो सम्झना सम्झनु सम्झनुहुन्छ सम्झनुभयो सम्झिनुहुन्छ सम्झेको थाहा अहिले अघि गएको गएँ गयो थिएनन् remember was were did going".split()}
alike = lambda a, b: a == b or min(len(a), len(b)) >= 4 and (a.startswith(b) or b.startswith(a))


class Meaning:
    """Turns a line into numbers. How near a memory is to any line at all is taken off, or a few of them would come up for everything."""
    def __init__(s):
        import litert_lm as L, numpy as np, random
        s.np, s.e = np, L.EmbeddingEngine(MODEL, backend=L.Backend.CPU()); random.seed(4); s.any = [s.ask(b) for _, b in random.sample(two.P, 60)]
    def of(s, t): v = s.np.array(s.e.embed(t).embedding if hasattr(s.e, "embed") else s.e.compute_embedding(t).embedding, dtype=float).ravel(); return v / s.np.linalg.norm(v)
    def ask(s, line): return s.of("task: search result | query: " + line)
    def keep(s, ne, en): return s.of("title: none | text: " + (f"{ne} ({en})" if ne and en else ne or en))


class Memory:
    def __init__(s, meaning): s.m, s.all = meaning, []

    def add(s, en, ne="", by="", knows=(), day="", talk="", secret=False, via=""):
        """by: "them" (the learner), a person of the family, or "" for what's simply so. knows: who was there or was told."""
        v = s.m.keep(ne, en); hub = [float(b @ v) for b in s.m.any]; s.all.append({"en": en, "ne": ne, "by": by, "knows": set(knows), "day": day, "talk": talk, "secret": secret, "via": via, "v": v, "hub": HUB * sum(hub) / len(hub), "words": words(ne + " " + en)})

    def find(s, line, who, most=2, not_from="", floor=None, own=False, mine=False, life=True):
        """What this line brings up for this person, best first. Lines of the talk that's going on (not_from) aren't looked for, the model still has them in front of it. own: only what was said in a talk. mine: only what the learner said, and when nothing of it stands out, the newest two."""
        k = [x for x in s.all if who in x["knows"] and not (not_from and x["talk"] == not_from) and (own and x["by"] or not own and x["by"] != who)]
        k = [x for x in k if not (x["by"] == "them" and (asking(x["ne"] or x["en"]) or len(x["words"]) < 2))]    # what they only asked, or हजुर, tells nothing about them
        if not life: k = [x for x in k if x["by"]]
        if mine: k = [x for x in k if x["by"] == "them"]
        if not k: return []
        q = s.m.ask(line); near = [float(q @ x["v"]) - x["hub"] for x in k]; mid = sum(near) / len(near); score = [(n - mid) / SPREAD if len(k) > 2 else 0 for n in near]
        for w in set(words(line)):
            h = [any(alike(w, t) for t in x["words"]) for x in k]; n = sum(h)
            if n: rare = math.log((len(k) + 1) / n) / math.log(len(k) + 1); score = [a + (1.5 if mine else 1) * WORDS * rare * b for a, b in zip(score, h)]
        if life is not True: score = [a if x["by"] or a >= life or DAY.search(x["en"]) else -9 for a, x in zip(score, k)]    # something of their own life has to fit well: a neighbour who comes for tea is no answer to "shall we go to the tea garden?"
        best = sorted(zip(score, range(len(k))), key=lambda x: -x[0]); top = best[0][0]
        got = [{**k[i], "score": round(a, 1)} for a, i in best[:most] if a >= (FLOOR if floor is None else floor) and a >= .6 * top]
        return got or ([{**x, "score": 0} for x in k[::-1][:most]] if mine else [])


ASKS = re.compile(r"[?？]|(?<![\u0900-\u097f])(?:के|कति|कहिले|कहाँ|को|कसले|कसरी|किन|कस्तो|कुन)(?![\u0900-\u097f])")   # \\b would find को in अर्को
# What they'd think of it, or what to do: for that nobody has to have been told anything.
THINKS = re.compile(r"कस्तो|कसरी|होला|राम्रो छ|के (?:गर|लगा|पका|बना|दि|भन्ने|किन्)[^ ]*(?:ूँ|ऊँ|ने|ौँ|ुँ|नु)(?![\u0900-\u097f])|कि न")


# About themselves: what they did, or are doing. They always know that, so "nothing was told" would have them say "I don't know" to "what did you do today?". Not when somebody else is named.
OWN = re.compile(r"नु(?:भयो|भएको|भएन|हुँदै|हुन्छ|हुन्थ्यो|भा)|दिन कस्तो|what (?:did|are|do) you", re.I)
OTHERS = {"aama": "बुवा|बुबा|बाबा", "buwa": "आमा|ममी", "": r"(?<!पाईं)(?<!हजुर)(?<!हि)ले(?![\u0900-\u097f])|हरि|कमला|सानिमा|काका|दाइ|दिदी|भाइ|बहिनी|अंकल|आन्टी|साथी|छिमेकी|मामा|फुपू"}
TODAY = re.compile(r"आज|अहिले|अघि|बिहान|दिउँसो|दिन|today|now", re.I)
# Something somebody could have told them, or that's about the learner. Who's at the door or whether the rice is done isn't: that they simply say.
HEARD = re.compile(r"थाहा|भन्नुभ|भन्यो|मैले|मेरो|मेरी|मेरा|मलाई|you know|\bmy\b|\bI\b", re.I)
def could(l, who): return bool(HEARD.search(l) or agent.PAST.search(l) or re.search(OTHERS[who] + "|" + OTHERS[""], l))
def own(l, who): return bool(OWN.search(l)) and not re.search(OTHERS[who] + "|" + OTHERS[""], l)


NOTHING = "nothing you were told or lived through is about this"


asking = lambda l: bool(ASKS.search(l) or two.LOST.search(l))


def told(x, who, now=""):
    """One memory as the model gets it: the learner's own words, never a retelling."""
    day = f' ({x["day"]})' if x["day"] else ""; line = x["ne"] or x["en"]
    if x["by"] == who: return f'You told them{day}: "{x["en"] or line}"'
    if x["by"] != "them": return x["en"]
    if x.get("via") and x["via"] != who: return f'{agent.NAME[x["via"]]} told you{day} what they had said: "{line}"'
    return f'They told you{day}: "{line}"' + (" It's a secret between you two: the others at home don't know, and you told nobody." if x["secret"] else "")


MINE = re.compile(r"(?<![\u0900-\u097f])(?:मैले|मेरो|मेरी|मलाई|म)(?![\u0900-\u097f])|\b(?:I|my)\b")


DAY = re.compile(r"\b(?:today|yesterday|on (?:mon|tues|wednes|thurs|fri|satur|sun)day)\b", re.I)    # what happened these days isn't held to that
LIFE = 6.5; OLD = re.compile(r"पहिले|सानो(?:मा| हुँदा| छँदा)|बेला|हुन्थ्यो|थियो|when you were|used to")    # asked about the old days, their life is what it's about
GUARD = one.GUARD    # their own life comes up when they're asked about it, not when the learner tells some news


def look(memory, l, who, id=""):
    """Asked what they said themselves, the learner's own lines are looked through, and less is enough."""
    back = bool(agent.PAST.search(l)); return memory.find(l, who, not_from=id, own=back, floor=FLOOR - 1.5 if back else None, mine=back and asking(l) and bool(MINE.search(l)), life=not GUARD or asking(l) and (bool(OLD.search(l)) or LIFE))


def recall(memory, l, who, id="", day=()):
    """What goes beside a line. A question that nothing answers gets that said, or the model makes something up."""
    if two.LOST.search(l): return []
    if day and ASKS.search(l) and own(l, who) and TODAY.search(l): return ["today: " + x for x in day]
    got = look(memory, l, who, id)
    return [told(x, who) for x in got] or ([NOTHING] if ASKS.search(l) and not THINKS.search(l) and could(l, who) and not own(l, who) and one.act(l) in ("", one.ACTS[-1][1]) else [])


def talk(who, said, memory, when, lex, id="", day="", port=0, rag=True, front=(), show=print):
    """One talk the way the phone would do it. rag: only what's found goes beside the line. Without it everything in front (front) stands there from the start, as until 28 December."""
    out, t = [], []
    for l in said:
        a = time.time(); t.append({"role": "user", "content": l}); got = recall(memory, l, who, id) if rag else []; found = round(1000 * (time.time() - a))
        mind = {"when": when} if rag else {"when": when, "kept": list(front)}
        t[-1]["note"] = one.note(t, mind, got); r = one.reply(who, t, lex, "", port=port, mind=mind); t.append({"role": "assistant", "content": r["text"], "en": r["en"], "means": r["means"]})
        out.append({"who": who, "asked": l, "means": r["means"], "said": r["text"], "en": r["en"], "had": got, "found_ms": found, "ms": r["ms"], "in": r["tries"][0].get("in"), "tries": len(r["tries"]), "faults": r["faults"]})
        show(f'{l} | {r["text"]} | {r["en"]} | {" / ".join(got)} | {r["ms"]} ms' + (f' | written {len(r["tries"])} times' if len(r["tries"]) > 1 else ""))
    return out


def tried(f):
    """memory.py find <file>: a file with "kept" and "asked" (the right memory's id, or nothing). How often the right one comes, a wrong one, or nothing where nothing fits."""
    d = json.loads(pathlib.Path(f).read_text(encoding="utf-8")); m = Memory(Meaning()); n = {"right first": 0, "right, second": 0, "missed": 0, "wrong one given": 0, "rightly nothing": 0, "given for nothing": 0, "told a secret": 0}; ms = []
    for k in d["kept"]: m.add(k["en"], k.get("ne", ""), k.get("by", ""), k.get("knows") or ["aama"], k.get("day", ""), "", k.get("secret", False)); m.all[-1]["id"] = k["id"]
    for q in d["asked"]:
        a = time.time(); got = look(m, q["line"], q.get("who", "aama")); ms.append(1000 * (time.time() - a)); ids = [x["id"] for x in got]; w = q.get("want", "")
        key = ("rightly nothing" if not ids else "given for nothing") if not w else "missed" if not ids else "right first" if ids[0] == w else "right, second" if w in ids else "wrong one given"; n[key] += 1
        n["told a secret"] += any(x["secret"] and q.get("who", "aama") not in x["knows"] for x in got)
        if "-v" in sys.argv or key in ("missed", "wrong one given", "given for nothing"): print(q["line"], "|", w or "-", "|", " ".join(f'{x["id"]} {x["score"]}' for x in got) or "nothing", "|", key)
    print(json.dumps(n), "of", len(d["asked"]), "|", len(m.all), "memories | a search takes", round(sorted(ms)[len(ms) // 2]), "ms")


if __name__ == "__main__":
    if sys.argv[1] == "find": tried(sys.argv[2])
