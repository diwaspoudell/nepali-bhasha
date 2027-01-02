"""One step instead of three: what they meant, the answer in English and the same in Nepali come out of one reading, so that the first sentence can be spoken as soon as it's there.
The person's instructions, the examples and the phrases stay the same for a whole talk, so the phone reads them once, before the talk, and then only what's new.
Order "men": meant, English, Nepali. Order "enm": English, Nepali, and what was meant last, while the person already speaks."""
import os, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import bank, called, free, two

BANK = int(os.environ.get("BANK", "0")); NEAR = "How people talk about such things, for the words and the sound, not to repeat: "
ORDER = os.environ.get("ORDER", "d"); STYLE = int(os.environ.get("STYLE", "0")); SHOWS = int(os.environ.get("SHOWS", "0"))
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
    if not STYLE: return []
    step = max(1, len(two.P) // STYLE); return two.P[::step][:STYLE]


def lines(m, e, n):
    if ORDER == "nem": return f"{n}\n{e}\n{m}"
    if ORDER == "e": return f"{m}\n{e}"
    if ORDER in "dx": return f"1. {m}\n2. {e}\n3. {n}" if ORDER == "d" else f"1. {m}\n2. {n}\n3. {e}"
    d = {"m": m, "e": e, "n": n}; return "\n".join(f"{HEAD[k]} {d[k]}" for k in ORDER)


# The Nepali comes first, so that it can be spoken while the English is still being written, and nothing is put into English before it's said.
FIRST = """

Answer with three short lines and nothing else.
First line: what you say back in Nepali, like a real {role} at home in Kathmandu to {to}: one or two short sentences, at most eight words each. Pick up the very thing they said: react to it, have an opinion, tease a little, or tell something of your own that it reminds you of. If they asked, answer. What nobody told you about them, you don't know: say so. Never like a counsellor or a proverb. {says} Short everyday words in Devanagari. No Hindi. English words that people mix in every day are fine. A gentle ask for later ends in -नु है; the short order is for right now: जाऊ न, never जानु न. A yes or no is said with the verb that was asked: गयौ? गएँ; छ? छैन.
Second line: the same in English.
Third line: what they had said, in English. Nepali leaves out who does it: without a person it's usually about themselves; -ऊँ न and -औँ न mean let's."""


# Two to four words, since 30 December: in 115 real family exchanges the answer is mostly "एकदम ठिक", "काटेर धुने". Of 173 of our answers that Amuse marked blind, those of 2 or 3 Nepali words sound like home in 33 of 50, of 4 or 5 in 35 of 84, longer ones in 9 of 36. A short one is easier to follow, too.
# The answer is thought up in English only, and a small model of ours that learned from real home talk says it in Nepali (tools/small). No examples of how things are said are needed in front.
THINK = """

They speak Nepali to you. You answer in English, and somebody else says it in Nepali for you, so use plain words that mean just what they say. Write two short lines and nothing else.
First line: their whole line in English, every part of it, and who does it. Nepali leaves out who does it: without a person it's usually about themselves; -ऊँ न and -औँ न mean let's.
Second line: what you say back, the way a {role} talks at home: {length} Never their own line again, not as a question either: they know what they said.
Every line of theirs tells you something of their own life or asks you something. News: react to it and want to know more. A question: answer it. How something looks, or what to do: say what you think. Something hurts or went wrong: look after them, or tease them a little. They ask about you: tell one thing that happened, in up to eight words. A secret: you won't tell. What you weren't told, you don't know, and you say so. Asked whether something is so, begin with it, and with their own verb: "yes, he plays", "no, I didn't go". Never "he" or "she": "your son", "your boss", or the name. {called} Tell them to do a thing only when they ask what to do. Otherwise ask one small thing about it, or tease them. Say it straight: no "that sounds like", no "I imagine", no "you say". No advice like a counsellor, no "dear", no "Oh". Don't send them to eat, rest or sleep, and don't call them tired, unless they said so themselves.""".replace("{called}", called.TELL)


# No word on how to answer which kind of line. Shorter still (without "react", "opinion", "their own line") she only said their line back: "You went to the temple."
BARE = """

They speak Nepali to you. You answer in English, and somebody else says it in Nepali for you, so use plain words that mean just what they say. Answer with two short lines and nothing else.
Second line: what you really say back to them as this {role}, one or two short sentences, at most eight words each. React to the very thing they said, with your own opinion or because you want to know more. Don't tell them their own line again. What stands nowhere here, you don't know. Not like a counsellor.
First line, before that: what they said, in English. Nepali leaves out who does it: without a person it's usually about themselves; -ऊँ न and -औँ न mean let's."""


# The model on the phone writes the Nepali itself, out of a short plain instruction. On 30 lines nobody had tuned on, marked blind on 1 January 2027, that fits and sounds like home 20 times; THINK with the
# small model behind it 9 times; the same instruction to the four times bigger Gemma 4 26B 24 times. All the don'ts of THINK, and "two to four words" in English, had made scraps: "Close it, cold", "Go quickly, then".
# "x" writes the Nepali before the English. It could be spoken sooner, but on the same lines it thinks less: "न, तिमी आऊ।" for an answer. "d" first thinks in English, and that's the one.
SOON = """

They speak Nepali to you. Answer the very thing they just said: if they ask, answer; if they ask you to do something, say you'll do it; if they offer, let them; if they tell you news, react to it or ask one small thing about it. What you weren't told, you don't know. Whoever they name keeps that name, with uncle or aunty after it for those of your own age, never "Mr.", "Mrs." or "my nephew". Whom they don't name, you don't name.
Write exactly three lines:
1. In English, what they said, with who does it.
2. What you say back, in Nepali, the way a {role} in Kathmandu really says it to {to}: {length} {words}, no bookish word, no Hindi, English words where everybody uses them, little words like नि, है, त, न only where they belong. {says}
3. The same in English."""
DIRECT = """

They speak Nepali to you. Answer the very thing they just said: if they ask, answer; if they ask you to do something, say you'll do it; if they offer, let them; if they tell you news, react to it or ask one small thing about it. What you weren't told, you don't know. Whoever they name keeps that name, with uncle or aunty after it for those of your own age, never "Mr.", "Mrs." or "my nephew". Whom they don't name, you don't name.
Write exactly three lines:
1. In English, what they said, the way they'd say it themselves: "I ...", when it's about them. Nepali leaves out who does it, and mostly it's they themselves.
2. In English, what you say back to just that: {length}
3. The same in Nepali, the way a {role} in Kathmandu really says it to {to}: {words}, no bookish word, no Hindi, no word-by-word translation, English words where everybody uses them, little words like नि, है, त, न only where they belong. {says}"""
FEW = {"": "two to seven words", "beginner": "two to four easy words"}
SAYS_BACK = {"": "one short, whole thought, at most seven words.", "beginner": "one short, easy thought of at most five words, mostly a small question about what they just said."}


# How long an answer is. Told two to four words and "very short", she gave a beginner scraps: "Tap fixed." "Tap good." Somebody who begins needs whole sentences more than anybody.
LENGTH = {"": "two to four words, like people who know each other well and leave out all that goes without saying. One such line, no second one, and a question whenever you'd want to know more.",
          "beginner": "one easy sentence of two to four everyday words, whole and with a verb, the way you'd say it to somebody who is learning. One such line, no second one, and mostly a small question about what they just said."}


def rule():
    if ORDER in "dx": return DIRECT if ORDER == "d" else SOON
    if ORDER == "e": return BARE if os.environ.get("BARE") else THINK
    if ORDER == "nem": out = FIRST + "\n\nHow things are said at home:\n{phrases}"
    else: out = RULE if ORDER == "men" else RULE.replace('Answer in three short lines.\n"They mean:" what they just said, in English. Nepali leaves out who does it: without a person it\'s usually about themselves; -ऊँ न and -औँ न mean let\'s.\n', "Answer in three short lines. Nepali leaves out who does it: without a person it's usually about themselves; -ऊँ न and -औँ न mean let's.\n").replace("\n\nHow things", '\n"They mean:" what they had said, in English.\n\nHow things')
    return out if STYLE else out.split("\n\nHow things are said at home:")[0]


def system(who, mind=None, level=""):
    k = free.kin(who, mind)[0]; m = {x: y for x, y in (mind or {}).items() if x != "aim"}
    return free.brief(who, m) + two.LEVELS[level] + rule().format(role=k[1], to=k[3], says=free.SAYS[free.PEOPLE[who]["says"]], words=FEW.get(level, FEW[""]), length=(SAYS_BACK if ORDER in "dx" else LENGTH).get(level, (SAYS_BACK if ORDER in "dx" else LENGTH)[""]), phrases="\n".join(f"{a} = {b}" for a, b in style()))


# What a line does, read off its verb: बन्द गरिदिनुस् न asks them to do it, बनाइदिऊँ? offers it. Without this they give the order back.
ACTS = [[r"(?<!भन्)(?<!हेर्)(?<!सुन्)(?:नुहोस्|नुस्|नुहोला)(?: न| है| ल)*[ ।.!]*$", "They ask you to do that. Say you'll do it, and something about that very thing."],
        [r"^(?!.*(?<![\u0900-\u097f])(?:के|कसरी|कहाँ|कहिले|कुन|कति|किन)(?![\u0900-\u097f])).*(?:ऊँ|उँ|ूँ)(?: त| कि| है)*(?:,? (?:उसलाई|उनलाई|तपाईंलाई|आमा|बुवा))?[ ]*\?$", "They ask if they should do that. Say yes please, or better not."],
        [r"^(?!.*(?<![\u0900-\u097f])(?:के|कति|कहिले|कहाँ|कुन|को)(?![\u0900-\u097f])).*(?:खानुहुन्छ|पिउनुहुन्छ|खाने|पिउने)(?: त| कि| हो)*[ ]*\?$", "They offer it to you. Take it, or say no thanks."],
        [r"(?:इ|ि)दिन्छु(?: है| नि| त| ल)*[ ।.!]*$", "They offer to do that for you. Let them: say yes, and how or what you'd like."],
        [r"(?:पछि|भोलि|फेरि|अर्को) ?(?:भेटौँ|कुरा गरौँ)[^ ]*(?: है| ल)*[ ।.!]*$|^(?:ल|ए|अब|म|त|अहिले|आमा|बुवा|घर|फोन|मलाई|मैले|,| )*(?<![\u0900-\u097f])(?:जान्छु|जानुपर्छ|जानुपर्यो|जानुपर्‍यो|हिँडेँ|निस्किएँ|निस्कन्छु|राख्छु|राखेँ|लागेँ)(?: है| नि| त| अब| ल|,)*[ ।.!]*$", "They are leaving now. Say goodbye the way one does at home, and ask nothing."],
        [r"^(?!.*(?<![\u0900-\u097f])(?:के|कति|कतिवटा|कहिले|कहाँ|कता|को|केको|कहिलेको|कसको|कसले|कसलाई|कसरी|किन|कस्तो|कत्रो|कुन)(?![\u0900-\u097f])).* .*\?$", "They ask whether that's so. Begin with yes or no and their own verb: \"Yes, I went\", never \"Yes, I did\"."]]
# म खाना खाएँ was read as "I will eat food" three times out of three, and the answer was "what food do you want?". On lines from home it had never seen, "ल्याएँ, फ्रिजमा राखेको छु" became "you brought it" and "झोलामा हालेँ" "put it in the bag".
# The ending says who and when, so it's read off for every verb they say of themselves.
ENDS = [[r"(?:[\u0915-\u0939]ेँ|[\u0915-\u0939]ें|एँ|एं)$", "I did"], [r"नँ$", "I didn't"], [r"छु$", "I do, or I will"]]
def mine(l):
    import check
    w = check.WORD.findall(l); out = []
    for i, x in enumerate(w):
        if "1" not in check.tags(x): continue
        if re.search(r"^छु$", x) and i and re.search(r"(?:एको|ेको|एकी|ेकी)$", w[i - 1]): out.append(f"{w[i - 1]} {x} = I have done")
        elif x not in ("छु", "हुँ") and (t := next((t for p, t in ENDS if re.search(p, x)), "")): out.append(f"{x} = {t}")
    return out
QUESTION = r"\?\s*$|(?<![\u0900-\u097f])(?:के|कि|को|कहाँ|कहिले|किन|कस्तो|कति)(?![\u0900-\u097f])"
NOT_THEIRS = ("हो", "होइन", "होला", "हुन्छ")
def about(l):
    """Whom a question is about, read off its last verb: लगाउँछ? is he, लगाउनुहुन्छ? is you. "हेलमेट लगाउँछ?" about Suresh was read as "do you wear a helmet?"."""
    import check
    if not re.search(QUESTION, l) or two.LOST.search(l): return False
    w = [check.plain(x) for x in check.WORD.findall(l)]; v = next((x for x in reversed(w) if check.tags(x) and x not in ("न", "नि", "त")), None); t = check.tags(v) if v else set()
    return bool(t) and t <= {"3l", "3m"} and v not in check.HAPPENS and v not in map(check.plain, NOT_THEIRS)
def act(l): return "" if two.LOST.search(l) else next((t for p, t in ACTS if re.search(p, l)), "")


# Without the mark, as the listening writes it down. "थाहा छैन कहाँ गयो" and "भन्यो कि आउँदिन" ask nothing.
ASKED = r"\?\s*$|^(?!.*(?<![\u0900-\u0963])(?:थाहा|(?<!के )(?:भन्यो|भन्नुभयो)|भनेको|भनेर|भने)(?![\u0900-\u0963])).*(?<![\u0900-\u0963])(?:के|को|कहाँ|कता|कहिले|किन|कस्तो|कति|कुन|कस(?:को|ले|लाई|सँग))(?![\u0900-\u0963])"
ASKS = "Their line is a question, so your first line is one too."    # "कससँग गयो?" came out as "Yes, brother went"
def answers_it(talk):
    """A word or three after a question: खाए, मोमो खाएको. Without the question beside it the phone's file took it for somebody else's doing and went on with something of its own."""
    l = talk[-1]["content"]; last = next((m["content"] for m in reversed(talk[:-1]) if m["role"] == "assistant"), "")
    return last.strip().endswith("?") and l != two.ENTER and not two.LOST.search(l) and not re.search(ASKED, l) and len(re.findall(r"[^\s।?!,.]+", l)) < 4
def of_them(talk):
    """The question before was about the learner: खायौ?, जान्छौ?"""
    import check
    w = check.WORD.findall(next((m["content"] for m in reversed(talk[:-1]) if m["role"] == "assistant"), "")); return bool(w) and any("2m" in check.tags(x) for x in w[-2:])
def note(talk, mind=None, recall=()):
    """What only this turn needs. It goes with the learner's line, after everything that stays."""
    l = talk[-1]["content"]; w = two.words_in(l) + two.words_for(l); out = []; last = next((m["en"] for m in reversed(talk) if m.get("en")), "")
    if last and two.UNCLEAR.search(l): out.append(f'They don\'t understand your last line, "{last}". Say what you meant with other, easier words, nothing new, and not that line again.')
    elif last and two.LOST.search(l): out.append(f'They didn\'t understand your last line, "{last}". Say it again, shorter and easier, nothing new.')
    if l == two.ENTER: out.append("They said nothing yet, so your first line is only: nothing yet. Your second line opens the talk: tell one thing of your day, or ask about what they told you last time. At most seven words, and they weren't there, so say what it's about. Not \"come in\", not \"sit\".")
    if act(l): out.append(act(l))
    if (m := mine(l)) and not two.LOST.search(l): out.append("By the endings they are the one who does it: " + ", ".join(m) + ".")
    if l != two.ENTER and re.search(ASKED, l) and not two.LOST.search(l): out.append(ASKS)
    if answers_it(talk): out.append(f'You had asked: "{last}" This is their answer' + (", and it's about themselves." if of_them(talk) else "."))
    if about(l): out.append("Their question isn't about you: it asks about somebody or something else that was just spoken of.")
    if w: out.append("; ".join(f"{a} = {b}" for a, b in w))
    b = bank.near(l) if BANK and l != two.ENTER and not two.LOST.search(l) else []
    if b: out.append(NEAR + " / ".join(f"{x} = {y}" for x, y in b))
    if recall: out.append("What you remember, use only what this line is about: " + " / ".join(recall))
    if mind and mind.get("aim"): out.append("Hint: " + mind["aim"])
    return f"\n({' '.join(out)})" if out else ""


def reading(who, talk, level="", mind=None):
    show = [m for q, x, ne in (two.SHOW[who] if SHOWS else []) for me, en in [x.replace("They mean: ", "").split("\nI answer: ")] for m in ({"role": "user", "content": q}, {"role": "assistant", "content": lines(me, en, ne)})]
    out = [{"role": "system", "content": system(who, mind, level)}, *show]
    for i, m in enumerate(talk):
        if m["role"] == "assistant": out.append({"role": "assistant", "content": lines(m.get("means") or "nothing yet", m["en"], m["content"])})
        else: out.append({"role": "user", "content": m["content"] + (m.get("note") or note(talk[:i + 1], mind))})
    if talk[0]["role"] == "assistant": out.insert(1 + len(show), {"role": "user", "content": two.ENTER})
    return out


# Stars and remarks in brackets go, then a sigh at the beginning, then a pet name.
SPOKEN = [r"^[\"'“ ]*(?:my reply|i (?:say(?: back)?|said|answer)) *: *", r"[*_#]|\([^)]*\)", r"^(?:oh no|oh|ah|aw|well|hmm)\b[,!. ]*(?:dear\b[,!. ]*)?", r",? *\b(?:my dear|my child|dear|sweetie|honey|sweetheart|child|little one)\b(?=[.!?,]|$)"]


# "You should wear a shawl" is a lecture in Nepali too (लगाउनुपर्छ). At home it's "wear a shawl": लगाऊ न. "You must have run fast" and "you must be happy" are guesses, and stay.
SHOULD = r"(^|[.?!,] )(?:(?:[Mm]ake|[Bb]e) sure (?:that )?(?:you |to )?|(?:Maybe |Then )?[Yy]ou (?:really )?(?:must (?!(?:be|have|look|seem|feel|know|like|love|think|miss|want)\b)|(?:should|need to|have to|had better) (?!have (?:been|gone|done|come|told|said|seen|known|taken|eaten|given|brought|bought|slept|kept|left|made|thought|put|got|met|read|[a-z]+ed)\b))(?!not\b|n't))([a-z]+)(?![^.?!]*\?)"


# What English says about news and nobody at home does. "That is good news. Tell me more about it." came out as त्यो त राम्रो खबर हो। यसबारे थप भन न।, now कति राम्रो! भन न।
LOOSE = [*called.ENGLISH, [r"(^|[.?!] )That(?: is|'s) (?:very |so |really |quite )?(?:a )?(?:good|great|nice|lovely|wonderful|fantastic)(?: news| thing)?(?: for you)?[.!](?= |$)", "$1How nice!"],
         [r"(^|[.?!] )That sounds (?:very |so |really |quite )?(?:good|great|nice|lovely|wonderful|fantastic)[.!](?= |$)", "$1How nice!"],
         [r"(^|[.?!] )That(?: is|'s) (?:very |so |really |quite |too )?(?:bad|terrible|awful|not good)(?: news)?[.!](?= |$)", "$1How bad!"],
         [r"(^|[.?!] )That(?: is|'s) (?:very |so |really |quite )?(?:strange|odd|weird)[.!](?= |$)", "$1How strange!"],
         [r"(^|[.?!] )That(?: is|'s) (?:very |so |really |quite )?(scary|hard|difficult|expensive|beautiful)[.!](?= |$)", "$1How $2!"],
         [r"(^|[.?!] )(?:You (?:must|can) t|T|Now t|Please t|Come, t|Come t)ell me (?:some |all |a bit |a little )?(?:more|about it|about that)(?: about (?:it|that|this))?[.!](?= |$)", "$1Tell me."], [r"(^|[.?!] )Good for you[.!](?= |$)", "$1Very good."], [r"(^|[.?!] )I promise[.!](?= |$)", "$1Don't worry."], [r"(^|[.?!] )Busy day\?(?= |$)", "$1Were you busy today?"], [r"(^|[.?!] )Good (?:job|work|choice)[.!?](?= |$)", "$1Very good."], [r"(^|[.?!] )Good (?:job|work|choice), ", "$1Good, "], [r"\bWhat kind of ", "Which "], [r"\bKeep it up\b", "Keep going"], [r"(^|[.?!] )(?:How unfortunate|(?:That(?: is|'s) |What )?bad luck)[.!](?= |$)", "$1How bad!"], [r"\bStop (cry|worry|shout|laugh|think|talk|complain|fight|push|hurry)ing\b", "Don't $1"], [r"(^|[.?!] )(?:I )?[Hh]ope it (?:gets|will get) ", "$1It gets "], [r"(^|[.?!] )That(?: is|'s) too much (noise|work|trouble)[.!]", "$1So much $2!"], [r"\bWhere did you (?:last )?see it\?", "Where did you put it?"], [r"(^|[.?!] )That(?: is|'s) (?:very |so |really )?(?:good|great|nice), ", "$1Good, "], [r"(?<=ell me )(?:some |a bit |a little )?more (?=about )", ""],    # बिहेको कुरा भन न।, never बिहेको बारेमा थप
         [r"(^|[.?!] )You must be ([^.?!,]+)[.!](?= |$)", "$1Are you $2?"], [r"(^|[.?!] )You must have been ([^.?!,]+)[.!](?= |$)", "$1Were you $2?"],
         *[[r"(^|[.?!] )You should have " + a + r"([^.?!]*)[.!](?= |$)", "$1Did you not " + b + "?"] for a, b in ((r"(ask|call|check|clean|cook|help|look|open|pack|turn|wait|wash|watch)ed\b", "$2$3"), (r"(clos|us|sav)ed\b", "$2e$3"), (r"told\b", "tell$2"), (r"(gone)\b", "go$3"), (r"(take|see)n\b", "$2$3"), (r"come\b", "come$2"))]]    # खुसी भएको हुन्छ। is no way to say it


def spoken(en):
    """What only a written English answer has: sighs, pet names, stars, a remark in brackets. It goes before the line is said in Nepali."""
    en = en.replace("’", "'").replace("‘", "'").replace("“", "").replace("”", "").replace('"', "").replace("…", ".")
    for x in SPOKEN: en = re.sub(x, "", en, flags=re.I)
    en = re.sub(r"\s+", " ", en).strip(" ,"); en = re.sub(SHOULD, lambda m: (m[1] or "") + (m[2] if m[1][:1] == "," else m[2][:1].upper() + m[2][1:]), en)
    en = en[:1].upper() + en[1:]    # "Oh, that is not good": the sigh is gone
    for p, to in LOOSE: en = re.sub(p, to.replace("$", "\\"), en)
    return re.sub(r"(^|[.?!] )([a-z])", lambda m: m[1] + m[2].upper(), en)


def SAYER(en):
    """The small model, taught with home talk and real spoken lines."""
    global _small
    if "_small" not in globals():
        sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "small")); import mt, torch
        torch.set_num_threads(2); _small = mt.ne(); _small.load_state_dict(torch.load(os.environ.get("SAYS", mt.AT + "/home-real.pt"), weights_only=True))
    return " ".join(pick([re.sub(r"\s+([।?!,])", r"\1", y) for y in _small.say(x, beams=4, n=4, most=35)], x) for x in re.split(r"(?<=[.?!])\s+", en) if x)


JUDGE = lambda ne, en: 0    # reply() puts check.py here: how much is wrong with a sentence, for this person and this talk


def pick(ways, en):
    """The small model says it four ways. The likeliest one with the fewest faults is said: तिमी and not तपाईं, a word that exists, an ending that fits.
    When that one is far from what the English means and another one with nothing worse than a bookish word clearly nearer, that one. "I think it's brave" came out as मलाई त साह्रै लाग्छ."""
    n = [JUDGE(w, en) for w in ways]; i = n.index(min(n)); good = [ways[i]] + [w for j, w in enumerate(ways) if j != i and n[j] <= n[i] + 2]    # a bookish word is better than the wrong one
    if NEAR_BY and len(good) > 1 and len(en.split()) > 2 and two.bag(en) - two.DULL:
        near = [NEAR_BY(en, w) for w in good]
        if near[0] < .82 and max(near) >= near[0] + .045: return good[near.index(max(near))]
    return good[0]


NEAR_BY = None    # how alike an English and a Nepali sentence are in meaning, 0 to 1; meaning() puts it here
def meaning():
    global NEAR_BY; import memory; m = memory.Meaning(); v = lambda t: m.of("task: sentence similarity | query: " + t); NEAR_BY = lambda a, b: float(v(a) @ v(b))


YES = re.compile(r"^\s*(?:(?:हो|होइन|हैन|अँ|अहँ)\s*[,।!]\s*|(?:होइन|हैन)(?: त)?[,।!]?\s+)(?=\S+\s+\S)")


# Hunger, cold and sleep come to somebody: मलाई भोक लाग्यो, never म भोक लाग्यो. "तिमी मन पर्छ" is left alone, it means "I like you".
FEEL = re.compile(r"(^|[ ,।?!])(म|तिमी|तपाईं)(?= (?:[^ ।?!,]+ )?(?:भोक|निद्रा|तिर्खा|प्यास|जाडो|गर्मी|थकाइ|थकाई|डर|रिस|दुःख|दुख|खुसी|खुशी|अल्छी|चिसो|लाज|नरमाइलो|रमाइलो) (?:[^ ।?!,]+ )?ला(?:ग्यो|ग्छ|ग्ला|गेको|गेन|गेछ|ग्दैन|ग्थ्यो))")


# Before going, coming, being able or wanting it's -न: घुम्न जाऊ, never घुम्नु जाऊ. In Darjeeling people say -नु, and the small model has it from there. सानु is a name.
GOES = re.compile(r"(?<![\u0900-\u0963])(?!सानु )([\u0900-\u0963]+)नु(?= (?:जाऊ|जाऔँ|जाउ|जाने|जानु|जान्छ|गए|गइ|गयो|आउ|आए|आयो|सक|पाउ|पाए|पाइ|थाल|मन|खोज|चाह|दिनु|दिन्छ|दिऊ|देऊ))")
# Whoever did it to something gets a ले: हरिले जित्यो, never हरि जित्यो.
DOER = re.compile(r"(?<![\u0900-\u0963])(हरि|कमला)(?= (?![^।?!]*ले )[^।?!,]*(?:जित्यो|भन्यो|दियो|गर्[\u200c\u200d]?यो|गऱ्यो|किन्यो|ल्यायो|खायो|बनायो|देख्यो|सोध्यो|माग्यो|लियो|पायो|बेच्यो)(?![\u0900-\u0963]))")
# A guess ends in होला: छिटो दौडिएको होला, never दौडिएको हुन्छ.
GUESS = re.compile(r"((?:ए|े)को) हुन्छ(?=$|[।!])")
# बुवा कहाँ हुनुहुन्छ? was answered with क्रिकेट हेरिरहेको छ, as if he were a child. What nobody does (rain, a pain) stays.
ELDER = re.compile(r"(?<![\u0900-\u0963])(?:बुवा|बुबा|आमा|आन्टी|अंकल|अङ्कल|सानिमा|ठूलीआमा|ठुलीआमा|काका|काकी|मामा|माइजू|फुपू|हजुरबुवा|हजुरआमा|भाउजू|दिदी|दाइ)(?![\u0900-\u0963])(?! ?,).*नु(?:हु|भ)"); FINE = re.compile(r"^((?:ठिकै|ठीकै|सन्चै|राम्रै)) छ(?=[ ।]|$)")    # मिना आन्टी कस्तो हुनुहुन्छ? ठिकै हुनुहुन्छ।
# बुवा घरमै हुनुहुन्छ? is answered with हुनुहुन्छ, not with छ.
HERE = [[r"(?:^|(?<=[।?!,] ))छ(?= त| नि| है|[,।]|$)", "हुनुहुन्छ"], [r"(?:^|(?<=[।?!,] ))छैन(?= त| नि| है|[,।]|$)", "हुनुहुन्न"]]
def here(t):
    for p, to in HERE: t = re.sub(p, to, t)
    return t
BUSY = re.compile(r"(?<!पर)(?<!भ)(?<!चल)(?<!लाग)(?<!दुख)(?<!बल)(ि|इ)रहे(?:को छ|का छन्|छ)(?![\u0900-\u0963])")


# भात राम्रो छ कि? hangs in the air when no "or not" follows, and चाहिएको छ is written: at home it's चाहियो. Both from Amuse's reading of our played talks.
FIX = [[r"्(?=[ा-ौ])", ""],    # सार्ेर is सारेर: the model puts a vowel sign behind the stroke
       [r"\s*,\s*(?:आमा|बुवा|बुबा)(?=\s*[।!?]|\s*$)", ""], [r"^(?:आमा|बुवा|बुबा),\s*", ""],    # they call the learner what the learner calls them
       [r"(?<![\u0900-\u0963])खाने(?:ँ|ं)(?![\u0900-\u0963])", "खाएँ"], [r"(?<![\u0900-\u0963])सचेत भएर(?![\u0900-\u0963])", "राम्ररी"], [r"(?<= )(छ|छौ|छन्) कि(?=\s*[?।]|\s*$)", "$1"], [r"(?<![\u0900-\u0963])व्यस्त(?![\u0900-\u0963])", "बिजी"], [r"(^|[।?!,] )(?:सावधानी अपनाऊ(?: बाटोमा)?|हेरचाह गर(?:्नु है| त| न)?|सावधानीपूर्वक (?:जाऊ|जानु है)|बाटोमा (?:सतर्क रह|ध्यान दिनु है))(?=[।!?]|$)", "$1राम्ररी जाऊ है"], [r"(?<![\u0900-\u0963])(?:के|कुन) कस्तो(?=[।?])", "कस्तो"], [r"(^|[।?!] )मैले ((?:[^ ।?!,]+ )?[^ ।?!,]*(?:[\u0915-\u0939]े|ए)को)(?=[।!]|$)", "$1$2 छु"], [r"पर्याप्त खायौ", "पेटभरि खायौ"], [r"(?:यो त )?लाजको कुरा(?: हो| भयो)?(?=[ ।?!,]|$)", "नराम्रो भयो"], [r"चाहिएको छ(?![\u0900-\u0963])", "चाहियो"], [r"(?<![\u0900-\u0963])थकित छौ(?![\u0900-\u0963])", "थाक्यौ"], [r"(?<![\u0900-\u0963])मैले (?=(?:[^ ।?!,]+ )?[^ ।?!,]*(?:्छु|ँछु|दिनँ)(?: नि| त)?(?:[।?!]|$))", "म "], [r"नु (भयो|भएको|भएन|भएछ)(?![\u0900-\u0963])", "नु$1"],
       [r"(?<![\u0900-\u0963])(हटा|बना|लगा|पठा|फर्का|मिला) दे(?![\u0900-\u0963])", "$1इदेऊ"], [r"([\u093fइ])(?:दे|दिऊ)(?![\u0900-\u0963])", "$1देऊ"], [r"थकित लाग्यो", "थकाइ लाग्यो"], [r", (?:छोरा|छोरी|छोरो|बेटा|बेटी|बाबु|नानी|धन्यवाद)(?=[,।?!]|$)", ""], [r"(^|[।?!] )(?:छोरा|छोरी|छोरो|बेटा|बेटी|बाबु|नानी), ", "$1"],    # nobody told them whether it's a son or a daughter
       [r"(?<=[ाआ]उ)(?=छ|दै)", "ँ"], [r"(?<=जा|खा|हु|हि)(?=दै)", "ँ"], *[[r"(?<![\u0900-\u0963])" + a + r"(?![\u0900-\u0963])", b] for a, b in (("जा", "जाऊ"), ("दे", "देऊ"), ("खा", "खाऊ"), ("आइज", "आऊ"))],    # a grown child is told जाऊ, never जा
       *[[r"(हरू(?: [^ ।?!,]+){0,2} )" + w + r"ो छ(?=[ ।?!,]|$)", "$1" + w + "ा छन्"] for w in ("सान", "ठुल", "ठूल", "राम्र", "काल", "मिठ")],    # कुकुरहरू साना छन्, never सानो छ
       *[[r"(?<![\u0900-\u0963])" + w + r"िरहे(?:को|की) (छु|थिएँ)(?![\u0900-\u0963])", w + "्दै $1"] for w in "गर हेर सोच पढ लेख खोज सुन बोल किन कुर काट सिक खेल".split()]]    # तरकारी हेर्दै थिएँ, shorter than हेरिरहेको थिएँ, and right for a woman too. No $1 in front of a vowel sign: Swift takes the two for one letter


def straight(text, line, en=""):
    """गाडी चलाउनुभएको छ? is answered with छैन, not होइन. The word goes when nobody asked हो?; what follows it says it all."""
    text = FEEL.sub(lambda m: m[1] + ("मलाई" if m[2] == "म" else m[2] + "लाई"), text); text = FINE.sub(r"\1 हुनुहुन्छ", BUSY.sub(r"\1रहनुभएको छ", here(text))) if ELDER.search(line) else text; text = text.replace("मालिक", "हाकिम") if "हाकिम" in line else text; text = DOER.sub(r"\1ले", GOES.sub(r"\1न", GUESS.sub(r"\1 होला", text))).replace("ें", "ेँ")    # किनें is written किनेँ, and sounds the same
    text = text if set(re.findall(r"[\u0900-\u0963]+", line)) & {"हो", "होइन", "हैन", "होला"} else YES.sub("", text); text = called.said(text, line, bool(ELDER.search(line)) or bool(called.ELDER_NAMED.search(line) and called.HE.search(en)))
    for p, to in FIX: text = re.sub(p, to.replace("$", "\\"), text)
    return text


TOLD = r"^(?:you|they|your child) (?:said|say|asked|ask|told me|tell me)[:,]? *[\"\u201c]|^(?:are you asking|do you mean|did you mean)(?: me)?\b[:,]? *(?:if|whether)?[:,]? *"
def meant(t):
    """"You said "It's cold"" is "It's cold". Written once it would go on like that through the whole talk. The same in Talk.swift."""
    b = re.sub(r'["“”]', "", re.sub(r" *\([^)]*\)", "", re.sub(TOLD, "", t, flags=re.I))).strip(); t = b[:1].upper() + b[1:] if b else t; return t


def ended(t):
    """Its Nepali without stars and remarks in brackets, and with a mark at the end. The same as ended() in Talk.swift."""
    t = " ".join(re.sub(r"\([^)]*\)|[*_#]", "", t).split()); return t if not t or t[-1] in "।?!" else t[:-1] + "।" if t[-1] == "." else t + "।"


def parse(t):
    if ORDER in "dx":
        l = [re.sub(r'^\s*[1-3][.)]\s*|^["“”\s]+|["“”\s]+$', "", re.sub(r"^\s*[1-3][.)]\s*", "", x)) for x in t.split("\n") if x.strip()] + ["", "", ""]; l = l if ORDER == "d" else [l[0], l[2], l[1]]; return {"means": called.named(meant(l[0])), "en": spoken(l[1]), "text": ended(l[2]) if re.search("[ऀ-ॿ]", l[2]) else ""}
    if ORDER == "e": l = [x.strip() for x in t.split("\n") if x.strip()] + ["", ""]; en = spoken(l[1]); return {"means": called.named(l[0]), "en": en, "text": SAYER(en) if en else ""}
    if ORDER == "nem":
        l = [re.sub(r'^\s*(?:(?:first|second|third) line|in nepali|i answer|they mean|[1-3][.)])\s*:?\s*|^["“”\s]+|["“”\s]+$', "", x, flags=re.I) for x in t.split("\n") if x.strip()] + ["", "", ""]; ok = bool(re.search(r"[\u0900-\u097f]", l[0]))
        return {"means": l[2] if ok else "", "en": l[1] if ok else "", "text": l[0] if ok else ""}
    g = lambda k: (re.search(re.escape(HEAD[k]) + r"[ \t]*(.*)", t) or [None, ""])[1].strip(); en = g("e")
    if not en and HEAD["n"] in t: en = t.split(HEAD["n"])[0].strip().split("\n")[-1].strip()                # it sometimes leaves the first heading out
    return {"means": g("m"), "en": en, "text": g("n")}


def echo(en, means):
    """You forgot your umbrella? after "I forgot my umbrella": they know what they said. "A bike?" is fine. The first sentence counts, when most of its words are theirs and it adds one at most."""
    a, b = two.bag(re.split(r"(?<=[.?!])\s", en)[0]) - two.DULL, two.bag(means) - two.DULL; return len(a) > 1 and len(a & b) >= .6 * len(a) and len(a - b) < 2


GUARD = os.environ.get("GUARD", "1") == "1"    # answers.py: does the answer answer?


def reply(who, talk, lex, level="", tries=2, port=0, mind=None):
    """Written once. Only a heavy fault (3 or more) has it written again."""
    import answers, check, memory
    global JUDGE; line = talk[-1]["content"]; old = [] if two.LOST.search(line) else talk[:-1]; JUDGE = lambda ne, en: sum(w for w, _ in check.check(straight(ne, line, en), old, free.PEOPLE[who]["says"], lex, en) if w > 1)
    ms, all_ = 0, []
    for i in range(tries):
        q = reading(who, talk, level, mind)
        if i: a = next((y[13:] for y in all_[-1]["faults"] if y.startswith("again about: ")), ""); q[-1]["content"] += f" (Not about {a} again, answer what they said.)" if a else " (Their line is a question to you. Put the question into English first, then answer it.)" if "took a question for an answer" in all_[-1]["faults"] else " (They didn't understand that. Use other words.)" if "the same words again" in all_[-1]["faults"] else " (You said that already. Answer what they said now.)" if "said before" in all_[-1]["faults"] else " (That's only what they said. What do you say to it?)" if "their own line" in all_[-1]["faults"] else next((f" ({answers.HINTS[y[9:]]})" for y in all_[-1]["faults"] if y.startswith("missing: ")), " (Call them by name, the way your family does.)" if any(y.startswith("not by name") for y in all_[-1]["faults"]) else " (Say it another way.)")
        r = free.ask(q, port, temperature=.4 if i == 0 else .8, seed=5 + i + len(talk) + 100 * int(os.environ.get("SEED", "0")), max_tokens=130); ms += r["ms"]; p = parse(r["text"]); p["text"] = straight(p["text"], talk[-1]["content"], p["en"])
        f = check.check(p["text"], [] if two.LOST.search(talk[-1]["content"]) else talk[:-1], free.PEOPLE[who]["says"], lex, p["en"])
        if ORDER in "dx" and p["en"] and sum(x for x, _ in f) > 2: # its own Nepali has a heavy fault: the small model says the same thing, if it does it better
            t = straight(SAYER(p["en"]), line, p["en"]); g = check.check(t, old, free.PEOPLE[who]["says"], lex, p["en"]); f, p["text"], p["by"] = (g, t, "small") if t and sum(x for x, _ in g) < sum(x for x, _ in f) else (f, p["text"], "")
        all_.append({**p, "faults": [y for _, y in f], "w": sum(x for x, _ in f), "out": r.get("out"), "in": r.get("in")})
        # "Whom did you lose to?" was put into English as "Yes, I lost", and then anything comes back. Of 45 questions in our played talks 3 went that way, and nothing else was taken for one.
        if ORDER in "dex" and GUARD and " " in p["means"] and "?" not in p["means"] and memory.ASKS.search(line) and not two.LOST.search(line) and line != two.ENTER: all_[-1]["w"] += 3; all_[-1]["faults"].append("took a question for an answer")
        elif ORDER in "dex" and echo(p["en"], p["means"]): all_[-1]["w"] += 3; all_[-1]["faults"].append("their own line")
        elif ORDER in "dex" and GUARD and p["en"] and (x := answers.miss(p["means"], p["en"])): all_[-1]["w"] += 3; all_[-1]["faults"].append("missing: " + x)
        if (two.UNCLEAR.search(line) or not two.LOST.search(line)) and any(m.get("en") and (two.bag(m["en"]) == two.bag(p["en"]) or check.WORD.findall(m["content"]) == check.WORD.findall(p["text"])) for m in talk[-3:]): all_[-1]["w"] += 3; all_[-1]["faults"].append("the same words again" if two.UNCLEAR.search(line) else "said before")
        if all_[-1]["w"] < 3 and p["en"]: break
    b = min(all_, key=lambda x: x["w"]); return {**b, "ms": ms, "tries": all_}
