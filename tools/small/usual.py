"""The real lines were said in the hills around Darjeeling and written down as they sounded. This writes the known local forms the way Kathmandu does, and keeps a line
for learning to speak from only if every word in it is then known and it could be said at home.   python3 tools/small/usual.py <pairs.jsonl> <out.jsonl>"""
import json, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parents[1] / "talk")); import check
WORD = dict(x.split(">") for x in """मो>म मोलाई>मलाई अबो>अब आबो>अब आब>अब ऐले>अहिले आइले>अहिले अइले>अहिले आहिले>अहिले एैले>अहिले याँ>यहाँ त्याँ>त्यहाँ काँ>कहाँ वाँ>उहाँ याँको>यहाँको त्याँको>त्यहाँको याँनिर>यहाँनिर यानिर>यहाँनिर त्याँनिर>त्यहाँनिर
त्यानिर>त्यहाँनिर काँनिर>कहाँनिर याँदेखि>यहाँदेखि त्याँदेखि>त्यहाँदेखि त्यादेखि>त्यहाँदेखि चै>चाहिँ चैँ>चाहिँ चैं>चाहिँ हजर>हजुर हौ>हो हुन्च>हुन्छ सप्पै>सबै सपै>सबै सप्पैको>सबैको सप्पैजना>सबैजना त्यै>त्यही तेइ>त्यही तेई>त्यही तेही>त्यही तेसै>त्यसै एउडा>एउटा एउरा>एउटा एउडै>एउटै
तेस्तो>त्यस्तो एस्तो>यस्तो एसो>यसो तेसो>त्यसो तेसको>त्यसको तेस्को>त्यसको तेस्मा>त्यसमा तेसमा>त्यसमा तेसैले>त्यसैले तेति>त्यति तेत्ति>त्यति एति>यति एता>यता तेता>त्यता केइ>केही केई>केही कोई>कोही बैनी>बहिनी ब्यान>बिहान बेल्का>बेलुका बेलका>बेलुका पैला>पहिला आजु>आज बजी>बजे बजीतिर>बजेतिर
भाको>भएको भको>भएको आको>आएको बनाको>बनाएको नभा>नभएको रैछ>रहेछ रैस>रहेछ लेर>लिएर गोएर>गएर थ्यो>थियो थेन>थिएन थेँ>थिएँ मत्तै>मात्रै मतै>मात्रै मत्रै>मात्रै कोस्तो>कस्तो कोसरी>कसरी एसरी>यसरी एस्तै>यस्तै टाडो>टाढा टाढो>टाढा स्यानो>सानो अलिकिति>अलिकति खोर्सानी>खुर्सानी कुख्रा>कुखुरा च्या>चिया
तेल्ले>त्यसले तेल्लाई>त्यसलाई रामरी>राम्ररी लागिन्>लागि अन्त>अनि सब्जी>तरकारी सब्जीहरू>तरकारीहरू बिस>बीस तिन>तीन ज्यादा>धेरै बादमा>पछि दोकान>पसल दोकानमा>पसलमा""".split())
ENDS = [("नोस्", "नुस्"), ("नुहोस्", "नुस्"), ("म्ला", "ौँला"), ("ाम्", "ाऔँ"), ("रुम्", "रौँ"), ("हरको", "हरूको"), ("हरलाई", "हरूलाई"), ("हरले", "हरूले"), ("दाखेरि", "दा"), ("वडा", "वटा")]
OUT = re.compile(r"(सर|मिस|मेम|म्याम|ग्राहक|दाजु|कम्पनी|सौ|बड|उम्|उयो|ऊयो|अच्छा|आच्छा|बात|नानी|जुम्|भनेसि|कालिम्पो|दार्जिलि|सिलिगु|सिक्किम|गान्तोक|बंगाल|भारत|हिन्दी|बिहार)|[०-९]")


def usual(t):
    out = []
    for w in re.sub(r"\s*-\s*", " ", t).replace("ऱ्य", "र्‍य").replace("तपाईँ", "तपाईं").split():
        m = re.match(r"(.*?)([।?!,]*)$", w); w, end = m[1], m[2]; w = re.sub(r"^तप[ैई]ँ?", "तपाईं", re.sub(r"^तपाई(?!ं)ँ?", "तपाईं", w)) if w.startswith("तप") else WORD.get(w, w)
        for a, b in ENDS:
            if len(w) > len(a) + 1 and w.endswith(a): w = w[:-len(a)] + b; break
        if w and (not out or out[-1] != w or w in ("अलि", "के", "कहाँ", "को")): out.append(w + end)
    t = " ".join(out); t = re.sub(r"^((हजुर|हो|अँ|ए|ल|अब|अनि|हुन्छ),? )(?=\S+ \S+ )", "", t); return re.sub(r" (हो|हजुर|चाहिँ|अब|अनि)([।?!])$", r"\2", t)


def home(t, known): w = re.findall(r"[ऀ-ॣ\u200d]+", t); return 2 <= len(w) <= 11 and not OUT.search(t) and not re.search("तपाईं|नुहु|नुस्|नुभ|नुप|हजुर|गर्दछ|हजार", t) and all(known(x) for x in w) and sum(x == "चाहिँ" for x in w) < 2


if __name__ == "__main__":
    lex = check.load(pathlib.Path(__file__).resolve().parents[2] / "Core/Sources/NepaliCore/Resources/words.txt"); known = lambda w: check.known(w, lex)
    R = [json.loads(l) for l in open(sys.argv[1], encoding="utf-8")]; K = []
    for r in R:
        if r["use"] == "no": continue
        t = usual(r["ne"])
        if home(t, known): K.append({**r, "was": r["ne"], "ne": t})
    open(sys.argv[2], "w", encoding="utf-8").write("".join(json.dumps(k, ensure_ascii=False) + "\n" for k in K)); print(len(K), "of", len(R))
