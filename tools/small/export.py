"""Puts the small model, as tune.py taught it, into the two files that the iPhone runs with ONNX Runtime: python3 tools/small/export.py <home.pt> <folder>
listen.onnx   the English line -> what the decoder needs of it (keys and values of all layers)
say.onnx      the last piece of each beam, which beam each one goes on from, and what was before -> how likely each next piece is
Left out: every Nepali piece that home talk, the course and the word list never need (KEEP), which makes it a good third smaller and quicker."""
import json, pathlib, re, sys, torch, torch.nn as nn, torch.nn.functional as F
sys.path.insert(0, str(pathlib.Path(__file__).parent)); import mt
ROOT = pathlib.Path(__file__).resolve().parents[2]


def kept(m):
    """The pieces that can come up: all of what the word list, the phrases and the lines of the course break into, every single letter, and the signs."""
    use = {0, 1, 2, 3}; words = [w.split()[0] for w in (ROOT / "Core/Sources/NepaliCore/Resources/words.txt").read_text(encoding="utf-8").splitlines() if w.strip()]
    lines = [l.split("|")[1] for f in ("phrases.txt", "bank.txt") for l in (ROOT / "design/talk" / f).read_text(encoding="utf-8").splitlines() if "|" in l and l[0] != "#"]
    for t in words + lines: use.update(m.tv[p] for p in m.b.EncodeAsPieces(re.sub(r"([।?!,])", r" \1", t)) if p in m.tv)
    use.update(i for p, i in m.tv.items() if len(p.replace("▁", "")) <= 2); return sorted(use)


class Listen(nn.Module):
    def __init__(s, m): super().__init__(); s.m = m
    def forward(s, ids):
        cs = s.m.cs[0][:ids.shape[1]], s.m.cs[1][:ids.shape[1]]; mem, _ = s.m.encoder(ids, cs); sp = lambda y: y.view(1, -1, mt.H, mt.HD).transpose(1, 2)
        return torch.stack([x for l in s.m.decoder.layers for x in (sp(l.encoder_attn.k_proj(mem)), sp(l.encoder_attn.v_proj(mem)))])


class Say(nn.Module):
    def __init__(s, m, keep): super().__init__(); s.m = m; s.e = nn.Parameter(m.decoder.embed_tokens.weight[keep].clone()); s.register_buffer("cos", m.cs[0]); s.register_buffer("sin", m.cs[1])
    def forward(s, last, beam, before, line):
        d = s.m.decoder; before = before.index_select(1, beam); T = before.shape[3]; b = last.shape[0]; x = d.layernorm_embedding(F.embedding(last[:, None], s.e) * mt.D ** .5); new = []
        sp = lambda y: y.reshape(b, -1, mt.H, mt.HD).transpose(1, 2); out = lambda a, o: a.out_proj(o.transpose(1, 2).reshape(b, 1, mt.D))
        for i, l in enumerate(d.layers):
            h = l.self_attn_layer_norm(x); a = l.self_attn; k = torch.cat((before[2 * i], sp(a.k_proj(h))), 2); v = torch.cat((before[2 * i + 1], sp(a.v_proj(h))), 2); new += [k, v]
            q = mt.turn(sp(a.q_proj(h)), (s.cos[T:T + 1], s.sin[T:T + 1])); kk = mt.turn(k, (s.cos[:T + 1], s.sin[:T + 1])); x = x + out(a, F.softmax(q @ kk.transpose(2, 3) / mt.HD ** .5, -1) @ v)
            h = l.encoder_attn_layer_norm(x); a = l.encoder_attn; x = x + out(a, F.softmax(sp(a.q_proj(h)) @ line[2 * i].transpose(2, 3) / mt.HD ** .5, -1) @ line[2 * i + 1])
            x = x + l.fc2(F.gelu(l.fc1(l.final_layer_norm(x))))
        return F.log_softmax(d.layer_norm(x)[:, -1] @ s.e.T, -1), torch.stack(new)


if __name__ == "__main__":
    home, to = sys.argv[1], pathlib.Path(sys.argv[2]); to.mkdir(parents=True, exist_ok=True); torch.set_num_threads(3)
    m = mt.ne(); m.load_state_dict(torch.load(home, weights_only=True)); keep = kept(m); print(len(keep), "of", len(m.tv), "Nepali pieces stay")
    ids = torch.tensor([m.ids("Did you leave your umbrella on the bus?")]); listen, say = Listen(m).eval(), Say(m, torch.tensor(keep)).eval()
    with torch.no_grad():
        line = listen(ids); print("line", tuple(line.shape)); a = torch.tensor([2, 2]); none = torch.zeros(36, 2, mt.H, 0, mt.HD); p, b = say(a, torch.tensor([0, 1]), none, line); print("first piece", tuple(p.shape), [m.back[keep[i]] for i in p[0].topk(3).indices.tolist()])
        x = torch.export.Dim
        torch.onnx.export(listen, (ids,), str(to / "listen.onnx"), input_names=["ids"], output_names=["line"], dynamic_shapes={"ids": {1: x("n", min=3, max=200)}}, opset_version=20, dynamo=True)
        torch.onnx.export(say, (a, torch.tensor([0, 1]), b, line), str(to / "say.onnx"), input_names=["last", "beam", "before", "line"], output_names=["next", "after"], opset_version=20, dynamo=True,
                          dynamic_shapes={"last": {0: x("b", min=1, max=16)}, "beam": {0: x("b", min=1, max=16)}, "before": {1: x("a", min=1, max=16), 3: x("t", min=1, max=100)}, "line": {3: x("n", min=3, max=200)}})
    (to / "pieces.json").write_text(json.dumps([m.back[i] for i in keep], ensure_ascii=False), encoding="utf-8")
