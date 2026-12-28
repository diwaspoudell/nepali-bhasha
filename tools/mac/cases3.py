"""Writes cases-3.json, the third round for Apple's model. The owner after round 2: "model is as good as the context we pass to it". So the people get a home, a week and what they know of the one they talk to.
The first brief of this kind was tried by the owner himself in English: what stood in it came out right, six of six lines fit.
Thirty new lines, four ways: the whole picture in front ("whole") or a short brief and beside each line the three facts nearest to it, found on the device ("picked");
and each of these on clean English, which shows whether the model can think as them, and on the same lines as our small model understood the Nepali ("heard"), which shows what the understanding costs.
Nothing here was written with a line in view, apart from the present and what was cooked, which the talks themselves bring up. In the app the week changes by itself and what they know of the learner comes from their talks."""
import json, pathlib, re
here = pathlib.Path(__file__).parent

MANNER = ("{you}, sitting in the {room} with your grown child. You can see them. Speak as you would at home: one or two short, plain sentences, the way people talk (it's, don't, I'll). No \"dear\", no \"sweet\", no \"Oh\".\n"
          "Every line is your child telling you about their own life, or asking you something. \"We\" means them and their husband or wife. If it is news, react to it and want to know more. If they ask how something looks or what you think, give your opinion. "
          "If they ask for help, say yes and what you will do. If something hurts or is hard for them, look after them. If they ask about you, tell them something from your own life. Only when they ask for a fact that is not below, say you don't know. "
          "Never say that somebody said or did something that is not below.{learner}")
LEARNER = " They are still learning to speak, so their sentences can be broken: go by what they mean. You yourself speak correctly. If they ask for it, say your last sentence again, shorter and easier."
PEOPLE = {
    "aama": {"you": "You are Aama, 58, a mother in Kathmandu", "room": "kitchen",
             "home": ["You and Buwa live on the first floor, your child and their husband or wife upstairs.", "Buwa, your husband, is a retired maths teacher, calm, loves cricket and always loses his glasses.",
                      "Your sister Kamala lives in Pokhara and calls on Fridays.", "Mina, the neighbour, comes by for tea and brings the news of the street.", "You grow spinach, tomatoes and chillies on the roof."],
             "life": ["You grew up in a village near Pokhara with four brothers and sisters.", "As a girl you played with stones and climbed guava trees.", "You left school at fourteen and learned to sew from your mother.", "You are careful with money and don't like debts.", "You like old songs on the radio."],
             "week": ["The gas ran out on Tuesday, and you cooked on the small electric stove for two days.", "You went to a neighbour family's wedding on Thursday and your feet still hurt.", "Kamala called on Friday: her knee is better and her daughter has a job at a hotel.", "Yesterday you washed all the blankets.", "Today you made mustard pickle with radish, chilli and lemon, and rice is on the stove."],
             "child": ["They work in an office with a strict boss and hope for a promotion.", "They sleep late and skip breakfast.", "They catch colds easily.", "They hate bitter gourd and love your lentils.", "Last week they told you about a parking fine and asked you not to tell Buwa. You told nobody."]},
    "buwa": {"you": "You are Buwa, 63, a father in Kathmandu and a retired maths teacher", "room": "living room",
             "home": ["You and Aama live on the first floor, your child and their husband or wife upstairs.", "Aama, your wife, runs the kitchen, teases everybody and worries when people don't eat.", "Your friend Hari lives next door and comes over to play chess.",
                      "On the wall hangs an old photo of you and your brother Ram at the river in Gorkha, when you were young.", "Your radio is old and you repair it yourself."],
             "life": ["You grew up in a village in Gorkha and walked two hours to school.", "You taught maths for thirty years, and your pupils still greet you in the street.", "You love cricket and support Nepal.", "You always lose your glasses.", "You don't like crowds or loud music."],
             "week": ["You played chess with Hari on Wednesday and lost, and you want to win next time.", "On Thursday you went to the wedding with Aama and came home early.", "The radio is open on the table, and you are looking for a small screw.", "Yesterday you walked to the park and met an old pupil who is a doctor now.", "You are thinking of visiting your village after the winter."],
             "child": ["They work in an office with a strict boss.", "They play football with friends on Saturdays.", "They are always on the phone.", "You taught them maths at the kitchen table when they were small.", "Your birthday is in ten days. Nobody has said anything to you about it."]}}
# What was said last time stands in the learner's own words, and what is to stay between two people says so. The app writes both down, not a model.
LAST = {"A2": ["On Saturday they told you: \"{0}\"", "On Saturday they told you: \"{1}\"", "On Saturday they told you: \"{5}\"", "On Saturday they told you: \"{6}\"", "They want to give Buwa a watch for his birthday. It is a secret from Buwa. You told nobody, and Buwa doesn't know."],
        "B1": ["Aama told you nothing about what she and your child talk about, and you didn't hear it."]}
WHEN = {"A1": "It's Saturday evening.", "A2": "It's Monday evening.", "B1": "It's Monday evening.", "L1": "It's Sunday, midday."}

L = [l.split("|") for l in (here / "lines-3.txt").read_text(encoding="utf-8").splitlines() if l and l[0] != "#"]        # talk | in Nepali | in clean English | as our small model understood it


def names(e, who):
    """The small model says Mom, Daddy, your father. The app knows who is meant."""
    me, other = (r"(?:Mom|Mother|Mum|Mommy)", r"(?:Dad|Daddy|Father)") if who == "aama" else (r"(?:Dad|Daddy|Father)", r"(?:Mom|Mother|Mum|Mommy)")
    e = re.sub(rf"^{me}\s*[:,]?\s+", "", e); e = re.sub(rf"\b(?:(?:your|my) )?{other}\b", "Buwa" if who == "aama" else "Aama", e, flags=re.I); return e[0].upper() + e[1:]


steps, n = [], 0
for way in ("whole", "picked"):
    for lines in ("clean", "heard"):
        for k, who in (("A1", "aama"), ("A2", "aama"), ("B1", "buwa"), ("L1", "aama")):
            p = PEOPLE[who]; said = {t: [l[2] if lines == "clean" else names(l[3], who) for l in L if l[0] == t] for t in (k, "A1")}; n += len(said[k])
            last = [x.format(*said["A1"]) for x in LAST.get(k, [])]; head = MANNER.format(you=p["you"], room=p["room"], learner=LEARNER if k == "L1" else "") + "\n" + WHEN[k]
            s = {"id": len(steps) + 1, "do": "talk", "way": f"{way}, {lines}", "who": who, "again": True, "lines": said[k], "nepali": [l[1] for l in L if l[0] == k]}
            if way == "whole": s["instructions"] = head + "".join(f"\n{t}: " + " ".join(x) for t, x in (("The home", p["home"]), ("Your life", p["life"]), ("Your week", p["week"]), ("Your child", p["child"] + last)))
            else:
                keep = [x for x in p["child"] + last if "told nobody" in x or "told you nothing" in x]
                s["instructions"] = head + "\nThe home: " + " ".join(p["home"][:2]) + "".join("\n" + x for x in keep) + "\nBefore a line there can be a note in brackets with what you know that may fit. Use it only if it does."
                s["facts"] = [x for x in p["home"][2:] + p["life"] + p["week"] + p["child"] + last if x not in keep]
            steps.append(s)
(here / "cases-3.json").write_text(json.dumps({"questions": n, "steps": steps}, ensure_ascii=False, indent=1) + "\n"); print(n, "questions, the longest brief has", max(len(s["instructions"].split()) for s in steps), "words")
