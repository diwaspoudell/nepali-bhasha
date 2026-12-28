# How an answer comes about: four ways compared, 28 December

The owner: "give context as needed relevant to the conversation dont pre-feed the answers." Thirty new lines (`tools/mac/lines-3.txt`), four talks, Gemma 4 E4B on the four cores of a small server.
Times are for comparing only, a phone's are others. Fits and natural: read by Claude, who built it, not blind. Amuse marks them blind (027 on the board of the owner's private place).

| Way | In front of the model | Before the first answer | Half of the answers within | Fits | Natural |
| --- | --- | --- | --- | --- | --- |
| Today (`ORDER=enm`, `arms with everything in front`) | who they are, all their life and memories, 60 phrases, 10 worked examples, near phrases beside each line | 30.3 s | 5.0 s | about 26 | about 19 |
| Nepali first (`ORDER=nem`) | who they are; beside a line only the memories it brings up | 6.1 s | 3.0 s | about 21 | about 15 |
| English first, no phrases (`ORDER=enm STYLE=0 BANK=0 SHOWS=0`) | the same | 6.5 s | 3.8 s | stopped after 21 lines, stiff | |
| **Thought in English, said by our small model (`ORDER=e`)** | the same | 3.5 s | 1.8 s | about 24 | about 21 |

What it shows: left without examples, Gemma's own Nepali gets stiff, so the phrases did something. Our small model learned that from real talk instead, and it doesn't have to be told each time. It's also the quickest, because English needs fewer pieces than Devanagari.
It costs a second model on the phone (about 210 MB) and one for the meaning of lines (165 MB).
Still weak: flat answers of the father, "Let me see that for you" word for word, and a question where nothing is remembered.

## Finding a memory (`tools/talk/memory.py find`)

30 memories, 34 lines, 23 of them bring up one: the right one comes first 20 times, a wrong one never, 3 are missed. Of 11 lines that bring up nothing, one gets something. A search takes 40 ms on the server.
By words alone it was 15 of 23, by meaning alone 17. The lines are Claude's and the floor was set on them, so the count that matters is on the lines Amuse writes (026).
What a person lived through is kept in English and in Nepali. With English alone the mother's childhood games weren't found.
