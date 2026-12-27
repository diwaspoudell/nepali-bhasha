"""Real spoken lines -> pairs the small model can learn from: the line as a person said it, and what it means in English (from the Nepali to English half).
python3 tools/small/lines.py <folder with lines-*.jsonl> <out.jsonl> [most]      goes on where it stopped; every pair keeps the id of its source
Left out: lines that break off, that hold a removed name, or whose English comes back as another line altogether. One in twenty speakers goes to "unseen" and is never learned from."""
import hashlib, json, pathlib, re, sys, time
sys.path[:0] = [str(pathlib.Path(__file__).parent)]
FILL = re.compile(r"^(?:(?:अँ|अ|उम|हम्|एम|अम्|आ|ए)[\s,।]+)+"); NEP = re.compile(r"[ऀ-ॿ]")


def clean(t):
    t = re.sub(r"\s+", " ", re.sub(r"[\[({<][^\])}>]*[\])}>]", lambda m: "\0" if m[0].startswith("<") else " ", t)).strip(" -–—,"); t = FILL.sub("", t)
    w = t.split()
    if "\0" in t or not 2 <= len(w) <= 14 or len(NEP.findall(t)) < .6 * len(t.replace(" ", "")): return ""
    if any(a == b == c for a, b, c in zip(w, w[1:], w[2:])): return ""                     # stammering
    return t if re.search(r"[।?!]$", t) else t + "।"


def main():
    import torch, mt
    src, out, most = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 10 ** 9
    done = {json.loads(l)["id"] for l in out.open(encoding="utf-8")} if out.exists() else set(); torch.set_num_threads(4); m = mt.en(); seen, n, a = set(), 0, time.time()
    rows = [json.loads(l) for f in sorted(src.glob("lines-*.jsonl")) for l in f.open(encoding="utf-8")]; rows.sort(key=lambda r: hashlib.md5(r["id"].encode()).hexdigest())
    with out.open("a", encoding="utf-8") as o:
        for r in rows:
            t = clean(r["text"])
            if not t or t in seen or r["id"] in done: continue
            seen.add(t); en = m.say(t, beams=2, most=30)[0]; ok = 1 <= len(en.split()) <= 2.2 * len(t.split()) + 4 and not NEP.search(en); n += 1
            o.write(json.dumps({"id": r["id"], "who": r.get("who", ""), "ne": t, "en": en, "use": "no" if not ok else "unseen" if int(hashlib.md5(str(r.get("who")).encode()).hexdigest(), 16) % 20 == 0 else "learn"}, ensure_ascii=False) + "\n"); o.flush()
            if n >= most: break
    print(n, "lines in", round(time.time() - a), "s")


if __name__ == "__main__": main()
