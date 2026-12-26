"""A free talk with one of the people, the way the app will do it: the model writes a reply, check.py looks at it, and a poor one is written again.

python3 tools/talk/free.py <person> <state.json> "line" ["line" ...]     goes on with the talk in state.json, one line of the learner after another
Needs the local model server: python3 tools/talk/serve.py <model.gguf> 8101. And a word list: WORDS=<file> (see lexicon.py)."""
import json, os, pathlib, re, sys, time, urllib.request

HERE = pathlib.Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
import check  # noqa: E402

PEOPLE = json.loads((HERE.parent.parent / "design/talk/people.json").read_text(encoding="utf-8"))
SAYS = {"2m": "You say तिमी to them, with तिमी endings (आऊ, खायौ, गर न, तिम्रो), never तपाईं or हजुर.", "2h": "You say तपाईं to them, with respectful endings (आउनुस्, खानुभयो, गर्नुस् न), never तिमी."}
VERSION = "talk-1"


def ask(messages, port=8101, **k):
    r = urllib.request.Request(f"http://127.0.0.1:{port}", json.dumps({"messages": messages, **k}).encode()); return json.loads(urllib.request.urlopen(r, timeout=300).read())


def brief(p, talk, note=""):
    said = " ".join(m["content"] for m in talk); left = [t for t, w in p["true"] if not re.search(w, said)]
    return f'{p["who"]} You are {p["how"]}.\n{SAYS[p["says"]]} {p["others"]}\n{PEOPLE["rules"]}\n\nTrue today, only if it fits: {" ".join(left)}' + (f"\n\nRight now: {note}" if note else "")


def reply(p, talk, lex, note="", tries=4, port=8101):
    """The first reply with nothing wrong, or the one with the least. talk ends with the learner's line."""
    like = [m for a, b in p["like"] for m in ({"role": "user", "content": a}, {"role": "assistant", "content": b})]; best, all_ = None, []
    for i in range(tries):
        r = ask([{"role": "system", "content": brief(p, talk, note)}, *like, *talk[-24:]], port, temperature=.4 if i == 0 else .7, seed=i + 7 * len(talk))
        t = r["text"].strip().split("\n")[0]; f = check.check(t, talk[:-1], p["says"], lex); w = sum(x for x, _ in f); all_.append({"text": t, "faults": [y for _, y in f], "ms": r["ms"]})
        if best is None or w < best[0]: best = (w, len(all_) - 1)
        if w == 0: break
    return {**all_[best[1]], "tries": all_}


def main(who, state, *lines):
    p, f = PEOPLE[who], pathlib.Path(state); lex = check.load(os.environ.get("WORDS", "/tmp/talk/lex.json")); talk = json.loads(f.read_text(encoding="utf-8")) if f.exists() else []
    for l in lines:
        talk.append({"role": "user", "content": l}); r = reply(p, talk, lex); talk.append({"role": "assistant", "content": r["text"]})
        print(f"  you: {l}\n  {who}: {r['text']}   [{len(r['tries'])}, {sum(t['ms'] for t in r['tries'])} ms{', ' + '; '.join(r['faults']) if r['faults'] else ''}]")
        for t in r["tries"]:
            if t["text"] != r["text"]: print("        x", t["text"], t["faults"])
    f.write_text(json.dumps(talk, ensure_ascii=False, indent=1), encoding="utf-8")


if __name__ == "__main__": main(*sys.argv[1:])
