"""What the app's own listening would write down for each real line: the line is said by one of nineteen voices, quicker than usual and with some noise, and the listening model hears it.
So the small model learns to understand what arrives, not only what was said. Nobody's recording is used.
python3 tools/small/heard.py <folder as for tools/voice/again.py> <pairs.jsonl> <out.jsonl>        goes on where it stopped"""
import json, pathlib, random, sys, zlib
from multiprocessing import Pool
import numpy as np
SRC, OUT = map(pathlib.Path, sys.argv[2:4]); sys.path.insert(0, str(pathlib.Path(__file__).parents[1] / "voice")); import again as A


def hear(r):
    d = random.Random(zlib.crc32(r["id"].encode())); np.random.seed(d.randrange(2 ** 31)); who = d.randrange(20); quick = d.uniform(.62, .95)
    if who > 17: n, feed, rate, name = A.numbers(r["ne"], True), {}, 24000, "father-graph.onnx"
    else: n, feed, rate, name = A.numbers(r["ne"], False), {"sid": np.array([who])}, 22050, "mother.onnx"
    x = A._session(name).run(None, {"input": np.array([n]), "input_lengths": np.array([len(n)]), "scales": np.array([.667, quick, .8], np.float32), **feed})[0].squeeze()
    x = x + np.random.randn(len(x)) * np.sqrt((x ** 2).mean()) * 10 ** (-d.uniform(8, 30) / 20); h = A.heard(x, rate)
    return json.dumps({**r, "heard": h, "off": round(A.apart(r["ne"], h), 3)}, ensure_ascii=False)


if __name__ == "__main__":
    done = {json.loads(l)["id"] for l in OUT.open(encoding="utf-8")} if OUT.exists() else set()
    todo = [r for r in map(json.loads, SRC.open(encoding="utf-8")) if r["use"] != "no" and r["id"] not in done]; print(len(todo), "to hear", flush=True)
    with OUT.open("a", encoding="utf-8") as o, Pool(4) as p:
        for n, l in enumerate(p.imap_unordered(hear, todo, 4)): o.write(l + "\n"); n % 50 or o.flush()
    r = [json.loads(l) for l in OUT.open(encoding="utf-8")]; print(len(r), "heard,", round(100 * sum(x["off"] for x in r) / len(r), 1), "% of the letters wrong")
