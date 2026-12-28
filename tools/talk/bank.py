"""The bank of home phrases (design/talk/bank.txt): which few go with a learner's line. By pieces of words in common with the Nepali, by what the line is about in English, and by the topic the best ones stand in.

python3 tools/talk/bank.py "मेरो जुत्ता भिज्यो" ..."""
import collections, math, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from words import plain
import two
F = pathlib.Path(__file__).resolve().parents[2] / "design/talk/bank.txt"
ALL, t = [], ""
for l in F.read_text(encoding="utf-8").splitlines():
    if l.startswith("## "): t = l[3:]
    elif "|" in l and l[0] != "#": a, b = (x.strip() for x in l.split("|")); ALL.append((a, b, t))
SMALL = {plain(w) for w in "म मेरो मलाई मैले तपाईं तपाईंको तपाईंले तपाईंलाई छ छैन हो भयो आज अब यो त्यो के कति कस्तो एउटा धेरै अलि अलिकति त नि है न आमा बुवा गर्नु गर्ने गर्छ गरेको पनि मात्र अनि कसरी किन कहाँ कता को हुन्छ थियो भएको लाग्यो राम्रो".split()}


def bits(s):
    ws = [w for w in "".join(c if "\u0900" <= c <= "\u0963" or "\u0970" <= c <= "\u097f" else " " for c in plain(s)).split() if w not in SMALL]
    return {x for w in ws for x in [f" {w} "[i:i + 3] for i in range(len(w))]}


N = [bits(b) for _, b, _ in ALL]; E = [two.bag(a) - two.DULL for a, _, _ in ALL]
DN = collections.Counter(k for b in N for k in b); DE = collections.Counter(k for b in E for k in b)
wn = lambda k: math.log(1 + len(ALL) / (1 + DN[k])); we = lambda k: math.log(1 + len(ALL) / (1 + DE[k]))


def near(line, n=6, least=.25):
    """The phrases nearest to a line. None at all when nothing is near: a wrong hint is worse than none."""
    q = bits(line); e = {w for _, b in two.words_in(line) for w in two.bag(b)} - two.DULL
    a = [sum(wn(k) for k in q & b) / math.sqrt((sum(wn(k) for k in b) or 1) * (sum(wn(k) for k in q) or 1)) + .8 * sum(we(k) for k in e & c) / math.sqrt((sum(we(k) for k in c) or 1) * (sum(we(k) for k in e) or 1)) for b, c in zip(N, E)]
    top = collections.defaultdict(float)
    for x, (_, _, t) in zip(a, ALL): top[t] = max(top[t], x)
    a = [x + (.35 * top[t] if top[t] >= least else 0) for x, (_, _, t) in zip(a, ALL)]
    return [ALL[i][:2] for i in sorted(range(len(ALL)), key=lambda i: -a[i])[:n] if a[i] >= least]


if __name__ == "__main__":
    for l in sys.argv[1:]: print(l); [print("   ", b, "=", a) for a, b in near(l)]
