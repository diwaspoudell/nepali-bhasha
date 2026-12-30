"""The teacher nobody sees. After each line of the learner it may give the person one hint for the answer. It's a rule, not a model: a model that was asked for hints made them up for their own
sake ("Market food is always best"), and one that picked from a list was right in 4 of 8. This is quick, always the same, and rather silent than wrong.
python3 tools/talk/teacher.py      how many slips it finds, and how often it takes a fluent line for one"""
import json, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import check, two
from words import plain

AIMS = {"lost": "They don't follow well. Speak shorter and simpler.",
        "short": "They only say a word or two. Tell something small of your own that's easy to react to.", "asks": "Don't end with a question this time."}
WHO = {**{plain(w): {"1"} for w in ("म", "मैले")}, **{plain(w): {"2m"} for w in ("तिमी", "तिमीले")}, **{plain(w): {"2h"} for w in ("तपाईं", "तपाईंले", "तपाई", "तपाइँ")}}
TODAY = re.compile("(छु|छौ|न्छ|न्छन्|छौं)$".replace("ं", "[ंँ]?")); DONE = re.compile("(को|का|की|दै)$")

# What textbooks warn English speakers of, as far as a pattern can tell it. In 15,231 lines of people who grew up with Nepali these find four.
END = r"(?![\u0900-\u0963])"
SLIP = re.compile("|".join(plain(x) for x in (
    r"(?:^| )मैले (?:(?![^ ]*(?:एर|ेर|दै) )[^ ।?!,]+ ){0,2}(?:गएँ|आएँ|बसेँ|सुतेँ|उठेँ|पुगेँ|थाकेँ|हिँडेँ|रोएँ|जन्मेँ)" + END,       # म गएँ
    r"(?:^| )(?:मको|हामीको|तिमीको)" + END,                                                                                      # मेरो, हाम्रो, तिम्रो
    r"(?:^| )कहिल्यै (?![^।?!]*(?:न|नँ)(?:$|[ ।?!]))[^।?!]*(?:न्छु|छु|न्छ|न्छौँ)(?:$|[।?!])",                                             # never goes with a no
    r"वटा (?:छोरी|छोरा|दाइ|दिदी|भाइ|बहिनी|साथी|मान्छे|मानिस|बच्चा)" + END,                                                              # people are counted with जना
    r"(?:^| )(?:मसँग|मसित) (?:[^ ।?!,]+ ){0,3}(?:दाइ|दिदी|भाइ|बहिनी|छोरी|छोरा|बुवा|आमा|परिवार) (?:छ|छन्|छे)(?:$|[।?! ])",              # मेरो दाइ
    r"(?:^| )(?:उहाँ|वहाँ|उहाँले) (?:[^ ।?!,]+ ){0,2}(?:आयो|गयो|खायो|भन्यो|बस्यो|दियो|गर्छ|जान्छ|आउँछ)(?:$|[।?!])",                             # respect in the ending too
    r"(?:^| )म (?:भोको|भोक|तिर्खा|जाडो|निद्रा|मन पर्छ|मन पर्छु)(?: |$)")))                                                            # मलाई


def slip(line):
    """The verb doesn't go with म, तिमी or तपाईं, it speaks of now although the line says yesterday, or it's one of the usual slips above."""
    if SLIP.search(plain(line)): return True
    for part in re.split(r"[।?!,…]|\.\.+", line):
        w = check.WORD.findall(part); at = [i for i, x in enumerate(w) if plain(x) in WHO]
        for n, i in enumerate(at):
            rest = w[i + 1:at[n + 1] if n + 1 < len(at) else len(w)]; tags = [check.tags(x) for x in rest if x != "किन"]
            if any(x in ("र", "अनि", "पनि") for x in rest[:1]) or any(x.endswith("ले") for x in rest): continue      # somebody else comes in
            tags = [t for t in tags if t]
            if not tags or any("x" in t for t in tags): continue                                                             # no verb we know, or a form that goes with anybody
            if not any(t & (WHO[plain(w[i])] | ({"1p"} if "1" in WHO[plain(w[i])] and any(plain(x) == plain("हामी") for x in w) else set())) for t in tags): return True
        if any(plain(x) == plain("हिजो") for x in w) and not any(plain(x) in map(plain, ("आज", "भोलि", "अहिले")) for x in w) and w and TODAY.search(w[-1]) and not any(DONE.search(x) for x in w[:-1]) and check.tags(w[-1]) and not DONE.search(w[-1][:-2]): return True
    return False


def aim(talk):
    """The hint for the answer to the last line in this talk, or nothing. A slip gives none: how it's said right comes from the checked lines (Checked.swift), not from a model."""
    mine = [m["content"] for m in talk if m["role"] == "user" and m["content"] != two.ENTER]; theirs = [m["content"] for m in talk if m["role"] == "assistant"]
    if not mine: return ""
    if len([l for l in mine[-3:] if two.LOST.search(l)]) > 1: return AIMS["lost"]
    if two.LOST.search(mine[-1]): return ""                                                      # that has a rule of its own
    if len(mine) > 2 and all(len(check.WORD.findall(l)) < 3 for l in mine[-3:]): return AIMS["short"]
    return AIMS["asks"] if len(theirs) > 1 and all(t.strip().endswith("?") for t in theirs[-2:]) else ""


if __name__ == "__main__":
    d = json.loads((pathlib.Path(__file__).parent / "slips.json").read_text(encoding="utf-8")); R = pathlib.Path(__file__).resolve().parents[2]
    missed = [l for l in d["slips"] if not slip(l)]; wrong = [l for l in d["fine"] if slip(l)]
    more = {x["ne"] for f in ("heard.json", "heard-2.json") for x in json.loads((R / "design/meaning" / f).read_text(encoding="utf-8"))}; odd = [l for l in more if slip(l)]
    print(f"slips found {len(d['slips']) - len(missed)} of {len(d['slips'])}; fluent lines taken for slips {len(wrong)} of {len(d['fine'])} and {len(odd)} of {len(more)} more")
    for l in missed: print("  missed:", l)
    for l in wrong + sorted(odd): print("  not a slip:", l)
    sys.exit(bool(wrong or len(missed) > len(d["slips"]) / 4 or len(odd) > len(more) / 100))
