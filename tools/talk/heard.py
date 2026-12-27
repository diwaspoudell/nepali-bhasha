"""python3 tools/talk/heard.py: is every word that was once read wrong read right now, in Latin letters and in the voice's own signs? Ends with 1 when one isn't."""
import json, pathlib, sys, unicodedata
sys.path.insert(0, str(pathlib.Path(__file__).parent)); import sounds
R = json.loads((pathlib.Path(__file__).parent / "heard-wrong.json").read_text(encoding="utf-8"))["readings"]; N = lambda s: unicodedata.normalize("NFC", s)
bad = [(w, r, sounds.latin(w)) for w, r in R.items() if N(sounds.latin(w)) != N(r)]
bad += [(w, r, sounds.say(w)) for w, r in R.items() if " " not in w and (r[-1] == "a") != (sounds.say(w).rstrip(".")[-1] in "əʌ")]
for w, r, g in bad: print(f"{w} should be {r}, is {g}")
print(len(R), "readings,", len(bad), "wrong"); sys.exit(1 if bad else 0)
