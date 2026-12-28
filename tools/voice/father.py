"""The father's voice as a graph for ONNX Runtime, next to the weights as they were published.

The voice is paudelapil/nepali_tts (CC BY 4.0), learned from the male speaker of AI4Bharat's Rasa and other recordings. The app downloads
that file as it stands. What this writes, App/Resources/Listening/father-graph.onnx, holds only the steps: every weight in it points at its
place in the published file, so nothing of the voice is copied or changed here, and one hash proves what runs.

    python3 tools/voice/father.py <folder with config.json and model.safetensors>     # needs torch, transformers, safetensors, onnx, onnxruntime

Same inputs as Piper's voices: input, input_lengths, scales [noise, length, noise of the lengths]. It checks itself against PyTorch."""
import hashlib, json, math, os, struct, sys, warnings
import numpy as np, onnx, torch, torch.nn as nn, torch.nn.functional as F
from safetensors.torch import load_file
from transformers import VitsConfig, VitsModel
from transformers.models.vits import modeling_vits as V
warnings.filterwarnings("ignore"); torch.set_num_threads(2)
D, OUT = sys.argv[1], os.path.join(os.path.dirname(__file__), "../../App/Resources/Listening/father-graph.onnx")
WHO = "rasa_Male"
c = json.load(open(f"{D}/config.json"))
b = {k: v for k, v in c["base_config"].items() if k not in ("auto_map", "architectures", "model_type", "transformers_version", "_name_or_path")}
b.update(vocab_size=len(c["symbols"]), pad_token_id=0, num_speakers=1, speaker_embedding_size=c["cond_dim"])

# Two steps of transformers' own that would freeze the length of the line they were exported with, said again without that.
def attention(s, hidden_states, key_value_states=None, attention_mask=None, output_attentions=False):
    n = hidden_states.shape[1]; cut = lambda x: x.view(1, -1, s.num_heads, s.head_dim).transpose(1, 2)[0]
    q, k, v = cut(s.q_proj(hidden_states)) * s.scaling, cut(s.k_proj(hidden_states)), cut(s.v_proj(hidden_states))
    at = torch.cumsum(torch.ones_like(hidden_states[0, :, 0]), 0).long(); far = at[None] - at[:, None]; w = s.window_size
    near = (far.abs() <= w).to(q.dtype)[..., None]; at = far.clamp(-w, w) + w
    a = torch.softmax(q @ k.transpose(1, 2) + torch.einsum("hqd,qkd->hqk", q, s.emb_rel_k[0][at] * near), -1)
    o = a @ v + torch.einsum("hqk,qkd->hqd", a, s.emb_rel_v[0][at] * near)
    return s.out_proj(o.transpose(0, 1).reshape(1, -1, s.embed_dim)), None
def spline(inputs, unnormalized_widths, unnormalized_heights, unnormalized_derivatives, reverse=False, tail_bound=5.0, min_bin_width=1e-3, min_bin_height=1e-3, min_derivative=1e-3):
    assert reverse; bins = unnormalized_widths.shape[-1]; x = inputs.clamp(-tail_bound, tail_bound)
    def edges(u, least):
        e = F.pad(torch.cumsum(least + (1 - least * bins) * torch.softmax(u, -1), -1)[..., :-1], (1, 0)) * 2 * tail_bound - tail_bound
        return torch.cat([e, torch.full_like(e[..., :1], tail_bound)], -1)
    W, H = edges(unnormalized_widths, min_bin_width), edges(unnormalized_heights, min_bin_height)
    d = min_derivative + F.softplus(F.pad(unnormalized_derivatives, (1, 1), value=math.log(math.exp(1 - min_derivative) - 1)))
    i = ((x[..., None] >= H[..., :-1]).long().sum(-1) - 1).clamp(0, bins - 1)[..., None]; g = lambda t: torch.gather(t, -1, i)[..., 0]
    w0, h0, w, h, d0, d1 = g(W[..., :-1]), g(H[..., :-1]), g(W[..., 1:] - W[..., :-1]), g(H[..., 1:] - H[..., :-1]), g(d[..., :-1]), g(d[..., 1:])
    m, y = h / w, x - h0; t = y * (d0 + d1 - 2 * m); A, B, C = h * (m - d0) + t, h * d0 - t, -m * y
    root = 2 * C / (-B - torch.sqrt((B * B - 4 * A * C).clamp(min=0)))
    return torch.where((inputs >= -tail_bound) & (inputs <= tail_bound), root * w + w0, inputs), torch.zeros_like(inputs)

class Voice(nn.Module):
    def __init__(s):
        super().__init__(); s.vits = VitsModel(VitsConfig(**b)); s.vits.decoder.apply_weight_norm(); s.embed_speaker = nn.Embedding(c["n_speaker_rows"], c["spk_dim"])
        s.emotion_proj = nn.Sequential(nn.Linear(c["emotion_dim"], c["bottleneck"]), nn.Tanh(), nn.Linear(c["bottleneck"], c["emo_dim"]))
    def forward(s, input, input_lengths, scales):
        v = s.vits; m = torch.ones_like(input[:, None]).to(torch.float32); k = s.k
        t = v.text_encoder(input_ids=input, padding_mask=m.transpose(1, 2), attention_mask=None)
        h, mu, ls = t.last_hidden_state.transpose(1, 2), t.prior_means.transpose(1, 2), t.prior_log_variances.transpose(1, 2)
        d = v.duration_predictor; y = d.conv_proj(d.conv_dds(d.conv_pre(h) + d.cond(k), m)) * m; z = torch.randn_like(mu[:, :2]) * scales[2]
        for f in reversed(d.flows): z, _ = f(torch.flip(z, [1]), m, global_conditioning=y, reverse=True)  # the way back through every step, as it was trained
        w = torch.ceil(torch.exp(z[0, 0]) * scales[1]).clamp(min=1); end = torch.cumsum(w, 0)
        at = torch.cumsum(torch.ones(end[-1].long()), 0) - 1; at = (at[:, None] >= end[None]).long().sum(1)  # which sign each moment belongs to
        mu, ls = mu[:, :, at], ls[:, :, at]
        return v.decoder(v.flow(mu + torch.randn_like(mu) * torch.exp(ls) * scales[0], torch.ones_like(mu[:, :1]), k, reverse=True), k) + 0 * input_lengths.sum()

file = f"{D}/model.safetensors"; g = Voice(); have = set(g.state_dict()); st = {}
for k, v in load_file(file).items():
    new = k.replace(".weight_g", ".parametrizations.weight.original0").replace(".weight_v", ".parametrizations.weight.original1")
    st[k if k in have else new] = v
g.load_state_dict(st); g.eval()
with torch.no_grad(): g.register_buffer("k", (g.embed_speaker(torch.tensor([c["spk_map"][WHO]])) + g.emotion_proj(torch.zeros(1, c["emotion_dim"]))).unsqueeze(-1), persistent=False)
V.VitsAttention.forward = attention; V._unconstrained_rational_quadratic_spline = spline

ids = torch.tensor([[0] + [x for n in np.random.RandomState(1).randint(8, 52, 40) for x in (int(n), 0)]])
with torch.no_grad():
    torch.onnx.export(g, (ids, torch.tensor([ids.shape[1]]), torch.tensor([.667, 1., .8])), OUT, input_names=["input", "input_lengths", "scales"], output_names=["output"],
        dynamic_axes={"input": {1: "signs"}, "output": {2: "samples"}}, opset_version=17, do_constant_folding=False, dynamo=False)

# Each weight becomes a pointer to the same bytes in the published file.
raw = open(file, "rb").read(); n = struct.unpack("<Q", raw[:8])[0]; places = {}
for k, i in json.loads(raw[8:8 + n]).items():
    if k != "__metadata__": a, z = i["data_offsets"]; places[hashlib.sha256(raw[8 + n + a:8 + n + z]).digest()] = (8 + n + a, z - a)
m = onnx.load(OUT); kept = pointed = 0
def point(t):
    global kept, pointed
    data = onnx.numpy_helper.to_array(t).tobytes(); p = places.get(hashlib.sha256(data).digest())
    if len(data) < 256 or not p: kept += len(data); return
    for f in ("raw_data", "float_data"): t.ClearField(f)
    t.data_location = onnx.TensorProto.EXTERNAL; del t.external_data[:]; pointed += p[1]
    for k, v in (("location", "father.safetensors"), ("offset", p[0]), ("length", p[1])): e = t.external_data.add(); e.key, e.value = k, str(v)
for t in m.graph.initializer: point(t)
for o in m.graph.node:
    for a in o.attribute:
        if o.op_type == "Constant" and a.name == "value": point(a.t)
open(OUT, "wb").write(m.SerializeToString()); print(f"{os.path.getsize(OUT)} bytes of steps, {kept} of numbers in it, {pointed} pointed at; the voice: {len(raw)} bytes, {hashlib.sha256(raw).hexdigest()}")

# The same with PyTorch and with ONNX Runtime, without the chance in it, on lines of three lengths.
import onnxruntime as ort, tempfile, time
T = tempfile.mkdtemp(); os.symlink(os.path.abspath(OUT), f"{T}/g"); open(f"{T}/father-graph.onnx", "wb").write(open(OUT, "rb").read()); os.link(file, f"{T}/father.safetensors") if os.stat(file).st_dev == os.stat(T).st_dev else os.symlink(os.path.abspath(file), f"{T}/father.safetensors")
o = ort.SessionOptions(); o.intra_op_num_threads = 2; a = time.time(); q = ort.InferenceSession(f"{T}/father-graph.onnx", o, providers=["CPUExecutionProvider"]); print("opened in", round(time.time() - a, 1), "s")
for k in (3, 22, 90):
    x = torch.tensor([[0] + [i for n in np.random.RandomState(k).randint(8, 52, k) for i in (int(n), 0)]]); s = torch.tensor([0., 1., 0.])
    with torch.no_grad(): p = g(x, torch.tensor([x.shape[1]]), s).numpy().squeeze()
    a = time.time(); r = q.run(None, {"input": x.numpy(), "input_lengths": np.array([x.shape[1]]), "scales": s.numpy()})[0].squeeze()
    print(k, "signs:", len(p), len(r), "furthest apart", float(abs(p - r).max()) if len(p) == len(r) else "NOT THE SAME LENGTH", f"{len(r) / 24000:.1f} s of sound in {time.time() - a:.2f} s")
