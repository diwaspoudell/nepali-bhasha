"""Real spoken lines -> pairs the small model can learn from: the line as a person said it, and what it means in English, as the bigger Gemma 4 26B A4B reads it, talk by talk (Apache 2.0, at 3 bits it just fits into 16 GB; needs tools/talk/serve.py on port 8101).
The small model's own Nepali to English half is too weak for that: it takes the friendly न of भन्नुहोस् न for "don't", and loses the sense of quick everyday talk.
python3 tools/small/lines.py <folder with lines-*.jsonl> <out.jsonl> [most] [--back]      goes on where it stopped; every pair keeps the id of its source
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


PROMPT = ("You get lines of one everyday Nepali talk in order, written down as they were really said, by speakers from the hills around Darjeeling. In brackets: what the other person had just said. "
          "Say in plain spoken English what each numbered line means here, one line each with its number, nothing else. As short as the Nepali, nothing added. "
          "After an order, न is a friendly \"please\", not \"don't\". चैँ and चाहिँ only point (\"as for\"), नि, है, हो and अब are often only filler, मो is म, अन्त is \"then\". "
          "If a line is broken off, or you aren't sure what it means, write only ?.")


def english(lines, port, about="", before=()):
    """What each line means, or nothing where the answer doesn't fit the line's number."""
    said = "\n".join((f"({b})\n" if b else "") + f"{i}. {t}" for i, (t, b) in enumerate(zip(lines, [*before] or [""] * len(lines)), 1))
    r = free.ask([{"role": "system", "content": PROMPT}, {"role": "user", "content": (f"The talk: {about}\n\n" if about else "") + said}], port, temperature=0, max_tokens=40 * len(lines))
    got = {int(m[1]): m[2].strip() for l in r["text"].split("\n") if (m := re.match(r"\s*(\d+)[.)]\s*(.+)", l))}; return [got.get(i, "") for i in range(1, len(lines) + 1)]


def main():
    src, out, most = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 10 ** 9; port = 8101
    done = {json.loads(l)["id"] for l in out.open(encoding="utf-8")} if out.exists() else set(); seen, talks, n, a = set(), {}, 0, time.time()
    for r in (json.loads(l) for f in sorted(src.glob("lines-*.jsonl")) for l in f.open(encoding="utf-8")):
        t = clean(r["text"])
        if t and t not in seen and len(t.split()) > 2 and "@" in r["id"]: seen.add(t); talks.setdefault(r["id"].split("@")[0], []).append((float(r["id"].split("@")[1]), r, t))
    order = sorted(talks, key=lambda k: hashlib.md5(k.encode()).hexdigest(), reverse="--back" in sys.argv)   # --back starts at the other end, for a second machine. a few talks of many people, not all of a few
    with out.open("a", encoding="utf-8") as o:
        for k in order:
            part = [x for x in sorted(talks[k], key=lambda x: x[0])[:12] if x[1]["id"] not in done]
            if n >= most: break
            if len(part) < 4: continue
            for (_, r, t), en in zip(part, english([t for *_, t in part], port, r["task"].split("|")[-1] if (r := part[0][1])["task"] else "", [clean(r.get("before") or "") for _, r, _ in part])):
                ok = 1 <= len(en.split()) <= 2.2 * len(t.split()) + 4 and not NEP.search(en) and "?" != en.strip(" .")
                o.write(json.dumps({"id": r["id"], "who": r.get("who", ""), "ne": t, "en": en, "use": "no" if not ok else "unseen" if int(hashlib.md5(str(r.get("who")).encode()).hexdigest(), 16) % 20 == 0 else "learn"}, ensure_ascii=False) + "\n"); n += 1
            o.flush()
    print(n, "lines in", round(time.time() - a), "s")


if __name__ == "__main__": main()
