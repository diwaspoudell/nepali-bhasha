"""English words inside Nepali are normal at home (बिजी छु, लेट भयो). This is how they're told from words that don't exist.
key(word) boils a Devanagari word down to what's stable when people write an English word in Nepali; keys() does the same for the common English words, from how they're pronounced (CMU Pronouncing Dictionary) and how common they are (wordfreq).
python3 tools/talk/english.py: shows what's caught and what slips through. Needs pip packages cmudict and wordfreq, only here, never in the app."""
import re, sys

CONS = {**dict.fromkeys("कखक़", "k"), **dict.fromkeys("गघ", "g"), **dict.fromkeys("चछ", "c"), **dict.fromkeys("जझ", "j"), **dict.fromkeys("टठतथ", "t"), **dict.fromkeys("डढदध", "d"), **dict.fromkeys("पफ", "p"), **dict.fromkeys("बभव", "b"), "म": "m", **dict.fromkeys("नणङञ", "n"), "र": "r", "ल": "l", **dict.fromkeys("सशष", "s"), "ह": "h", "य": "y"}
SIGN = {"ा": "a", "ि": "i", "ी": "i", "ु": "u", "ू": "u", "े": "e", "ै": "e", "ो": "o", "ौ": "o"}; OWN = {"अ": "a", "आ": "a", "इ": "i", "ई": "i", "उ": "u", "ऊ": "u", "ए": "e", "ऐ": "e", "ओ": "o", "औ": "o"}
PHONE = {"B": "b", "CH": "c", "D": "d", "DH": "d", "F": "p", "G": "g", "HH": "h", "JH": "j", "K": "k", "L": "l", "M": "m", "N": "n", "NG": "n", "P": "p", "R": "r", "S": "s", "SH": "s", "T": "t", "TH": "t", "V": "b", "W": "b", "Y": "y", "Z": "j", "ZH": "j",
         "AA": "a", "AE": "a", "AH": "a", "AO": "o", "AW": "au", "AY": "ai", "EH": "e", "ER": "ar", "EY": "e", "IH": "i", "IY": "i", "OW": "o", "OY": "oi", "UH": "u", "UW": "u"}


def squeeze(s):
    """What people write in more than one way: ya for a flat a, a nasal before a stop, doubled sounds, an a that's hardly heard."""
    s = re.sub(r"(?<=[kgcjtdpbmnrlsh])ya", "a", s); s = re.sub(r"(.)\1+", r"\1", s)
    return s[0] + re.sub(r"a", "", s[1:]) if s else s


def key(word):
    out = []
    for i, c in enumerate(word):
        if c in CONS:
            out.append(CONS[c]); n = word[i + 1:i + 2]
            if n in SIGN: out.append(SIGN[n])
            elif n != "्" and n: out.append("a")
        elif c in OWN: out.append(OWN[c])
        elif c in "ंँ" and i + 1 < len(word): out.append("n")
    return squeeze("".join(out))


LETTERS = [("tion", "sn"), ("sion", "jn"), ("ck", "k"), ("ch", "c"), ("sh", "s"), ("ph", "p"), ("th", "t"), ("qu", "kb"), ("x", "ks"), ("ee", "i"), ("ea", "i"), ("oo", "u"), ("ou", "au"), ("ay", "e"), ("ai", "e"), ("age", "ej"), ("ce", "s"), ("ci", "si"), ("c", "k"), ("f", "p"), ("v", "b"), ("w", "b"), ("z", "j"), ("q", "k")]


def keys(top=15000):
    """Two keys a word: as it's pronounced, and as it's spelled, because Nepali follows either (मोबाइल, टेन्सन)."""
    import cmudict, wordfreq
    d = cmudict.dict(); out = set()
    for w in wordfreq.top_n_list("en", top):
        if w not in d or not w.isalpha(): continue
        for p in d[w]:
            q = [re.sub(r"\d", "", x) for x in p]
            for o in ("a", "o"): out.add(squeeze("".join(o if x in ("AA", "AO") else PHONE[x] for x in q)))
        s = re.sub(r"(?<=[^aeiou])e$", "", w)
        for a, b in LETTERS: s = s.replace(a, b)
        out.add(squeeze(re.sub(r"y$", "i", s)))
    return {k for k in out if len(k) > 2}


if __name__ == "__main__":
    K = keys(int(sys.argv[1]) if len(sys.argv) > 1 else 15000); real = "टेन्सन बोर बिजी लेट विकेन्ड रिल्याक्स मुभी मिटिङ प्लान चार्ज अफिस सरी ओके फ्रिज टिभी कुकर ग्यास मुड पार्टी स्कुटर ब्रेक क्लास होमवर्क नेट वाइफाइ डिनर सपिङ मार्केट ट्राफिक ब्याट्री मोबाइल इन्टरनेट फेसबुक होटल टिकट भिडियो फोटो कफी चकलेट डाक्टर हस्पिटल अप्वाइन्टमेन्ट एप ल्यापटप इमेल म्यासेज अनलाइन पासवर्ड प्रोजेक्ट डेडलाइन बोस सेलरी जिम फुटबल गिटार".split()
    made = "थकाइएको भिजिरन खुन्दाल मिर्चौटी पकाउलिन बसाइनेछौ घुम्टाल सुनिरान तरकाउनी झोलिएर फुर्किन चिसोपना हाँसुन्दो रमाउला ढिलपना गफिएको नुनिल खोसुवा दुखाइन बिग्रान".split()
    print(len(K), "keys. English not caught:", [w for w in real if key(w) not in K]); print("made-up Nepali let through as English:", [w for w in made if key(w) in K])
    import json, pathlib, random
    ws = [l.split("\t")[0] for l in (pathlib.Path(__file__).resolve().parents[2] / "Core/Sources/NepaliCore/Resources/words.txt").read_text(encoding="utf-8").splitlines()]; random.seed(4); half = [w for w in ws if 4 < len(w) < 10]
    new = [a[:len(a) // 2] + b[len(b) // 2:] for a, b in ((random.choice(half), random.choice(half)) for _ in range(4000))]; new = [w for w in new if w not in set(ws)]
    print("of", len(new), "words put together from halves, let through:", sum(key(w) in K for w in new))
