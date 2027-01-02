"""What's wrong with a reply, before anyone hears it. Each fault has a weight. 0 means nothing was found, which isn't the same as good Nepali.
check(reply, talk, says) -> [(weight, what)]. talk: the messages so far. says: how the speaker addresses the learner, "2m" (तिमी) or "2h" (तपाईं)."""
import json, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import called, means, words
from english import key
from words import plain

FORMS = {}
for w, t in words.forms().items(): FORMS.setdefault(plain(w), set()).update(t)
STEMS = {plain(x) for x in words.C} | {plain(x[:-1] if x.endswith("उ") else x) for x in words.V + words.U} | {plain(x) for x in "आइपुग पुग लैजा लग पर्ख कुर भइ गइ आइ".split()}
HELPS = ("दि", "हाल", "सक", "रह", "राख", "र")


def tags(w):
    """Whom a verb form speaks of, also for a verb with a helper: राखिदिन्छु, राख्दिन्छु, पर्खिरहेकी. Empty when it's no verb form we know."""
    w = plain(w)
    if not w: return set()
    if w in FORMS: return FORMS[w]
    if w + "्" in FORMS: return FORMS[w + "्"]                               # गरिस for गरिस्
    b = w[1:] if w[0] == "न" and len(w) > 4 else w
    for h in HELPS:
        i = b.find(h, 1)
        while i > 0:
            head, tail = b[:i], b[i:]
            if tail in FORMS and (head.rstrip("ि्इ") in STEMS or head in STEMS): return FORMS[tail]
            i = b.find(h, i + 1)
    for k in ("नु", "न"):                                                   # सुत्नुपर्थ्यो, गर्नलाग्यो
        i = w.find(k, 2)
        if i > 0 and w[i + len(k):] in FORMS and w[:i].rstrip("ि्इ") in STEMS: return FORMS[w[i + len(k):]] & {"x"} or {"x"}
    return set()


HINDI = {plain(w) for w in "जलाउँछु जलाऊ जलाउँछ जलाएँ जलाइदिन्छु जलाउनु जलाउनुहोस् हाँ चाय हम हमे हमें अच्छा बहुत नहीं मुझे तुम तुम्हारा आप आपको क्यों और लेकिन बेटा पैसे अभी थोड़ा थोडा ठीकहै सब्जी रोटीयाँ मेरेको कैसे जाओ करो खाओ पीयो पिओ आओ बैठो सुनो मत जल्दी सिर्फ वो ये उनको कल परसो बोलो देखो रहा रही रहे था थी है। की में से का".split()} - {plain("से"), plain("का"), plain("कि")}
BOOK = {plain(w) for w in "पर्याप्त सतर्क कोलाहल चञ्चल वाचा सावधान प्यारी प्रिय अहम अत्यन्त अवश्य कृपया धन्यवाद स्वागत प्रसन्न यद्यपि तथापि आवश्यकता उपलब्ध सम्पूर्ण विश्राम भोजन निवास प्रिय पुत्र पुत्री स्वादिष्ट सहायता पश्चात् थकित अस्तव्यस्त भावुक महसुस प्रयोग अवस्था समस्या व्यस्त चिन्तित हेरचाह सुनिश्चित अनुभव प्रशंसा उत्तम सुन्दर शुभ रात्री साहस प्रयास सुरक्षित चाहन्छ व्यवस्थित प्रतीक्षा ध्वनि".split()}
WORD = re.compile(r"[\u0900-\u0963\u0970-\u097f\u200d\u200c'’]+")


LATER = re.compile("|".join(plain(x) for x in "भोलि पर्सि पछि अर्को अर्कोपटक पुगेर गएर फर्किँदा जाँदा आउँदा बेलुकि".split()))


def load(lexicon, least=12, english=()):
    """The words of the app's own list, or of a new count from lexicon.py; there, what's only a known word with an ending is left out. A rarer word counts too when it sounds like an English one (english.py)."""
    if str(lexicon).endswith(".txt"): return {l.split("\t")[0] for l in pathlib.Path(lexicon).read_text(encoding="utf-8").splitlines()}
    d = json.loads(pathlib.Path(lexicon).read_text(encoding="utf-8")); base = {plain(w) for w, n in d.items() if n >= least or english and n >= 5 and key(w) in english}; ends = [plain(x) for x in TAILS]; must = set(FORMS) | {plain(w) for w in EXTRA} | HOME; both = base | must
    return {w for w in base if len(w) > 1 and not any(w.endswith(t) and len(w) > len(t) + 3 and w[:-len(t)] in both for t in ends)} | must


EXTRA = """दालभात तरकारीभात कमिज लट्ठी म र न त छ ल ए ऊ हाहा हाहाहा आहा अँ नि है रे क्या त लु ल ला अनि ए ओहो अरे हस् हस हजुर उता यता भान्सा करेसा छत गुन्द्रुक ढिँडो मस्यौरा आलुतामा सेलरोटी कोठी डोको नाम्लो पिँढी अहिल्यै भरे सबेरै बेलुका एकछिन अलिकति अलिअलि जम्मै कता कताबाट बरु खुब साह्रै कस्तरी यसरी त्यसरी उसरी कहाँको मुला धेरैजसो सधैँ चिसो तातो नुनिलो टर्रो बासी सागपात दाल-भात भनिस्यो नभनेको आँट घुँडा कम्मर पेटमा मुख मुखले लाटा लाटो लाटी मोरो मोरी छोरो छोरी नातिनी नाति बुहारी जुवाइँ ज्वाइँ सासू ससुरा दिदी बहिनी भाइ दाइ काका काकी मामा माइजू फुपू सानिमा ठूलीआमा ठूलोबुवा हजुरबुवा हजुरआमा""".split()


HOME = {plain(w) for f in ("bank", "phrases", "exchanges") for l in (pathlib.Path(__file__).resolve().parents[2] / f"design/talk/{f}.txt").read_text(encoding="utf-8").splitlines() if l and l[0] != "#" for w in WORD.findall(l)}     # what we say ourselves is no invented word
TAILS = ("लाई", "ले", "को", "का", "की", "मा", "बाट", "सँग", "हरू", "हरूको", "पनि", "नै", "तिर", "भन्दा", "जस्तो", "सम्म", "मै", "कै", "लाइ", "जस्तै", "भरि", "भरी", "छेउ", "मुनि", "माथि", "अगाडि", "पछाडि", "पिच्छे", "चाहिँ", "वाला", "वालाले", "सँगै", "मात्र")
THIRD = "|".join(plain(x) for x in "बुवा आमा दाइ दिदि काका काकि उहा हजुरवुवा हजुरआमा ससुर सासु गुरु डाक्टर मामा माइजु फुपु हरि वहा".split())
HAPPENS = {plain(w) for w in "छ छैन थियो थिएन भयो भएन आयो आएन आउँछ आउँदैन आएको लाग्यो लागेन लाग्छ लाग्दैन हरायो रहेछ दुख्छ दुख्यो गयो गएन पर्छ पर्दैन पर्‍यो परेन".split()}      # said of oneself too: भोक लाग्यो, चस्मा हरायो
TO_YOU = HAPPENS - {plain(w) for w in "आयो आएन आउँछ आउँदैन गयो गएन".split()} | {plain(w) for w in "चाहियो चाहिन्छ चाहिँदैन पुग्यो पुगेन दुखेन".split()}      # what comes to somebody and not what they do
ELSE = ("हुँदा", "भएको", "बेला")
SMALL = {plain(w) for w in "म त नि है न अनि तिमी तिम्रो मेरो छ हो के पनि यो त्यो अलि भयो गर ल मलाई तिमीलाई हुन्छ".split()}


ELDERS = {plain(w) for w in "बुवा बुवाले आमा आमाले".split()}


def known(w, lex):
    w = plain(w)
    if w in lex or tags(w): return True
    if w.endswith("ै") and any(w[:-1] + e in lex or tags(w[:-1] + e) for e in ("", "ा", "ो", "े", "ि", "ु")): return True      # निद्रै, खबरै, रित्तै: said with weight
    for s in TAILS:
        s = plain(s)
        if w.endswith(s) and len(w) > len(s) + 1 and w[:-len(s)] in lex: return True
    return False


ENGLISH = pathlib.Path(__file__).resolve().parents[2] / "Core/Sources/NepaliCore/Resources/english.txt"
KEYS = set(ENGLISH.read_text(encoding="utf-8").split()) if ENGLISH.exists() else set()


def is_english(w):
    """An English word written in Nepali letters, with or without a Nepali ending (टेन्सनले)."""
    return key(w) in KEYS or any(w.endswith(t) and len(w) > len(t) + 2 and key(w[:-len(t)]) in KEYS for t in TAILS)


PLAIN = "go look see get take do make know think now today tomorrow yesterday first later maybe then more much many little big old new time day come here there what how why who when where can will want need like say tell try use give put work home house friend something anything thing one two very too also only again still just really was were had did im ill dont cant its thats youre let's lets should must might".split()


def again(en, talk):
    """What they bring up for the third time in four replies, though the learner doesn't talk about it: the radio, and the radio again."""
    import two
    mine = [two.bag(m["en"]) for m in talk if m["role"] == "assistant" and m.get("en")][-3:]; theirs = set().union(*[two.bag(m.get("means") or "") for m in talk if m["role"] == "assistant"][-2:], set())
    x = sorted(w for w in two.bag(en) - two.DULL - {two.STEM(w) for w in PLAIN} - theirs if sum(w in m for m in mine) > 1); return x[0] if x else ""


# "Make sure you take medicine" came out as औषधि खानु हुँदैन, which forbids it. A no in one language needs a no in the other.
NOT_EN = re.compile(r"\b(?:not|no|never|nothing|nobody|none|cannot|without|nowhere)\b|n't\b(?! (?:you|it|we|they)\?)", re.I)
NOT_NE = tuple(plain(x) for x in ("छैन", "दैन", "होइन", "हैन", "एन", "ेन", "यन", "इनँ", "िनँ", "इन", "दैनन्", "छैनन्", "एनन्", "ेनन्", "दैनौ", "छैनौ", "एनौ", "ेनौ", "दिनँ", "न्नँ", "न्न", "छैनँ"))
YES_NE = {plain(x) for x in ("तीन", "किन", "दिन", "एकछिन", "अफिस", "अफिन", "मेसिन", "लाइन", "अनि", "नयाँ")}
# "It's Hari's cat" came out as हरि बिरालो हो।: Hari is a cat. Somebody's something, and not "it's" or "Tiger's sleeping".
OWNER = re.compile(r"\b(?!(?:[Ii]t|[Tt]hat|[Tt]his|[Ww]hat|[Ww]ho|[Ll]et|[Tt]here|[Hh]ere|[Ww]here|[Hh]ow|[Hh]e|[Ss]he|[Ee]verything|[Nn]obody|[Ee]verybody)')[A-Za-z]+'s (?!(?:not|a|an|the|been|very|so|too|just|still|already|here|there|out|in|on|at|gone|good|fine|okay|coming|[a-z]+ing)\b)[a-z]")
WHOSE, OURS = tuple(plain(x) for x in ("को", "का", "की", "कै", "कोमा")), tuple(plain(x) for x in ("मेर", "हाम्र", "तिम्र", "आफ्न"))
def lost_owner(a, b): return bool(OWNER.search(a)) and not any(p.endswith(WHOSE) or p.startswith(OURS) for p in (plain(w) for w in WORD.findall(b)))
# A name is said the way the learner said it: their dog टाइगर became बाघ, a tiger. A name is what stands with a capital inside the English of their line; which of their words it was, its consonants tell.
NE_SOUND = {**dict.fromkeys("कखक़", "k"), **dict.fromkeys("गघ", "g"), **dict.fromkeys("चछ", "c"), **dict.fromkeys("जझ", "j"), **dict.fromkeys("टठतथ", "t"), **dict.fromkeys("डढदध", "d"), **dict.fromkeys("णनञङं", "n"), **dict.fromkeys("पफ", "p"), **dict.fromkeys("बभव", "b"), "म": "m", "र": "r", "ल": "l", **dict.fromkeys("शषस", "s")}
EN_SOUND = {**dict.fromkeys("kq", "k"), "g": "g", **dict.fromkeys("jz", "j"), "t": "t", "d": "d", "n": "n", **dict.fromkeys("pf", "p"), **dict.fromkeys("bvw", "b"), "m": "m", "r": "r", "l": "l", "s": "s"}
def bones(w):
    out = ""; w = w.lower().replace("ph", "f").replace("ch", "1").replace("c", "k").replace("1", "c")
    for c in w:
        x = "c" if c == "c" else EN_SOUND.get(c) or NE_SOUND.get(c)
        if x and out[-1:] != x: out += x
    return out
CAPITAL = re.compile(r"(?<=[a-z,] )(?:[A-Z][a-z]{3,})\b"); NO_NAME = {"Nepal", "Nepali", "Aama", "Buwa", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday", "English", "Dashain", "Tihar"}
def names(talk):
    """The names in the learner's lines, as the English has them and as they said them."""
    out = {}
    for a, b in zip(talk, talk[1:]):
        if a["role"] == "user" and b["role"] == "assistant":
            for n in CAPITAL.findall(b.get("means") or ""):
                w = [x for x in WORD.findall(a["content"]) if len(bones(n)) > 1 and bones(x) == bones(n)]
                if n not in NO_NAME and w: out[n] = w[0]
    return out
def opposite(a, b):
    """Whether one of the two sentences says no and the other doesn't. With कि it's both at once: छ कि छैन."""
    ps = [plain(w) for w in WORD.findall(b)]
    if plain("कि") in ps or not ps or re.match("No\\b", a): return False    # "No, that's too much" needs none
    no = any(p.endswith(NOT_NE) and p not in YES_NE or len(p) > 2 and p[0] == "न" and p not in YES_NE and bool(tags(p[1:])) for p in ps) or ps[0] == "न"
    return bool(NOT_EN.search(a)) != no


def check(reply, talk, says, lex, en=""):
    """en: what the reply should say, in English. When that's about the speaker, the Nepali has to be too: सुनिनँ, not सुनेन."""
    ws = WORD.findall(reply); ps = [plain(w) for w in ws]; out = []; mine = [m["content"] for m in talk if m["role"] == "assistant"]
    if not ps: return [(9, "empty")]
    if re.search(r"[A-Za-z\u0980-\u0fff\u0600-\u06ff\u4e00-\u9fff*#\[\]]", reply): out.append((5, "not Nepali letters"))
    out += [(4, "Hindi: " + w) for w, p in zip(ws, ps) if p in HINDI]
    out += [(2, "bookish: " + w) for w, p in zip(ws, ps) if any(p.startswith(b) for b in BOOK)]
    out += [(1, "English: " + w) if is_english(w) else (3, "no such word: " + w) for w in ws if not known(w, lex)]
    if len(ps) > 18: out.append((2, "long"))
    out += [(3, "said twice: " + a) for a, b in zip(ps, ps[1:]) if a == b and len(a) < 3]
    # how the learner is addressed. तपाईं forms also speak of someone respected, so they only count when no such person is in the sentence
    third = re.search(THIRD, " ".join(ps))
    if says == "2m":
        if re.search(plain("तपाईं"), " ".join(ps)) or plain("हजुर") in ps: out.append((4, "says तपाईं"))
        for w, p in zip(ws, ps):
            t = tags(p)
            if t and t <= {"2h", "imp"} or (t and t <= {"2h", "3h"} and not third): out.append((4, "respect that doesn't fit: " + w))
            if t and t <= {"2l", "imp"} and "2m" not in t: out.append((3, "too low: " + w))
    else:
        if any(w.startswith("तँ") or re.match("|".join(plain(x) for x in ("तिमी", "तिम्र", "तेरो")), p) for w, p in zip(ws, ps)):      # तँ itself; in the plain spelling it's त, which begins तपाईं too
            out.append((4, "says तिमी"))
        for w, p in zip(ws, ps):
            t = tags(p)
            if t and t <= {"2m", "imp"} : out.append((3, "too familiar: " + w))
    # म with someone else's verb at the end
    for s in re.split(r"[।?!]", reply):
        q = [plain(w) for w in WORD.findall(s)]
        if q[:1] == [plain("मैले")] and set(q[1:]) <= {"त"}: out.append((3, "who, and not what"))    # "I did." isn't मैले।
        if len(q) > 1 and q[0] in ("म", plain("मैले")) and not ("," in s or any(plain(x) in plain(s) for x in ELSE)):
            v = next((x for x in reversed(q) if tags(x) and x not in ("न", "नि")), None); t = tags(v) if v else set()
            if t and not t & {"1", "1p", "x", "imp"} : out.append((3, "म with " + v))
        if says == "2m" and re.search(r"नु न\s*$", s.strip()): out.append((1, "not an order: " + s.strip().split()[-2]))      # जाऊ न, जानुस् न or जानु है, never जानु न
        if "जुन" in q[1:-1] and q[q.index("जुन") + 1] not in (plain("पनि"), plain("दिन"), plain("सुकै")): out.append((3, "put together like English: जुन"))     # त्यो साग हो जुन म काट्दै थिएँ
        if len(q) > 2 and q[-1] in (plain("हो"), plain("होइन")) and any(x in {plain(y) for y in ("उसले", "उनले", "यसले", "त्यसले", "तिमीले", "उहाँले")} for x in q[:2]) and not any("x" in tags(x) for x in q[:-1]): out.append((3, "ले with हो"))       # उसले राम्रो मान्छे हो
        if len(q) > 1 and q[0] in ELDERS and "," not in s and not any(x.endswith((plain("ेको"), plain("एको"))) for x in q) and (v := next((x for x in reversed(q) if tags(x) and x not in ("न", "नि", "त")), None)) and tags(v) == {"3l"} and v not in HAPPENS: out.append((2, "no respect for them: " + v))       # बुवा क्रिकेट हेर्यो: about him it's हेर्नुभयो
        if any(x in (plain("तिमी"), plain("तपाईं")) for x in q) and (x := next((w for w, x in zip(WORD.findall(s), q) if x == plain("राम्री") or len(x) > 3 and x.endswith(plain("ेकी"))), "")): out.append((3, "takes them for a woman: " + x))
        if re.search(r",\s*माया\s*$", s): out.append((3, "a pet name: माया"))
        if len(q) > 1 and LATER.search(" ".join(q)):                                                # भोलि बनाऊ is an order; at home it's बनाउनु है
            v = next((x for x in reversed(WORD.findall(s)) if tags(x) and x not in ("न", "नि", "है")), None)
            if v and "2m" in tags(v) and ("imp" in tags(v) or v[-1] in "ऊउ"): out.append((1, "an order for later: " + v))
        if len(q) > 1 and q[0] in (plain("तिमी"), plain("तिमीले")) and "," not in s:
            v = next((x for x in reversed(q) if tags(x) and x not in ("न", "नि", "त")), None); t = tags(v) if v else set()
            if t and not t & {"2m", "x", "imp"} and v != plain("होला"): out.append((3, "तिमी with " + v))
    if x := called.fault(reply, en): out.append((3, x))
    if x := means.other(reply, en): out.append((3, "says something else: " + x))    # then the small model says it, when it says the same thing
    if en and talk:
        for n, w in names(talk).items():
            if re.search(r"\b" + n + r"\b", en) and not any(x.startswith(w) for x in WORD.findall(reply)): out.append((3, "another name: " + w))
    for a, b in zip(re.split(r"(?<=[.?!])\s+", en), [x for x in re.split(r"[।?!]", reply) if x.strip()]):
        if lost_owner(a, b): out.append((3, "whose is it?"))
        if opposite(a, b): out.append((3, "says the opposite"))
        q = [w for w in WORD.findall(b) if tags(w) and plain(w) not in ("न", "नि", "त")]; t = tags(q[-1]) if q else set()
        if re.match(r"I('ll|'m|'d|'ve)? ", a) and t and t <= {"3l", "3m", "2m", "2l", "3h", "2h"} and not plain(q[-1]) in HAPPENS and not re.search("|".join(plain(x) for x in ("मलाई", "मेर", "हाम")), plain(b)): out.append((3, "not about me: " + q[-1]))
        if says == "2m" and re.search(r"\b(?:did|do|have|are|were|will) you\b", a, re.I) and t and t <= {"1", "1p", "3l", "3m", "3h", "2h"} and not plain(q[-1]) in TO_YOU and not re.search("|".join(plain(x) for x in ("तिमीलाई", "तिम्रो")), plain(b)): out.append((2, "not about them: " + q[-1]))    # How far did you go?: गयौ, not गयो
        if says == "2m" and not re.search(r"\b(?:you|your|yourself|let's)\b|\?", a, re.I) and "?" not in reply and t and t <= {"2m"} and q[-1].endswith(("यौ", "छौ")): out.append((3, "not about you: " + q[-1]))    # Just around the block: गएँ, not गयौ
    small = SMALL; me = set(ps) - small
    for old in mine[-6:]:
        o = {plain(w) for w in WORD.findall(old)} - small
        if me and len(me & o) / len(me) > .6 and len(me & o) > 1: out.append((4, "said before: " + old)); break
    runs = lambda q: {" ".join(q[i:i + 3]) for i in range(len(q) - 2)}
    seen = runs(ps) & {r for m in mine[-8:] for r in runs([plain(w) for w in WORD.findall(m)])}
    if seen: out.append((3, "words said before: " + sorted(seen)[0]))
    if mine and reply.strip() in mine: out.append((6, "the same again"))
    a = again(en, talk)
    if a: out.append((3, "again about: " + a))
    if reply.rstrip().endswith("?") and len(mine) > 1 and all(m.rstrip().endswith("?") for m in mine[-2:]): out.append((2, "third question in a row"))
    return out
