# Teaching the phone's model

What the model on the phone still does wrong (marked blind by somebody else, 1 January 2027): it stays vague, gives bare advice, and the talk stops. That's what this is for.

**Does a trained model get back onto the phone?** Yes, tried here on 1 January 2027. Google publishes the phone's weights a second time in a form that can be trained. All 342 tensors that learn are in the phone's file byte for byte (`python3 file.py look`). After 8 steps on four short talks the changed numbers were written into the file, and Google's own runtime gave them the same likelihood as the training did (46 before, 23 after; the training said 49 and 22). Same size, same graph, the part that guesses words ahead stays. What changed is also written as `patch.bin` (1.9 MB after that small try; a real training moves more, and its log says how much), so nobody would have to fetch 3.5 GB again. Google's usual way of converting a tuned model gives a 4.0 to 4.8 GB file without that part, so this way isn't used.

**What it learns from.** Talks written by Gemma 4 31B (Apache 2.0) from scratch: it plays the child and the parent, the parent is asked exactly as in the app, each answer is written four times, `tools/talk/check.py` throws out the faulty ones, the model judges the rest. The first lines are the app's own. Nothing comes from the owner's talks, from recorded people, from Meta's model or from a book. Lines used for marking are kept out (`heldout.json`, fingerprints only), and `test.json` (60 lines written for this) is never learned from.

**What runs:** `g4.ipynb` in Colab on a G4, from top to bottom; it calls `g4.py trial`; `g4.py full` is switched on by hand in cell 5, once the trial has said how long it takes. Another card than a G4 is refused at the start. Every part goes on where it stopped. With Drive connected it's kept in `MyDrive/nepali-g4`. At the end: `numbers.npz` (the new weights), `patch.bin`, `answers.json`, and `sheet.json` with `key.json` for the blind marking against today's model. Only the one who marks nothing opens the key.

| File | |
| --- | --- |
| `talks.py` | writes the talks |
| `learn.py` | the training, in the whole numbers the phone has |
| `file.py` | into the phone's file and back, the patch |
| `g4.py` | all of it, with a small trial first |

Not done yet: a run on a G4, so no time for it is known; the trial says it. And the app can't put the patch on yet (`Supplies` in `Talker.swift`); that comes when the marks say it's better.
