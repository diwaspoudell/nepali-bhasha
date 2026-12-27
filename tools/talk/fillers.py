"""Is a word worn out?   python3 tools/talk/fillers.py <home.json> ...      every visit that tools/talk/agent.py kept, one talk after another
Marks for ten replies: "ए" at most once, no first word in more than two, no closing word (नि, है, त, न) in more than four, the learner's word said back as a question ("बाइक?") in at most three."""
import collections, json, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import check
from words import plain

END = {plain(w): w for w in ("नि", "है", "त", "न", "नि त", "हगि")}


def count(replies, lines=()):
    n = len(replies); w = [check.WORD.findall(r) for r in replies]; first = collections.Counter(plain(x[0]) for x in w if x); last = collections.Counter(END[plain(s[-1])] for r in replies for s in {tuple(check.WORD.findall(p)) for p in re.split("[।?!]", r)} if s and plain(s[-1]) in END)
    echo = sum(1 for r, l in zip(replies, lines) if (m := re.match(r"\s*([^\s?]+)(?: [^\s?]+)?\?", r)) and plain(m[1]) in {plain(x) for x in check.WORD.findall(l)})
    e = first.pop(plain("ए"), 0); top = first.most_common(1)[0] if first else ("", 0); end = last.most_common(1)[0] if last else ("", 0); per = lambda k: 10 * k / max(n, 10)
    out = [f'"ए" opens {e} of {n}'] * (per(e) > 1) + [f'"{top[0]}" opens {top[1]} of {n}'] * (per(top[1]) > 2) + [f'"{end[0]}" closes {end[1]} of {n}'] * (per(end[1]) > 4) + [f"their word as a question opens {echo} of {n}"] * (per(echo) > 3)
    return n, out


if __name__ == "__main__":
    bad = 0
    for f in sys.argv[1:]:
        for v in json.loads(pathlib.Path(f).read_text(encoding="utf-8")).get("visits", []):
            t = v["talk"]; lines = [m["content"] for m in t if m["role"] == "user"]; says = [m["content"] for m in t if m["role"] == "assistant"][-len(lines):]; n, out = count(says, lines); bad += bool(out); print(v["who"], v["at"][:10], f"{n} replies:", "; ".join(out) or "nothing worn out")
    sys.exit(bool(bad))
