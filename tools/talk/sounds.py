"""Nepali letters to sounds (IPA, as the Piper voices expect them), written from the sound rules of the language, so that the app needs no outside program for it.
say("घर जाऊ।") -> "ɡʰˈʌɾ ɟˈaːu." """
import json, pathlib, re, unicodedata

CONS = dict(zip("क ख ग घ ङ च छ ज झ ञ ट ठ ड ढ ण त थ द ध न प फ ब भ म य र ल व श ष स ह".split(), "k kʰ ɡ ɡʰ ŋ c cʰ ɟ ɟʰ n ʈ ʈʰ ɖ ɖʰ n t tʰ d dʰ n p pʰ b bʰ m j ɾ l w s s s h".split()))
VOW = {"अ": "ə", "आ": "aː", "इ": "ɪ", "ई": "iː", "उ": "ʊ", "ऊ": "uː", "ऋ": "ɾɪ", "ए": "eː", "ऐ": "ɛː", "ओ": "oː", "औ": "ɔː", "ऑ": "ɔː", "ा": "aː", "ि": "ɪ", "ी": "iː", "ु": "ʊ", "ू": "uː", "ृ": "ɾɪ", "े": "eː", "ै": "ɛː", "ो": "oː", "ौ": "ɔː", "ॉ": "ɔː"}
KEEP = set("गर बस भन हेर राख सुन लेख पढ सोध छोड किन तिर घुम खेल हाल काट मान सुत उठ हाँस बोल खोल पर्ख सम्झ बिर्स फर्क रह देख सिक चल टिप समात न त म र छ ल पख पुग थप आज तर सँग बाट निस्क जोड माग फाल जान लान हैन होइन यसमा जब तब सब सुख".split())   # an order keeps its last vowel, a noun doesn't: गर, but घर
DATA = pathlib.Path(__file__).resolve().parents[2] / "design/talk/said.json"
SAID = json.loads(DATA.read_text(encoding="utf-8")) if DATA.exists() else {"words": {}, "ends": {}, "b": {}}   # how words are said, from Google's Nepali word list, where the rules below don't get it right; made by said.py
BOTH = set("बस हाल सोध थप काट छोड खेल सुन मान पढ बोल माग नाच हाँस टेक जोड चाल लेख घुम खोज जाँच".split())   # an order and a thing: बस here, but by बस
NOT = set("र म छ ल त तर पख तब सब हैन होइन यसमा बाट सँग आज किन तिर".split())
AFTER = set("न है अनि".split()); MAYBE = set("त ल र नि".split()); GIVE = ("सक", "हु", "भ", "पर", "थाल", "लाग", "खोज", "मन", "नस", "नहु", "नपर", "दे", "जा", "आ")
ENDINGS = "हरूलाई हरूको हरूले हरूमा हरूसँग हरू लाई बाट सँग सम्म देखि तिर भरि जस्तो जस्तै भन्दा पछि अघि कहाँ चाहिँ मुनि माथि पट्टि मै कै लै मा को का की ले".split()


def syllables(w):
    """[(onset, vowel, coda-ish nasal)] with None where a consonant has no vowel."""
    out, i = [], 0
    while i < len(w):
        c = w[i]
        if c in CONS:
            s = CONS[c]; i += 1
            if i < len(w) and w[i] == "़": i += 1; s = {"ɖ": "ɖ", "ɖʰ": "ɖʰ"}.get(s, s)
            if i < len(w) and w[i] == "्": out.append([s, None, ""]); i += 1
            elif i < len(w) and w[i] in VOW and w[i] > "ऽ": out.append([s, VOW[w[i]], ""]); i += 1
            else: out.append([s, "ə", ""])
        elif c in VOW: out.append(["", VOW[c], ""]); i += 1
        elif c in "ँं" and out: out[-1][2] = "~" if c == "ँ" else "N"; i += 1
        elif c == "ः" and out: i += 1
        else: i += 1
    return out


def plain(w): return unicodedata.normalize("NFC", w).replace("\u200d", "").replace("\u200c", "").replace("ज्ञ", "ग्य").replace("क्ष", "छ्य" if w.startswith("क्ष") else "क्छ")


def silent(w, order=False, known=True):
    """Which pieces of the word lose the vowel that isn't written. What's known word by word goes first, then the word without its ending, then what most words with these last letters do."""
    s = syllables(w); n = len(s); drops = lambda i: s[i][1] == "ə" and s[i][0] and not s[i][2]
    if n < 2: return set()
    if w == "दिन": return set() if order else {1}
    if w in KEEP and (w not in BOTH or order) or w[0] == "न" and w[1:] in KEEP - NOT or re.search("[िइ](राख|हाल)$", w): return set()
    if known and w in SAID["words"]: return {int(c) for c in SAID["words"][w]}
    for e in ENDINGS:
        t = w[:-len(e)]
        if w.endswith(e) and len(syllables(t)) > 1 and t[-1] != "्": return silent(t, False, known)
    out = set()
    if drops(n - 1) and s[n - 1][0] not in ("j", "h"):
        keeps = next((SAID["ends"][w[-k:]] for k in range(5, 0, -1) if w[-k:] in SAID["ends"]), s[n - 2][1] is None)
        if not keeps: out.add(n - 1)
    return out


def asb(w, known=True):
    """Which व of the word are said b: विचार is bichār, अवस्था keeps its w."""
    if known and w in SAID["b"]: return {int(c) for c in SAID["b"][w]}
    for e in ENDINGS:
        if w.endswith(e) and len(syllables(w[:-len(e)])) > 1: return asb(w[:-len(e)], known)
    s = syllables(w); return {i for i, (o, v, _) in enumerate(s) if o == "w" and (v not in ("aː", "ə") and (i == 0 or s[i - 1][1] or v is None) or i == 0 and v == "ə")}


def shape(w, order=False):
    """The word's pieces, with the vowels taken out that nobody says, and व as it sounds."""
    w = plain(w); s = syllables(w); off = silent(w, order)
    for i in asb(w): s[i][0] = "b"
    for i in off: s[i][1] = None
    if s and s[-1][2] == "N": s[-1][2] = "~"   # सधैं is written for सधैँ
    return s


def isorder(ts, i):
    """Whether a word that is both (बस, सुन) is the order here, and दिन is giving and not a day: that shows in what comes after it."""
    n = ts[i + 1] if i + 1 < len(ts) else ""; over = lambda x: not x or x[0] in "।?!,.…"
    return n.startswith(GIVE) if ts[i] == "दिन" else n in AFTER or over(n) or n in MAYBE and over(ts[i + 2] if i + 2 < len(ts) else "")


def word(w, order=False):
    """A word in the voice's own signs. They're the ones the voices were trained with (espeak's for Nepali): ी is i at the end of a word, iː where the weight is and ɪː elsewhere, a vowel through the nose is never long, r before a consonant is rr."""
    s = shape(w, order); n = len(s); v = [i for i in range(n) if s[i][1]]
    if not v: return "".join(x[0] for x in s)
    heavy = lambda i: "ː" in s[i][1] or len(s[i][1]) > 1 or s[i][2] or (i + 1 < n and s[i + 1][1] is None)
    main = v[0] if heavy(v[0]) or len(v) < 2 or not heavy(v[1]) or v[1] == v[-1] and "ː" not in s[v[1]][1] else v[1]
    r = ""
    for i, (o, x, nas) in enumerate(s):
        x = {"ə": "ʌ" if i == main else "ə", "iː": "iː" if i == main else "i" if i == n - 1 else "ɪː", "uː": "uː" if i == main else "ʊ", "ʊ": "u"}.get(x, x)
        nxt = s[i + 1][0] if i + 1 < n else ""
        if o == "ɾ" and x is None and nxt not in ("", "j"): o = "rr"
        if nas == "N" and o == "" and x and i: nas = "~"
        if nas == "N": x = (x or "") + ("m" if nxt[:1] in ("p", "b", "m") else "ŋ" if nxt[:1] in ("k", "ɡ", "s", "h", "j", "ɾ", "l", "w") else "n")
        elif nas == "~" and x: x = x[0] + "\u0303"
        r += o + ("ˈ" if i == main else "") + (x or "")
    return r


ROMAN = dict(zip("k kʰ ɡ ɡʰ ŋ c cʰ ɟ ɟʰ ʈ ʈʰ ɖ ɖʰ t tʰ d dʰ n p pʰ b bʰ m j ɾ l w s h".split(), "k kh g gh ng ch chh j jh ṭ ṭh ḍ ḍh t th d dh n p ph b bh m y r l w s h".split()))
ROMAN |= {"ə": "a", "aː": "ā", "ɪ": "i", "iː": "ī", "ʊ": "u", "uː": "ū", "ɾɪ": "ri", "eː": "e", "ɛː": "ai", "oː": "o", "ɔː": "au", "": "", None: ""}


def latin(text):
    """How a line is written in Latin letters under the Nepali, the way the course writes it."""
    out = []; ts = re.findall(r"[\u0900-\u0963\u0970-\u097f\u200d\u200c]+|[०-९]+|[।?!,.…]", text)
    for at, t in enumerate(ts):
        if t in "।.…": out.append(".")
        elif t in "?!,": out.append(t)
        elif t[0] in "०१२३४५६७८९": out.append(" " + "".join(str("०१२३४५६७८९".index(d)) for d in t))
        else:
            s, r = shape(t, isorder(ts, at)), ""; t = t.replace("\u200d", "")
            for i, (o, v, nas) in enumerate(s):
                x = ROMAN[v]
                if nas == "~": x = unicodedata.normalize("NFC", x + "\u0303")
                elif nas == "N" and o == "" and i: x = unicodedata.normalize("NFC", x + "\u0303")   # तपाईं is said tapāī̃, not tapāīn
                elif nas == "N": x += "m" if i + 1 < len(s) and s[i + 1][0][:1] in ("p", "b", "m") else "n"
                if t.startswith("तपाईं") and i == 2: x = "ī"
                r += ROMAN[o] + x
            out.append(" " + r)
    return "".join(out).strip().rstrip(".")


NUM = "शून्य एक दुई तीन चार पाँच छ सात आठ नौ दश".split()


def say(text):
    out = []; ts = re.findall(r"[\u0900-\u0963\u0970-\u097f\u200d\u200c]+|[०-९]+|[।?!,.…]", text)
    for at, t in enumerate(ts):
        if t in "।.…": out.append(".") if out else None
        elif t in "?!,": out.append(t)
        elif t[0] in "०१२३४५६७८९": out += [" " + word(NUM[int(d)]) for d in t]
        else: out.append(" " + word(t, isorder(ts, at)))
    return "".join(out).strip()


if __name__ == "__main__":
    for x in ["आइपुग्यौ? ल भित्र आऊ, जुत्ता उता राख।", "गर घर मन कमल समय भात साँझ नेपालमा गरेको भन्छन् पठाइदेऊ बाह्र गर्‍यो पर्‍यो हुँदैन"]: print(say(x))
