"""The file the iPhone runs, and how a trained model gets back into it.

Google publishes the same weights twice: as a .litertlm file, which the app fetches, and as a checkpoint that can be trained (google/gemma-4-E4B-it-qat-mobile-transformers, Apache 2.0).
Every weight of the text layers is the same number in both, byte for byte: 258 tensors of 4 bits and 84 of 8 bits. So a trained weight is written over the old one, at the same place, in the same size.
Nothing else in the file changes: not the graph, not the part that guesses words ahead, not what the graphics chip needs. What changed is also written as a small patch, for a phone that has the file already.

python3 file.py look                       are all 342 where they should be?
python3 file.py patch old new patch.bin    what changed between two files
python3 file.py apply old patch.bin new    the new file out of the old one and the patch"""
import hashlib, json, mmap, os, pathlib, shutil, struct, sys, zlib
import numpy as np

PHONE = ("litert-community/gemma-4-E4B-it-litert-lm", "b36a48015f01c40eb6f973fc4dd3b7e67d1f734e", "gemma-4-E4B-it.litertlm", "5fe10535721076d52470ace26f54952b1648fbbaf5e56f707e5432a74dc5bd1d")
TRAINS = ("google/gemma-4-E4B-it-qat-mobile-transformers", "8e3ac78f1a4a97c19f5f194ab362a2206f71d961")
PARTS = ("self_attn.q_proj", "self_attn.k_proj", "self_attn.v_proj", "self_attn.o_proj", "mlp.gate_proj", "mlp.up_proj", "mlp.down_proj", "per_layer_input_gate", "per_layer_projection"); HEAD = "model.language_model.layers."


def checkpoint(path):
    f = open(path, "rb"); n = struct.unpack("<Q", f.read(8))[0]; h = json.loads(f.read(n))
    def raw(k): a, b = h[k]["data_offsets"]; f.seek(8 + n + a); return f.read(b - a)
    return h, raw


def places(phone, trains):
    """{name: where it begins in the phone's file}. In the checkpoint a 4-bit number is kept plus 8, in the phone's file as it is: the top bit of each is turned over."""
    h, raw = checkpoint(trains); F = open(phone, "rb"); m = mmap.mmap(F.fileno(), 0, access=mmap.ACCESS_READ); out, at, gone = {}, 0, []
    for l in range(42):
        for p in PARTS:
            k = f"{HEAD}{l}.{p}.weight"; q = raw(k) if h[k]["dtype"] == "I8" else (np.frombuffer(raw(k), np.uint8) ^ 0x88).tobytes(); i = m.find(q[:256], at)
            if i < 0 or m[i:i + len(q)] != q: gone.append(k); continue
            out[k] = i; at = i
    # The last 18 layers use the keys and values of earlier ones, so theirs aren't in the phone's file.
    assert len(out) == 342 and all(".k_proj" in k or ".v_proj" in k for k in gone), f"only {len(out)} found"
    return out


def write(old, new, where, numbers):
    """numbers: {name: whole numbers, -8 to 7 or -128 to 127, as an int8 array}"""
    shutil.copyfile(old, new)
    with open(new, "r+b") as f:
        for k, v in numbers.items():
            v = np.ascontiguousarray(v, np.int8)
            if "per_layer" in k: b = v.tobytes()
            else: u = (v.reshape(-1) & 15).astype(np.uint8); b = (u[0::2] | u[1::2] << 4).tobytes()
            f.seek(where[k]); f.write(b)


def patch(old, new, out, piece=1 << 20):
    """Only the pieces that differ, each as old xor new, packed."""
    a, b = open(old, "rb"), open(new, "rb"); assert os.path.getsize(old) == os.path.getsize(new); head, body, at = [], [], 0
    while x := a.read(piece):
        y = b.read(piece)
        if x != y: z = zlib.compress((np.frombuffer(x, np.uint8) ^ np.frombuffer(y, np.uint8)).tobytes(), 9); head.append([at, len(x), len(z)]); body.append(z)
        at += len(x)
    h = json.dumps({"old": sha(old), "new": sha(new), "pieces": head}).encode(); pathlib.Path(out).write_bytes(struct.pack("<I", len(h)) + h + b"".join(body)); return sum(x[2] for x in head)


def apply(old, p, new):
    d = pathlib.Path(p).read_bytes(); n = struct.unpack("<I", d[:4])[0]; h = json.loads(d[4:4 + n]); i = 4 + n; assert sha(old) == h["old"], "another file"; shutil.copyfile(old, new)
    with open(new, "r+b") as f:
        for at, size, packed in h["pieces"]: z = np.frombuffer(zlib.decompress(d[i:i + packed]), np.uint8); i += packed; f.seek(at); x = np.frombuffer(f.read(size), np.uint8); f.seek(at); f.write((x ^ z).tobytes())
    assert sha(new) == h["new"], "it came out wrong"


def sha(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        while x := f.read(1 << 24): h.update(x)
    return h.hexdigest()


if __name__ == "__main__":
    if sys.argv[1] == "look": print(len(places(*sys.argv[2:4])), "weights are the same in both files")
    elif sys.argv[1] == "patch": print(patch(*sys.argv[2:5]), "bytes")
    elif sys.argv[1] == "apply": apply(*sys.argv[2:5]); print("the same file, checked")
