# Going by the meaning

The owner tried build 20 on a real iPhone on 25 December, in fluent Nepali: it didn't understand, and wanted exact replies. That's how it was built: `Catching.judge` asks which of our own 19 lines was said, and anything else is nothing.
This plan changes that. It comes before everything else. No screen until the numbers are there, no upload without the owner's yes.

## How a turn will go

1. **Write down what was said.** AI4Bharat's model can do that already, it was never asked to: the likeliest piece of each moment, put together (`Catching.Trace` gets `said`). Nothing new to download, nothing leaves the phone.
2. **Judge what was meant.** Each turn lists the kinds of answer that make sense, for "Have you eaten?": yes, not yet, later, asks back. A kind is found in two ways, and one is enough:
   - **by words**: ideas (eat, not, later, enough, tasty…), each with the stems it can be said with, and a short rule for each turn. This holds for wordings nobody wrote down before
   - **by sound**: the many known ways of saying it, compared with the recording as the 19 lines are today. This catches short answers that the model spells wrongly
3. **The person reacts to what was meant**, see below. Three things can happen, and never "wrong":
   - *Understood*: they answer to that kind, and it goes on.
   - *Heard, but not understood*: Nepali was said and we can't place it. **It goes on all the same.** They say ए। or हुन्छ।, and the app shows small what it heard. The record says nothing, neither good nor bad.
   - *Hardly heard*: only then do they ask again, as people do, once. After that it goes on.
4. **The suggested line is help**, for whoever asks for it. An answer in someone's own words, of any kind that fits, counts as "alone" for what the turn is about. The camera and the silent answers stay.

## What they say to each kind

Only lines that exist, spoken by the same person. Where one is missing it's listed here, needs its source like every line, and the owner sees them together.

| They ask | Meant | They say |
| --- | --- | --- |
| खाना खायौ? | yes | हुन्छ। |
| | not yet, later | ल, खाना खाऊ। (there, in her voice; his is to be recorded) |
| | asks back | **missing**: "yes, I've eaten" from an elder |
| सन्चै छौ? | fine | ए। |
| | not well | **missing**: "oh, what happened?" from an elder. के भयो? is in the course |
| | asks back | सन्चै छु। |
| आज धेरै काम छ? | yes, no | ए। |
| अरू खान्छौ? | full | goes on to अलिकति त खाऊ! |
| | yes, a little | skips that turn: she got what she wanted |
| कस्तो छ? पिरो छ? | tasty | goes on, glad |
| | hot, not hot | ए। हुन्छ, हुन्छ। |
| anything | heard, not placed | ए। |

## The microphone

Found in the code, not yet on a phone: build 20 gives up on quiet voices. Below a loudness that someone reaches easily when they hold the phone away, it stops after 4 seconds even in the middle of a sentence, and a little below that it says nobody spoke. It also ends every
sentence at 7 seconds. The iPhone's microphone is set to a mode that makes everything quieter. So: loudness is judged against the room and not against a fixed number, the model itself says whether anyone spoke, up to 15 seconds, and a pause for thought is no end.
A page for testers shows for each answer how loud it was, how long, and what was written down. Then one try on the owner's iPhone tells "heard nothing" from "heard something else".

## How we'll know

- `heard.json` comes from Amuse, from podcasts, interviews and other people's writing. Nobody who writes the rules looks at it before the numbers are out, and after that it's split: one half to learn from, the other stays closed.
- Said by computer voices that the matching wasn't tuned on, and by real people wherever such a recording exists. Quiet, and with voices behind.
- **Wanted before a screen changes**: of the answers that fit, at least 90 in 100 understood, the right kind in 85 of 100. Of what doesn't fit, at most 10 in 100 taken for an answer. And in all cases a fluent speaker reaches the end of every scene.

## What came out, 25 December

Understood of answers the rules had never seen: 85 of 100 in the first set, 88 in the second, said by computer voices in a quiet room (95 as written words). The kind was right in 77 and 78, and 5 or 6 of 100 were taken though they make no sense. **The mark of 90 and 85 was missed both times.**
Most misses are the listening's spelling: single short words (हेलो as एलु), अँ glued to the next word, a first letter lost. So two things hold the rest: a word that's nearly right counts, and what can't be placed goes on all the same, so a fluent speaker reaches the end of every scene (tested).
Both sets have since been used to improve the rules. The next test is real voices.

## Looked at and left

| Way | Size, licence | Why not, or not yet |
| --- | --- | --- |
| A small meaning model (multilingual-e5-small) | 118 MB, MIT | On the written words alone it understood 58 of 100 when 5 of 100 wrong ones got through. The word rules do better. It may help later with longer talk, cut down to Nepali letters |
| A bigger one (LaBSE) | about 470 MB, Apache 2.0 | Too big for a phone app next to the listening. Not tried |
| Translate, then Apple's model | | As far as we know Apple's translation has no Nepali, and its model has none. Our own translator is being tested for something else, and would add seconds to every answer |
