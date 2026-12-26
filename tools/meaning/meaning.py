"""Which kind of answer was that? The same as Core's Meaning.swift, from the same rules (Core/Sources/NepaliCore/Resources/meaning.json).

python3 tools/meaning/meaning.py                  the answers in design/meaning/answers.json, from the written words
python3 tools/meaning/meaning.py --fixtures       writes the cases that Core's test compares Swift with, and Core's ways.json
python3 tools/meaning/meaning.py heard.json       the same count for a list of {"turn", "kind", "ne"}; kind "nonsense" makes no sense there"""
import collections, json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
def plain(s):
    for a, b in (("ई", "इ"), ("ी", "ि"), ("ऊ", "उ"), ("ू", "ु"), ("श", "स"), ("ष", "स"), ("ँ", ""), ("ं", ""), ("ब", "व"), ("ण", "न"), ("ङ", "न"), ("ञ", "न")): s = s.replace(a, b)
    return s
def norm(s):
    s = plain(re.sub(r"[।?!,.\-\u200c\u200d]", " ", s)); s = re.sub("([\u093e\u093f\u0941\u0947-\u094c])\\1+", r"\1", s); s = re.sub("न्?[चज]([\u0948य])", r"न्च\1", s)
    s = " " + re.sub(r"\s+", " ", s).strip() + " "; return re.sub(r" (हजुर|तपाइ)(ले|लाइ|को)? (?:न|नै|मि) $", r" \1\2 नि ", s)
# letters the listening takes for one another. Such a change costs half, and so does a vowel or a breath too many or too few
NEAR = ["कखगघ", "चछजझस", "टठडढतथदध", "पफवभउओ", "नम", "यइएै", "रलड", "ािेैौोुृ", "हअ"]
SOFT = set("ािेैौोुृ्ःयहअ")
def swap(a, b): return 0 if a == b else .5 if any(a in c and b in c for c in NEAR) else 1
def extra(a): return .5 if a in SOFT else 1
def off(stem, word, whole):
    """What it takes to turn the stem into the word, or into the beginning of it."""
    p = [0]
    for y in word: p.append(p[-1] + extra(y))
    for x in stem:
        q = [p[0] + extra(x)]
        for j, y in enumerate(word, 1): q.append(min(p[j] + extra(x), q[-1] + extra(y), p[j - 1] + swap(x, y)))
        p = q
    return p[-1] if whole else min(p)
class Rules:
    LIMIT = .17
    def __init__(self, d):
        self.small = set(norm(d["small"]).split()); self.idea = {}
        for k, v in d["ideas"].items():
            st = [(norm(x.rstrip("=").replace("_", " ")).strip(), x.endswith("=")) for x in v.split()]
            self.idea[k] = "(?: (?:" + "|".join(sorted({re.escape(a) + ("" if e else "[^ ]*") for a, e in st if a}, key=lambda x: (-len(x), x))) + ")(?= ))"
        self.stems = sorted({(norm(x.rstrip("=").replace("_", " ")).strip(), x.endswith("=")) for v in d["ideas"].values() for x in v.split()} | {(w, True) for w in self.small if len(w) > 2})
        self.stems = [(a, e) for a, e in self.stems if " " not in a and len(a) > (2 if a in self.small else 3)]; self.mended = {}
        self.known = re.compile("(?:" + "|".join(self.idea.values()) + ")")
        self.turns = {t: [(k, s == "sure", re.compile(re.sub("<([a-z]+)>", lambda m: self.idea[m[1]], r))) for k, s, r in L] for t, L in d["turns"].items()}
    def mend(self, w):
        """The known stem that a word nobody knows is nearest to, if it's near enough."""
        if w not in self.mended:
            c, _, a = min((off(a, w, e) / len(a), -len(a), a) for a, e in self.stems); rest = w[1:] # अँ runs into the next word at times
            self.mended[w] = "अ " + rest if w[0] == "अ" and len(rest) > 2 and self.known.search(f" {rest} ") else a if c <= self.LIMIT else w
        return self.mended[w]
    def kind(self, turn, text):
        n = norm(text)
        if not n.strip(): return None
        # two words side by side share one space, so <a><b> and "<a> x" both work
        odd = lambda w: w not in self.small and not self.known.search(f" {w} ")
        def fits(n):
            strange = any(odd(w) for w in n.split())
            return next((k for k, sure, r in self.turns[turn] if (sure or not strange) and r.search(n)), None)
        return fits(n) or fits(" " + " ".join(self.mend(w) if odd(w) else w for w in n.split()) + " ")


def main(args):
    rules = Rules(json.loads((ROOT / "Core/Sources/NepaliCore/Resources/meaning.json").read_text(encoding="utf-8")))
    own = json.loads((ROOT / "design/meaning/answers.json").read_text(encoding="utf-8"))
    rows = [(t, k, w) for t, d in own["turns"].items() for k, ws in d["kinds"].items() for w in ws] + [(t, "none", w) for t in own["turns"] for w in own["off"]]
    if "--fixtures" in args:
        extra = ["", " ", "हजुर ठीिक छु", "हजुरले नै", "सञचय छु", "हो निफू सधैँ छैन", "abc", "सन्चै!!", "सन्दै छु", "पोक लागेको छैन", "खानस है", "हुनन्छ एक चम्चा मात्र", "अमन पर्छ", "अठिक छ"]
        out = [[t, w, rules.kind(t, w)] for t, _, w in rows] + [[t, w, rules.kind(t, w)] for t in own["turns"] for w in extra]
        (ROOT / "Core/Tests/NepaliCoreTests/Fixtures/meaning.json").write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")).replace("],[", "],\n["), encoding="utf-8")
        (ROOT / "Core/Sources/NepaliCore/Resources/ways.json").write_text(json.dumps({t: d["kinds"] for t, d in own["turns"].items()}, ensure_ascii=False, indent=0), encoding="utf-8")
        return print(len(out), "cases")
    if args: rows = [(r["turn"], r["kind"], r["ne"]) for r in json.loads(pathlib.Path(args[0]).read_text(encoding="utf-8"))]
    c, odd = collections.defaultdict(collections.Counter), []
    for t, k, w in rows:
        g = rules.kind(t, w); fits = k not in ("none", "nonsense")
        for x in (t, "all"): c[x]["fit" if fits else "off"] += 1; c[x][("understood" if fits else "taken") if g else "not"] += 1; c[x]["kind"] += fits and g == k
        if g != (k if fits else None): odd.append((t, k, g, w))
    for t, n in c.items(): print(f"{t:10} understood {n['understood']}/{n['fit']}, the right kind {n['kind']}, taken though it makes no sense {n['taken']}/{n['off']}")
    for o in odd: print("  ", *o)


if __name__ == "__main__": main(sys.argv[1:])
