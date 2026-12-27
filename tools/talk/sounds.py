"""Nepali letters to sounds (IPA, as the Piper voices expect them), written from the sound rules of the language, so that the app needs no outside program for it.
say("घर जाऊ।") -> "ɡʰˈʌɾ ɟˈaːu." """
import re, unicodedata

CONS = dict(zip("क ख ग घ ङ च छ ज झ ञ ट ठ ड ढ ण त थ द ध न प फ ब भ म य र ल व श ष स ह".split(), "k kʰ ɡ ɡʰ ŋ c cʰ ɟ ɟʰ n ʈ ʈʰ ɖ ɖʰ n t tʰ d dʰ n p pʰ b bʰ m j ɾ l w s s s h".split()))
VOW = {"अ": "ə", "आ": "aː", "इ": "ɪ", "ई": "iː", "उ": "ʊ", "ऊ": "uː", "ऋ": "ɾɪ", "ए": "eː", "ऐ": "ɛː", "ओ": "oː", "औ": "ɔː", "ऑ": "ɔː", "ा": "aː", "ि": "ɪ", "ी": "iː", "ु": "ʊ", "ू": "uː", "ृ": "ɾɪ", "े": "eː", "ै": "ɛː", "ो": "oː", "ौ": "ɔː", "ॉ": "ɔː"}
KEEP = set("गर बस भन हेर राख सुन लेख पढ सोध छोड किन तिर घुम खेल हाल काट मान सुत उठ हाँस बोल खोल पर्ख सम्झ बिर्स फर्क रह देख सिक चल टिप समात न त म र छ ल पख पुग थप आज तर सँग बाट हैन होइन यसमा जब तब सब".split())   # a verb's order keeps its last vowel, a noun doesn't: गर, but घर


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


def shape(w):
    """The word's pieces, with the vowels taken out that nobody says."""
    w = unicodedata.normalize("NFC", w).replace("\u200d", "").replace("\u200c", "").replace("ज्ञ", "ग्य").replace("क्ष", "छ्य" if w.startswith("क्ष") else "क्छ"); s = syllables(w); n = len(s)
    if not n: return s
    last = s[-1]; cluster = n > 1 and s[-2][1] is None
    ends = re.search(r"(न्छ|र्छ|ल्छ|क्छ|ग्छ|स्छ|छ|्न|दैन|एन|ेन|इन|िन|ुन्|नुस्|ैन|ौन)$", w)
    if last[1] == "ə" and not last[2] and n > 1 and not cluster and last[0] not in ("j", "h") and w not in KEEP and not w.endswith(("बाट", "सँग")) and not (ends and w[-1] in "नछ"): last[1] = None
    # inside a word: C-ə-C-V loses its ə when a vowel stands on both sides (गरछ stays, अलिकति stays, नेपालमा -> nepalma)
    for i in range(n - 2, 0, -1):
        if s[i][1] == "ə" and not s[i][2] and s[i][0] and s[i - 1][1] and s[i + 1][1] and s[i + 1][0] and w[-2:] in ("मा", "को", "ले", "का", "की") and i == n - 2: s[i][1] = None
    return s


def word(w):
    s = shape(w); n = len(s); v = [i for i in range(n) if s[i][1]]
    if not v: return "".join(x[0] for x in s)
    heavy = lambda i: "ː" in s[i][1] or len(s[i][1]) > 1 or s[i][2] or (i + 1 < n and s[i + 1][1] is None)
    main = v[0] if heavy(v[0]) or len(v) < 2 or not heavy(v[1]) or v[1] == v[-1] and "ː" not in s[v[1]][1] else v[1]
    r = ""
    for i, (o, x, nas) in enumerate(s):
        if i == main: r += "" if o else ""; x = "ʌ" if x == "ə" else x
        nxt = s[i + 1][0] if i + 1 < n else ""
        if nas == "N" and o == "" and x and i: nas = "~"
        if nas == "N": x = (x or "") + ("m" if nxt[:1] in ("p", "b", "m") else "ŋ" if nxt[:1] in ("k", "ɡ", "s", "h", "j", "ɾ", "l", "w") else "n")
        elif nas == "~" and x: x = x[0] + "\u0303" + x[1:]
        r += o + ("ˈ" if i == main else "") + (x or "")
    return r


ROMAN = dict(zip("k kʰ ɡ ɡʰ ŋ c cʰ ɟ ɟʰ ʈ ʈʰ ɖ ɖʰ t tʰ d dʰ n p pʰ b bʰ m j ɾ l w s h".split(), "k kh g gh ng ch chh j jh ṭ ṭh ḍ ḍh t th d dh n p ph b bh m y r l w s h".split()))
ROMAN |= {"ə": "a", "aː": "ā", "ɪ": "i", "iː": "ī", "ʊ": "u", "uː": "ū", "ɾɪ": "ri", "eː": "e", "ɛː": "ai", "oː": "o", "ɔː": "au", "": "", None: ""}


def latin(text):
    """How a line is written in Latin letters under the Nepali, the way the course writes it."""
    out = []
    for t in re.findall(r"[\u0900-\u0963\u0970-\u097f\u200d\u200c]+|[०-९]+|[।?!,.…]", text):
        if t in "।.…": out.append(".")
        elif t in "?!,": out.append(t)
        elif t[0] in "०१२३४५६७८९": out.append(" " + "".join(str("०१२३४५६७८९".index(d)) for d in t))
        else:
            s, r = shape(t), ""; t = t.replace("\u200d", "")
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
    out = []
    for t in re.findall(r"[\u0900-\u0963\u0970-\u097f\u200d\u200c]+|[०-९]+|[।?!,.…]", text):
        if t in "।.…": out.append(".") if out else None
        elif t in "?!,": out.append(t)
        elif t[0] in "०१२३४५६७८९": out += [" " + word(NUM[int(d)]) for d in t]
        else: out.append(" " + word(t))
    return "".join(out).strip()


if __name__ == "__main__":
    for x in ["आइपुग्यौ? ल भित्र आऊ, जुत्ता उता राख।", "गर घर मन कमल समय भात साँझ नेपालमा गरेको भन्छन् पठाइदेऊ बाह्र गर्‍यो पर्‍यो हुँदैन"]: print(say(x))
