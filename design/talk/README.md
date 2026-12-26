# Free talk

The people in the app make up what they say. A model on the phone writes each reply from what was just said and what was said before. A scene becomes a place and a goal for the learner, not a list of turns. No cloud.

**State: being tested off the phone. Nothing of this is in the app.**

| Part | Where |
| --- | --- |
| Who talks, what's true for them today, how they address the learner | `people.json` |
| How close family answers each other: the few nearest to what was just said go in front of the talk | `exchanges.txt` (**unchecked**) |
| Writes a reply, looks at it, writes another when it's poor | `tools/talk/free.py` |
| What makes a reply poor: words that don't exist, Hindi, the wrong form of address, a repeat, a third question in a row | `tools/talk/check.py`, `words.py` |
| Fixed places in talks, to compare models and prompts | `tools/talk/points.json` |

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

`python3 tools/talk/serve.py <gemma-4-E4B.gguf> 8101`, then `python3 tools/talk/free.py aama talk.json "आमा, आइपुगेँ।"`. The word list is made by `lexicon.py`.
