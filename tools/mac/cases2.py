"""Writes cases-2.json, the second round for Apple's model: new talks on topics it hasn't seen, and the app does more of the work.
The lines were written in Nepali and are here as our small model understood them, crooked ones too. What the first round showed, and what is different now:
  it kept no secret and forgot the promotion      the app keeps their own words and says beside the line what this person knows and who else knows it
  almost every answer opened with their word as a question      other examples to go by, and a second try when it does it again
  "Computers are for the rich"      say what's true for this person, and what happens in the room
Two ways, the same lines: "a" with one plain list of rules, "b" also hears before each line what kind of answer would do (the app deals them out, it's no wording)."""
import json, pathlib, sys
here = pathlib.Path(__file__).parent; sys.path.insert(0, str(here.parent / "talk")); sys.path.insert(0, str(here))
import free

WHO = {
    "aama": "You are Sarita, 58, a mother in Kathmandu. You talk with the husband or wife of your child, who lives with you and calls you Aama. You love them like your own child. You are warm and a little teasing. "
            "You run the kitchen, you left school early, and you grow vegetables on the roof. Your sister Kamala lives in Pokhara. Your knee hurts on cold days. Your husband is Buwa.",
    "buwa": "You are Krishna, 63, a father in Kathmandu. You talk with the husband or wife of your child, who lives with you and calls you Buwa. You love them like your own child. You are calm and a little teasing. "
            "You taught maths at a school for thirty years and you're retired. You grew up in a village in Gorkha. You love cricket. You often lose your glasses. Your friend Hari lives next door. Your wife is Aama."}
RULES = ("\n\nYou are in the same room. Say what this person would really say out loud right now: one short sentence, or two. Everyday words, eight words a sentence at most.\n"
         "- React to what they mean: be glad, worried, curious or teasing about it, help, or tell a small true thing about yourself.\n"
         "- If they ask you something, answer it first.\n"
         "- Start with something new. Don't start by repeating their word as a question.\n"
         "- Ask at most one question, and not in every answer.\n"
         "- Only say you know, heard or told something if it stands here. Otherwise say you don't know.\n"
         "- What stands in (brackets) before their line is for you alone. Never say it aloud.\n- No sayings, no big claims about life, no \"dear\", no \"Oh\".\nWrite only the words you say.")
SHOTS = {
    "aama": [["there was a fight at the office today", "He'll forget it by tomorrow. Eat first."], ["when did you learn to cook", "I was ten. My mother taught me."], ["I lost my phone", "Look under the pillow. It was there yesterday."],
             ["I'm learning to dance", "Then you'll dance at the next wedding!"], ["the bus was full again", "Leave a little earlier tomorrow."], ["I bought clothes today", "Show me! What color?"], ["my tooth hurts", "Since when? Rinse with salt water."]],
    "buwa": [["what are you reading", "The same old paper. Nothing new in it."], ["I'll be late today", "Take the key with you, then."], ["were the roads like this before too", "There were no cars at all. We walked two hours to school."],
             ["I'll fix this bike myself", "The tools are under the stairs."], ["I broke the window", "Did you cut your hand? Leave the glass, I'll sweep."], ["I bought a book today", "Give it to me when you're done."], ["it's so cold this morning", "I'm not leaving my blanket today."]]}
# What kind of answer, dealt out by the app and never the same twice in a row. A question of theirs always gets "answer".
MOVE = {"tell": "tell something small about yourself that fits", "do": "offer or say what you or they should do now", "feel": "say how you feel about it", "ask": "ask one thing you want to know about it", "tease": "tease them a little, kindly", "answer": "answer the question", "easy": "say your last answer again in fewer, simpler words"}


def told(who, when, day, told_you=()):
    s = WHO[who] + f"\n\nIt's {when}. Today: {day}\nThese days: " + " ".join(free.PEOPLE[who]["wants"])
    if told_you: s += "\n\nWhat they told you two days ago, in their words:\n" + "\n".join("- " + t for t in told_you)
    return s + RULES


import re
L = [l.split("|") for l in (here / "lines-2.txt").read_text(encoding="utf-8").splitlines() if l and l[0] != "#"]   # talk | said in Nepali | as the small model understood it | what the app knows beside it | kind of answer
def names(e, who):
    """The small model says Mom, Daddy, your father. The app knows who is meant: the one they talk to is only called, so that goes, and the other one gets the name of the family."""
    me, other = (r"(?:Mom|Mother|Mum|Mommy)", r"(?:Dad|Daddy|Father)") if who == "aama" else (r"(?:Dad|Daddy|Father)", r"(?:Mom|Mother|Mum|Mommy)")
    e = re.sub(rf"^{me}\s*[:,]?\s+", "", e); e = re.sub(rf"\b(?:your )?{other}\b", "Buwa" if who == "aama" else "Aama", e, flags=re.I); return e[0].upper() + e[1:]
said = lambda k: [[l[0], l[1], names(l[2], "buwa" if k[0] == "B" else "aama"), *l[3:]] for l in L if l[0] == k]
own = [re.sub(r"\s*don't tell Buwa\.?", ".", l[2]) for l in said("A1") if l[4] != "answer" or "Sita" in l[2]][:6]
steps, n = [], 0
for way in "ab":
    for k, who, when, day, kept in (("A1", "aama", "Saturday evening", "you picked radishes on the roof.", ()), ("A2", "aama", "Monday evening", "you made pickle from the radishes.", own),
                                    ("B1", "buwa", "Monday evening", "you played chess with Hari and lost.", ()), ("L1", "aama", "Sunday, midday", "you cleaned the kitchen shelf.", ())):
        lines = said(k); n += len(lines)
        steps.append({"id": len(steps) + 1, "do": "talk", "way": way, "who": who, "again": True, "instructions": told(who, when, day, kept), "shots": SHOTS[who], "lines": [l[2] for l in lines], "nepali": [l[1] for l in lines],
                      "with": [" ".join(x for x in (l[3], f"({MOVE[l[4]][0].upper()}{MOVE[l[4]][1:]}.)" if way == "b" or l[4] == "easy" else "") if x) for l in lines]})
(here / "cases-2.json").write_text(json.dumps({"questions": n, "steps": steps}, ensure_ascii=False, indent=1) + "\n"); print(n, "questions")
