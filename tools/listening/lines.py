"""The lines a learner says, from the course list: every `say` whose kind
isn't `term`, and every sentence with `who` `me` in `call` and `again`.
A line with a slot in braces other than {elder} is left out; {elder} comes
out with the space before it, as if no word were said there."""
import json, pathlib, re

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
COURSE = ROOT / "Core/Sources/NepaliCore/Resources/course.json"


def _clean(text):
    slots = re.findall(r"\{[^}]+\}", text)
    if any(slot != "{elder}" for slot in slots):
        return None
    return text.replace(" {elder}", "").replace("{elder}", "").strip()


def entries():
    """One entry for each line in each unit it is said in, in course order.
    The same line said twice in one unit is one entry, with both sources."""
    course = json.loads(COURSE.read_text(encoding="utf-8"))
    out, seen = [], {}
    for unit in course["units"]:
        said = [(line, "say") for line in unit["say"] if line.get("kind") != "term"]
        said += [(line, section) for section in ("call", "again")
                 for line in unit[section] if line.get("who") == "me"]
        for line, source in said:
            ne, ro = _clean(line["ne"]), _clean(line["ro"])
            if not ne:
                continue
            key = (unit["n"], ne)
            if key in seen:
                entry = seen[key]
                if source not in entry["sources"]:
                    entry["sources"].append(source)
                if line.get("id") and not entry["id"]:
                    entry["id"] = line["id"]
                continue
            entry = {"unit": unit["n"], "id": line.get("id"), "ne": ne, "ro": ro,
                     "kind": line.get("kind") or source, "sources": [source]}
            seen[key] = entry
            out.append(entry)
    return out


def unique():
    """Each different line once, in the order it first turns up."""
    out, seen = [], set()
    for entry in entries():
        if entry["ne"] not in seen:
            seen.add(entry["ne"])
            out.append(entry)
    return out


def candidates(up_to):
    """All the lines of a unit and the units before it, each once."""
    out, seen = [], set()
    for entry in entries():
        if entry["unit"] <= up_to and entry["ne"] not in seen:
            seen.add(entry["ne"])
            out.append(entry["ne"])
    return out
