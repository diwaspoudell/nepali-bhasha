"""Does the Nepali say what the English does? The model decides in English what to answer and then writes it in Nepali, and sometimes that's something else: "I'll clean it right away" came out as म सिकाउँछु, I'll teach.
In twelve whole talks (1 January 2027, 72 answers, marked blind) the English fitted 70 times and the Nepali said the same only 53 times. How alike the two are as sentence vectors doesn't tell: right and wrong lines lie on top of each other.
So these are few, plain rules, for what went wrong there more than once. On those 72 lines they made 47 good answers 57, on 72 fresh ones 43 became 45 with all checks together: they catch a slip, they don't teach the model Nepali. Don't grow this list. [what the English has, what the Nepali then needs, what's wrong] and the other way round."""
import re

NEEDS = [[r"^(?:(?:yes|no|okay|ok|sure|good|then|well|come),? )*let's\b", r"ौ[ँं]|औ[ँं]|ऊँ|उँ(?= |[।,?!]|$)", "let's"],
         [r"^(?:(?:yes|no|okay|ok|sure|good|then|well|wait),? )*let me\b", r"ौ[ँं]|औ[ँं]|छु|ँ(?= |[।,?!]|$)|दे|दिऊ", "let me"],
         [r"\b(?:maybe|perhaps|probably|might)\b", r"होला|होलान्|सा?श?ायद|(?:्ला|उला|ौला|ेला|इला|िएला)(?= |[।,!?]|$)|सक्छ|कि[।?]?$", "maybe"]]
ONLY = [[r"सिक(?:ाउ|ाइ)", r"\b(?:teach|taught|show|learn|train)", "teaches"],
        [r"सानो सानो", r"\b(?:small|little|tiny|slow|bit)", "small small"],
        [r"सधैं|सधैँ", r"\b(?:always|every|all|never|forever|usual|often|still|common|each|daily|same|again)", "always"],
        [r"पक्कै", r"\b(?:sure|surely|definitely|of course|certainly|must|yes|really|promise|bet|will|absolutely)", "surely"],
        [r"(?:^|[ ,])कहाँ(?= |[?।]|$)", r"\b(?:where|how can|how could|how come|anywhere|no way|what place)\b", "where"],
        [r"(?:^|[ ,])(?:कहिले)(?= |[?।]|$)", r"\b(?:when|ever|never|what time|sometimes|how long)\b", "when"],
        [r"(?:^|[ ,])(?:कसले|कसलाई|कसको)(?= |[?।]|$)", r"\b(?:who|whom|whose|anyone|nobody|no one)\b", "who"]]


def other(ne, en):
    """What the Nepali says that the English doesn't, or the other way round; nothing when no rule speaks."""
    if not ne or not en: return ""
    e = en.replace("’", "'").lower()
    for a, b, t in NEEDS:
        if re.search(a, e) and not re.search(b, ne): return "no " + t
    return next((t for a, b, t in ONLY if re.search(a, ne) and not re.search(b, e)), "")


# [Nepali, English]: the lines the rules were made for, and ones they have to leave alone. Ours and the model's, none of them anybody's real talk.
TRIED = [["म सिकाउँछु नि।", "I'll clean it right away."], ["म सिकाउँछु तिमीलाई।", "I'll fix it for you."], ["पछि सिकाउँछु तिमीलाई।", "I will teach you later."], ["कहाँ थियो त्यो?", "Was it near the gate?"], ["कहाँ राख्यौ?", "Where did you put it?"],
         ["सानो सानो गर।", "Be careful with the wheel."], ["सानो सानो काट है।", "Cut it into small pieces."], ["खेल्नु नि।", "Sure, let's play."], ["फेरि खेलौँ न।", "Yes, let's play again."], ["जाऊँ न त।", "Let's go, then."], ["हेर त, कस्तो छ?", "Let's look at it."],
         ["हेरौँ न।", "Let me see it."], ["म पहिले हेर्छु।", "Let me check it first."], ["हेर त, कस्तो भयो?", "Let me see it."], ["तिमी सधैं आऊ है।", "Come when you are ready."], ["सधैं यस्तै हो।", "It's always like that."], ["फिल्टर पक्कै सफा गर्नुपर्छ।", "Maybe the filter needs cleaning."],
         ["फिल्टर सफा गर्नु पर्छ होला।", "Maybe the filter needs cleaning."], ["छ नि, पक्कै छ।", "Yes, there is one."], ["कसले भन्यो?", "Who told you?"], ["कहिले आयौ?", "Did you come by bus?"], ["", "I'll fix it."]]
