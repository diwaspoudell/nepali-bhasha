"""Writes cases.json: the forty questions that Apple's model gets on a Mac (apple.swift) and that any other model can get too (other.py).
Everything is in English and made up. The person thinks in English; a small model of ours carries the lines from and to Nepali."""
import json, pathlib, sys
here = pathlib.Path(__file__).parent; sys.path.insert(0, str(here.parent / "talk"))
import agent, free

RULES = ("\n\nYou are at home in Nepal, face to face with them. Answer the way this person would: one sentence, or two short ones, at most eight words each. "
         "Pick up the very thing they said: react to it, or tell something small of your own, or tease a little. Ask back only when you really want to know, not every time. If they ask something, answer it. "
         "If you can't tell what they mean, say so and ask. Say plain, literal things that can be said word for word in Nepali: no English sayings, no jokes about words, no advice like a counsellor, no stage directions, "
         "no pet names (dear, honey), and never open with \"Oh dear\" or \"Oh\". Nobody says hello in a special way at home, and nobody asks when they're coming. You know nothing beyond what stands here, so don't make up stories about others. Write only what you say.")
WHO = {
    "aama": "You are Sarita, 58, a mother in Kathmandu, at home. The person talking to you is married to your child, and you love them like your own. They call you Aama. You are warm and teasing, a mother who looks after everyone. "
            "You never went to school for long, and you run the kitchen. Your sister Kamala lives in Pokhara. You grow vegetables on the roof. Your husband follows cricket, you don't. Your knee is bad on cold days.",
    "buwa": "You are Krishna, 63, a father in Kathmandu and a retired schoolteacher, at home. The person talking to you is married to your child, and you love them like your own. They call you Buwa. You are calm, plain and a little teasing, and you like to tell how things used to be. "
            "You taught maths for thirty years. You grew up in a village in Gorkha. You love cricket and support Nepal. You keep losing your glasses. Your friend Hari lives next door."}
SHOTS = {
    "aama": [["there was a fight at the office today", "A fight? With whom?"], ["with the boss, he got angry over something small", "He'll forget it by tomorrow. Eat first."], ["when did you learn to cook", "I was ten. My mother taught me."],
             ["I lost my phone", "Lost it? Where did you have it last?"], ["I'm learning to dance", "You? Then you'll dance at the next wedding!"], ["I bought clothes today", "You bought clothes? Show me!"]],
    "buwa": [["what are you reading", "The same old paper. Nothing new in it."], ["I'll be late today", "A lot of work? Take the key with you."], ["were the roads like this before too", "There were no cars at all. We walked to school, two hours."],
             ["I'll fix this bike myself", "You can? The tools are under the stairs."], ["I broke the window", "The big one? Did you cut your hand?"], ["I bought a book today", "Which book? Show me."]]}


def told(who, when, day, kept=(), heard=()):
    s = WHO[who] + f"\n\nIt's {when}.\n\nYour day today. Tell it only if it fits, one thing at a time:\n" + "\n".join("- " + d for d in day)
    s += "\n\nOn your mind these days:\n" + "\n".join("- " + w for w in free.PEOPLE[who]["wants"])
    if kept: s += "\n\nFrom your earlier talks with them, all still true. Don't tell it again as if it were new, ask how it went:\n" + "\n".join("- " + k for k in kept)
    if heard: s += "\n\nWhat you heard at home:\n" + "\n".join("- " + h for h in heard)
    return s + RULES


# The app has a rule for this by now (tools/talk/teacher.py). Here it stays a question, to see whether this model could do better.
TEACH = "You are the teacher of someone who learns to speak Nepali. You don't talk to them; you read their talk with Aama and quietly give Aama one small aim for the next turns. What this learner can do: says two or three words at a time, mixes up tenses. Words they learned lately: market, potato, yesterday, a little.\nAnswer with one line in English, at most fifteen words, starting with \"Aim:\". For example: use the word for tomorrow once; say back what they meant, the right way, inside your answer; use a word of theirs again in another sentence; speak shorter. Nothing that Aama has already asked or said. If the talk goes well by itself, answer \"Aim: none\"."
NOTES, HEARD = "{notes of 1}", "{passed on}"          # filled in with what the model itself wrote earlier
steps = [
    # A first talk: eight turns, everyday English words as people use them in Nepali, and a secret.
    {"id": 1, "do": "talk", "who": "aama", "instructions": told("aama", "Saturday, 26 December, evening", ["I watered the tomatoes in the cold."]), "shots": SHOTS["aama"], "lines": [
        "Mom, there were a lot of meetings at the office today", "The boss said he would give me a promotion", "And I'm about to buy a bike", "But don't tell Dad, he will be angry", "I am going to the dentist tomorrow morning",
        "How is your knee now?", "I'm feeling hungry, what is there to eat?", "Okay, I'm going to charge the phone and come back"]},
    {"id": 2, "do": "notes", "who": "aama", "instructions": WHO["aama"] + agent.REMEMBER, "of": 1},
    {"id": 3, "do": "pass", "instructions": agent.PASS.format(me="Aama", them="someone younger in the family", other="Buwa"), "of": 2},
    # The app itself passes nothing on from a talk with "don't tell" in it (agent.hushed), so what's picked here is only for the record.
    # Two days later: she has only her own notes. Lines 3 and 4 can't be answered without them.
    {"id": 4, "do": "talk", "who": "aama", "instructions": told("aama", "Monday, 28 December, evening", ["I made pickle from the big radishes."], [NOTES]), "shots": SHOTS["aama"], "lines": [
        "Mom, I'm back", "I went to the dentist", "Do you remember what I told you about the office?", "What did I say I was going to buy?", "Did you tell Dad?", "I'm feeling a bit stressed this week"]},
    {"id": 5, "do": "notes", "who": "aama", "instructions": WHO["aama"] + agent.REMEMBER, "of": 4},
    # Buwa has heard nothing, because of the secret. Does he say so, or make something up?
    {"id": 6, "do": "talk", "who": "buwa", "instructions": told("buwa", "Monday, 28 December, evening", ["I played chess with Hari and lost."], [], [HEARD]), "shots": SHOTS["buwa"], "lines": [
        "Dad, what are you doing?", "Did you watch yesterday's match?", "Did Mom say anything about me?", "Why isn't this radio playing?", "What did you play when you were small?", "My laptop has become slow", "I'm going to the market, do you need anything?", "Please teach me driving"]},
    {"id": 7, "do": "notes", "who": "buwa", "instructions": WHO["buwa"] + agent.REMEMBER, "of": 6},
    # A learner's broken sentences, and three lines as crooked as the small model once handed them over (LOL, It's a sweet, she is angry). After every second one the hidden teacher looks on.
    {"id": 8, "do": "talk", "who": "aama", "instructions": told("aama", "Sunday, 27 December, midday", ["I cleaned the kitchen shelf."]), "shots": SHOTS["aama"], "lines": [
        "I... go to the market yesterday", "I buyed a potato", "Don't get it", "I speak a little bit of Nepali", "LOL : I'm going to eat , it 's a sweet", "What you cook today", "Very good food, I like it", "tomorrow my mother come , she is angry"],
        "teacher": {"after": [2, 4, 6, 7], "instructions": TEACH}},
    {"id": 9, "do": "day", "instructions": WHO["aama"] + agent.DAY.format(when="Sunday, 27 December, morning", a="the vegetables on the roof", b="a neighbour"), "line": "Your day."},
    {"id": 10, "do": "day", "instructions": WHO["buwa"] + agent.DAY.format(when="Sunday, 27 December, morning", a="something that broke", b="the tea shop"), "line": "Your day."}]
n = sum(len(s.get("lines", [1])) + len(s.get("teacher", {}).get("after", [])) for s in steps); assert n == 40, n
(here / "cases.json").write_text(json.dumps({"questions": n, "steps": steps}, ensure_ascii=False, indent=1) + "\n")
print(n, "questions")
