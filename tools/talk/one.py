"""One step instead of three: what they meant, the answer in English and the same in Nepali come out of one reading, so that the first sentence can be spoken as soon as it's there.
The person's instructions, the examples and the phrases stay the same for a whole talk, so the phone reads them once, before the talk, and then only what's new.
Order "men": meant, English, Nepali. Order "enm": English, Nepali, and what was meant last, while the person already speaks."""
import os, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import bank, free, two

BANK = int(os.environ.get("BANK", "1")); NEAR = "How people talk about such things, for the words and the sound, not to repeat: "
ORDER = os.environ.get("ORDER", "enm"); STYLE = int(os.environ.get("STYLE", "60"))
HEAD = {"m": "They mean:", "e": "I answer:", "n": "In Nepali:"}
RULE = """

Answer in three short lines.
"They mean:" what they just said, in English. Nepali leaves out who does it: without a person it's usually about themselves; -ऊँ न and -औँ न mean let's.
"I answer:" what you'd really say back, in English, like a real {role} at home: one or two whole sentences with who does it (I, you, he), at most eight words each, concrete, with your own opinion or a bit of teasing. Pick up the very thing they said, or tell something of your own that it reminds you of. If they asked, answer. What nobody told you about them, you don't know: say so. Never like a counsellor or a proverb. Don't keep telling them to sit, eat or rest.
"In Nepali:" the same the way a {role} in Kathmandu says it to {to}. Not word by word. {says} Short everyday words in Devanagari. No Hindi. English words that people mix in every day are fine. A gentle ask for later ends in -नु है; the short order is for right now: जाऊ न, never जानु न. A yes or no is said with the verb that was asked: गयौ? गएँ; छ? छैन.

How things are said at home:
{phrases}"""


def style():
    """The same for everybody and every turn: phrases from all over the list."""
    step = max(1, len(two.P) // STYLE); return two.P[::step][:STYLE]


def lines(m, e, n): d = {"m": m, "e": e, "n": n}; return "\n".join(f"{HEAD[k]} {d[k]}" for k in ORDER)


def rule():
    return RULE if ORDER == "men" else RULE.replace('Answer in three short lines.\n"They mean:" what they just said, in English. Nepali leaves out who does it: without a person it\'s usually about themselves; -ऊँ न and -औँ न mean let\'s.\n', "Answer in three short lines. Nepali leaves out who does it: without a person it's usually about themselves; -ऊँ न and -औँ न mean let's.\n").replace("\n\nHow things", '\n"They mean:" what they had said, in English.\n\nHow things')


def system(who, mind=None, level=""):
    k = free.kin(who, mind)[0]; m = {x: y for x, y in (mind or {}).items() if x != "aim"}
    return free.brief(who, m) + two.LEVELS[level] + rule().format(role=k[1], to=k[3], says=free.SAYS[free.PEOPLE[who]["says"]], phrases="\n".join(f"{a} = {b}" for a, b in style()))


def note(talk, mind=None, recall=()):
    """What only this turn needs. It goes with the learner's line, after everything that stays."""
    l = talk[-1]["content"]; w = two.words_in(l) + two.words_for(l); out = []; last = next((m["en"] for m in reversed(talk) if m.get("en")), "")
    if last and two.LOST.search(l): out.append(f'They didn\'t understand your last line, "{last}". Say it again, shorter and easier, nothing new.')
    if l == two.ENTER: out.append("You speak first: one thing of your day, or what they told you last time. At most seven words. Not \"come in\", not \"sit\".")
    if w: out.append("; ".join(f"{a} = {b}" for a, b in w))
    b = bank.near(l) if BANK and l != two.ENTER and not two.LOST.search(l) else []
    if b: out.append(NEAR + " / ".join(f"{x} = {y}" for x, y in b))
    if recall: out.append("What you remember, use only what this line is about: " + " / ".join(recall))
    if mind and mind.get("aim"): out.append("Hint: " + mind["aim"])
    return f"\n({' '.join(out)})" if out else ""


def reading(who, talk, level="", mind=None):
    show = [m for q, x, ne in two.SHOW[who] for me, en in [x.replace("They mean: ", "").split("\nI answer: ")] for m in ({"role": "user", "content": q}, {"role": "assistant", "content": lines(me, en, ne)})]
    out = [{"role": "system", "content": system(who, mind, level)}, *show]
    for i, m in enumerate(talk):
        if m["role"] == "assistant": out.append({"role": "assistant", "content": lines(m.get("means") or "nothing yet", m["en"], m["content"])})
        else: out.append({"role": "user", "content": m["content"] + (m.get("note") or note(talk[:i + 1], mind))})
    if talk[0]["role"] == "assistant": out.insert(1 + len(show), {"role": "user", "content": two.ENTER})
    return out


YES = re.compile(r"^\s*(हो|होइन|हैन|अँ|अहँ)\s*[,।!]\s*(?=\S+\s+\S)")


# Hunger, cold and sleep come to somebody: मलाई भोक लाग्यो, never म भोक लाग्यो. "तिमी मन पर्छ" is left alone, it means "I like you".
FEEL = re.compile(r"(^|[ ,।?!])(म|तिमी|तपाईं)(?= (?:[^ ।?!,]+ )?(?:भोक|निद्रा|तिर्खा|प्यास|जाडो|गर्मी|थकाइ|थकाई|डर|रिस|दुःख|दुख|खुसी|खुशी|अल्छी|चिसो|लाज|नरमाइलो|रमाइलो) (?:[^ ।?!,]+ )?ला(?:ग्यो|ग्छ|ग्ला|गेको|गेन|गेछ|ग्दैन|ग्थ्यो))")


def straight(text, line):
    """गाडी चलाउनुभएको छ? is answered with छैन, not होइन. The word goes when nobody asked हो?; what follows it says it all."""
    text = FEEL.sub(lambda m: m[1] + ("मलाई" if m[2] == "म" else m[2] + "लाई"), text).replace("ें", "ेँ")    # किनें is written किनेँ, and sounds the same
    return text if set(re.findall(r"[\u0900-\u0963]+", line)) & {"हो", "होइन", "हैन", "होला"} else YES.sub("", text)


def parse(t):
    g = lambda k: (re.search(re.escape(HEAD[k]) + r"[ \t]*(.*)", t) or [None, ""])[1].strip(); en = g("e")
    if not en and HEAD["n"] in t: en = t.split(HEAD["n"])[0].strip().split("\n")[-1].strip()                # it sometimes leaves the first heading out
    return {"means": g("m"), "en": en, "text": g("n")}


def reply(who, talk, lex, level="", tries=2, port=0, mind=None):
    """Written once. Only a heavy fault (3 or more) has it written again."""
    import check
    ms, all_ = 0, []
    for i in range(tries):
        q = reading(who, talk, level, mind)
        if i: a = next((y[13:] for y in all_[-1]["faults"] if y.startswith("again about: ")), ""); q[-1]["content"] += f" (Not about {a} again, answer what they said.)" if a else " (Say it another way.)"
        r = free.ask(q, port, temperature=.4 if i == 0 else .8, seed=5 + i + len(talk) + 100 * int(os.environ.get("SEED", "0")), max_tokens=130); ms += r["ms"]; p = parse(r["text"]); p["text"] = straight(p["text"], talk[-1]["content"])
        f = check.check(p["text"], [] if two.LOST.search(talk[-1]["content"]) else talk[:-1], free.PEOPLE[who]["says"], lex, p["en"]); all_.append({**p, "faults": [y for _, y in f], "w": sum(x for x, _ in f), "out": r.get("out"), "in": r.get("in")})
        if all_[-1]["w"] < 3 and p["en"]: break
    b = min(all_, key=lambda x: x["w"]); return {**b, "ms": ms, "tries": all_}
