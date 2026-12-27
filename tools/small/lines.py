"""Real spoken lines -> pairs the small model can learn from: the line as a person said it, and what it means in English, as Gemma 4 E4B reads it (Apache 2.0; needs tools/talk/serve.py on port 8101).
The small model's own Nepali to English half is too weak for that: it takes the friendly न of भन्नुहोस् न for "don't", and loses the sense of quick everyday talk.
python3 tools/small/lines.py <folder with lines-*.jsonl> <out.jsonl> [most]      goes on where it stopped; every pair keeps the id of its source
Left out: lines that break off, that hold a removed name, or whose English comes back as another line altogether. One in twenty speakers goes to "unseen" and is never learned from."""
import hashlib, json, pathlib, re, sys, time
sys.path[:0] = [str(pathlib.Path(__file__).parent.parent / "talk")]
import free
FILL = re.compile(r"^(?:(?:अँ|अ|उम|हम्|एम|अम्|आ|ए)[\s,।]+)+"); NEP = re.compile(r"[ऀ-ॿ]")


def clean(t):
    t = re.sub(r"\s+", " ", re.sub(r"[\[({<][^\])}>]*[\])}>]", lambda m: "\0" if m[0].startswith("<") else " ", t)).strip(" -–—,"); t = FILL.sub("", t)
    w = t.split()
    if "\0" in t or not 2 <= len(w) <= 14 or len(NEP.findall(t)) < .6 * len(t.replace(" ", "")): return ""
    if any(a == b == c for a, b, c in zip(w, w[1:], w[2:])): return ""                     # stammering
    return t if re.search(r"[।?!]$", t) else t + "।"


PROMPT = ("These are lines from everyday Nepali talk, written down as people really said them. After an order, न is a friendly \"please\", not \"don't\". "
          "Say in plain spoken English what each line means, one line each with its number, nothing else. Keep it as short as the Nepali. If a line makes no sense by itself, write ?.")


def english(lines, port):
    """What each line means, or nothing where the answer doesn't fit the line's number."""
    r = free.ask([{"role": "system", "content": PROMPT}, {"role": "user", "content": "\n".join(f"{i}. {t}" for i, t in enumerate(lines, 1))}], port, temperature=0, max_tokens=40 * len(lines))
    got = {int(m[1]): m[2].strip() for l in r["text"].split("\n") if (m := re.match(r"\s*(\d+)[.)]\s*(.+)", l))}; return [got.get(i, "") for i in range(1, len(lines) + 1)]


def main():
    src, out, most = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 10 ** 9; port = 8101
    done = {json.loads(l)["id"] for l in out.open(encoding="utf-8")} if out.exists() else set(); seen, todo, n, a = set(), [], 0, time.time()
    rows = [json.loads(l) for f in sorted(src.glob("lines-*.jsonl")) for l in f.open(encoding="utf-8")]; rows.sort(key=lambda r: hashlib.md5(r["id"].encode()).hexdigest())
    for r in rows:
        t = clean(r["text"])
        if t and t not in seen and r["id"] not in done: seen.add(t); todo.append((r, t))
    with out.open("a", encoding="utf-8") as o:
        for i in range(0, min(len(todo), most), 10):
            part = todo[i:i + 10]
            for (r, t), en in zip(part, english([t for _, t in part], port)):
                ok = 1 <= len(en.split()) <= 2.2 * len(t.split()) + 4 and not NEP.search(en) and "?" != en.strip(" .")
                o.write(json.dumps({"id": r["id"], "who": r.get("who", ""), "ne": t, "en": en, "use": "no" if not ok else "unseen" if int(hashlib.md5(str(r.get("who")).encode()).hexdigest(), 16) % 20 == 0 else "learn"}, ensure_ascii=False) + "\n"); n += 1
            o.flush()
    print(n, "of", len(todo), "lines in", round(time.time() - a), "s")


if __name__ == "__main__": main()
