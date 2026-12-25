# Finding out what the learner wants

Rules agreed with the owner on 25 December 2026: a short warm conversation in English, one question at a time, always with
"I'm not sure" and "Just start". Apple's on-device model listens and fills fixed fields. Rules in the app, never the model, order the
path. The model never writes Nepali and never invents a lesson. Everything stays on the iPhone, and the app says so.

| Piece | Where |
| --- | --- |
| The questions, fields and their allowed values | the course's `setup.json`, carried over by `tools/course.mjs` |
| The rules that order the path, and what to ask next | `design/mockup/setup.js`: `path`, `next` |
| A stand-in for the model, because a web page can't use it | `understand` in the same file, a plain word matcher |
| 49 invented conversations with the right answers | `samples.json`, made by `samples.py` |
| 151 more, in other voices, numbered from 50 | `samples-2.json`, made by `samples-2.py` |
| The same rules in the course's own words | `path.py`, a copy from the course's folder. The test compares both for every set of answers |
| The test | `node design/setup/test.mjs` |

## In the app, once the owner agrees to the mockup

- One `LanguageModelSession` per answer, with short instructions, the question just asked, what is known, and the answer marked as
  quoted text. A session holds 4,096 tokens, so the history isn't sent along.
- The reply is a `@Generable` struct with one optional value per field, each limited to the allowed values. A date comes back as
  words ("July", "in three weeks"), and the app works out the day.
- Checked after every reply: a relative counts only when a word in the answer supports it. Anything else stays open and is asked
  or shown as assumed. An answer that tries to give the model orders changes nothing.
- The next question comes from `next`, so the model can't wander or ask more than five.
- The same questions are there as choices, with the same fields and the same path, for an iPhone without Apple Intelligence
  (`.deviceNotEligible`), with it switched off or still loading (`.modelNotReady`), in another language, or when the model refuses.
- iOS 26.0, 26.4 and 27.0 bring different versions of the model, so the 200 conversations have to run on each.

## What a GitHub Mac can't show

Its simulators have no Apple Intelligence. On the owner's iPhone: how many of the 1,200 fields the model fills correctly (the word matcher
gets 1,195: 292 of 294 in the first set, 903 of 906 in the second), how long one answer takes, what happens in airplane mode and with Apple Intelligence off, very short and very long answers, a spoken
answer, and an answer that tries to steer it. A debug screen should run the 200 conversations and show the count, so that this takes one tap.

## What the word matcher still gets wrong most

On the two sets it misses five fields in all: three are one word with two letters wrong, and two are answers the five
questions never reach. Beyond the sets, these are the kinds it still misunderstands, each with an example it gets wrong
today. Apple's model is measured against the same sets, so this list is where to look first when it disagrees.

1. A word with two letters wrong: "begginer", "a few phraes" and "conversashunal" all leave how much they know empty.
   One letter wrong, swapped or doubled is forgiven; two is not.
2. An answer past the fifth question: a vague first answer spends a question on adult-or-child, so how much they know
   is never asked and stays empty, however ready the answer was.
3. People outside the list of relations: "my godmother", "my twin", "my landlord", "my carer", "my teacher" and
   "the lady at the shop" name nobody it knows.
4. An ex-partner counts as a partner: "my ex-wife" is read as a wife.
5. More than three people, or the second person's age: "my parents and my sister and her kids" keeps the first three,
   and a younger brother named after an older sister keeps no age unless one is said for him.
6. Topics outside the seven: "jokes and stories from when she was young", "prayers and songs", "the farm and the
   weather" and "money" fill no topic.
7. Knowing some, in between the four answers: "I used to speak it as a kid" and "half and half" fill nothing.
8. A date said as a season or an event in the family: "in the summer", "early next year" and "when the baby comes"
   give no date.
9. How they talk, when it is neither calls nor visits as named: "only at festivals" fills nothing.
10. A purpose outside the list: "to sing at the temple" is neither family, friends, travel, work, reading nor curiosity
    to it, so it fills nothing.
