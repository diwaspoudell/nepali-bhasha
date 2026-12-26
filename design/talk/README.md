# Free talk

The people in the app make up what they say. A model on the phone writes each reply from what was just said and what was said before. A scene becomes a place and a goal for the learner, not a list of turns. No cloud.

**State: it's in the app on the branch `free-talk`, behind "Just talk". Not on TestFlight, and never yet run on a real iPhone.**

## Everybody is an agent

One model on the phone plays them all, one at a time. Their instructions and memories are kept apart.

| Agent | Knows | Does |
| --- | --- | --- |
| **Aama**, **Buwa** (`people.json`) | who they are for good, what's on their mind these days, a day of their own that the model thinks up once a day, what the learner told them and what they told the learner, and what the other one passed on | begins the talk, answers, and after it notes at most five things |
| **The teacher**, never seen | the last turns, what the learner can do, words that are new | every second turn one small aim ("ask about yesterday"). The person follows it only if it fits |
| **The judge** (`JUDGE.md`) | the finished talk, not what the phone thought | marks each reply. A person's mark always wins over the judge's |

What was told to one stays with that one, unless they'd mention it at home: then it goes on the family's list with where it came from. The learner sees all of it and can wipe it. No agent starts a talk by itself or sends anything. All that isn't an answer runs while somebody speaks or after the talk.

## How an answer comes about

1. In English: what did they mean, and what would I say? The whole talk is kept in English beside the Nepali, because the model thinks better there.
2. In Nepali, up to three ways, with the ten nearest things family says in front (`phrases.txt`, **unchecked**).
3. The check throws out what's wrong. It only ever rejects, it never writes. Among the rest the model picks.

| Part | Where |
| --- | --- |
| The agents | `tools/talk/agent.py`, in the app `Core/…/Household.swift` |
| An answer | `tools/talk/two.py`, `free.py`, in the app `Talk.swift`, `FreeTalk.swift` |
| What's wrong with a reply: words that don't exist, Hindi, the wrong form of address, an order for something later, a repeat | `tools/talk/check.py`, `words.py`. English words are normal at home: `english.py` tells them from made-up ones |
| Do they copy the examples? Run before each build | `tools/talk/copies.py` |
| Everything the app gets from here | `tools/talk/export.py`, and the tests hold the app to it |
| Talks tried so far | `tries/` |

## What a talk is judged on

One verdict per reply, by someone who grew up with Nepali or, until then, by a reader who didn't build it:

1. **understood**: it answers what was meant
2. **fits**: it makes sense after everything said so far
3. **natural**: someone's mother or father could say exactly this
4. **address**: the right form for this pair of people, all the way through
5. **no repeat**: no question asked twice, no fact told twice
6. **teaches**: for a learner who is stuck or slips, it helps without stopping the talk

## Bans

Nobody says नमस्ते to people they live with. Nobody keeps asking when someone is coming. The same goes for other stock questions and textbook politeness.

## Try it

`python3 tools/talk/serve.py <gemma-4-E4B.gguf> 8101`, then one visit: `python3 tools/talk/agent.py home.json aama 2026-12-26T19:10 "आमा, म आइपुगेँ।"`. Again with the same file and a later day is the next visit. The word list is made by `lexicon.py`.
