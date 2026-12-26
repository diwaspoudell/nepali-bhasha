"""A free talk with one of the people, the way the app will do it: the model writes a reply, check.py looks at it, and a poor one is written again.

python3 tools/talk/free.py <person> <state.json> "line" ["line" ...]     goes on with the talk in state.json, one line of the learner after another
Needs the local model server: python3 tools/talk/serve.py <model.gguf> 8101."""
import json, os, pathlib, re, sys, time, urllib.request

HERE = pathlib.Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
import check  # noqa: E402

PEOPLE = json.loads((HERE.parent.parent / "design/talk/people.json").read_text(encoding="utf-8"))
SAYS = {"2m": "You say तिमी to them, with तिमी endings (आऊ, खायौ, गर न, तिम्रो), never तपाईं or हजुर.", "2h": "You say तपाईं to them, with respectful endings (आउनुस्, खानुभयो, गर्नुस् न), never तिमी."}
VERSION = "talk-2"


def ask(messages, port=0, **k):
    port = int(os.environ.get("PORT", port or 8101))
    r = urllib.request.Request(f"http://127.0.0.1:{port}", json.dumps({"messages": messages, **k}).encode()); return json.loads(urllib.request.urlopen(r, timeout=300).read())


def brief(p, talk, note=""):
    said = " ".join(m["content"] for m in talk); left = [t for t, w in p["true"] if not re.search(w, said)]
    return f'{p["who"]} You are {p["how"]}.\n{SAYS[p["says"]]} {p["others"]}\n{PEOPLE["rules"]}\n\nTrue today, only if it fits: {" ".join(left)}' + (f"\n\nRight now: {note}" if note else "")


def reply(who, talk, lex, level="", tries=3, port=0):
    """What they mean and what to answer, in English (two.plan). Then a few ways to say that at home; check.py throws out the faulty ones and the model picks among the rest."""
    import two
    pl = two.plan(who, talk, level, port); all_, ms = [], pl["ms"]
    for i in range(tries):
        t, m = two.said(who, talk, pl["en"], level, port, .2 if i == 0 else .9, i + 7 * len(talk)); ms += m
        if t in [x["text"] for x in all_]: continue
        f = check.check(t, [] if two.LOST.search(talk[-1]["content"]) else talk[:-1], PEOPLE[who]["says"], lex); all_.append({"text": t, "faults": [y for _, y in f], "w": sum(x for x, _ in f)})
    least = min(x["w"] for x in all_); best = [x for x in all_ if x["w"] == least]; i, m = two.pick(who, pl["en"], [x["text"] for x in best], port)
    return {**best[i], **{k: pl[k] for k in ("means", "en")}, "ms": ms + m, "tries": all_}


def main(who, state, *lines):
    f = pathlib.Path(state); lex = check.load(os.environ.get("WORDS", HERE.parent.parent / "Core/Sources/NepaliCore/Resources/words.txt")); d = json.loads(f.read_text(encoding="utf-8")) if f.exists() else {"who": who, "level": os.environ.get("LEVEL", ""), "talk": []}
    for l in lines:
        d["talk"].append({"role": "user", "content": l}); r = reply(who, d["talk"], lex, d["level"]); d["talk"].append({"role": "assistant", "content": r["text"], "means": r["means"], "en": r["en"], "faults": r["faults"], "others": [t["text"] for t in r["tries"] if t["text"] != r["text"]]})
        f.write_text(json.dumps(d, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"  you: {l}  ({r['means']})\n  {who}: {r['text']}  ({r['en']})  [{len(r['tries'])}, {r['ms']} ms{', ' + '; '.join(r['faults']) if r['faults'] else ''}]", flush=True)


if __name__ == "__main__": main(*sys.argv[1:])
