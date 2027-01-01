"""The talks the phone's model learns from. A bigger open model (Gemma 4 31B, Apache 2.0) writes them: it plays the grown child and the parent in turn, and the parent gets exactly what the app would give.
For each answer it writes four, our own checks throw out the faulty ones, and it judges what's left. Only an answer that fits, sounds like home and leaves something to say back is learned from.
Nothing in here comes from the owner's talks, from Meta's model, from recorded people or from a book. Lines that are used for marking are kept out (heldout.json holds only fingerprints of them).

python3 talks.py OUT HOW_MANY      goes on where it stopped"""
import datetime, hashlib, json, pathlib, random, re, sys
R = pathlib.Path(__file__).resolve().parents[2]; sys.path.insert(0, str(R / "tools/talk"))
import agent, answers, check, free, memory, one, two
from words import plain
LEX = check.load(R / "Core/Sources/NepaliCore/Resources/words.txt"); HERE = pathlib.Path(__file__).parent

MIND = """you got a promotion|your boss said no to your leave|you want to borrow some money back from a friend|the baby didn't sleep|you burnt the rice|you are moving to another flat|you lost your bank card|you want to learn to cook one dish|you saw an old teacher|your bus was two hours late|you bought shoes that are too small|you have a job interview|you want to give up sugar|your neighbour plays loud music|you are learning to drive|your phone screen broke|you want to visit next month|you need a recipe|a friend is getting married|you started running|you can't find your glasses|you have a cold|you want to surprise the other parent|the landlord raised the rent|you planted chillies|your friend moved abroad|you are bored with work|you got a parking ticket|your child drew on the wall|you ate something bad|you want advice about buying a fridge|you forgot somebody's birthday|a cousin called|the washing machine makes a noise|you are tired of the rain|you found an old photo|you want to take them to the doctor|you got a new colleague|you won a small prize|you slept too late|you want them to rest|you are going to a festival|your bag was heavy|you want to know what they did today|you wonder what they ate|you ask about the neighbours|you ask about a relative|you ask about the weather there|you ask how something is made|you ask for help with a form|you offer to carry something|you offer to pay a bill|you offer to call a repairman|you ask them to wake you|you ask them to send you something|you ask them to keep something for you|you disagree about the price of something|you want to talk about football|you think they work too much|you tell them about a film|you can't decide what to wear|you are waiting for a parcel|you missed lunch|you want to paint a room|your laptop is slow|you adopted a cat|you are saving for a trip|you quarrelled with a friend and made up|you are cooking for guests|you got a haircut""".split("|")
HOW = {"": ["ask them something that wants a real answer", "tell them some news", "ask them to do something for you", "offer to do something", "answer what they just said, and add a little", "disagree a little, or joke", "ask more about what they just said", "say something short, the way one does at home", "use an English word or two, as people do in the city"],
       "beginner": ["one word only", "two or three words with no verb", "a short sentence with the wrong ending on the verb, like an English speaker makes it", "a short sentence that leaves out ले or लाई", "a short question with simple words", "one English word in a Nepali sentence", "answer what they asked, in two or three words", "say that you didn't understand, in one or two words"]}
CHILD = """You play a grown child, {age}, talking at home in Nepali with {their}. Everything is as it's said in a Kathmandu home today: short, spoken, never written Nepali, no Hindi. You say तपाईं to your parent (खानुभयो?, आउनुहोस् न), and आमा or बुवा now and then. Nobody says नमस्ते at home, and nobody asks when somebody is coming.{level}
On your mind: {mind}. It doesn't have to come up at once.
You get the talk so far. Write only your next line, in Nepali letters, {words}. This time: {how}."""
GOOD = """

Before you write, know what a good answer is:
- It takes up the very thing they just said, with something real: a number, a thing, a place, what you did yourself. Asked how many, say how many. Asked what you bought, name it. What you'd know about your own day you may make up, as long as it goes with what was said before.
- Most of your answers leave them something to say: a small question about just that, or a bit of news. Not each time, and not the same question twice.
- No bare advice, no wise words, no "good plan", no "I'll help with everything", no "be careful".
- Line 3 is how it's really said in the kitchen: without म and तिमी where the verb shows it already; never सामान्य, तयारी, योजना, महत्त्वपूर्ण, मद्दत गर्छु, ध्यान देऊ, धन्यवाद; never छोरा or छोरी to them, you weren't told which. It says the same as line 2."""
JUDGE = """A {role} in Kathmandu talks at home with their grown child. Here is the talk, then a few things the {role} could say next. Judge each one as a strict native speaker of Nepali would. Three numbers from 0 to 3 for each:
fits: does it answer or take up exactly what the child just said? Who does what is right, and nothing contradicts the talk.
natural: would a {role} say these words at home, with तिमी forms? Word-by-word translation, bookish words, Hindi, a wrong ending or a missing word: 0 or 1.
goes_on: can the child easily say something back? A bare closer is 0, a real detail 2, a real detail with a natural question 3.
Write one line for each, nothing else. For the first one like this: 1: 3 2 3"""


def near(line, held):
    w = [plain(x) for x in re.findall(r"[\u0900-\u0963a-zA-Z]+", line)]; h = lambda x: hashlib.sha1(" ".join(x).encode()).hexdigest()[:10]; g = [h(w[i:i + 3]) for i in range(len(w) - 2)]
    return h(w) in held and len(w) > 1 or len(g) > 0 and sum(x in held for x in g) >= .5 * len(g)


def start(n, seed=0):
    """Who talks, when, about what, and the line it begins with (those of the app's 224 that it says itself)."""
    F = [x.split("|")[1:] for x in (R / "design/talk/firsts.txt").read_text(encoding="utf-8").splitlines() if x and x[0] != "#"]; out = []
    for i in range(n):
        r = random.Random(seed * 100003 + i); who = r.choice(["aama", "buwa"]); ne, en = F[(i + seed) % len(F)] if i % len(F) else r.choice(F); level = "beginner" if r.random() < .35 else ""
        bond = r.choices({"aama": ["my mother", "my partner's mother", "grandmother"], "buwa": ["my father", "my partner's father", "grandfather"]}[who], [8, 3, 1])[0]; now = datetime.datetime(2027, 1, 1) + datetime.timedelta(days=r.randrange(360), hours=r.randrange(6, 22))
        out.append({"id": i, "who": who, "level": level, "mind": {"when": agent.when(now), "bond": bond}, "on": r.choice(MIND), "long": r.choice([3, 4, 5, 5, 6]), "age": r.choice([24, 28, 31, 35, 40]), "talk": [] if r.random() < .1 else [{"role": "assistant", "content": ne, "means": "nothing yet", "en": en}]})
    return out


def shown(t): return "\n".join(("Child: " if m["role"] == "user" else "Parent: ") + m["content"] for m in t["talk"] if m["content"] != two.ENTER) or "(nobody has said anything yet)"


def child(t, k):
    r = random.Random(t["id"] * 31 + k); bad = t["level"] == "beginner"; role = free.kin(t["who"], t["mind"])[0][1]
    return [{"role": "user", "content": CHILD.format(age=t["age"], their={"mother": "your mother", "father": "your father"}.get(role, "your " + role), level=" You grew up speaking English and only begin to learn Nepali." if bad else "", mind=t["on"], words="one to five words" if bad else "two to ten words", how=r.choice(HOW[t["level"]])) + "\n\nThe talk so far:\n" + shown(t)}]


def asked(t):
    """What the app gives the model, word for word."""
    return one.reading(t["who"], t["talk"], t["level"], t["mind"])


def read(text, t):
    """What the app makes of an answer, and whether our checks let it through."""
    p = one.parse(text); line = t["talk"][-1]["content"]; ne = one.straight(p["text"], line, p["en"])
    if not ne or not p["en"] or not p["means"] or len(ne.split()) > (7 if t["level"] else 11) or len(p["en"].split()) > 12: return None
    f = check.check(ne, [] if two.LOST.search(line) else t["talk"][:-1], free.PEOPLE[t["who"]]["says"], LEX, p["en"])
    if sum(w for w, _ in f) > 1 or one.echo(p["en"], p["means"]) or answers.miss(p["means"], p["en"]) or re.search(r"[A-Za-z]", ne): return None
    return {"role": "assistant", "content": ne, "means": p["means"], "en": p["en"]}


def go(ask, n, out, seed=0, ways=4, say=print):
    """ask(list of message lists, how many of each, temperature, most tokens) gives a list of lists of texts."""
    out = pathlib.Path(out); held = set(json.loads((HERE / "heldout.json").read_text())); f = out / "state.json"; T = json.loads(f.read_text()) if f.exists() else {"round": 0, "talks": start(n, seed), "count": {}}; C = T["count"]
    add = lambda k, x=1: C.__setitem__(k, C.get(k, 0) + x); most = max(t["long"] for t in T["talks"])
    while T["round"] < most:
        k = T["round"]; on = [t for t in T["talks"] if not t.get("over") and t["long"] > k]; lines = ask([child(t, k) for t in on], 1, .9, 40); ready = []
        for t, (x, *_) in zip(on, lines):
            x = x.strip().split("\n")[0].strip("\"“” "); x = re.sub(r"^(?:Child|बच्चा)\s*:\s*", "", x)
            if not x or len(x.split()) > 14 or near(x, held) or (re.search("[A-Za-z]{2}", x) and not re.search("[\u0900-\u0963]", x)) or any(m["content"] == x for m in t["talk"]): t["over"] = "line"; add("a line that's no use"); continue
            r = random.Random(t["id"] * 7 + k); t["talk"].append({"role": "user", "content": x}); got = [memory.NOTHING] if memory.ASKS.search(x) and r.random() < .5 and not two.LOST.search(x) else []; t["talk"][-1]["note"] = one.note(t["talk"], t["mind"], got); ready.append(t)
        q = [asked(t) for t in ready]; q = [[{**m[0], "content": m[0]["content"] + GOOD}, *m[1:]] for m in q]; W = ask(q, ways, .8, 130); J, K = [], []
        for t, w in zip(ready, W):
            good = []; 
            for x in w:
                y = read(x, t); add("answers"); add("thrown out by our checks", y is None)
                if y and y["content"] not in [g["content"] for g in good]: good.append(y)
            if not good: t["over"] = "no answer"; t["talk"].pop(); continue
            role = free.kin(t["who"], t["mind"])[0][1]; J.append([{"role": "user", "content": JUDGE.format(role=role) + "\n\n" + shown(t) + "\n\nWhat could come next:\n" + "\n".join(f"{i + 1}: {g['content']}" for i, g in enumerate(good))}]); K.append((t, good))
        for (t, good), (v, *_) in zip(K, ask(J, 1, 0, 60)):
            m = {int(a) - 1: [int(x) for x in b.split()] for a, b in re.findall(r"^\s*(\d)\s*[:.]\s*(\d \d \d)", v.replace(",", " ").replace("  ", " "), re.M)}; m = {0: [*m.values()][0]} if len(good) == 1 and len(m) == 1 else m; best = max((i for i in m if i < len(good)), key=lambda i: (min(m[i][0], m[i][1]) >= 2, sum(m[i])), default=None)
            if best is None or m[best][0] < 3 or m[best][1] < 2: t["over"] = "judged"; t["talk"].pop(); add("judged too weak"); continue
            t["talk"].append({**good[best], "marks": m[best]}); add("kept"); add("kept and goes on", m[best][2] >= 2)
        T["round"] += 1; f.write_text(json.dumps(T, ensure_ascii=False)); say(f"turn {k + 1} of {most}: {len(on)} talks went on, {json.dumps(C)}")
    rows = [r for t in T["talks"] if (r := row(t))]; (out / "talks.jsonl").write_text("\n".join(json.dumps(x, ensure_ascii=False) for x in rows) + "\n", encoding="utf-8"); say(f"{len(rows)} talks with {sum(len([m for m in r['messages'] if m['role'] == 'assistant' and not m.get('given')]) for r in rows)} answers to learn from"); return rows


def row(t):
    """A whole talk as the app reads it. What it's taught with (GOOD) isn't in it."""
    a = [i for i, m in enumerate(t["talk"]) if m.get("marks")]
    if not a: return None
    talk = t["talk"][:a[-1] + 1]; ms = one.reading(t["who"], talk, t["level"], t["mind"]); i = len(ms) - len(talk)
    for m, x in zip(ms[i:], talk):
        if x["role"] == "assistant" and not x.get("marks"): m["given"] = True
    return {"messages": ms}


def other(ask):
    """What else the app asks the same model: what it did today, what to remember, what a line means. It answers these as before, so that it doesn't forget how."""
    Q = []; was = free.ask; free.ask = lambda m, *a, **k: (Q.append(m), {"text": ""})[1]
    for d in range(45):
        for w in ("aama", "buwa"): agent.day({}, w, datetime.datetime(2027, 3, 1, 19) + datetime.timedelta(days=d))
    free.ask = was; F = [x.split("|")[1] for x in (R / "design/talk/firsts.txt").read_text(encoding="utf-8").splitlines() if x and x[0] != "#"]
    Q += [[{"role": "system", "content": agent.BACK}, {"role": "user", "content": x}] for x in F[::3]]; return [{"messages": [*q, {"role": "assistant", "content": x.strip()}]} for q, (x, *_) in zip(Q, ask(Q, 1, 0, 130)) if x.strip()]
