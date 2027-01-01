"""The whole training on one big graphics card (made for Colab's G4, 96 GB), from nothing to a file the iPhone can run. Every part goes on where it stopped.

python3 g4.py trial      a small run through everything, about what the full one takes, and which learning rate is best
python3 g4.py full       the real one
python3 g4.py talks|learn|file|test [trial|full]      one part by itself

It fetches, from Hugging Face, without an account: Gemma 4 31B (writes the talks), the trainable twin of the phone's model, and the phone's file. All three are Google's and Apache 2.0."""
import concurrent.futures as cf, gc, json, os, pathlib, random, shutil, subprocess, sys, time, urllib.request
HERE = pathlib.Path(__file__).resolve().parent; sys.path[:0] = [str(HERE), str(HERE.parent / "talk")]
TEACHER = ("google/gemma-4-31B-it", "842da3794eaa0b77d5f08bae87a17459d91ff475"); PORT = int(os.environ.get("PORT", "8000"))
SIZES = {"trial": dict(talks=160, epochs=1, size=4, steps=None, every=20), "full": dict(talks=2400, epochs=3, size=4, steps=None, every=100)}
RATES = [(.02, 2e-3), (.06, 5e-3), (.15, 1.2e-2)]
ROOT = pathlib.Path(os.environ.get("OUT") or ("/content/drive/MyDrive/nepali-g4" if pathlib.Path("/content/drive/MyDrive").exists() else "/content/nepali-g4")); WORK = pathlib.Path(os.environ.get("WORK", "/content/work"))


def say(*a):
    t = time.strftime("%H:%M:%S ") + " ".join(map(str, a)); print(t, flush=True); ROOT.mkdir(parents=True, exist_ok=True); open(ROOT / "log.txt", "a").write(t + "\n")


def fetch(what, only=None):
    from huggingface_hub import snapshot_download
    return pathlib.Path(snapshot_download(what[0], revision=what[1], allow_patterns=only))


class Teacher:
    """The bigger model, in its own environment, so that what it needs doesn't get in the way of the training."""
    def __enter__(self):
        self.p = None
        if not self.up():
            v = WORK / "vllm"
            if not (v / "ok").exists(): WORK.mkdir(parents=True, exist_ok=True); subprocess.run([sys.executable, "-m", "pip", "install", "-q", "uv"], check=True); subprocess.run(["uv", "venv", "--clear", "-q", str(v)], check=True); subprocess.run(["uv", "pip", "install", "-q", "--python", str(v / "bin/python"), "vllm"], check=True); (v / "ok").write_text("")
            say("the bigger model opens"); self.p = subprocess.Popen([str(v / "bin/vllm"), "serve", TEACHER[0], "--revision", TEACHER[1], "--served-model-name", "teacher", "--port", str(PORT), "--max-model-len", "4096", "--gpu-memory-utilization", "0.92", "--limit-mm-per-prompt", '{"image": 0}'], stdout=open(WORK / "vllm.log", "w"), stderr=subprocess.STDOUT)
            while not self.up():
                if self.p.poll() is not None: raise SystemExit("it didn't open:\n" + (WORK / "vllm.log").read_text()[-3000:])
                time.sleep(5)
        say("the bigger model is ready"); return self.ask
    def up(self):
        try: return urllib.request.urlopen(f"http://127.0.0.1:{PORT}/v1/models", timeout=3).status == 200
        except Exception: return False
    def ask(self, q, n, temperature, most):
        def one(i):
            b = json.dumps({"model": "teacher", "messages": q[i], "n": n, "temperature": temperature, "max_tokens": most, "seed": 11 + i, "top_p": .95}).encode()
            for k in range(4):
                try: r = json.loads(urllib.request.urlopen(urllib.request.Request(f"http://127.0.0.1:{PORT}/v1/chat/completions", b, {"Content-Type": "application/json"}), timeout=900).read()); return [c["message"]["content"] or "" for c in r["choices"]]
                except Exception as e: err = e; time.sleep(2 << k)
            raise err
        with cf.ThreadPoolExecutor(int(os.environ.get("AT_ONCE", "192"))) as x: return list(x.map(one, range(len(q))))
    def __exit__(self, *a):
        if self.p: self.p.terminate(); self.p.wait(60); say("the bigger model is closed")


def write_talks(kind):
    import talks
    o = ROOT / kind; o.mkdir(parents=True, exist_ok=True)
    if (o / "talks.jsonl").exists(): return say("the talks are there already")
    t = time.time()
    with Teacher() as ask: rows = talks.go(ask, SIZES[kind]["talks"], o, seed=0 if kind == "full" else 9, say=say)
    say(f"talks written in {(time.time() - t) / 60:.1f} minutes"); return rows


def model(device="cuda"):
    import learn
    return learn.load(str(fetch(TRAINS)), device, rank=int(os.environ.get("RANK", "32")))


def also(m, tok, o, device="cuda"):
    """What the model says today to the app's other questions. It learns to go on saying that."""
    import talks, torch
    f = o / "other.jsonl"
    if f.exists(): return [json.loads(x) for x in f.read_text().splitlines()]
    def ask(Q, n, temperature, most):
        out = []; tok.padding_side = "left"
        for i in range(0, len(Q), 16):
            x = tok([tok.apply_chat_template(q, tokenize=False, add_generation_prompt=True) for q in Q[i:i + 16]], return_tensors="pt", padding=True, add_special_tokens=False).to(device)
            with torch.no_grad(): y = m.generate(**x, max_new_tokens=most, do_sample=False)
            out += [[tok.decode(z[x["input_ids"].shape[1]:], skip_special_tokens=True)] for z in y]
        return out
    m.eval(); r = talks.other(ask); f.write_text("\n".join(json.dumps(x, ensure_ascii=False) for x in r)); return r


def teach(kind, device="cuda"):
    import learn, torch
    from transformers import AutoTokenizer
    s = SIZES[kind]; o = ROOT / kind
    if (o / "learned.json").exists(): return say("it has learned already")
    tok = AutoTokenizer.from_pretrained(str(fetch(TRAINS))); T = [json.loads(x) for x in (o / "talks.jsonl").read_text().splitlines()]; random.Random(1).shuffle(T); k = min(max(8, len(T) // 20), len(T) // 2); m, L = model(device); more = also(m, tok, o, device)
    dev, train = learn.rows(tok, T[:k]), learn.rows(tok, T[k:] + more[: len(T) // 8]); steps = s["steps"] or max(20, len(train) * s["epochs"] // s["size"]); say(f"{len(train)} talks to learn from, {len(dev)} kept aside, {steps} steps")
    if kind == "trial":
        zero = learn.got(L); res = []
        for i, (a, b) in enumerate(RATES):
            learn.put(L, zero); t = time.time(); low, log = learn.learn(m, L, train, dev, o / f"rate{i}", steps, s["size"], a, b, device, s["every"], say); res.append([low, a, b]); say(f"rates {a}, {b}: {low:.4f}; {(time.time() - t) / steps:.2f} s a step with the checks")
        low, a, b = min(res); (ROOT / "rates.json").write_text(json.dumps([a, b])); best = o / f"rate{[r[1] for r in res].index(a)}" / "best.pt"; learn.put(L, torch.load(best, map_location="cpu"))
    else: a, b = json.loads((ROOT / "rates.json").read_text()) if (ROOT / "rates.json").exists() else RATES[0]; low, log = learn.learn(m, L, train, dev, o / "run", steps, s["size"], a, b, device, s["every"], say)
    import numpy as np
    np.savez_compressed(o / "numbers.npz", **learn.numbers(L)); (o / "learned.json").write_text(json.dumps({"low": low, "rates": [a, b], "steps": steps})); say("best on unseen talks:", round(low, 4)); del m, L; gc.collect(); torch.cuda.empty_cache() if device == "cuda" else None


def phone(): return fetch(PHONE[:2], [PHONE[2]]) / PHONE[2]
def put_back(kind):
    import file, numpy as np
    old, o = phone(), ROOT / kind; assert file.sha(old) == PHONE[3]; WORK.mkdir(parents=True, exist_ok=True); new = WORK / f"{kind}.litertlm"; w = file.places(old, fetch(TRAINS) / "model.safetensors"); file.write(old, new, w, np.load(o / "numbers.npz")); n = file.patch(old, new, o / "patch.bin"); say(f"the phone's file is written, the same size, and a patch of {n / 1e6:.0f} MB; sha256 {file.sha(new)}"); return old, new


def answers(path, L_):
    """The app's own way, on Google's runtime for the phone's file."""
    import litert_lm as L, one
    c = WORK / "cache" / pathlib.Path(path).name; c.mkdir(parents=True, exist_ok=True); out = []
    with L.Engine(str(path), backend=L.Backend.CPU(), max_num_tokens=2048, cache_dir=str(c)) as e:
        for x in L_:
            w = x["who"]; mind = {"bond": "my mother" if w == "aama" else "my father"}; t = [{"role": "assistant", "content": x["said_before"], "means": "nothing yet", "en": x["en_before"]}, {"role": "user", "content": x["line"]}]; t[-1]["note"] = one.note(t, mind); q = one.reading(w, t, "", mind); s = time.time()
            with e.create_conversation(messages=q[:-1], sampler_config=L.SamplerConfig(top_k=40, top_p=.95, temperature=.4, seed=5)) as v: r = v.send_message(q[-1]["content"])
            p = one.parse(r["content"][0]["text"] if isinstance(r, dict) else str(r)); out.append({**p, "text": one.straight(p["text"], x["line"], p["en"]), "s": round(time.time() - s, 1)})
    return out


def test(kind):
    """The same lines answered by the phone's model of today and the new one, mixed, for somebody to mark who doesn't know which is which."""
    import check, talks
    o = ROOT / kind; T = json.loads((HERE / "test.json").read_text()); T = T[:12] if kind == "trial" else T; old, new = phone(), WORK / f"{kind}.litertlm"
    if not new.exists(): put_back(kind)
    A = {"today": answers(old, T), "new": answers(new, T)}; (o / "answers.json").write_text(json.dumps(A, ensure_ascii=False, indent=1)); S, K = [], []; r = random.Random(len(T))
    for i, x in enumerate(T):
        two = ["today", "new"]; r.shuffle(two); S.append({"n": i + 1, **{k: x[k] for k in ("who", "said_before", "line")}, "x": A[two[0]][i]["text"], "y": A[two[1]][i]["text"]}); K.append({"n": i + 1, "x": two[0], "y": two[1]})
    (o / "sheet.json").write_text(json.dumps(S, ensure_ascii=False, indent=1)); (o / "key.json").write_text(json.dumps(K))
    for k, v in A.items(): say(k, "answers without a fault our checks know:", sum(sum(w for w, _ in check.check(a["text"], [], "2m", talks.LEX, a["en"])) < 2 and bool(a["text"]) for a in v), "of", len(v), "| seconds an answer:", round(sum(a["s"] for a in v) / len(v), 1))


def room(need=85):
    """The bigger model alone takes about 63 GB, so a smaller card is refused here and not after an hour."""
    gb = [float(x) / 1024 for x in subprocess.run(["nvidia-smi", "--query-gpu=memory.total", "--format=csv,noheader,nounits"], capture_output=True, text=True).stdout.split()] if shutil.which("nvidia-smi") else []
    if not gb or gb[0] < need: raise SystemExit(f"This needs a G4 (96 GB). Here: {f'{gb[0]:.0f} GB' if gb else 'no graphics card'}. In Colab: Runtime, Change runtime type, G4 GPU.")
    free = shutil.disk_usage("/").free / 1e9; say(f"card {gb[0]:.0f} GB, {free:.0f} GB free on the disk")
    if free < 95 and not (ROOT / sys.argv[-1] / "talks.jsonl").exists(): raise SystemExit("Too little room: the models take about 75 GB.")


def main():
    room()
    a = sys.argv[1]; kind = a if a in SIZES else (sys.argv[2:] or ["trial"])[0]; t = time.time(); parts = {"talks": write_talks, "learn": teach, "file": put_back, "test": test}; took = {}
    for k, f in parts.items():
        if a in (k, kind): s = time.time(); f(kind); took[k] = round((time.time() - s) / 60, 1); say(k, "took", took[k], "minutes")
    if a == "trial":
        x, y = SIZES["trial"], SIZES["full"]; w = y["talks"] / x["talks"]; learn = took["learn"] / len(RATES) * w * y["epochs"] + took["file"] + took["test"] * 5; say(f"the full run would take between {(learn + took['talks'] * w * .3) / 60:.1f} and {(learn + took['talks'] * w) / 60:.1f} hours on this card, going by the trial")
    say("everything is in", ROOT)


from file import PHONE, TRAINS
if __name__ == "__main__": main()
