"""Everybody in the family is an agent of their own: a character that lasts, days that differ, and a memory of what they and the learner told each other.
Nobody knows what only somebody else was told. What's fit to pass on goes on the family's one list, with whom it came from.
All of them run on the one model, one at a time. What's here runs between talks, never while the learner waits.

A home is a dictionary, kept as a file: {"aama": {"kept": [{"by": "you"|"them", "en", "day"}], "days": {"2026-12-26": [...]}, "talks": n}, ..., "family": [{"from", "en", "day"}], "kin": {"aama": {"bond": "my mother", "calls": {"aama": "मामु"}}}}
python3 tools/talk/agent.py <home.json> <person> <2026-12-26T19:10> "line" ...    one visit: they speak first, then answer each line, then remember"""
import datetime, json, os, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import check, free, one, two

REPLY = one.reply if os.environ.get("ONE") else free.reply

KEEP = 40                                                                   # lines of memory for each person
ALSO = {"aama": "buwa", "buwa": "aama"}
NAME = {"aama": "Aama", "buwa": "Buwa"}


def when(now):
    h = now.hour; return f'{now:%A}, {now.day} {now:%B}, {"early morning" if h < 7 else "morning" if h < 11 else "midday" if h < 15 else "afternoon" if h < 18 else "evening" if h < 21 else "night"}'


def ago(day, now):
    n = (now.date() - datetime.date.fromisoformat(day)).days; return "earlier today" if n < 1 else "yesterday" if n == 1 else f"{n} days ago" if n < 14 else "some weeks ago"


def same(a, b): x = two.bag(a) - two.DULL; return bool(x) and len(x & (two.bag(b) - two.DULL)) >= .6 * len(x)


def lines(text, most, longest=16):
    out = [re.sub(r"^[\s\-*•\d.)]+", "", l).strip() for l in text.split("\n")]; return [l for l in out if 3 <= len(l.split()) <= longest][:most]


def who_is(who, home=None):
    p = free.PEOPLE[who]; return f'{free.filled(who, p["who"], (home or {}).get("kin", {}).get(who))} You are {p["how"]}. {" ".join(p["always"])} These days: {" ".join(p["wants"])}'


DAY = "\n\nIt's {when}. What happened to you today? Write two small, ordinary things, in simple English, one a line, eight to twelve words each, each starting with \"I\", as you would tell it. The first is about {a}, the second about {b}. Say exactly what happened, with who or what, so that somebody could ask about it. They have to fit who you are and the season in Kathmandu. No big news, nobody ill, nothing about the person you talk to."


def drawn(who, now):
    """What this day is about. Worked out from the date alone, so that nothing has to be kept, and the same doesn't come back for sixteen days."""
    a = free.PEOPLE["areas"]; n = now.toordinal() * 2 + (7 if who == "buwa" else 0); return a[n * 5 % len(a)], a[(n + 1) * 5 % len(a)]


def day(home, who, now, port=0):
    """What's true for this person today. It's thought up once, then it stays so."""
    me = home.setdefault(who, {"kept": [], "days": {}, "talks": 0}); k = now.date().isoformat()
    if k not in me["days"]:
        a, b = drawn(who, now)
        r = free.ask([{"role": "system", "content": who_is(who, home) + DAY.format(when=when(now), a=a, b=b)}, {"role": "user", "content": "Your day."}], port, temperature=.9, seed=now.toordinal() + len(who), max_tokens=90)
        me["days"][k] = [l for l in lines(r["text"], 2, 18) if l.startswith("I ")]
    return me["days"][k]


def mind(home, who, now, talk, aim="", port=0):
    """What this person has in their head for the next answer. Of older talks: the newest lines, and those nearest to what was just said."""
    me = home[who]; en = [m["en"] for m in talk if m.get("en")]; line = " ".join(filter(None, [talk[-1].get("content", "") if talk else "", *en[-2:]]))
    kept = me["kept"]; near = sorted(kept[:-6], key=lambda k: -len((two.bag(k["en"]) - two.DULL) & two.bag(line)))[:3]; near = [k for k in near if two.bag(k["en"]) - two.DULL & two.bag(line)]
    heard = [f for f in home.get("family", []) if f["from"] != who][-3:]
    fresh = lambda s: not any(same(s, e) for e in en)
    return {"when": when(now), "day": [x for x in day(home, who, now, port) if fresh(x)], "always": free.PEOPLE[who]["always"], "wants": [w for w in free.PEOPLE[who]["wants"] if fresh(w)],
            "kept": [f'{"They told you" if k["by"] == "them" else "You told them"} ({ago(k["day"], now)}): {k["en"]}' for k in near + kept[-6:]], "heard": [f'{NAME[f["from"]]} told you ({ago(f["day"], now)}) about the person you talk to now: {f["en"]}' for f in heard if fresh(f["en"])], "aim": aim, **home.get("kin", {}).get(who, {})}


PAST = re.compile(r"हिजो|अस्ति|सम्झ|भनेको|भनेकी|बिर्स|yesterday|last time|remember|told you|I said", re.I)


def recall(home, who, now, talk):
    """What comes back to them because of the line just said: what's nearest to it, and what the learner told lately when the line looks back."""
    l = talk[-1]["content"]; line = two.bag(" ".join([l, *[f"{b}" for a, b in two.words_in(l)], *[m["en"] for m in talk if m.get("en")][-2:]])) - two.DULL; kept = home[who]["kept"]
    got = [k for k in kept if k["by"] == "them"][-4:] if PAST.search(l) else []; got += [k for k in sorted(kept, key=lambda k: -len(two.bag(k["en"]) & line))[:2] if two.bag(k["en"]) & line and k not in got]
    return [f'{"They told you" if x["by"] == "them" else "You told them"} ({ago(x["day"], now)}): {x["en"]}' for x in got]


HUSH = re.compile(r"नभन(?!े)|नसुना|थाहा नदि|थाहा नहोस्|भन्नु ?(हुन्न|हुँदैन|भएन)|भन्नुहुन्न|गोप्य|सेक्रेट|don.?t (tell|let)|do not tell|\bsecret|between (us|you and me)|to yourself|mustn.?t know", re.I)


ASKED = "asked you to tell nobody: "


def open_to_all(kept, told):
    """What may be mentioned at home: nothing that shares a word with what they asked to keep quiet, on this day or an earlier one."""
    quiet = [two.bag(k["en"][len(ASKED):]) - two.DULL for k in kept if k["en"].startswith(ASKED)]; return [t for t in told if not any(q & two.bag(t["en"]) for q in quiet)]


def hushed(talk):
    """What they asked to keep quiet. No model is trusted with it: from such a talk nothing is passed on at home."""
    mine = [i for i, m in enumerate(talk) if m["role"] == "user"]
    for n, i in enumerate(mine):
        after = talk[i + 1].get("means") or "" if i + 1 < len(talk) else ""
        if HUSH.search(talk[i]["content"]) or HUSH.search(after): b = talk[mine[n - 1] + 1].get("means") if n else ""; return ASKED + (b or after or "what you talked about")
    return ""


REMEMBER = "\n\nBelow is a talk you just had. Which few things would you still know next week? Write at most five lines in simple English, at most twelve words each, only what was really said, each starting with \"They:\" or \"I:\":\n\"They: ...\" for what they told you about their own life.\n\"I: ...\" for what you told them about yourself or promised.\nWrite \"they\" for the person, never he or she. Say when, if it was about a day. Not what they only asked. No greetings, no food offered, no feelings about the talk."
PASS = "You are {me} in a Nepali family. Which of these things, that {them} told you, would you naturally mention to {other} at home? Not what they asked you to keep to yourself, and not what's private or embarrassing. Answer with the numbers only, or \"none\"."


def remember(home, who, talk, now, port=0):
    """After a talk: what stays with this person, and what they'd tell at home."""
    me = home[who]; said = "\n".join(x for m in talk if m["role"] == "assistant" for x in ([f'They: {m["means"]}'] if m.get("means") else []) + [f'I: {m["en"]}'])
    r = free.ask([{"role": "system", "content": who_is(who, home) + REMEMBER}, {"role": "user", "content": said}], port, temperature=.2, seed=3, max_tokens=130); new = []
    for l in r["text"].split("\n"):
        m = re.match(r"\W*(They|I)\b[:\s]*(.+)", l.strip())
        if m and not re.match(r"(they )?asked\b", m[2], re.I) and not any(same(m[2], k["en"]) for k in new):
            me["kept"] = [k for k in me["kept"] if not (same(m[2], k["en"]) or same(k["en"], m[2]))]     # what's newer takes the place of what it's about: was buying, has bought
            new.append({"by": "them" if m[1] == "They" else "you", "en": m[2].strip(), "day": now.date().isoformat()})
    quiet = hushed(talk)
    new = new[:5]
    if quiet: new.append({"by": "them", "en": quiet, "day": now.date().isoformat()})
    me["kept"] = (me["kept"] + new)[-KEEP:]; me["talks"] += 1
    theirs = open_to_all(me["kept"], [k for k in new if k["by"] == "them"])
    if theirs and not quiet:
        r = free.ask([{"role": "system", "content": PASS.format(me=NAME[who], them="someone younger in the family", other=NAME[ALSO[who]])}, {"role": "user", "content": "\n".join(f"{i + 1}. {k['en']}" for i, k in enumerate(theirs))}], port, temperature=0, max_tokens=12)
        for i in {int(x) for x in re.findall(r"\d", r["text"])}:
            if 0 < i <= len(theirs): home.setdefault("family", []).append({"from": who, "en": theirs[i - 1]["en"], "day": now.date().isoformat()})
    return new


# The teacher picks, it doesn't write: hints it made up itself went into the answers for their own sake ("Market food is always best").
AIMS = ["", "speak shorter and simpler, they don't follow well", "they make small mistakes: say what they mean the right way inside your answer, without a word about it", "they only say a word or two: tell something small of your own that's easy to react to",
        "don't end with a question", "stay with what they just told you"]
TEACH = """You are a teacher. You read a talk between {name} and someone who learns to speak Nepali. What this learner can do: {can}.
Which one describes the learner's last lines best?
1. Nothing special. The talk goes well by itself.
2. The learner doesn't follow {name}: they say so, or answer something else.
3. The learner makes mistakes in the grammar or takes a wrong word. A line that is only short has no mistake.
4. The learner has answered with a single word or two each time.
5. {name} has ended every answer with a question.
6. The learner told something that matters to them, and {name} went on to something else.
Answer with the number only. When in doubt, 1."""


def told_lines(who, talk): return [f'{"Learner" if m["role"] == "user" else NAME[who]}: {m["content"]}' + (f' ({m["en"]})' if m.get("en") else "") for m in talk[-6:]]


def aim(who, talk, can, port=0):
    said = "\n".join(told_lines(who, talk))
    r = free.ask([{"role": "system", "content": TEACH.format(name=NAME[who], can=can or "not known yet")}, {"role": "user", "content": said}], port, temperature=0, max_tokens=3)
    n = re.search(r"\d", r["text"]); return AIMS[int(n[0]) - 1] if n and 0 < int(n[0]) <= len(AIMS) else ""


BACK = "Say in plain English what this Nepali sentence means, exactly as it stands, also when it's odd. One short line."
ODD = re.compile(r"\b(odd|unusual|incorrect|nonsens\w*|unclear|doesn't make|not natural|grammatical\w* wrong)", re.I)


def opener(who, talk, lex, level="", port=0, mind=None, tries=3):
    """The first line has time: nobody waits for an answer yet. Each try is read back into English; what comes back differently, or odd, isn't said."""
    got = []
    for i in range(tries):
        r = free.ask(one.reading(who, talk, level, mind), port, temperature=.4 if i == 0 else .9, seed=5 + i, max_tokens=60); p = one.parse(r["text"]); f = check.check(p["text"], [], free.PEOPLE[who]["says"], lex, p["en"])
        b = free.ask([{"role": "system", "content": BACK}, {"role": "user", "content": p["text"]}], port, temperature=0, max_tokens=30)["text"]; got.append({**p, "faults": [y for _, y in f], "back": b, "score": close(p["en"], b) - .3 * sum(x for x, _ in f)})
        if got[-1]["score"] >= .4: break
    return max(got, key=lambda x: x["score"])


def close(a, b):
    """How much of one English line is in the other, from 0 to 1. What's called odd counts for less."""
    x, y = two.bag(a) - two.DULL, two.bag(re.split(r"[(\n]", b)[0]) - two.DULL; return len(x & y) / max(1, len(x | y)) - (.5 if ODD.search(b) else 0)


def visit(home, who, now, said, lex, level="", can="talks in whole sentences", port=0, show=print, teacher=False):
    day(home, who, now, port); once = mind(home, who, now, [], port=port); head = (lambda t, a="": {**once, "aim": a}) if REPLY is one.reply else (lambda t, a="": mind(home, who, now, t, a, port)); talk = [{"role": "user", "content": two.ENTER}]; r = opener(who, talk, lex, level, port, head(talk)) if REPLY is one.reply else REPLY(who, talk, lex, level, port=port, mind=head(talk)); show(f"-- {when(now)}\n  {who}: {r['text']}  ({r['en']})  {'; '.join(r['faults'])}")
    talk = [{"role": "assistant", "content": r["text"], "en": r["en"], "faults": r["faults"]}]; hint = ""
    for l in said:
        talk.append({"role": "user", "content": l}); talk[-1]["note"] = one.note(talk, head(talk, hint), recall(home, who, now, talk)); r = REPLY(who, talk, lex, level, port=port, mind=head(talk, hint)); talk.append({"role": "assistant", "content": r["text"], "means": r["means"], "en": r["en"], "faults": r["faults"], "ms": r["ms"], "tokens": [r.get("in"), r.get("out")], "others": [t["text"] for t in r["tries"] if t["text"] != r["text"]], **({"aim": hint} if hint else {})}); used, hint = hint, ""
        show(f"  you: {l}  ({r['means']})\n  {who}: {r['text']}  ({r['en']})  [{r['ms']} ms{', ' + '; '.join(r['faults']) if r['faults'] else ''}]" + (f"  aim: {used}" if used else ""))
        if teacher and len(talk) % 4 == 1: hint = aim(who, talk, can, port=port)
    new = remember(home, who, talk, now, port); show("  keeps: " + " / ".join(f'{k["by"]}: {k["en"]}' for k in new) + "\n  family: " + " / ".join(f'{f["from"]}: {f["en"]}' for f in home.get("family", [])))
    return talk


if __name__ == "__main__":
    f = pathlib.Path(sys.argv[1]); home = json.loads(f.read_text(encoding="utf-8")) if f.exists() else {}
    lex = check.load(pathlib.Path(__file__).resolve().parents[2] / "Core/Sources/NepaliCore/Resources/words.txt")
    t = visit(home, sys.argv[2], datetime.datetime.fromisoformat(sys.argv[3]), sys.argv[4:], lex, os.environ.get("LEVEL", ""), show=lambda s: print(s, flush=True), teacher=bool(os.environ.get("TEACHER"))); home.setdefault("visits", []).append({"who": sys.argv[2], "at": sys.argv[3], "talk": t})
    f.write_text(json.dumps(home, ensure_ascii=False, indent=1), encoding="utf-8")
