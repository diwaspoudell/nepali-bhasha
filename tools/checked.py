"""python3 tools/checked.py: the lines the app may teach with in a free talk, Core/Sources/NepaliCore/Resources/checked.json.
The owner on 29 December: it teaches only from checked lines. Checked means here: the line stands in our course or in a scene, and word for word at least three times in public Nepali text or talk
(web pages, podcasts, comments, counted on 25 December: design/talk/attested.json). A word counts as checked when a second source gives the same word for the same English (design/talk/words-checked.json).
Lines the owner has read and passed stand in design/talk/read-by-owner.json with "ok": true. No other line has been read by a native speaker. Needs EmbeddingGemma 2 (MEANING) for the numbers that find a near one."""
import json, pathlib, re, sys
R = pathlib.Path(__file__).resolve().parents[1]; sys.path.insert(0, str(R / "tools/talk"))
import check, memory
from recall import small, big

LEAST = 3
# Pieces of an English line that only explain the rest of it, or mean something else alone: nobody gets खाएँ for "I have".
NOTES = {"okay", "with respect", "politely", "on the phone", "where you are", "when you say what you did", "i have", "hot"}
# Parts that only mean this after the line before them: "Is it hot?" was about the chilli.
AFTER = {"पिरो छ", "यहीँ हुनुहुन्छ", "छिट्टै आउँछु", "फोन राखेँ है", "खाना हो", "मैले पनि खाएँ"}
# Right, and still nobody says it: gone through line by line on 31 December, after the owner asked whether anybody would say this, to this person, now.
# नमस्ते with तिमी, "I'm well, bye", hello and at once what's your name, or when are you coming.
POINTLESS = {"गर्दै छौ", "छौँ", "खाना हो दाल भात", "ए हो ल काम गर्नुस्", "पकाउँदै", "गर्‍यौ", "छैन", "खेल्दै", "त", "रे", "सन्चै छु ल फोन राखेँ है", "हेलो कहिले आउँछौ", "खाएँ बाइ", "ए राम्रो खाना खाँदै हुनुहुन्छ", "नमस्ते सन्चै छु तिमी नि", "हेलो तिम्रो नाम के हो", "खाएँ ल फोन गर है"}
key = lambda s: " ".join(re.findall(r"[\u0900-\u0963\u200d]+", s))


def asks(en):
    """What somebody would type for it: "eat, go and eat" is asked for as "eat" and as "go and eat". A remark after the first full stop isn't part of it."""
    a = re.split(r"[.!?] (?=[A-Z])", en)[0].strip(" .!"); b = [x.strip(" .!") for x in re.split(r"[,:;]", a)]
    return list(dict.fromkeys([a, *(b if all(len(x.split()) < 5 for x in b) else [])]))


def lines():
    N = json.loads((R / "design/talk/attested.json").read_text(encoding="utf-8")); out = {}
    def walk(o):
        if isinstance(o, dict):
            if o.get("ne") and o.get("en") and "{" not in o["ne"]:
                k = key(o["ne"]); parts = [key(x) for x in re.split(r"[।?!,]+", o["ne"]) if key(x)]; n = N.get(k) or (min(N.get(p, 0) for p in parts) if len(parts) > 1 else 0)
                if n >= LEAST:
                    x = out.setdefault(k, {"ne": o["ne"], "asks": []}); x["asks"] += [a for a in (asks(o["en"]) if len(parts) < 2 else [o["en"].strip(" .!")]) if a.lower() not in [b.lower() for b in x["asks"]]]
                # Said together in the course, but each part is a line of its own that people say: "Not yet. Have you eaten?"
                ne, en = ([x.strip() for x in re.findall(r"[^" + e + r"]+[" + e + r"]?", t) if x.strip()] for t, e in ((o["ne"], "।?!"), (o["en"], ".?!")))
                if len(ne) == len(en) > 1:
                    for a, b in zip(ne, en):
                        if N.get(key(a), 0) >= LEAST and key(a) not in AFTER:
                            x = out.setdefault(key(a), {"ne": a, "asks": []}); x["asks"] += [c for c in asks(b) if c.lower() not in [d.lower() for d in x["asks"]]]
            for v in o.values(): walk(v)
        elif isinstance(o, list):
            for v in o: walk(v)
    for f in ("course.json", "scenes.json", "content.json"): walk(json.loads((R / "Core/Sources/NepaliCore/Resources" / f).read_text(encoding="utf-8")))
    return list(out.values())


if __name__ == "__main__":
    L = lines(); W = [{"ne": w, "asks": asks(re.sub(r"\s*\(.*?\)", "", e)), "word": True} for w, e in json.loads((R / "design/talk/words-checked.json").read_text(encoding="utf-8")).items()]
    P = R / "design/talk/read-by-owner.json"; L += [{"ne": x["ne"], "asks": x["asks"], "read": True} for x in (json.loads(P.read_text(encoding="utf-8")) if P.exists() else []) if x.get("ok")]    # read by the owner, who grew up with Nepali
    have = {key(x["ne"]) for x in L}; L += [w for w in W if key(w["ne"]) not in have]; m = memory.Meaning()
    L = [x for x in L if key(x["ne"]) not in POINTLESS]
    for x in L: x["asks"] = [a for a in x["asks"] if a.lower().strip(" ?") not in NOTES] or x["asks"]
    for x in L: x["v"] = small(m.keep("", x["asks"][0]))
    (R / "Core/Sources/NepaliCore/Resources/checked.json").write_text("[\n" + ",\n".join(" " + json.dumps(x, ensure_ascii=False) for x in L) + "\n]\n", encoding="utf-8"); print(len(L), "of them words:", len(L) - len(have))
