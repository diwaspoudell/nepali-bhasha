"""How people are named at home. The owner, 31 December 2026: nobody says श्रीमती शर्मा, she's शर्मा आन्टी; a nephew or a niece goes by the name, somebody older by the name and दाइ or दिदी.
The model thinks in English and writes "Mrs. Sharma" and "my nephew"; put into Nepali word by word that's what nobody says. So: it's told how (TELL), what still slips through is changed in the English (ENGLISH), and what's left is a fault (fault).
And whoever is an uncle or an aunty is spoken of with respect: मिना आन्टी आउनुभएको थियो, never आएकी थिइन्."""
import re
import words
from words import plain

TELL = 'Call people the way a Nepali family does, by name: "Hari uncle" and "Mina aunty" for those of your own age, and only the name for everybody younger, like "Sita", "Suresh", "Rohan" or "Maya". Whom they call dai or didi, you call so too. Never "Mr." or "Mrs.", never "my nephew" or "your niece".'

# [what the English says, what's said at home]. They go with one.LOOSE, before a line is said in Nepali.
ENGLISH = [[r"\b(?:Mrs|Ms|Miss)\.? ([A-Z][a-z]+)\b", "$1 aunty"], [r"\bMr\.? ([A-Z][a-z]+)\b", "$1 uncle"], [r"\b[Aa]unt(?:y|ie)? (?!Sarita\b)([A-Z][a-z]+)\b", "$1 aunty"], [r"\bUncle ([A-Z][a-z]+)\b", "$1 uncle"],
           [r"\b(?:[Mm]y|[Yy]our|[Oo]ur|[Tt]he) (?:little |young |older |big )?(?:nephew|niece),? ([A-Z][a-z]+)\b,?", "$1"],
           [r"(^|[.?!,] |\b(?:[Ii]s|[Ww]as|[Dd]id|[Dd]oes|[Hh]as|[Ww]ill|[Cc]an|and|that|when|if|because|so) )[Yy]our (?:little |young )?nephew\b(?!'s?)", "$1he"], [r"(^|[.?!,] |\b(?:[Ii]s|[Ww]as|[Dd]id|[Dd]oes|[Hh]as|[Ww]ill|[Cc]an|and|that|when|if|because|so) )[Yy]our (?:little |young )?niece\b(?!'s?)", "$1she"],
           [r"\b[Yy]our (?:little |young )?nephew's\b", "his"], [r"\b[Yy]our (?:little |young )?niece's\b", "her"], [r"\b[Yy]our (?:little |young )?nephew\b(?!')", "him"], [r"\b[Yy]our (?:little |young )?niece\b(?!')", "her"]]

NOBODY = re.compile("|".join(plain(x) for x in ("भतिज", "भदै", "भदा", "भान्ज", "भान्जि")))      # a word for a nephew or a niece. As a word to learn it's fine; nobody is called that
SPOUSE = re.compile("|".join(plain(x) for x in ("श्रीमति", "श्रीमान", "मिसेज", "मिस्टर")))
OWN = re.compile(r"\b(?:my (?:husband|wife|nephew|niece)|Mrs|Mr)\b", re.I); WIFE = re.compile(r"\b(?:wife|husband|married|spouse)\b", re.I)
WORD = re.compile(r"[\u0900-\u0963\u0970-\u097f\u200d\u200c'’]+")


def fault(reply, en=""):
    if w := next((w for w in WORD.findall(reply) if NOBODY.match(plain(w))), ""): return "not by name: " + w
    if en and (w := next((w for w in WORD.findall(reply) if SPOUSE.match(plain(w))), "")) and not WIFE.search(en): return "not by name: " + w
    return "not by name: " + m[0].lower() if (m := OWN.search(en)) else ""


# मिना आन्टी चिया खान आएकी थिइन् becomes आउनुभएको थियो. Only the last verb, and only when nobody else can be meant by it.
def named(en):
    for p, to in ENGLISH[:5]: en = re.sub(p, to.replace("$", "\\"), en)
    return en


def respect():
    """{a verb said of anybody, in the plain spelling: the same with respect}"""
    o = {}
    def put(inf, past, now, dai, sh):
        for a, b in (("एको", "भएको"), ("एकी", "भएको"), ("एका", "भएको"), ("ए", "भयो"), ("इन्", "भयो"), ("एन", "भएन"), ("एनन्", "भएन"), ("इनन्", "भएन"), ("एछ", "भएछ"), ("एछन्", "भएछ"), ("इछन्", "भएछ")): o[plain(join(past, a))] = inf + b
        for y in ("्यो", "्‍यो") if past == sh and not past[-1] in "ािआ" else ("यो",): o[plain(past + y)] = inf + "भयो"
        for a, b in (("छ", "हुन्छ"), ("छन्", "हुन्छ"), ("छिन्", "हुन्छ"), ("थ्यो", "हुन्थ्यो"), ("थे", "हुन्थ्यो"), ("थिन्", "हुन्थ्यो")): o[plain(now + a)] = inf + b
        for a, b in (("दैन", "हुन्न"), ("दैनन्", "हुन्न"), ("दिनन्", "हुन्न")): o[plain(dai + a)] = inf + b
        for a in ("दैछ", "दैछन्", "दैछिन्"): o[plain(dai + a)] = plain(dai + "दै") and dai + "दै हुनुहुन्छ"
    def join(s, a): return s + {"ए": "े", "इ": "ि"}[a[0]] + a[1:] if s[-1] not in "ािीुूेैोौइउ" and not re.match("[अ-औ]", s[-1]) else s + a
    for s in "गर बस भन सुत राख हेर सोध निस्क उठ किन बेच पढ लेख बोल बुझ सिक हिँड चढ दौड खेल हाँस फर्क पुग सक थाक भेट सम्झ बिर्स मान छोड खोल थाल रोक जित हार माग झर टिप काट घुम नाच".split(): put(s + "्नु", s, s + "्", s + "्", s)
    for s, past in (("आ", "आ"), ("ल्या", "ल्या"), ("पठा", "पठा"), ("बना", "बना"), ("पका", "पका"), ("पा", "पा"), ("देखा", "देखा"), ("हरा", "हरा"), ("कमा", "कमा"), ("चला", "चला"), ("लगा", "लगा"), ("बोला", "बोला"), ("आइपुग", "")):
        if past: put(s + "उनु", past, s + "उँ", s + "उँ", s)
    put("आइपुग्नु", "आइपुग", "आइपुग्", "आइपुग्", "आइपुग")
    for s in ("खा",): put(s + "नु", s, s + "न्", s + "ँ", s)
    put("लैजानु", "लग", "लैजान्", "लैजाँ", "लैजा"); o[plain("लग्यो")] = "लैजानुभयो"    # हरि अंकलले लगे: took it along
    put("जानु", "ग", "जान्", "जाँ", "ग"); put("दिनु", "दि", "दिन्", "दिँ", "दि"); put("लिनु", "लि", "लिन्", "लिँ", "लि")
    for a, b in (("गयो", "जानुभयो"), ("गए", "जानुभयो"), ("गएको", "जानुभएको"), ("गएकी", "जानुभएको"), ("गएका", "जानुभएको"), ("गएन", "जानुभएन"), ("गएनन्", "जानुभएन"), ("गएछ", "जानुभएछ"), ("दियो", "दिनुभयो"), ("लियो", "लिनुभयो"), ("गइन्", "जानुभयो"), ("दिइन्", "दिनुभयो"), ("लिइन्", "लिनुभयो"), ("दिए", "दिनुभयो"), ("लिए", "लिनुभयो"), ("छ", "हुनुहुन्छ"), ("छन्", "हुनुहुन्छ"), ("छिन्", "हुनुहुन्छ"), ("छैन", "हुनुहुन्न"), ("छैनन्", "हुनुहुन्न"), ("थियो", "हुनुहुन्थ्यो"), ("थिए", "हुनुहुन्थ्यो"), ("थिइन्", "हुनुहुन्थ्यो"), ("हो", "हुनुहुन्छ"), ("हुन्", "हुनुहुन्छ"), ("भयो", "हुनुभयो"), ("भए", "हुनुभयो"), ("भइन्", "हुनुभयो")): o[plain(a)] = b
    return o


RESPECT = respect(); AFTER = {**dict.fromkeys(map(plain, ("थियो", "थिए", "थिइन्")), "थियो"), **dict.fromkeys(map(plain, ("छ", "छन्", "छिन्")), "छ"), **dict.fromkeys(map(plain, ("छैन", "छैनन्")), "छैन"), **dict.fromkeys(map(plain, ("हो", "हुन्")), "हो"), **dict.fromkeys(map(plain, ("होला",)), "होला")}
WHO = {plain(x) for x in ("आन्टी", "आन्टीले", "आन्टि", "अंकल", "अङ्कल", "अंकलले", "अङ्कलले", "काका", "काकाले", "आमा", "आमाले", "बुवा", "बुवाले", "बुबा", "बुबाले", *(x + y for x in ("मामु", "ममी", "मम्मी", "ड्याडी", "बाबा", "सासू", "ससुरा", "हजुरआमा", "हजुरबुवा", "हजुरबा") for y in ("", "ले")))}
IS = {plain("हो"), plain("हुन्")}
SMALL = {plain(x) for x in ("न", "नि", "त", "है", "क्या", "रे", "अरे", "होला")}
OTHER = tuple(plain(x) for x in ("दा", "पछि", "भने", "मन", "कि", "जो", "म", "मैले", "तिमी", "तिमीले", "हामी"))


HAS = re.compile("%s|%s" % (plain("नुभ"), plain("नुह")))    # it's there already: जानुभएको छ


THEY = {plain(a): b for a, b in (("उनी", "उहाँ"), ("ऊ", "उहाँ"), ("उनले", "उहाँले"), ("उसले", "उहाँले"), ("उनको", "उहाँको"), ("उनलाई", "उहाँलाई"))}
# शर्मा आन्टी भेटेँ, and "How was she?" is about her: कस्तो हुनुहुन्थ्यो?
ELDER_NAMED = re.compile(r"(?<![\u0900-\u0963])(?:आन्टी|अंकल|अङ्कल|दाइ|दिदी|आमा|बुवा|हाकिम|सर|म्याम)(?:ले|लाई|को|सँग)?(?![\u0900-\u0963])"); HE = re.compile(r"\b(?:he|she)\b", re.I)
ALONE = {plain(x) for x in "कस्तो कहाँ कहिले कसरी के किन आज हिजो भोलि अझै अहिले भर्खर बिहान बेलुका ठिकै ठीकै सन्चै राम्रै घर घरमा घरमै बजार होइन हैन अँ".split()}    # with only these beside it the verb is still about whom they asked for


def with_respect(sentence, asked=False):
    """One sentence, without what ends it. asked: the learner's line was about an elder."""
    w = sentence.split(" ")
    if asked: w = [THEY.get(plain(x), x) for x in w]; sentence = " ".join(w)
    p = [plain(re.sub(r"[।?!,]", "", x)) for x in w]
    who = [i for i, x in enumerate(p) if x in WHO or asked and x in (plain("उहाँ"), plain("उहाँले"))]
    if asked and not who and all(x in ALONE | SMALL or x in RESPECT or x in AFTER for x in p): who = [-1]
    if len(who) != 1 or "," in sentence or HAS.search(" ".join(p)) or any(x in OTHER or len(x) > 3 and x.endswith(OTHER[:2]) for x in p): return sentence
    i = len(p) - 1
    while i > who[0] and p[i] in SMALL and not (p[i] == plain("होला") and RESPECT.get(p[i - 1], "").endswith("भएको")): i -= 1
    if i <= who[0] or p[i] in IS and i == who[0] + 1 or p[i] == plain("भयो") and plain("के") in p: return sentence    # त्यो हरि अंकल हो
    if i > 0 and RESPECT.get(p[i - 1], "").endswith("भएको") and p[i] in AFTER and i - 1 > who[0] and i > 0: w[i - 1] = RESPECT[p[i - 1]]; w[i] = AFTER[p[i]]
    elif p[i] in RESPECT and not (i > 0 and p[i - 1].endswith((plain("रहेको"), plain("रहेका"), plain("रहेकी")))): w[i] = RESPECT[p[i]]
    return " ".join(w)


UNCLE = re.compile(r"(?<= )काका(?=ले|को|लाई|सँग| |$|[।?!])")


ME = r"[एे]ँ(?![\u0900-\u0963])"
def said(text, line="", asked=False):
    """मिना आन्टी, हरि अंकल: a neighbour is अंकल, काका is the father's brother. The learner's own काका stays."""
    if "काका" not in line: text = UNCLE.sub("अंकल", text)
    if re.search(ME, text): asked = False    # "आमा खाना खानुभयो?" is said to her: खाएँ is her own
    return re.sub(r"[^।?!]+", lambda m: (lambda s: m[0][:len(m[0]) - len(m[0].lstrip())] + with_respect(s, asked) + m[0][len(m[0].rstrip()):])(m[0].strip()), text)


# What the owner heard in build 27, and what comes near it. The app's own tests have the same.
SPOKEN = ("I saw Mrs. Sharma's red kite.", "Mr. Gurung fixed the gate. Aunt Mina came.", "My nephew Rohan ate the sweets.", "Is your nephew coming?", "Tell your niece that. Your nephew's bike is new.", "Uncle Hari won again.", "Miss Rai called Aunty Kamala.")
FAULTS = (("श्रीमती शर्माको रातो चङ्गा देखेँ।", "I saw Mrs. Sharma's red kite."), ("आज भतिजालाई मिठाई खाएको देखेँ।", "I saw my nephew eat sweets today."), ("भतिजी कस्ती छे?", "How is she?"), ("मेरो श्रीमानको चस्मा हरायो।", "My husband lost his glasses."), ("तिम्री श्रीमती कहिले आउँछिन्?", "When is your wife coming?"), ("शर्मा आन्टीको चाबी हरायो।", "Sharma aunty lost her key."), ("रोहनले सबै मिठाई खायो।", "Rohan ate all the sweets."))
ASKED_EN = (("हिजो शर्मा आन्टी भेटेँ", "कस्तो थियो?", "How was she?"), ("हिजो शर्मा आन्टी भेटेँ", "कस्तो थियो?", "How was it?"), ("सुरेश दाइ पनि खेल्छ", "कहाँ छ?", "Where is he?"), ("रोहन आयो", "कहाँ छ?", "Where is he?"), ("आमासँग गएँ", "के भयो?", "What did she say?"))
ASKED = (("आमा खाना खानुभयो?", "खाएँ नि।"), ("आमा, चिया खानुभयो?", "खाएँ।"), ("दाइ आउनुभयो?", "आए त।"), ("कमला सानिमा कस्तो हुनुहुन्छ?", "उनी ठिक छिन्।"), ("x", "म बिर्सिएँ, छोरो।"), ("x", "छोरा, मिठो छ, धन्यवाद।"), ("x", "मेरो छोरा आयो।"), ("बुवा घरमै हुनुहुन्छ?", "छ त यहाँ।"), ("आमा हुनुहुन्छ?", "अँ, छैन नि।"), ("दाल छ?", "छ त केही।"), ("x", "तिमी मिलाइदिऊ, म पनि मिलाइदिऊँ?"), ("x", "के आउछौ? जादै छु, चाहिदैन।"), ("x", "आज अलि थकित लाग्यो।"), ("x", "मोबाइल दे, म हेर्छु।"), ("x", "हुन्छ, जा है।"), ("x", "ल, हटा दे न।"), ("x", "ल्याइदे त, जाँदै छौ?"), ("मिना आन्टी कस्तो हुनुहुन्छ?", "उनी ठिकै छिन्।"), ("हरि अंकल आउनुभयो?", "आएको छैन।"), ("हरि अंकल आउनुभयो?", "अझै आएनन्।"), ("बुवा कहाँ हुनुहुन्छ?", "घरमै छन्।"), ("आमा के गर्दै हुनुहुन्छ?", "बत्ती गयो।"), ("आमा, आज के गर्नुभयो?", "म घरमै बसेँ।"), ("तिम्रो घर कस्तो छ?", "ठिकै छ।"), ("हरि अंकल आउनुभयो?", "होइन, आएको छैन।"), ("तिमी को हौ?", "मैले चिन्दिनँ।"), ("आज के गर्यौ?", "मैले काम गरेको छु।"), ("x", "मैले भात खान्छु।"))
TRIED = ("मिना आन्टी आयो।", "मिना आन्टी चिया खान आएकी थिइन्।", "शर्मा आन्टीको चाबी हरायो।", "हरि काका फेरि चेसमा जिते।", "कमला सानिमाले आज बिहान फोन गरिन्।", "मिना आन्टी आज आइनन् नि।", "हरि अंकलले भर्‍याङ लगे।", "मिना आन्टी घरमा छैनन्।", "म आन्टीकहाँ गएँ।", "बुवा क्रिकेट हेर्दैछन्।", "मिना आन्टीले अचार ल्याइन्। मैले खाएँ।", "मिना आन्टी आउँदा पानी पर्यो।", "हरि अंकल कहाँ गए?", "शर्मा आन्टी चिया पिउँदै छिन्।", "हरि अंकल आए होला।", "त्यो हरि अंकल हो।", "आमा के भयो?", "रोहनले सबै मिठाई खायो।", "आमा भान्सामा छिन्।", "मिना आन्टी आएको छ?", "हरि अंकल बिरामी भयो।", "बुवा छिमेकीकहाँ जानुभएको छ।", "आमाले मान्दिनन्।")
DAYS = ("Here is what I'd tell:\nI saw Mrs. Sharma's red kite at the market.\nThe gas ran low, so I called the delivery boy.\nMy nephew ate all the sweets this afternoon.\nRohan spilled his juice all over the floor.", "Well, it was a quiet Sunday, you know.\nA few small things happened around here.\nSita lost her key at the shop again.\nHari uncle won at chess three times.", "Didi, today was quite the day.\nHari uncle, let me tell you about my day.\nToday, the *sel roti* batter got too runny.\nHari uncle dug up his own garden path.", "Puja preparations started for Tihar today.\nSuresh spilled water on the roof.\nKamala called about the festival.\nI burned the rice again.", "I saw a dog near the gate today.\nI heard the bells ring very loud.", "1. My nephew Rohan locked himself out again.\n2. Mr. Gurung took my umbrella by mistake.\n3. I paid for four onions and got three.\n4. I noticed the plants look dry now.")


if __name__ == "__main__":
    for t in TRIED: print(t, "→", said(t))
    for a, b in ASKED: print(a, b, "→", __import__("one").straight(b, a))
    for a, b, e in ASKED_EN: print(a, b, e, "→", __import__("one").straight(b, a, e))
    for a, b in FAULTS: print(a, "|", fault(a, b))
    for t in SPOKEN: print(t, "→", __import__("one").spoken(t))
    for t in DAYS: print(__import__("agent").day_lines(t))
