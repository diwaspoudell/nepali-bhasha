# The scenes in the app, read by someone who didn't build them

Reviewed on the `scenes-app` branch at `8626951`: `App/Scenes`, the views around them, `Playthrough`, `Standing`,
`StandingWords`, `Family`, `Store`, against `design/scenes/stage.js` and `design/scenes/play.js`.
No repairs, as asked. Each finding says how to make it happen, or that it is only from reading.
No Mac was used: the Swift was read, the rules were also run through `stage.js` in node where that shows the same thing,
and `node tools/check.mjs` was run (below). Nothing here was played on a simulator or a real iPhone.

## The worst first

| # | Where | What a learner would notice | How to make it happen | How sure |
| --- | --- | --- | --- | --- |
| 1 | `App/Scenes/Playing.swift:45`, `:84` | Backgrounding the app while someone is speaking (not while it listens) can end with the app switched to silent answers and saying "The microphone doesn't answer, so you answer silently." — although the microphone is fine. The same for a phone call that arrives while a line is spoken. | Start a scene, wait until she is speaking, leave the app for a few seconds, come back. `rest()` only holds the turn when the panel is already `.listening`; during speech nothing is held, the turn moves on, the microphone is opened while the app is away or the call has it, `hear` gives back nil, and nil is read as a dead microphone: silent mode plus that sentence. | Reading. The path is plain in the code; whether iOS gives nil or an empty recording in each case needs a real iPhone. |
| 2 | `App/Scenes/Playing.swift:93`, `App/Services/Player.swift:18` | Tapping "I can't talk now" (or back) while she is speaking cuts her line off in the middle. The scene then goes on as if it had been heard, so the meaning question can mark them as not following something they never got to hear. | The mute button stands from the first turn on, also while she speaks. `toggleMute` sets `Player.isDiscreet`, whose `didSet` stops the player at once. The spoken line's wait is by the clock, so nothing notices it was cut. | Reading. |
| 3 | `Core/Sources/NepaliCore/Standing.swift:33`, `:44`, `StandingWords.swift:22`, `:44` | "On your own, with different people" and "It worked with someone new, so it's yours" can be said when both times were the same person: hello said alone in the first visit and alone in "He puts the paper down" is the father both times, and it already counts as level 4. `places` holds scene names, not people, and the first visit is a place of its own. | Run through `stage.js`, which has the same rule: note `namaste` alone in `first`, then alone in `paper` — level 4, places `[first, paper]`. In the app: answer hello alone on the first visit, then alone in the paper scene, and read the ending and the "What you can do" row. | Run in node against `stage.js`; the Swift is the same rule, read line by line. |
| 4 | `App/NepaliBhashaApp.swift:22` | On the first visit there is no way out. Every later scene has the cross; the first visit has none, so someone who opened the app by mistake, or whose child grabbed the phone, can only kill the app. What they answered is kept, and the visit starts again from the top next time, with the old answers still in the record. | Open the app as someone new. `leave` is nil until `hasVisited`. | Reading. |
| 5 | `Core/Sources/NepaliCore/Standing.swift:84`, `StandingWords.swift:22` | "Silently. I haven't heard you say it yet" can stand for an ability where the learner has in fact said a line aloud. Build "okay" silently and say "full" aloud with help at dinner: the offer ability is level 2, `isQuiet` is true because one of its lines was built, and the row claims nobody has heard them. | Run through `stage.js`: note `okay` built and `full` helped, both in `dinner` — level 2, quiet true. In the app the same two answers at dinner, then read "What you can do". | Run in node; Swift read. |
| 6 | `Core/Sources/NepaliCore/Playthrough.swift:190` and `Standing.swift:70` | "Sit down with him again… Nothing you can do already gets lost" is not quite true: two slips on a line in the repeated visit bring it down from alone to with-help. That may be the right rule, but the sentence promises otherwise. | Say hello alone in a scene, take the visit again from "You", answer hello with another line twice. `slip` twice sets `said` back to 1. Checked in node: level 3 becomes 2. | Run in node; Swift read. |
| 7 | `design/scenes/scenes.js:52` (and the exported `scenes.json`) | The child scene is introduced as "Their granddaughter, eight" — a relation nobody was asked about, in an app that never assumes who someone is. For a learner whose child it is, or a niece, the first line about her is wrong, and there is nowhere to correct it: the child scene never asks, and "Your people" has only the woman and the man. | Read the home page when the child scene is offered. | Reading. |
| 8 | `App/Views/NamePicker.swift:50`, `App/Scenes/SceneView.swift:123` | A blind learner choosing what they call someone hears only the romanisation of each word ("bajai"), not what it means ("your father's mother"), although the meaning stands on the button for everyone else. The label replaces the whole button. | VoiceOver on, first tea or paper scene, swipe through the words. | Reading; not heard on a device. |
| 9 | `App/Scenes/SceneView.swift` throughout | Nothing is announced to VoiceOver when the screen changes: their line arriving, listening starting, the whisper appearing, the camera finding something. Focus stays where the pressed button was. A blind learner has to go looking after every tap, and "Listening" / "One moment" are only text. There is no announcement, no focus move, and no language set on the Nepali text, so VoiceOver reads it with the English voice. | VoiceOver on, play a scene. Searched: no `accessibilityAnnouncement`, focus or language anywhere in `App`. | Reading and searching; not heard on a device. |
| 10 | `App/Services/Store.swift:9`, `:12`, `:34` | The learner's own voice shapes from the first version are still kept in `learner.json` and written back on every save, although nothing reads them any more (`voice` and `hearings` have no reader left in `App`). Someone's voice, kept for no reason, against "private by default" — and it makes every save bigger. | Search `App` for `.voice` and `hearings`: only the decode, the encode and the declarations. A build-18 save carries them in, and they stay. | Reading and searching. |
| 11 | `Core/Sources/NepaliCore/Playthrough.swift:111` | A silent answer with a typed name that is the same word twice over can't be built: if what they call her is "नमस्ते", the tiles hold one नमस्ते (tiles are de-duplicated), the line needs it twice, and every try counts as another line until someone says it for them. The same for any typed word that repeats a word already in the line. | Type नमस्ते as her word, answer silently in the tea scene. | Reading. Narrow, but it is the typed-name path the question invites. |
| 12 | `App/Services/Planner.swift:21` | The model's scene pick is kept by scene count only. Changing the pace on the home page rebuilds the offers but keeps a pick made for the old pace; if it is still among the allowed three, it stands first although nobody asked again. | Home page, change Relaxed/Steady/Fast, watch whether the scene on top is the model's old pick rather than the rules' first. | Reading. Small: the pick is still one of the allowed scenes. |

## The six points

### 1. Getting stuck

Mostly well guarded, and the guards are where they should be: a refused microphone becomes silent answers with a
sentence that says why (`Playing.swift:84`); a refused or silent camera still offers "Use the tea on the table
instead" (`SceneView.swift:110`); leaving works from choose, build, who, camera and listening, because `leave()`
fails the waiting continuation and stops the ears; "I can't talk now" twice over lands back in talking, with the
half-built answer cleared each time it is entered; noise, silence and slips all end after three tries with someone
saying it for them, so a turn cannot loop for ever. The exceptions are findings 1, 2 and 4 above: backgrounding or a
call during speech, muting during speech, and no way out of the first visit. One more, smaller: while she speaks
there is nothing to press but leave and mute, and no way to hear the line again — the whisper button only exists
once it is the learner's turn, and only when a tip was given.

### 2. Something lost or counted wrongly

Saving is immediate: every note, kin answer, quiet switch and finish goes through `keep` into `Store.family`, which
writes the file atomically. Closing the app in the middle of a scene loses only the turn in progress; the answers
already given stand, and the scene is not counted as seen until it ends (`finish` is what appends it). A helped
answer never counts as alone: a whisper makes it `helped`, and a line whispered earlier in the same scene is
downgraded from `alone` to `second` by `whispered == n`. Against `stage.js` the Swift rules match, including the
numbers; against `play.js` the turn flow matches, with two differences worth naming: the app notes the line actually
said when another fitting line was chosen, where the mockup notes the first wanted line, and the app keeps the
record when the first visit is taken again, where the mockup starts it blank. Both look deliberate. What is counted
in a way the words then overstate is findings 3, 5 and 6. One thing to know rather than a fault: answers from a
scene that was left in the middle count in full, including `places`, so level 4 can be reached in scenes nobody
finished.

### 3. An old save

A build-18 save opens: the new fields (`standing`, `hasVisited`, `kin`, `isQuiet`) all decode as absent with starting
values, and there is already a test that plays the whole first visit on such a file. Nothing answered is asked again
in the questions — `wish.asked` survives, and the questions only come back if it is empty. Two things do come back:
the first visit itself, for everyone, however far they got in the calls, because `hasVisited` starts false and
nothing carries `passed` or `practice` into `standing`; and who the woman and the man are, although build 18 may
already hold `callword` and the wish's lead person. The record is not lost — it is still in the file — but on the
screen a returning learner starts at the beginning and is asked who she is again. Whether that is the intended price
of the new shape is the owner's call; it is not said anywhere in the app.

### 4. Words that promise too much

The accent sentence is there where it belongs ("I go by which line you said. I can't judge your accent." on the
noticed page and in "You"). The overstatements found are findings 3, 5, 6 and 7, plus three smaller ones, all from
reading: "It's been a while since you had to…" counts scenes, not time, so it can be said on the same evening and
withheld after a month away (`StandingWords.swift:37`); "It comes back, and then it's yours" about the open question
promises a return the picker only makes likely (`Playthrough.swift:226`); and "Your voice stays on this iPhone" /
"It stays on this iPhone" sit next to a save file that is not excluded from iOS backup, which the privacy review
already flagged. "You held your own the whole time" for the quick kind needs four of five abilities alone and says
nothing about the fifth; that one reads as judgement rather than fact, but it is the mockup's sentence too.

### 5. What a blind learner hears

Labels are mostly there and mostly good: Leave, the mute pill with its selected trait, tiles with word and
romanisation, the answer being built with a hint, headers on titles, the pace group labelled with the chosen speed
marked, the camera preview labelled, the found word combined. What is missing is movement: findings 8 and 9. Also,
the whisper button's label is the Nepali and the English but not the romanisation, so the one line a blind learner
most needs to repeat is the one they hear least well; and in "What you say" each row is one button whose label runs
Nepali, romanisation, English and "On your own" together, which is long but complete. Order is sane: leave and mute
first, then their line, then the cue, then the answers.

### 6. Leftovers

Named, not deleted, as asked. In the app: `Store.voice` and `hearings` (finding 10); `Trial.swift`, reachable only
through the autopilot's page route, never from a screen a learner can reach; `Finder` and the intents beside the
scenes, which are used by Siri and may be wanted. In Core: `Taxi`, `Dinner`, `Seat`, `Practice` and the old course
rules, which `HANDOFF.md` already says are kept so an old save opens and a later course can come back — but
`Practice` is now only decoded and re-encoded, never read, like the voice shapes. Pictures: every film still in
`App/Resources/Film` is one a scene, the home page or the camera fallback names; nothing spare found. Sounds: the
recordings are the course's, and the line check already counts the unused ones.

## How it was tried

- Read end to end: `Playthrough`, `Standing`, `StandingWords`, `Family`, `Store`, `Playing`, `SceneView`, `Home`,
  `You`, `AboutYou`, `NamePicker`, `Microphone`, `Player`, `Planner`, `Choosing`, and the app's root; compared with
  `stage.js` and `play.js` turn by turn.
- Ran the rules in node through `stage.js` for findings 3, 5 and 6 (the Swift is the same code in another language,
  and `StandingTests` already plays the same learners through both).
- Searched `App` for accessibility announcements, focus and language (none), and for readers of `voice`/`hearings`
  (none).
- `node tools/check.mjs` on this branch: setup, scenes, requests, moments, syntax, json, public-repo scan and lines
  all ok, exit 0.
- Not done, because there is no Mac here: building the app, running the Swift tests, playing a scene on a simulator,
  VoiceOver on a device, backgrounding or a call on a real iPhone. Findings 1, 2, 8 and 9 rest on reading until
  someone does those.
