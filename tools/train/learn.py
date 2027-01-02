"""Teaches the phone's own model from written talks, in the whole numbers it has on the phone.

The model is trained the way it will run: each weight is rounded to its 4 or 8 bits in every step (the gradient goes straight through the rounding), and what flows between the layers is rounded as on the phone.
Two things learn: the 84 tensors of 8 bits, each number by itself, and for the 258 of 4 bits a low-rank change (LoRA) that has to be big enough to move a number by one.
It saves every few minutes and goes on from there when it's started again."""
import json, math, pathlib, random, time
import torch, torch.nn as nn, torch.nn.functional as F


def through(x, y): return x + (y - x).detach()
def srq(x, s):
    s = s.to(x.dtype); k = torch.where(s != 0, s, torch.ones_like(s)); return through(x, torch.where(s != 0, torch.clamp(torch.round(x / k), -128, 127) * k, x))


class Learns(nn.Module):
    """One of Google's whole-number layers, and what changes in it, counted in steps of its own numbers."""
    def __init__(self, old, rank):
        super().__init__(); self.bits = old.num_bits; self.register_buffer("w", old.weight.data, False); self.register_buffer("s", old.weight_scale.data, False); self.register_buffer("si", old.input_activation_scale.data, False); self.register_buffer("so", old.output_activation_scale.data, False)
        n, m = old.out_features, old.in_features
        if self.bits == 8: self.d = nn.Parameter(torch.zeros(n, m, device=self.w.device))
        else: self.a = nn.Parameter(torch.randn(rank, m, device=self.w.device) / math.sqrt(rank)); self.b = nn.Parameter(torch.zeros(n, rank, device=self.w.device))
    def ints(self):
        if self.bits == 8: return self.w.float()
        u = self.w; return torch.stack([(u & 15).float() - 8, (u >> 4).float() - 8], -1).reshape(u.shape[0], -1)
    def now(self, soft=False):
        x = self.ints() + (self.d if self.bits == 8 else self.b @ self.a); top = 127 if self.bits == 8 else 7; x = torch.clamp(x, -top - 1, top); return x if soft else through(x, torch.round(x))
    def forward(self, x): return srq(F.linear(srq(x, self.si), (self.now() * self.s).to(x.dtype)), self.so)


def load(path, device, rank=32, dtype=torch.bfloat16, layers=range(42)):
    from transformers import AutoModelForImageTextToText
    m = AutoModelForImageTextToText.from_pretrained(path, dtype=dtype, device_map=device, attn_implementation={"text_config": "sdpa", "vision_config": "eager", "audio_config": "eager"}); m.requires_grad_(False); m.model.vision_tower = m.model.audio_tower = None; t = m.model.language_model; learns = {}
    for i, l in enumerate(t.layers):
        for n, x in list(l.named_modules()):
            if type(x).__name__ == "QuantizedLinear" and i in layers and not (i > 23 and n.endswith(("k_proj", "v_proj"))): y = Learns(x, rank).to(device); l.set_submodule(n, y); learns[f"model.language_model.layers.{i}.{n}.weight"] = y
    return m, learns


def rows(tok, talks, most=1400):
    """One talk is one row. Only what the parent answers counts, never the first line, which is given."""
    out = []
    for t in talks:
        ids, mark = [tok.bos_token_id], [0]
        for i, x in enumerate(t["messages"]):
            r = {"assistant": "model"}.get(x["role"], x["role"]); h = tok.encode(f"<|turn>{r}\n", add_special_tokens=False); b = tok.encode(x["content"] + "<turn|>", add_special_tokens=False); e = tok.encode("\n", add_special_tokens=False); on = int(r == "model" and not x.get("given")); ids += h + b + e; mark += [0] * len(h) + [on] * len(b) + [0] * len(e)
        if len(ids) <= most and any(mark): out.append((ids, mark))
    return out


def loss_of(m, batch, device):
    n = max(len(i) for i, _ in batch); ids = torch.zeros(len(batch), n, dtype=torch.long); on = torch.zeros(len(batch), n); see = torch.zeros(len(batch), n, dtype=torch.long)
    for k, (i, w) in enumerate(batch): ids[k, :len(i)] = torch.tensor(i); on[k, :len(i)] = torch.tensor(w, dtype=torch.float); see[k, :len(i)] = 1
    ids, on, see = ids.to(device), on.to(device)[:, 1:], see.to(device); h = m.model(input_ids=ids, attention_mask=see, use_cache=False).last_hidden_state[:, :-1]; y = ids[:, 1:]; pick = on > 0; z = m.lm_head(h[pick]).float(); cap = m.config.get_text_config().final_logit_softcapping
    if cap: z = torch.tanh(z / cap) * cap
    return F.cross_entropy(z, y[pick], reduction="sum"), pick.sum()


@torch.no_grad()
def check(m, data, device, size): a = b = 0; m.eval(); out = [loss_of(m, data[i:i + size], device) for i in range(0, len(data), size)]; return sum(float(x) for x, _ in out) / sum(int(n) for _, n in out)


def learn(m, learns, train, dev, out, steps, size=4, lr8=.02, lr4=2e-3, device="cuda", every=100, say=print, most=None):
    """Steps are of one batch. Comes back with the best numbers it had on talks it never learned from."""
    out = pathlib.Path(out); out.mkdir(parents=True, exist_ok=True); keep = out / "last.pt"; best = out / "best.pt"; p8 = [x.d for x in learns.values() if x.bits == 8]; p4 = [p for x in learns.values() if x.bits == 4 for p in (x.a, x.b)]
    o = torch.optim.AdamW([{"params": p8, "lr": lr8, "top": lr8}, {"params": p4, "lr": lr4, "top": lr4}], betas=(.9, .99), weight_decay=0.0); at, low, log = 0, 1e9, []
    if device != "cpu": m.gradient_checkpointing_enable({"use_reentrant": False})
    if keep.exists():
        d = torch.load(keep, map_location="cpu"); at, low, log = d["at"], d["low"], d["log"]; put(learns, d["now"]); say(f"going on from step {at}")
    else: low = check(m, dev, device, size); log.append([0, None, low]); say(f"before: {low:.4f} on {len(dev)} talks it won't learn from"); torch.save(got(learns), best)
    t = time.time(); run = n = 0; first = at
    while at < steps:
        r = random.Random(at // max(1, len(train) // size)); order = list(range(len(train))); r.shuffle(order); k = at % max(1, len(train) // size); batch = [train[i] for i in order[k * size:(k + 1) * size]]
        for g in o.param_groups: g["lr"] = g["top"] * min(1, (at - first + 1) / max(1, steps * .05)) * (.1 + .9 * .5 * (1 + math.cos(math.pi * at / steps)))
        m.train(); l, c = loss_of(m, batch, device); (l / c).backward(); torch.nn.utils.clip_grad_norm_(p8, 1.0); torch.nn.utils.clip_grad_norm_(p4, 1.0); o.step(); o.zero_grad(set_to_none=True); run += l.item(); n += c.item(); at += 1
        if at % every == 0 or at == steps:
            d = check(m, dev, device, size); log.append([at, run / n, d]); say(f"step {at} of {steps}: {run / n:.4f} learning, {d:.4f} on unseen talks, {(time.time() - t) / every:.2f} s a step, {moved(learns)}"); run = n = 0; t = time.time()
            if d < low: low = d; torch.save(got(learns), best)
            torch.save({"at": at, "low": low, "log": log, "now": got(learns)}, str(keep) + ".new"); pathlib.Path(str(keep) + ".new").replace(keep); (out / "log.json").write_text(json.dumps(log))
    put(learns, torch.load(best, map_location=device)); return low, log


def got(learns): return {k: {n: p.detach().half().cpu().clone() for n, p in x.named_parameters()} for k, x in learns.items()}
def put(learns, d):
    with torch.no_grad():
        for k, x in learns.items():
            for n, p in x.named_parameters(): p.copy_(d[k][n].to(p.device))
@torch.no_grad()
def moved(learns):
    a = {4: [0, 0], 8: [0, 0]}
    for x in learns.values(): y = x.now() != x.ints(); a[x.bits][0] += int(y.sum()); a[x.bits][1] += y.numel()
    return ", ".join(f"{100 * p / max(1, q):.1f}% of the {b}-bit numbers moved" for b, (p, q) in a.items())
@torch.no_grad()
def numbers(learns): return {k: x.now().round().to(torch.int8).cpu().numpy() for k, x in learns.items()}
