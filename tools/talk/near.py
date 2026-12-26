"""The exchanges nearest to what the learner just said: pieces of words in common, rare ones count more."""
import collections, math, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from words import plain
HERE = pathlib.Path(__file__).resolve().parent
ALL = [tuple(x.strip() for x in l.split("|")) for l in (HERE.parent.parent / "design/talk/exchanges.txt").read_text(encoding="utf-8").splitlines() if l and l[0] != "#"]


def bits(s):
    s = " " + " ".join(plain(s).replace("।", " ").replace("?", " ? ").replace("!", " ").replace(",", " ").split()) + " "; return collections.Counter(s[i:i + 3] for i in range(len(s) - 2))


B = [bits(a) for a, _ in ALL]; D = collections.Counter(k for b in B for k in b)


def near(line, n=8, leave=()):
    q = bits(line); w = lambda k: math.log(1 + len(B) / (1 + D[k]))
    def like(b): return sum(w(k) for k in q if k in b) / math.sqrt(sum(w(k) for k in b) or 1)
    order = sorted((i for i in range(len(ALL)) if ALL[i][1] not in leave), key=lambda i: -like(B[i])); return [ALL[i] for i in order[:n]][::-1]


if __name__ == "__main__":
    for l in sys.argv[1:]: print(l, near(l, 4))
