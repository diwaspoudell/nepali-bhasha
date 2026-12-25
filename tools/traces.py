"""What the listening model answers to the five recordings in Core's tests, kept small, so that Core can be tested without the model.
python3 tools/traces.py <folder with model.int8.onnx>; needs numpy and onnx-asr, whose sound front end is the one the Swift version has to match."""
import json, pathlib, sys
import numpy as np, onnx_asr

here = pathlib.Path(__file__).resolve().parent.parent / "Core/Tests/NepaliCoreTests/Fixtures"
asr = onnx_asr.load_model("nemo-conformer-ctc", sys.argv[1], quantization="int8").asr
out = []
for i in range(5):
    x = np.fromfile(here / f"heard-{i}.pcm", dtype="<i2").astype("float32") / 32768
    bands, n = asr._preprocessor(x[None], np.array([len(x)], dtype=np.int64)); logs, _ = asr._encode(bands, n)
    # the length it gives is for another kind of model, and newer versions of onnx-asr cut the answer short with it, so this takes the whole answer
    # hundredths, nothing below -100
    np.clip(np.round(np.array(logs[0]) * 100), -10000, 0).astype("<i2").tofile(here / f"trace-{i}.i16")
    out.append(dict(frames=int(n[0]), some=[[b, t, round(float(bands[0][b, t]), 4)] for b in range(0, 80, 13) for t in range(0, int(n[0]), 17)]))
json.dump(out, open(here / "bands.json", "w"))
