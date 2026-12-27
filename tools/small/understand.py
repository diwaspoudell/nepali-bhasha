"""Teaches the small model to understand quick, everyday talk: python3 tools/small/understand.py <heard.jsonl> <rounds> [speakers' lines kept back are never learned from]
Learns from the real lines (as said and as the listening writes them down, by turns) and our own home phrases the other way round. Saves understand.pt beside the models."""
import json, pathlib, random, sys, time, torch, torch.nn.functional as F
sys.path.insert(0, str(pathlib.Path(__file__).parent)); import mt
torch.set_num_threads(4); random.seed(1); R = pathlib.Path(__file__).resolve().parents[2] / "design/talk"; B, LR = 16, 8e-5
real = [json.loads(l) for l in open(sys.argv[1], encoding="utf-8")]; learn = [r for r in real if r["use"] == "learn"]; held = [r for r in real if r["use"] == "unseen"]
home = [[x.strip() for x in l.split("|")] for f in ("phrases.txt", "bank.txt") for l in open(R / f, encoding="utf-8") if l.strip() and l[0] != "#"]; home = [(n, e) for e, n in (h for h in home if len(h) == 2)]
m = mt.en().eval(); print(len(learn), "real lines,", len(home), "of ours,", len(held), "held back", flush=True)


def loss(b):
    s, t = [m.ids(a) for a, _ in b], [m.out(e) for _, e in b]; S, T = max(map(len, s)), max(map(len, t))
    x, k = torch.full((len(b), S), 1), torch.zeros(len(b), 1, 1, S, dtype=torch.bool); y, d = torch.full((len(b), T), -100), torch.full((len(b), T), 1)
    for i, (p, q) in enumerate(zip(s, t)): x[i, S - len(p):] = torch.tensor(p); k[i, :, :, S - len(p):] = True; y[i, :len(q)] = torch.tensor(q); d[i, :len(q)] = torch.tensor([2] + q[:-1])
    mem, _ = m.encoder(x, m.cs, mask=k); h, _ = m.decoder(d, m.cs, mem=mem, mm=k); on = y != -100; return F.cross_entropy(h[on] @ m.decoder.embed_tokens.weight.T, y[on], label_smoothing=.1)


def back():
    with torch.no_grad(): return [round(sum(loss([(r[k], r["en"]) for r in held[i:i + B]]).item() for i in range(0, len(held), B)) / max(1, len(range(0, len(held), B))), 3) for k in ("ne", "heard")]


print("held back, as said and as heard:", back(), flush=True)
for n, p in m.named_parameters(): p.requires_grad_("embed_tokens" not in n)
o = torch.optim.AdamW([p for p in m.parameters() if p.requires_grad], lr=LR, weight_decay=.01); E = int(sys.argv[2]); a, i = time.time(), 0; N = E * ((len(learn) + len(home)) // B + 1)
for e in range(E):
    P = [(r["heard"] if random.random() < .6 and r["heard"] and r["off"] < .5 else r["ne"], r["en"]) for r in learn] + home
    order = sorted(range(len(P)), key=lambda j: len(P[j][0]) // 15 + random.random()); bs = [order[j:j + B] for j in range(0, len(order), B)]; random.shuffle(bs); tot = 0
    for b in bs:
        for g in o.param_groups: g["lr"] = LR * min(1, (i + 1) / 30) * max(.02, 1 - i / N)
        l = loss([P[j] for j in b]); l.backward(); torch.nn.utils.clip_grad_norm_(m.parameters(), 1.); o.step(); o.zero_grad(); tot += l.item(); i += 1
        if i % 25 == 0: print(i, "of", N, round(time.time() - a), "s", flush=True)
    print("round", e, round(tot / len(bs), 3), "held back:", back(), flush=True); torch.save(m.state_dict(), mt.AT + "/understand.pt")
