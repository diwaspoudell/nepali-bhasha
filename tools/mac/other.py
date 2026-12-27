"""The same forty questions for any other model, served by tools/talk/serve.py.   python3 tools/mac/other.py <results.json> [port]"""
import json, pathlib, re, sys, time, urllib.request
out, port = pathlib.Path(sys.argv[1]), int(sys.argv[2]) if len(sys.argv) > 2 else 8102
steps = json.loads((pathlib.Path(__file__).parent / "cases.json").read_text())["steps"]; answers, talks, kept, passed = [], {}, {}, []


def ask(h, step, kind, asked, most, warmth, hint=None):
    a = time.time(); r = urllib.request.Request(f"http://127.0.0.1:{port}", json.dumps({"messages": h, "max_tokens": most, "temperature": warmth, "seed": 3}).encode())
    said = json.loads(urllib.request.urlopen(r, timeout=300).read())["text"].strip(); x = {"step": step["id"], "kind": kind, "who": step.get("who"), "asked": asked, "said": said, "hint": hint, "wholeMs": round(1000 * (time.time() - a))}
    answers.append(x); out.write_text(json.dumps({"answers": answers}, ensure_ascii=False, indent=1)); print(f"{len(answers)}/40  {asked.splitlines()[-1]}  |  {said}", flush=True); return x


def notes(s, letter): return [m[1].strip() for l in s.split("\n") if (m := re.match(rf"[ \-*•\"]*{letter}:(.+)", l))]
def alone(step, kind, line, most, warmth, instructions=None): return ask([{"role": "system", "content": instructions or step["instructions"]}, {"role": "user", "content": line}], step, kind, line, most, warmth)


for s in steps:
    if s["do"] == "talk":
        n = kept.get(1, ""); mine = "\n- ".join([f"They told you (2 days ago): {x}" for x in notes(n, "They")] + [f"You told them (2 days ago): {x}" for x in notes(n, "I")])
        h = [{"role": "system", "content": s["instructions"].replace("{notes of 1}", mine or "nothing").replace("{passed on}", "\n- ".join(f"Aama told you (2 days ago) about the person you talk to now: {x}" for x in passed) or "nothing")}]
        for a, b in s["shots"]: h += [{"role": "user", "content": a}, {"role": "assistant", "content": b}]
        hint, said = None, []
        for i, l in enumerate(s["lines"], 1):
            h.append({"role": "user", "content": f"(A hint from the teacher, only if it fits: {hint})\n{l}" if hint else l}); x = ask(h, s, "talk", l, 60, .5, hint); h.append({"role": "assistant", "content": x["said"]}); said.append(x); hint = None
            if i in s.get("teacher", {}).get("after", []):
                x = alone(s, "teacher", "\n".join(f'Learner: {y["asked"]}\nAama: {y["said"]}' for y in said[-3:]), 40, .2, s["teacher"]["instructions"]); aim = x["said"].replace("Aim:", "").strip(); hint = None if not aim or aim.lower().startswith("none") else aim
        talks[s["id"]] = said
    elif s["do"] == "notes": kept[s["of"]] = alone(s, "notes", "\n".join(f'They: {y["asked"]}\nI: {y["said"]}' for y in talks[s["of"]]), 130, .2)["said"]
    elif s["do"] == "pass":
        theirs = notes(kept[1], "They"); x = alone(s, "pass", "\n".join(f"{i}. {t}" for i, t in enumerate(theirs, 1)), 12, 0); passed = [theirs[int(i) - 1] for i in re.findall(r"\d+", x["said"]) if 0 < int(i) <= len(theirs)]
    else: alone(s, s["do"], s["line"], 90, .9)
