"""Which line was it, in Python: Catching.parts, cost, rank and judge from
Core/Sources/NepaliCore/Catching.swift, with the same limits, so the listening
can be tried on many recordings without a phone. It tells lines apart; it
can't tell a well-said line from a badly said one, so nothing here judges
pronunciation.

python3 tools/listening/cost.py checks itself against the five recordings in
Core's tests and prints "5 of 5, 65 of 65 turned down". Needs numpy."""
import json, pathlib, re
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
ANYTHING = -1  # a word the model can't write, like a name typed in Latin letters
LIMIT, LIMIT_FOR_OTHERS = 2.5, 1.75


def plain(s):
    """One spelling for what sounds the same: long and short i and u, the three
    s, and with or without the nasal mark."""
    out = []
    for u in s:
        if u == "ई": out.append("इ")
        elif u == "ी": out.append("ि")
        elif u == "ऊ": out.append("उ")
        elif u == "ू": out.append("ु")
        elif u in "शष": out.append("स")
        elif u in "ँं": pass
        else: out.append(u)
    return "".join(out)


class Pieces:
    """The writing the model knows, in its own pieces of one to a few letters."""

    def __init__(self, path=None):
        path = path or ROOT / "Core/Sources/NepaliCore/Resources/pieces.txt"
        self.all = path.read_text(encoding="utf-8").split("\n")
        if self.all and self.all[-1] == "":
            self.all.pop()
        self.ids = {}
        for i, piece in enumerate(self.all):
            self.ids.setdefault(plain(piece), []).append(i)
        self.longest = max(len(k) for k in self.ids)
        self._parts = {}

    def parts(self, line):
        """Every way to put a line together from the pieces, how long it is
        that way, and how many letters of it the model can write. Marks like ?
        have no sound, and would leave the line without a score.
        Returns (piece, from, to) arrays, the end, and the letter count."""
        if line in self._parts:
            return self._parts[line]
        bare = re.sub(r"\s+", " ", re.sub(r"[।?!,.\u200c\u200d]", "", line)).strip()
        out, end, letters = [], 0, 0
        for word in bare.split(" ") if bare else []:
            s = plain("▁" + word)
            ways, reached = [], {0}
            for i in range(len(s)):
                if i not in reached:
                    continue
                for j in range(i + 1, min(len(s), i + self.longest) + 1):
                    for pid in self.ids.get(s[i:j], []):
                        ways.append((pid, end + i, end + j))
                        reached.add(j)
            if len(s) in reached:
                out += ways
                end += len(s)
                letters += len(word) + 1
            else:
                out.append((ANYTHING, end, end + 1))
                end += 1
        # the nasal mark is a piece of its own too, and may turn up anywhere
        for pid in self.ids.get("", []):
            if end > 0:
                out += [(pid, i, i) for i in range(1, end + 1)]
        result = (np.array([p[0] for p in out], dtype=np.int64),
                  np.array([p[1] for p in out], dtype=np.int64),
                  np.array([p[2] for p in out], dtype=np.int64),
                  end, max(0, letters - 1))
        self._parts[line] = result
        return result


class Trace:
    """What the model answered: for each moment, how likely each piece of
    writing is, as a logarithm. The last piece is silence."""

    def __init__(self, logs, pieces=257):
        logs = np.asarray(logs, dtype=np.float64)
        if logs.ndim == 1:
            logs = logs.reshape(-1, pieces)
        self.logs, self.pieces = logs, logs.shape[1]
        self.moments = logs.shape[0]
        best = logs.max(axis=1)
        # next to the likeliest piece of that moment, which counts as 1;
        # one extra column stands for "any speech" (the likeliest real piece)
        self.at = np.empty((self.moments, self.pieces + 1))
        self.at[:, :self.pieces] = np.exp(logs - best[:, None])
        self.at[:, self.pieces] = np.exp(logs[:, :-1].max(axis=1) - best)
        # what it costs to say that nobody spoke
        self.silence = float((best - logs[:, -1]).sum()) if self.moments else 0.0


def _prepared(line, pieces):
    """A line's parts with the groupings cost() needs, kept for next time.
    The same piece twice needs a silence in between, or it's one long piece,
    so parts are grouped by where they end and which piece they are."""
    if not hasattr(pieces, "_ready"):
        pieces._ready = {}
    if line not in pieces._ready:
        piece, frm, to, end, letters = pieces.parts(line)
        group = {}
        for k in range(len(piece)):
            group.setdefault((int(to[k]), int(piece[k])), len(group))
        gid = np.array([group[(int(to[k]), int(piece[k]))] for k in range(len(piece))])
        # for each part, the group of parts ending where it starts with its piece
        before = np.array([group.get((int(frm[k]), int(piece[k])), len(group))
                           for k in range(len(piece))])
        pieces._ready[line] = (piece, frm, to, end, letters, gid, before, len(group))
    return pieces._ready[line]


def cost(line, trace, pieces):
    """How badly a line fits: how much less likely it is than the best reading
    of all, in total and for each of its letters. 0 is a perfect fit.
    None when it can't be said in that time."""
    piece, frm, to, end, letters, gid, before, groups = _prepared(line, pieces)
    if letters == 0 or trace.moments == 0:
        return None
    column = np.where(piece == ANYTHING, trace.pieces, piece)
    # every way of spreading every spelling over the moments, silence around each piece
    rest = np.zeros(end + 1)
    rest[0] = 1.0
    on = np.zeros(len(piece))
    scale = 0.0
    for m in range(trace.moments):
        ended = np.bincount(to, weights=on, minlength=end + 1)
        again = np.bincount(gid, weights=on, minlength=groups + 1)[before]
        nxt = (on + rest[frm] + np.maximum(0.0, ended[frm] - again)) * trace.at[m, column]
        rest = (rest + ended) * trace.at[m, trace.pieces - 1]
        on = nxt
        top = max(rest.max(), on.max() if len(on) else 0.0)
        if top <= 0:
            return None
        scale += np.log(top)
        rest /= top
        on /= top
    v = rest[end] + on[to == end].sum()
    if v <= 0:
        return None
    total = -np.log(v) - scale
    return float(total), float(total / letters)


def rank(lines, trace, pieces):
    """The lines that fit, best first: (line, total, per letter)."""
    out = []
    for line in lines:
        c = cost(line, trace, pieces)
        if c is not None:
            out.append((line, c[0], c[1]))
    return sorted(out, key=lambda r: (r[1], r[0]))


def judge(trace, wanted, among, pieces, costs=None):
    """Was it the line asked for, one of the others, or nothing that anyone
    here knows? Returns ("right"|"nothing"|"other", other line or None,
    clearly). costs may hold {line: (total, per letter)} already worked out
    for this trace, to save doing them again."""
    lines = set(among) | {wanted}
    if costs is None:
        ranked = rank(lines, trace, pieces)
    else:
        ranked = sorted(((l, costs[l][0], costs[l][1]) for l in lines if costs.get(l)),
                        key=lambda r: (r[1], r[0]))
    mine = next((r for r in ranked if r[0] == wanted), None)
    if not ranked:
        return ("nothing", None, False)
    best = ranked[0]
    # a hiss or a hum can pass for a short word, so a short one has to be
    # likelier than nobody speaking
    if len(best[0]) < 9 and best[1] > trace.silence:
        return ("nothing", None, False)
    # two lines can sound the same, or nearly: then it was the one asked for
    if mine and mine[2] <= LIMIT and mine[1] - best[1] < 0.5:
        return ("right", None, False)
    if best[2] <= LIMIT_FOR_OTHERS and best[0] != wanted:
        return ("other", best[0], (mine[2] if mine else float("inf")) > LIMIT)
    return ("nothing", None, False)


def check():
    pieces = Pieces()
    here = ROOT / "Core/Tests/NepaliCoreTests/Fixtures"
    speech = json.loads((here / "speech.json").read_text(encoding="utf-8"))
    lines = speech["lines"]
    right = down = 0
    for i, case in enumerate(speech["cases"]):
        logs = np.fromfile(here / f"trace-{i}.i16", dtype="<i2").astype(np.float64) / 100
        trace = Trace(logs, pieces=len(pieces.all) + 1)
        if judge(trace, case["line"], lines, pieces)[0] == "right":
            right += 1
        for other in lines:
            if other == case["line"]:
                continue
            heard = judge(trace, other, lines, pieces)
            if heard[0] == "other" and heard[1] == case["line"]:
                down += 1
        assert judge(trace, "थाहा छैन।", ["सन्चै हुनुहुन्छ?"], pieces)[0] == "nothing"
    # when nobody speaks, nothing is heard
    n = len(pieces.all) + 1
    quiet = Trace(np.tile(np.where(np.arange(n) == n - 1, -0.1, -8.0), (50, 1)), pieces=n)
    assert judge(quiet, "हजुर", ["ए"], pieces)[0] == "nothing"
    assert cost("Ramesh", quiet, pieces) is None
    assert cost("नमस्ते", Trace(np.empty((0, n)), pieces=n), pieces) is None
    print(f"{right} of 5, {down} of 65 turned down")
    return 0 if (right, down) == (5, 65) else 1


if __name__ == "__main__":
    raise SystemExit(check())
