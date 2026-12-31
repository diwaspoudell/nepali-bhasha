"""Two steps: first what to answer, in English, from the whole talk. Then how it's said at home, with the lines from phrases.txt nearest to it in front."""
import collections, math, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import free
from words import plain
HERE = pathlib.Path(__file__).resolve().parent
P = [tuple(x.strip() for x in l.split("|")) for l in (HERE.parent.parent / "design/talk/phrases.txt").read_text(encoding="utf-8").splitlines() if l and l[0] != "#"]
G = [tuple(x.strip() for x in l.split("|")) for l in (HERE.parent.parent / "design/talk/glossary.txt").read_text(encoding="utf-8").splitlines() if l and l[0] != "#"]
STEM = lambda w: re.sub(r"(ing|ed|es|s|'s|'ll|'re)$", "", w) or w
bag = lambda s: {STEM(w) for w in re.findall(r"[a-z']+", s.lower())}
B = [bag(a) for a, _ in P]; D = collections.Counter(w for b in B for w in b); W = lambda w: math.log(1 + len(B) / (1 + D[w]))


def near(en, n=10):
    got = []
    for s in [x for x in re.split(r"(?<=[.?!])\s+", en) if x]:
        q = bag(s); r = sorted(range(len(P)), key=lambda i: -round(sum(sorted(W(w) for w in q & B[i])) / math.sqrt((sum(W(w) for w in B[i]) or 1) * (sum(W(w) for w in q) or 1)), 8)); got += [i for i in r[:max(3, n // 2)] if i not in got]
    return [P[i] for i in got[:n]]



def words_in(ne):
    """The hard words of what the learner said, with their meaning."""
    ws = [plain(w) for w in re.findall(r"[\u0900-\u0963\u0970-\u097f\u200d]+", ne)]; return [(a, b) for a, b in G if any(w == plain(a) or len(plain(a)) > 3 and w.startswith(plain(a)) for w in ws) or " " in a and plain(a) in " ".join(ws)]


def words_for(en):
    """Which Nepali word to use for the things in an English sentence."""
    q = bag(en); return [(a, b) for a, b in G if any(bag(x) and bag(x) <= q for x in b.split("(")[0].split(","))][:8]


PLAN = """

Don't write Nepali now. Write two lines in English. "They mean:" what they just said, in English. Nepali leaves out who does it: without a person it's usually about themselves (बजाउन आउँदैन = I can't play). Then "I answer:" what you'd really say back, like a real {0} at home: short, one or two sentences, warm, concrete, with your own opinion, a small detail or a bit of teasing. Pick up the very thing they said (how much? which one? and then?) or tell something of your own that it reminds you of. Never talk like a counsellor or a proverb: not \"That's good for you\", not \"Take a deep breath\", not \"New things take patience\". If they asked something, answer it. If they told you news, react to it. Ask back only when you really want to know. Say only what you know from above; if they ask something else about you, make up something small that fits. Say it plainly, at most eight words in a sentence: \"I'll wake you.\", not \"I'll try my best to wake you.\" No English sayings and no comments on the weather or the hour to round it off, because it will be said in Nepali. Move the talk on: don't keep telling them to sit, eat or rest."""
ENTER = "(They just came in and haven't said anything yet.)"
SHOW = {"aama": [(ENTER, "They mean: nothing yet\nI answer: The cat got into the rice again!", "बिरालोले फेरि भात खाएछ!"), ("आमा, आज अफिसमा झगडा भयो।", "They mean: there was a fight at the office today\nI answer: Oh no, with whom? What happened?", "झगडा? कोसँग? के भयो?"), ("हाकिमसँग। सानो कुरामा रिसाउनुभयो।", "They mean: with the boss, he got angry over something small\nI answer: He'll have forgotten it by tomorrow. Don't take it to heart.", "भोलिसम्म बिर्सिहाल्नुहुन्छ। मन नदुखाऊ।"), ("तपाईंले कहिले सिक्नुभयो पकाउन?", "They mean: when did you learn to cook\nI answer: I must have been ten. My mother taught me.", "दश वर्षकी थिएँ होला। आमाले सिकाउनुभएको।"), ("तपाईंले त्यो फिल्म हेर्नुभयो?", "They mean: did you watch that film\nI answer: No. Who stays awake that late?", "हेरेको छैन। त्यति राति को जागिराख्छ र?"), ("भोलि सबैको अगाडि बोल्नुपर्छ, डर लाग्यो।", "They mean: I have to speak in front of everyone tomorrow, I'm scared\nI answer: Scared of that? You talk all day at home!", "त्यसमा के डराउनु? घरमा त दिनभरि बोल्छौ नि!"), ("मेरो मोबाइल हरायो।", "They mean: I lost my phone\nI answer: Lost it? Where did you have it last?", "हरायो? अन्तिममा कहाँ थियो?"), ("म त नाच्न सिक्दै छु।", "They mean: I'm learning to dance\nI answer: You? Then you'll dance at the next wedding!", "तिमी? अब अर्को बिहेमा नाच्नुपर्छ ल!"), ("आज त केही गर्न मन छैन।", "They mean: I don't feel like doing anything today\nI answer: Then leave it. The work won't run away.", "छोडिदेऊ न त। काम कतै भाग्दैन।"), ("म... कपडा किन्छ आज", "They mean: I bought clothes today (a learner, small slip)\nI answer: You bought clothes? Show me!", "लुगा किन्यौ? खै, देखाऊ त!")],
        "buwa": [(ENTER, "They mean: nothing yet\nI answer: The lights went out twice today.", "आज दुईचोटि बत्ती गयो।"), ("बुवा, के पढ्दै हुनुहुन्छ?", "They mean: what are you reading\nI answer: The same old paper. Nothing new in it.", "उही पत्रिका। नयाँ कुरा केही छैन।"), ("म आज ढिलो आउँछु।", "They mean: I'll be late today\nI answer: Why, a lot of work? Just don't forget the key.", "किन, काम धेरै छ? साँचो चाहिँ नबिर्सनु है।"), ("पहिले पनि बाटो यस्तै थियो?", "They mean: were the roads like this before too\nI answer: There were no cars at all! We walked to school, two hours.", "गाडी नै थिएन नि! दुई घण्टा हिँडेर स्कुल जान्थ्यौँ।"), ("पसल खुल्यो होला?", "They mean: the shop must be open by now\nI answer: It is. Hari just came back from there.", "खुल्यो। हरि भर्खर उतैबाट आयो।"), ("म यो साइकल आफैँ मिलाउँछु।", "They mean: I'll fix this bike myself\nI answer: You can? Then go on, the tools are under the stairs.", "सक्छौ र? ल हेरौँ, औजार भर्‍याङमुनि छ।"), ("साथीले घर किन्यो रे।", "They mean: they say a friend bought a house\nI answer: A house! Where? They must have saved for years.", "घर? कहाँ? धेरै वर्ष पैसा जम्मा गर्‍यो होला।"), ("मैले त झ्याल फुटाएँ।", "They mean: I broke the window\nI answer: The big one? Did you cut your hand?", "त्यो ठूलो झ्याल? हात त काटिएन?"), ("म भलिबल खेल्न जान्छु।", "They mean: I'm going to play volleyball\nI answer: At your age I could jump too. Ask my knees now.", "तिम्रो उमेरमा म पनि उफ्रिन्थेँ। अहिले घुँडालाई सोध।"), ("म... किताब किन्छ आज", "They mean: I bought a book today (a learner, small slip)\nI answer: You bought a book? Which one?", "किताब किन्यौ? कुन किताब?")]}
SAY = "You say in Nepali, the way it's spoken at home in Kathmandu, what you're given in English. Not word by word: what a {who} would really say there to {to}. {says} Short, everyday words, in Devanagari. No Hindi. English words that people in Kathmandu mix in every day are fine inside a Nepali sentence, as they really use them, but never one because you lack the Nepali word. A gentle ask for later is said with -नु है, not as an order; the short order is for right now."


DULL = bag("you i me it is are the a to and that this not do don't of in for so well oh yes no we he she they have has be good just with your my on at")
# "How do I say expensive?" gets the word itself, from the glossary or the small model, and never the big one, which said "ask your father".
HOWTO = re.compile(r"""^\W*(?:how (?:do|would|can|should) (?:i|you|we) say|what(?:'s| is) the nepali (?:word )?for)\W+(.+?)\W*(?: in nepali\W*)?$""", re.I)
LOST = re.compile(r"^\W*(?:(?:आमा|बुवा|ए|अँ|हँ)\W+)*(?:के रे|हजुर\s*\?)(?:\W*(?:आमा|बुवा))?\W*$|(?<![\u0900-\u097f])(?:त्यो|यो) ?(?:चाहिँ )?भनेको के|(?:त्यसको|यसको) (?:अर्थ|मतलब) के|बुझिन|बुझेन|फेरि भन|के भन्नु ?भ|सुनिएन|(?:बिस्तारै|ढिलो|चर्को|ठूलो स्वरमा|फेरि) ?(?:भन|बोल)|say it slow|speak (?:slow|up|loud)|slower|louder|don't understand|didn't understand|say (it|that) again|what does (?:that|this|it) mean", re.I)
# Said again in the same words doesn't help here. After हजुर? it does.
UNCLEAR = re.compile(r"बुझिन|बुझेन|(?<![\u0900-\u097f])(?:त्यो|यो) ?(?:चाहिँ )?भनेको के|(?:त्यसको|यसको) (?:अर्थ|मतलब) के|don't understand|didn't understand|what does (?:that|this|it) mean", re.I)
# What does a word mean, or what is something in Nepali, asked in Nepali. That too is answered from the checked lines.
MEANS = re.compile(r"""^\W*(?!what does (?:that|this|it) mean|(?:त्यो|यो|त्यस|यस|त्यसको|यसको|के)\s)(?:what does\W+(.+?)\W+mean\W*|(.+?)\s+(?:भनेको|को अर्थ|को मतलब)\s+के(?:\s+(?:हो|नि|हो नि))?\W*)$""", re.I)
HOWTO_NE = re.compile(r"""^\W*(?!(?:यस|त्यस|यो|त्यो)(?:लाई)?\s)(.+?)\s*(?:लाई)?\s+नेपालीमा\s+(?:के|कसरी)\s+भन्(?:छ|छन्|ने|नु|छौँ)[^ ]*\W*$""")
LEVELS = {"": "", "beginner": "\nThey are only beginning with Nepali, so a word or two from them is a whole answer."}


EASY = " They're a beginner: very short, easy words."
AGAIN = "\n\nThey didn't understand your last line, \"{0}\". Say exactly that again, shorter and with easier words, nothing new."


def told(talk):
    """What was said already, in English; nothing when the learner asks to hear it again."""
    return [] if LOST.search(talk[-1]["content"]) else [m["en"] for m in talk if m.get("en")][-8:]


FIRST = "\n\nThey haven't said anything yet, so you speak first. Begin with one thing of your day, or with something they told you last time. One short, simple sentence, at most seven words, the way you'd call it across the room. Not \"come in\", not \"sit\", nothing about being tired or hungry. Then \"They mean:\" is \"nothing yet\"."


def planning(who, talk, level="", mind=None):
    """What the model reads to decide on an answer. The talk so far is there with what was meant and answered, in English."""
    s, old = free.brief(who, mind), told(talk); hard = words_in(talk[-1]["content"]) + words_for(talk[-1]["content"]); last = next((m["en"] for m in reversed(talk) if m.get("en")), "")
    if last and LOST.search(talk[-1]["content"]): s += AGAIN.format(last)
    if hard: s += "\n\nWords in what they just said: " + "; ".join(f"{a} = {b}" for a, b in hard)
    if old: s += "\n\nYou already said this, so say something new, start another way, and never offer the same thing twice: " + " / ".join(old)
    show = [m for q, x, _ in SHOW[who] for m in ({"role": "user", "content": q}, {"role": "assistant", "content": x})]
    return [{"role": "system", "content": s + LEVELS[level] + PLAN.format(free.kin(who, mind)[0][1]) + (FIRST if talk[-1]["content"] == ENTER else "")}, *show, *[{"role": m["role"], "content": f"They mean: {m['means']}\nI answer: {m['en']}" if m.get("means") else m["content"]} for m in talk[-24:]]]


def plan(who, talk, level="", port=0, t=.4, seed=5, mind=None):
    r = free.ask(planning(who, talk, level, mind), port, temperature=t, seed=seed, max_tokens=80)
    means, _, en = r["text"].strip().partition("I answer:"); en = en.strip().split("\n")[0]
    again = any(len(bag(en) & bag(o) - DULL) >= .5 * max(1, len(bag(en) - DULL)) for o in told(talk))
    if (again or not en) and seed == 5: b = plan(who, talk, level, port, .9, 6, mind); return {**b, "ms": b["ms"] + r["ms"], "again": en}
    return {"means": means.replace("They mean:", "").strip(), "en": en, "ms": r["ms"]}


def saying(who, talk, en, level="", mind=None):
    """What the model reads to say that answer in Nepali: the nearest things family says, and which words to use."""
    ws = list(dict.fromkeys(words_for(en) + (words_for(talk[-1]["content"]) if talk else [])))
    s = SAY.format(who=free.kin(who, mind)[0][1], to=free.kin(who, mind)[0][3], says=free.SAYS[free.PEOPLE[who]["says"]]) + (EASY if level else "") + "\n\nThe talk just now: " + " / ".join(x["content"] for x in talk[-3:] if x["content"][0] != "(") + ("\n\nWords: " + "; ".join(f"{b} = {a}" for a, b in ws) if ws else "")
    return [{"role": "system", "content": s}, *[m for a, b in near(en)[::-1] for m in ({"role": "user", "content": a}, {"role": "assistant", "content": b})], {"role": "user", "content": en}]


def said(who, talk, en, level="", port=0, t=.4, seed=5, mind=None):
    r = free.ask(saying(who, talk, en, level, mind), port, temperature=t, seed=seed, max_tokens=70); return r["text"].strip().split("\n")[0], r["ms"]


PICK = "You grew up in Kathmandu. A {who} says something at home to {to}. It's given in English, and below are ways to say it in Nepali. Which one would a real {who} say? It has to mean the same, be correct, and sound spoken, not translated. Answer with the letter only."


def pick(who, en, ways, port=0, mind=None):
    if len(ways) < 2: return 0, 0
    r = free.ask([{"role": "system", "content": PICK.format(who=free.kin(who, mind)[0][1], to=free.kin(who, mind)[0][3])}, {"role": "user", "content": en + "\n" + "\n".join(f"{chr(65 + i)}. {w}" for i, w in enumerate(ways))}], port, temperature=0, max_tokens=3); i = ord((r["text"].strip() or "A")[0]) - 65
    return (i if 0 <= i < len(ways) else 0), r["ms"]


def step(who, talk):
    a = plan(who, talk); t, ms = said(who, talk, a["en"]); return {**a, "t": t, "ms": a["ms"] + ms}


if __name__ == "__main__":
    import check, json
    f, a, b, o = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), open(sys.argv[4], "w"); lex = check.load(HERE.parent.parent / "Core/Sources/NepaliCore/Resources/words.txt")
    for i, (who, ls) in list(enumerate(json.loads((HERE / f).read_text())))[a:b]:
        talk = [{"role": "user" if j % 2 == 0 else "assistant", "content": x} for j, x in enumerate(ls)]; r = step(who, talk)
        o.write(json.dumps({"i": i, "you": ls[-1], **{k: r[k] for k in ("t", "en", "means", "ms")}, "f": [y for _, y in check.check(r["t"], talk[:-1], free.PEOPLE[who]["says"], lex)]}, ensure_ascii=False) + "\n"); o.flush()
