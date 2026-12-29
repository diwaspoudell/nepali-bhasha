# How an answer comes about: four ways compared, 28 December

The owner: "give context as needed relevant to the conversation dont pre-feed the answers." Thirty new lines (`tools/mac/lines-3.txt`), four talks, Gemma 4 E4B on the four cores of a small server.
Times are for comparing only, a phone's are others. Fits and natural: read by Claude, who built it, not blind. Amuse then marked all 90 blind, strictly: the last two columns.

| Way | In front of the model | Before the first answer | Half of the answers within | Fits, by Claude | Natural, by Claude | Fits, blind | Natural, blind |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Today (`ORDER=enm`, `arms with everything in front`) | who they are, all their life and memories, 60 phrases, 10 worked examples, near phrases beside each line | 30.3 s | 5.0 s | about 26 | about 19 | 26 | 12 |
| Nepali first (`ORDER=nem`) | who they are; beside a line only the memories it brings up | 6.1 s | 3.0 s | about 21 | about 15 | 18 | 14 |
| English first, no phrases (`ORDER=enm STYLE=0 BANK=0 SHOWS=0`) | the same | 6.5 s | 3.8 s | stopped after 21 lines, stiff | |  |  |
| **Thought in English, said by our small model (`ORDER=e`)** | the same | 3.5 s | 1.8 s | about 24 | about 21 | 23 | 11 |

**Blind, the three are level, and none is good: four in ten sound like home.** Claude's own count was far too kind. What's sure is the time.
What else it shows: left without examples, Gemma's own Nepali gets stiff, so the phrases did something. Our small model learned that from real talk instead, and it doesn't have to be told each time. It's also the quickest, because English needs fewer pieces than Devanagari.
It costs a second model on the phone (about 210 MB) and one for the meaning of lines (165 MB).
Still weak: flat answers of the father, "Let me see that for you" word for word, and a question where nothing is remembered.

## Finding a memory (`tools/talk/memory.py find`)

30 memories, 34 lines, 23 of them bring up one: the right one comes first 20 times, a wrong one never, 3 are missed. Of 11 lines that bring up nothing, one gets something. A search takes 40 ms on the server.
By words alone it was 15 of 23, by meaning alone 17. The lines are Claude's and the floor was set on them, so the count that matters is on the lines Amuse wrote (026), which mostly need a leap ("the battery is running out" for the charger left at the office):
of 32 lines the right memory came for 12, a wrong one for 5, none for 15. Of 28 that bring up nothing, 8 got something. Nobody ever got a secret that wasn't theirs. Those lines were looked at once, after everything was set. By then the floor had been raised on Amuse's other set.
What a person lived through is kept in English and in Nepali. With English alone the mother's childhood games weren't found.

## The small model after its first 1,112 real lines

`usual.py` picked lines that could be said at home out of 15,294 real ones, the half that listens put them into English, the clumsiest third was left out, and `tune.py` went over them twice beside our own phrases. On 45 answers of Gemma it never saw, more come out whole:
"Spinach, tomatoes, and chillies" was "पाल्काको टमाटरको मरिचको" and is "पाल्तु टमाटर अनि खुर्सानी", "Drink some hot tea then" was "तातो तातो चिया खानु है" and is "तातो चिया पिऊ न" (read by Claude, not blind).
Then 315 single house words beside them ("पालुङ्गो" for spinach, "कम्बल" for blanket). For the phone every number becomes a byte, and Nepali pieces that no known word is made of go. The first cut went by a list that writes ी as ि, so साथी was gone and a third of the sentences changed. Now 35 of 36 sentences come out word for word as before.

## The second blind count (028)

Since the first one: the model writes down first what the learner meant and then its answer (before, an answer often was their own line as a question), such an echo is thrown out, and the small model is the one with the house words. Amuse marked 90 replies, not knowing which way made them, more strictly than the first time:

| | Replies | Fit | Sound like home |
| --- | --- | --- | --- |
| Build 22, on the 30 lines | 30 | 26 | 8 |
| The new way, on the same lines | 30 | 20 | 8 |
| The new way, on 30 others | 30 | 17 | 9 |

**So it's quicker and knows what was said, but it doesn't sound more like home, and it misses the point more often.** What the marks name most: lectures (गर्नुपर्छ), "he" for the father without respect, bookish words (गोप्य, रहस्य, प्रयास). After that count "you should" becomes "do it" in code, people are named, and a secret is "I'll tell nobody". Those changes were looked at on the same lines, so they need a third count on new ones.
What would help most is in the small model: more real lines (job 025), and a better first half, the thought.

## The third blind count (029)

After it: asked to close the window they close it instead of giving the order back, a yes-or-no question gets yes or no first, "nobody told you" only stands beside what somebody could have told them, what they did today is always at hand, "what did I say?" looks through what the learner said, and every sentence is said three ways and the one without a fault is taken. Thirty single lines that the way had not been set on, most of them small ones ("हुन्छ नि।", "माथि को छ?"), marked by Amuse as strictly as before:

| | Replies | Fit | Sound like home | Both |
| --- | --- | --- | --- | --- |
| The way in the next build | 30 | 19 | 10 | 9 |

They're other lines than before, so 8 and 10 can't be held against each other as a gain. The mark of 27 is far off. What misses the point most: a question about something small in the house, where the model takes hold of a memory instead of answering.

## Fourth blind count, 29 December

Thirty fresh lines, one at a time, no talk before them. Build 23 against the version after it, where something of the parent's own life has to fit the question well before the model gets to read it, and a yes comes with its verb.

| | fits | sounds like home | both |
| --- | --- | --- | --- |
| Build 23 | 21 of 30 | 10 of 30 | 10 of 30 |
| Next version | 24 of 30 | 14 of 30 | 14 of 30 |

Marked by the other agent without knowing which was which. Not by a native speaker.
