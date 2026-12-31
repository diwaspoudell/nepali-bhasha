"""Does the answer answer? By rule, in English, before it's said in Nepali. For the kinds of miss that came most often when Amuse marked 210 answers.
Asked itself, the big model finds 4 in 10 of its own misses and takes 1 in 8 good answers for one, so it isn't asked.
python3 tools/talk/answers.py <file>: a list of {"means", "en", "fits"}, and how many of the misses are found and how many good ones stopped."""
import json, re, sys

I = re.I
ASKS = re.compile(r"^(?:(?:and|so|but|aama|buwa|ma|dad),? )*(?:did|do|does|are|is|was|were|can|could|shall|should|will|would|have|has|had|want)\b.*\?", I)
SAYS = re.compile(r"\b(?:yes|no|not|nothing|never|of course|sure|maybe|perhaps|probably|okay|alright|let's|already|\w+n't)\b|^(?:i|you|he|she|it|they|we|aama|buwa|\w+) (?:do|did|does|will|can|am|is|are|was|were|has|have|remember|forgot|heard|know|knows|like|want|think|went|ate|said|came|called)\b", I)
WHO, PERSON = re.compile(r"^who\b", I), re.compile(r"\b(?:I|me|you|we|us|nobody|somebody|someone|(?:my|your|our|the|a) (?:\w+ )?(?:brother|sister|friend|neighbour|neighbor|uncle|aunt|child|man|woman|father|mother|boy|girl|son|daughter)|don't know|do not know|[A-Z][a-z]+)\b(?! ?$)")
ORDER = re.compile(r"^(?:please|can you|could you|will you|i want the)\b", I); WANTS = re.compile(r"^(?:shall|should|do you want|want)\b", I); TOLD = re.compile(r"^(?:what|when|where|who|how|why|did|do|are|is|tell)\b", I); BACK = re.compile(r"^(?:please )?(?:close|open|speak|say|put|give|tell|wait|bring|turn|wake)\b", I)
PLACES = {"Gorkha", "Pokhara", "Kathmandu", "Nepal", "That", "This", "The", "It", "In", "There"}
STORY = re.compile(r"^(?:In Gorkha|When I was|My (?:feet|foot|leg|radio|sister|friend|brother)|Hari and I|I (?:walked|played|used to|taught|married|grew))\b")

EMPTY = re.compile(r"\b(?:what else|anything else|now what|and then what|so what)\?", I)

# "Does he play chess too?" isn't answered with "no, not yet", and an offer to wash the pot not with "What are you doing today?". Both from the talks of 31 December, read by Amuse.
HABIT, YET = re.compile(r"^(?:(?:and|so|but|aama|buwa),? )*(?:do|does|will|would|can)\b.*\?", I), re.compile(r"^(?:no,? )?not yet\b[.!]?$", I); STOCK = re.compile(r"^(?:so,? )?what (?:are|were) you (?:doing|up to)(?: now| today)?\?$", I)

HINTS = {"not yet": "Not \"not yet\": say yes or no with their own verb, \"No, he doesn't play\".", "what else": "Not \"what else?\": ask about the very thing they told you.", "yes or no": "They asked whether it's so: begin with yes or no.", "a question back": "They asked you something. Answer it, don't ask it back.", "who": "They asked who: name the person.", "an order back": "They asked you to do it. Say that you will.", "another story": "That's a story of your own. Say something to what they just told you."}


def miss(means, english):
    """What's missing in the answer, or nothing."""
    first = re.split(r"(?<=[.?!])\s", english.strip())[0]
    if EMPTY.search(english) or STOCK.search(english.strip()) and "?" not in means and len(means.split()) > 2: return "what else"
    if HABIT.search(means) and YET.search(english.strip()): return "not yet"
    if ORDER.search(means) and BACK.search(english) and not english.split(".")[0].endswith("?"): return "an order back"
    if ASKS.search(means) and not SAYS.search(first): return "yes or no"
    if "?" in means and re.fullmatch(r"[^.?!]+\?", english.strip()) and not WANTS.search(means): return "a question back"
    if WHO.search(means) and not [p for p in PERSON.findall(english) if p not in PLACES]: return "who"
    if "?" not in means and not TOLD.search(means) and STORY.search(english): return "another story"
    return ""

# For the app: the same rules, and what each finds in a few pairs.
RULES = {k: v.pattern for k, v in (("asks", ASKS), ("says", SAYS), ("who", WHO), ("person", PERSON), ("order", ORDER), ("back", BACK), ("wants", WANTS), ("told", TOLD), ("story", STORY), ("empty", EMPTY), ("habit", HABIT), ("yet", YET), ("stock", STOCK))}


if __name__ == "__main__":
    d = json.load(open(sys.argv[1], encoding="utf-8")); sets = sorted({x.get("set", "") for x in d})
    for s in sets:
        e = [x for x in d if x.get("set", "") == s]; h = [(x, miss(x["means"], x["en"])) for x in e]; h = [(x, m) for x, m in h if m]
        print(s, "| misses found", sum(not x["fits"] for x, _ in h), "of", sum(not x["fits"] for x in e), "| good ones stopped", sum(x["fits"] for x, _ in h), "of", sum(x["fits"] for x in e))
        if "-v" in sys.argv:
            for x, m in h: print("  ", "good" if x["fits"] else "miss", "|", m, "|", x["means"], "|", x["en"])
