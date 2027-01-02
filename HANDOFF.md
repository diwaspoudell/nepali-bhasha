# Handoff

Last updated: 1 January 2027. Rules and plan: `AGENTS.md`.

## Working on now

**People are named the way a family does it (31 December 2026).** Nobody is "Mrs. Sharma" or "my nephew": she's शर्मा आन्टी, he's Rohan. Both came from the model, in the small news it makes up for each day and in answers. `tools/talk/called.py` holds the whole rule: what the model is told, what's changed in its English, what's a fault in the Nepali, and respect for an uncle or aunty. A day's news has to have a point (`agent.FLAT` throws out "I saw ..."). `design/talk/life.txt` is now written by hand. Mirrored in `Talk.swift`; the examples are tests on both sides.

**What was behind the misses.** Somebody else read our played talks: 16 of 42 answers, then 11 of 24, didn't answer what was just said. A good part of it was read wrong before it was answered. So the note beside a line now tells the model what the Nepali verb says and English doesn't show: the past said of oneself (`one.PAST`: खाएँ is "I ate", never "I will eat"), and a question about somebody else (`one.about`: लगाउँछ? is he). A question put into English without a question mark is thought up again. `one.FIX` holds what the small model writes and nobody says (हेरचाह गर, व्यस्त, a hanging कि). In a Swift template never write `$1` right before a vowel sign: it takes both for one letter.

**Who does it, and what they want of you (1 January 2027, after 51e6620).** On 82 lines from home that nobody had tuned on, five were turned round ("I'll make tea" read as "you're making tea"). Now the whole line goes into English with who does it, a question is named as one also without its mark (`one.ASKED`), and the endings say "they are the one who does it" ("of themselves" came back as "I tell myself to rest"). Asked for something they do it instead of being busy, offered something they take it (`one.ACTS`). Tried on 40 more lines, read by us only. Next: the same 30 lines answered the old way and the new way, marked blind by somebody else, then the whole app's tests. 51e6620, on `free-talk`, is build 29 on TestFlight since 1 January 2027, 02:42 UTC, for the owner alone, and that yes is used up; this isn't in it. The comparison (049): no better than build 29, 13 of 30 against 14.

**The model on the phone writes its Nepali itself (1 January 2027, on `talk-course`).** Job 050, marked blind, 30 lines: build 29's way 9 answers that fit and sound like home; the phone's own Gemma E4B with a short plain instruction, Nepali included, 20; Gemma 4 26B, too big for a phone, 24. So the long instruction full of don'ts, and the small model that turned its English into Nepali, held it back. Now (`one.DIRECT`, `ORDER=d`): three numbered lines, what they said, the answer in English, the same in Nepali. The small model only steps in when that Nepali has a heavy fault (`FreeTalk.nepali`), or when no Nepali came. `TalkRules.read` takes the two lines after the first in any order and waits for both. `people.json` lost the general rules that the instruction now says. Nepali before English (`ORDER=x`) thinks less and lost in our reading. On 30 fresh lines, marked blind (051): this way 16, the bare instruction without the person 16, build 29's way 6; the talk goes on after 24, 26 and 13 of them. What the marks named and a rule can mend is in `one.FIX` now (मिलाइदिऊ is मिलाइदेऊ, आउछौ is आउँछौ). Next: whole talks, somebody else corrects them (job 052); the whole app's tests, the real model in the app with the time each answer takes, then the owner's yes for an upload.

**Teaching the phone's model on a G4 (1 January 2027, on `talk-course`, ready to start, not run yet).** The owner asked for it, in their own Colab. Six whole talks the new way, marked blind (job 052): 11 of 30 answers fit and sound like home, only 8 leave something to say back; they stay vague. `tools/train/README.md` says how it works: Gemma 4 31B writes and judges talks, the phone's own Gemma learns from them in its own whole numbers, and what it learned is written into the very same file at the same size (tried here: Google's runtime gives the taught answers after it). The owner opens `tools/train/g4.ipynb` in Colab on a G4 and presses Run all: that does the small trial only. Next: read the trial's log and answers, then the full run, then the blind marking of `sheet.json`; only if the new one is better does the app get the patch (`Supplies` in `Talker.swift` can't put one on yet), and an upload needs a new yes.

**Build 29 on the owner's iPhone, and what came of it (1 January 2027, on `train-next`, not in `talk-course` yet because the Colab notebook clones that one).** Two things went wrong there that no Mac had shown.

- *A talk that's left didn't go on.* Left while it listened, it stood at a button; left while they spoke, it opened the microphone in the background, which iOS refuses, and said it was busy. Our tests had no microphone and only pretended to leave. Now `Talking` stands still while the app is away (`away`, `here`, `back`), says the line again that was cut off, tries the microphone up to six times, and has the model read the talk again while the learner speaks. `Unfinished` keeps the open talk in a file, so that one the iPhone closed goes on at the next start, within a quarter of an hour. `ci/pictures.sh` really opens another app in between (scene `left`).
- *"My roof greens are good" for an answer to what somebody ate.* `teacher.AIMS["short"]` told them to bring up something of their own after three short lines. It now says to stay with just that. And the phone's own file is weaker than the copy we tested with (53: 25 of 60 against 35, marked blind), so test with the phone's file only. For it `one.DIRECT` asks for the learner's line in the learner's own voice, and a short answer stands beside the question it answers (`one.answers_it`, `TalkRules.answersIt`). Marked blind (054): 42 of 60 answers fit and sound like home, 30 before. Then twelve whole talks on fresh subjects (72 answers, marked blind): what she means in English fits 70 times, but her Nepali says the same only 53 times ("I'll clean it" became "I'll teach"). `tools/talk/means.py` holds plain rules for that, the same in Talk.swift (`saysElse`): when one speaks, the small model says the line. On those same 72 lines 57 answers are good in all three ways, 47 before; on twelve more fresh talks it hardly held: 45 of 72, 43 without any check. So no more rules like these; what's missing is the phone model's own Nepali, above all its verbs, and that's for the training on the G4. Measure after the training with talks nobody has tuned on. Only 21 of 72 leave something to say back: the next thing to work on. This part is on `answers-next`, after `train-next`.
- The note from "Send what happened" now has each step of leaving and coming back, and how long each answer, the voice, looking back and keeping the talk took.

Tested: 32 app tests, pictures, and with the real model on a Mac the app was really left twice in the middle and both talks went on. The owner said yes on 2 January, 00:22 UTC; it's on TestFlight as build 31 (`ios-app` 53e3616, the code of `answers-next` bb22643), for the owner alone. Build 30 was started with the old code and stopped before it uploaded anything. That yes is used. Open: whether a talk goes on after leaving on a real iPhone, and the next note for the speed. Once their trial in Colab is over, merge `train-next` into `talk-course`.

Keep this true at every push. Who, what, which branch, the very next step.

| Who | What | Branch | Next step |
| --- | --- | --- | --- |
| Claude | **The course inside the talk**, all of its steps but the 24 new lines, and answers that sound more like home, see "The course inside the talk" below. The owner on 29 December: "Find Nepali curriculum online and make Nepali teacher the best learning platform" | `talk-course`, from `free-talk` | **Tested and in `free-talk` since 30 December, 02:50 UTC**: all 26 app tests passed, the pictures on three sizes looked at, Core and Check green. Marked blind: 17 of 30 answers sound like home, the way of build 25 10 of the same 30. **On TestFlight as build 27 since 31 December, 21:07 UTC**, for the owner alone, from `ios-app` 4012b47 (26 was started with the old code by mistake and cancelled before it built). That yes is used up. **For the version after it:** the owner passed the 24 lines of the course ("All ok", 31 December, 20:49 UTC), so they are in `checked.json`, `हजुर?` for "what was that?", and most are offered to somebody who's stuck; 17 more, passed at 21:07 UTC, are in too. 230 starts instead of 77, another one each time, longer rests after a miss. **Played through as a learner on 31 December** (stuck, middling, quick, fluent, three visits, with the real model): found and repaired were scraps for a beginner ("Tap good", now `one.LENGTH`), three taught lines that Aama didn't follow (`two.LOST`), "Hari is a cat" for "Hari's cat", "Good, what else?", goodbyes, "I don't know" about her own story, and what she told last week. A dog called Tiger became बाघ: from the second line on the name stays now (`check.names`). Still open: "I'll wash the pot" is heard as "you will". The corrector is Amuse, job 043. **That version is on TestFlight as build 28 since 1 January 2027, 00:10 UTC**, for the owner alone (`ios-app` b9cc81b, the code of 2b12d59, TestFlight run 53058310305); their yes of 31 December is used up, the next upload needs a new one. Marked blind: 12 of 30 answers fit and sound natural, build 27 has 7 of the same 30. **The owner on build 28, 1 January: "model didn't open".** Their iPhone's own list of openings shows that it opened every time, in 1.3 to 1.7 s with 6 GB left. What broke was the talk: (1) the page of the two people went on getting the next talk ready after a talk had begun, and opening another conversation took the model away from the talk; (2) a line that was broken off leaves a dead conversation, and Google's runtime on iPhones can sit on it for minutes; (3) every failure said "The model didn't open"; (4) a talk began only after 11 to 13 s, because the day, the first line and its check were all written after the tap. Repaired: while a talk is open nothing else gets the model (`Remembered.talks`, `next`), one thing after the other (`Talker.alone`), unwanted lines are written to their end and thrown away, nothing opens or writes while the app isn't in front, a broken answer is asked for again in a freshly opened model, the screen says what really happened and can send the list, and there's always a first line (`design/talk/firsts.txt`, 224, read by Amuse). `ci/talk.txt` has a part `rough` for it: tap in between, pause, leave, come back, close the app. Next: the misses that are left, which are questions that don't belong to the line and bookish words; then fresh lines, marked blind again |
| Claude | **First of all: the finished app, see "The finish plan" below.** The owner on build 22, 27 December: "give me finalized product", "ye ye is also too much right now", "there's no free flow communication that i see", "it's only scripted". They met the scenes, because free talk was the second button behind a 3.6 GB download | `free-talk` | **On 28 December, 02:09 UTC the owner said yes to one TestFlight upload of this version, for the owner alone, once it is done** (all tests, pictures looked at, talks and openings with the real models; never `own_certificate`). The owner on 28 December: "context is stored in the app as conversation evolves. llm is fed what is relevant to the conversation", "we need to have proper RAG and agent context storage", "dont pre-feed the answers". Apple's model missed the mark in every round (`tools/mac/README.md`), so Gemma 4 E4B stays. **It's in the app now.** `FamilyMemory.swift` (`tools/talk/memory.py`): every line kept as it was said, found by meaning (EmbeddingGemma 2, 165 MB, fetched) and by shared words, who may know it is a rule. `FreeTalk.swift` (`tools/talk/one.py`): Gemma gets who it is, the last turns and what the line brings up, thinks in English, and `Saying.swift` with our small model (200 MB, in the app, weights on the branch `models`, put together by `ci/model.sh`) says it in Nepali, sentence by sentence. Numbers, marks included: `design/talk/WAYS.md`. The real models have talked in the app on a Mac: four openings in a row and two whole talks, answered each time (83fdc8e). Since then: "How do I say" gets the word (74174f0), and the parent's own life story comes up only when it's asked about (eba37ff). `ios-app` f947bd5 passed its tests and pictures with Xcode 27. **Build 23 (`ios-app` 4cf7f70) is on TestFlight for the owner alone since 29 December, 02:00 UTC; that yes is used up, the next upload needs a new one.** On `free-talk` since then: a story of the parent's own life has to fit the question well, and a yes comes with its verb (e971d7b). Thirty fresh lines, marked blind: 24 fit and 14 sound like home, build 23 has 21 and 10. **The owner on 29 December, 02:04 UTC: yes to teaching only from checked lines, while the talk stays free.** Built (`Checked.swift`, `tools/checked.py`): "How do I say", "What does … mean" and the right way after a slip come from 186 lines counted in public text and 197 words; with none for it the app says so. The words are being held against dictionaries. On 26f6eaf the app's 22 tests passed and every screen was looked at. The owner read the twelve everyday lines in `design/talk/read-by-owner.json` on 29 December and passed all of them as written ("All ok"); they're in `checked.json`, in with 395 entries, and `itTeachesOnlyCheckedLines` asks for each. That test found that 23 checked entries, three of the twelve among them, could never be shown: in the plain spelling तँ is त, so तपाईं, त्यो and तिर्खा counted as तिमी. Fixed in `Talk.swift` and `check.py`; checked lines now only meet the rule on how an elder is spoken to, which also knows खायौ, गर्दै छौ and आऊ. Lines said together in the course count one by one when people say them alone ("खाना खानुभयो?"), and English is matched in its word order ("where are you?" got "त्यहाँ"). 411 entries, 28 of 52 everyday questions get a right line, none a wrong one (Claude's own reading; the owner judges the Nepali). More everyday lines go the same way: written with `"ok": false`, read by the owner, then `tools/checked.py`. At 5dcb48a Core, Check, the app's own tests, the iPhone build and all pictures are green (one listening test was cut off on a slow Mac and passed on the second run; it gets 5 minutes now instead of 2). **Build 24 is on TestFlight for the owner alone since 29 December, 22:40 UTC** (`ios-app` 002de46, the same code; that yes is used up, the next upload needs a new one). It built with Xcode 27; the app's own tests ran with Xcode 26 only, because GitHub had no Mac with Xcode 27 free (run 52589186310). The owner on build 24: "it looks like that father image is winking rather than blinking". Right: in `f-tea` his head is tilted and the closed eyes and the open mouth were cut too far left, so one eye and half the mouth moved. Cut again (`design/people/6-recut.py`), all other pictures looked at, and a test watches it (`bothEyesCloseInABlink`). **Build 25, with it and the sixteen lines, is on TestFlight for the owner alone since 30 December, 02:15 UTC** (`ios-app` 8dbd258, TestFlight run 52647088526; that yes is used up). The owner passed the sixteen more everyday lines too ("All ok", 29 December): 28 are in now, 427 entries, 44 of 52 everyday questions get a right line. By meaning, "can you help me?" got "can I help?", so a near line now has to agree on "you" as well. **Next:** the owner's yes to uploading this (being asked in the main chat), then lines for good night, sorry, excuse me, please, water, I love you, happy birthday and "my name is …". Next: questions that ask who, how much or how old and don't get it (`tools/talk/answers.py`). **The owner on 28 December: "when it's done upload it": one TestFlight upload of this version, for the owner alone.** Later ones need a new yes |
| Claude | **Before that: whoever speaks Nepali gets through every scene in their own words.** The owner tried build 20 as a fluent speaker: it only took exact replies | `scenes-app` | The app goes by the meaning now, see "Understanding any answer". Built, tests green and pictures looked at (commit 9991ec3). Reviewed by Amuse and repaired (bff5044). In `ios-app` (e19bc5d), and **build 21 is on TestFlight for the owner alone since 26 December, 13:50 UTC**, with their yes. The next upload needs a new yes. Next: the owner tries it aloud, and real voices as the test |
| Claude | The setup questions as native screens | `scenes-app` | They come after the first visit (`App/Views/AboutYou.swift`). The page with twelve calls is gone. Still to see: answers being tapped, and Apple's model, which no simulator on GitHub has |
| Claude | **The scenes are in the app, in place of the old lessons.** The owner agreed to them on 25 December: the shape of a lesson is settled | `scenes-app`, merged into `new-start` | Done: build 20 holds the scenes and is on TestFlight for the owner alone, since 25 December, 22:43 UTC (commit 699a685). The next upload needs a new yes, and so does a Nepali line that isn't in the course. Now the owner tries it on a real iPhone. After that, in this order and nothing new: the listening on real people's recordings, a scene for a situation that a learner describes, lessons 13 to 24 |
| Claude | Dropped: the family call as the shape of a lesson. Nothing is deleted | `family-call-app` | The scenes take its place. Its sound, its film and its silent answers go into them |
| Claude | The Nepali listening model | in `new-start` | Done. It listens in the scenes. See below |
| Amuse | Jobs that are going on | `amuse/<job>` | 015 first (how fluent people really answer, and their voices; the first set of answers is in and a second, fresh set with it, the real voices are in: `design/meaning/VOICES.md`, 360 free-talk stretches by 153 people, quiet 15.0% of letters wrong, music under 13.0%, two at once 51.8%; the model may have learned from that collection, so it is a floor, not a blind test), then 009 how the lines are really said at home, 011 how good a scene made on the phone would be, 013 the listening on recordings of real people. **All open work, ours and Amuse's, starts and ends on the board in the owner's private place for both agents** |
| Amuse | Jobs that are done | | 001 one check command, 002 more setup conversations, 003 private by default, 004 many learners on the call, 005 every Nepali line written down, 007 and 008 the plan for lessons 13 to 24 (topics agreed by the owner), 006 the listening with an accent (`design/listening/README.md`), 010 where the course runs out (`docs/GAPS.md`), 014 a review of the scenes in the app (`docs/REVIEW-SCENES.md`), 012 a hundred requests to test with (`design/scenes/requests.json`): all reviewed by Claude and merged on 25 December |

## The finish plan

Written 27 December 2026. The next build the owner gets is the finished one: **free talk is the app.** No partial uploads. A point is done when its check has a proof written beside it.
The marks for F2 to F5 are ours, not the owner's. If one can't be reached, say so with the evidence and the choices. Never lower a mark quietly.

**Which model, open since 27 December, 01:53 UTC.** The owner about the 3.6 GB model that the app loads itself: "not the right paradigm .. it should be similar to foundational model". So on paper first: Apple's own
model on the iPhone thinks, in English, and a small model of ours says it in Nepali. `tools/small/README.md` has what was tried. Judged blind by Amuse on 48 replies: today's version natural in 10 of 16, the same thoughts
said by the small model 7 of 16, the split with a stand-in for Apple's model 1 of 16. So the small model can learn the wording, and nobody knows yet how Apple's model thinks: it has to be tried on a real Mac or iPhone.
`tools/mac/README.md` has that test: forty questions, one command on a Mac with macOS 27, what counts as good, and which device has which of Apple's two models (a newer Mac has the big one, an iPhone 16 or 17 the small one).
The 3.6 GB model as a mind on the same forty, thinking in English: about 24 of 30 lines fit by Claude's own reading, not blind. It dropped "don't tell Dad" and passed the bike on, so secrets are now kept by a rule of ours
(`agent.hushed`, `Household.hush`): from a talk with such a line nothing is passed on. And the teacher's hints spoiled lines ("Market food is always best"), because the model hands out learned words for their own sake. So no model gives hints any more: a rule does, after each line (`tools/talk/teacher.py`, `Teacher.swift`). It finds 20 of 20 made-up slips and takes none of 774 fluent lines for one.
**Today's version stays until the split beats it. Nothing more is built around the big model, and nothing around the split either.**

| # | What will be true | How we check it | Who | State |
| --- | --- | --- | --- | --- |
| F0a | A talk opens every time, also the second time, and right after the last one | Eight talks one after another with the real model on a Mac (`ci/talk.txt`), with the app away for 3 and for 25 seconds in between. What an iPhone does with its memory only the iPhone can show: `Openings` keeps every opening and the memory left, and goes along with "Send these talks" | Claude | the fix is in. Two runs proved nothing, because the download broke off in the simulator; now the run brings the model along (`BRING`), and it fails when a talk doesn't open. On 27 December two talks one after the other opened and answered, and the second one found the model still open. That Mac takes two minutes for a reply, so eight openings didn't fit into the time, and nothing is proven for an iPhone. Since d19ab9f a person's first line is made ready while the page with the people is open, so they can speak before the model has opened; the run that should show it is still waiting for a Mac |
| F0b | Words are read as Nepali speakers say them, not the Hindi way: अब is aba | `tools/talk/heard.py`, part of `node tools/check.mjs`. The list comes from Google's Nepali word list (`tools/talk/said.py`, CC BY 4.0) | Claude | done 27 December, also in the set lines. सुख is sukha and सय is saya, as the owner says them |
| F0c | The voices sound like people from Nepal | The owner's ear, on a blind set of clips | Claude makes it, the owner picks | picked on 27 December: Aama is Piper's google voice, speaker 15, at its own height; Buwa is nepali_tts's rasa_Male. Both in the code since c6a0832, and all set lines said again. Buwa was silent in free talk, because git ignored the file with his voice's steps; since c7e73cb he speaks, and a test looks for the file. The owner gets eight livelier lines to hear before a build |
| F1 | The app opens into free talk. First opening: who the two are to you, then the model is fetched (clear size, goes on when the app is closed, picks up where it stopped), then the first talk starts by itself. After that the first page is the people, and a tap is a talk. While it downloads there's a warm-up with set lines that says plainly it isn't the talk. The scenes move to "Practise set lines" under You | A fresh install is played through on three iPhone sizes, pictures looked at. The app is killed in the middle of the download and goes on. Nothing on the way to a talk looks like a talk and isn't one | Claude, reviewed by Amuse | built on `free-talk` (`App/Views/Start.swift`), pictures looked at on three sizes on 27 December. The download killed in the middle was only tried by breaking it off, not by ending the app |
| F2 | No opener or filler is worn out. "ए" only where someone really is surprised or has just understood | `tools/talk/fillers.py` over whole talks: "ए" at most once in a talk of ten replies, no opener in more than two of ten, no closing word (नि, है, त) in more than four of ten. In the scenes no bare "ए।" as an answer | Claude | the count is there (`tools/talk/fillers.py`) and finds nothing in eight new talks; the bare "ए।" is out of the scenes, but for one |
| F3 | They sound like family. Aama and Buwa each | **9 of 10 replies natural, and 9 of 10 fit**, judged by Amuse without knowing how they were made, on at least 60 replies in whole talks about topics in no example of ours. Each sealed set of learner lines is used once. It stands at 15 and 28 of 33 | Claude makes it, Amuse writes the sealed talks (021) and judges | 15 of 33 |
| F3b | It understands fluent, free talk, not only clear short lines | `design/meaning/VOICES.md`: on 120 quiet stretches by real speakers the listening gets 15% of the letters and 36% of the words wrong. First look on ten of them, by Claude, not blind: with those mistakes in, the 3.6 GB model still gets the sense of 8, the small Nepali to English model of about 3. A test on 60 or more is still missing. Of the 368 words counted as wrong, 238 are only spelled another way, 44 don't change the sense and 86 do: 8 words in 100 (Amuse, 024). So the listening is good enough to build on, and the meaning is the weak half: after its first lesson on 410 real lines the small model gets about 10 of 15 real lines, 3 before (`tools/small/README.md`). 024 also brings the model's own numbers for 600 stretches, so that better ways of reading them can be tried without the sound | Claude, Amuse 024 | going on |
| F4 | The talk teaches. Stuck: simpler, never just louder. A slip: they say it back right inside their answer, without a remark. A new word comes back later in the talk and on another day | Talks with a learner who makes 20 slips and gets stuck 10 times: said back right in 8 of 10, easier in 9 of 10, a new word returns in 8 of 10, no question asked twice. F3 has to hold with teaching on | Claude, judged by Amuse | off today |
| F5 | It's quick and steady on the owner's iPhone | First sound within 2.5 s in half of the answers and 4 s in nine of ten, ten minutes without a crash, from You > How quick they were | the owner, once, **build 22 can already show it** | no word yet |
| F6 | We see what goes wrong | The review page is up, only the owner can open it, and the judge has marked their talks | Claude | code is done, storage is the owner's choice |
| F7 | It's looked over as a whole | Every screen on three sizes and with large text, the App workflow green, Amuse's review of the new code repaired, privacy page true | both | last |

If F3 stalls below 9 of 10 with better phrases, examples and checks, the choices are: train the model further on real home talk (needs a computer with a graphics chip: a free one from the owner's own
account, or a paid one), a bigger model that only the newest iPhones can hold, or a paid service off the phone, which the owner turned down on 26 December. We tell the owner then, with numbers.

Afterwards, and not before: a scene from a learner's own situation, lessons 13 to 24.

## What this is

**Nepali Teacher**, an iPhone app that teaches adults Nepali by putting them into moments with the same few people: tea in her kitchen, a dinner where she won't stop
serving, the corner shop, someone who's ill, a child with a game. They speak first, the learner answers aloud or silently, and which moment comes next follows from what the learner can
do by now. SwiftUI, iOS 26 and up, only iPhones with Apple Intelligence.

The owner chose the name on 24 December. `NepaliBhasha` and `nepalibhasha` remain in the code, the bundle IDs, the App Group
and the repo, and must not change. The name people see is `CFBundleDisplayName` in `project.yml`, for the app and the widget.

## How it works

| Part | Where |
| --- | --- |
| The design, its reasons and studies, and a page to play it | `design/scenes` (`README.md`). Design changes go there first |
| The scenes, their lines and what they teach | `design/scenes/scenes.js` and `CAN` in `stage.js`. `node tools/export.mjs` hands them to `Core` as `scenes.json`. A reason and a source for each stand in `proof.json` |
| The rules: a record line by line, how much help, which scene comes next | `stage.js`, and the same in Swift: `Standing.swift`. `tools/plays.mjs` plays invented learners through the first, and `StandingTests` compares every step. GitHub plays a thousand new ones each time |
| What happens in a scene and in the first visit | `Playthrough.swift` in `Core`. It asks a `SceneStage` to show, speak and listen, so the tests play whole scenes without a screen. What it says about the learner: `StandingWords.swift` |
| The same on a screen | `App/Scenes/Playing.swift` is that stage, `SceneView.swift` draws it. `App/Views/Home.swift`: the page between scenes, the speeds, and what was noticed. `You.swift`: everything about the learner. `NepaliBhashaApp.swift` decides which screen shows |
| Apple's model puts one of the first three allowed scenes on top | `Choosing.swift` in `Core` makes the list and the English brief, `App/Services/Planner.swift` asks. It never sees or writes Nepali. Without an answer the rules' own first scene stands |
| The questions about what they want | `AboutYou.swift`, `Wish.swift`. They come after the first visit and can be skipped |
| Pictures and film | `App/Film`, the Metal twin of `design/mockup/film.js`. `node tools/pictures.mjs` copies what the scenes need. More people: `design/people` |
| What's remembered | `Family` in one file on the phone (`Store`): `standing`, `kin` (who somebody in a scene is to the learner, and the word for them), the wants. An update never resets it, and a file it can't read is put aside |

Next after the scenes: people say which situation they need. The plan is `design/scenes/ASKED-FOR.md`, and nothing of it is built.

The taxi, the evening dinner and the first conversation of the first version are no longer in the app. Their rules, tests and memory (`Taxi`, `Dinner`, `Seat`, `Learner`) are still in `Core`: an old
save has to open, and they may come back as a later course. Their screens are in the history before 25 December, 15:00.
`Practice.swift` holds a study plan for a course of calls that no screen uses.

## Before that

- The owner found that landing in Kathmandu is the wrong start, turned down a feed to swipe (made like a copy), and turned down a phone call as the shape of every lesson. What stayed:
  easy to pick up in a short break, never by day, each moment complete in itself, and a question left open at the end.
- **The freeze after the camera** in build 15: `CameraRig` now does all of it on its own queue, `Camera` works towards the page's last wish one step at a time, `Audio` moves sound changes off
  the main thread, and `Microphone.listen` always comes back. In build 17 and later. Only a real iPhone can show that it's gone.
- **What Nepali iOS offers an app** (looked at on simulators on 25 December): no Nepali voice, no Nepali speech recognition, and Apple's model has neither Nepali nor Hindi. So voices and listening come
  with the app.
- Builds 18 (old lessons), 20 (the scenes) and 21 (any wording) are on TestFlight for the owner alone. Every further upload needs a new yes.

## The course inside the talk

Free talk is the app, but nothing in it decided what a learner comes to next. Now something does, quietly, and no line of a course is ever put into the model.

1. **One aim a talk.** `Growth.next` picks one of 55 abilities (`abilities.json`: 29 lessons in 4 steps). The person gets only its English topic as something on their mind, like "You wonder whether they have eaten yet" (`FreeTalk.room`, `Head.wants`), and what they open with comes out of it: "I wore my shirt inside out today" leaves room for a why. Where the learner is to ask something, the topic holds the facts as well (who came by, and what for), or the model has nothing to answer with. As a hint alone the model mostly ignored it. Every other talk opens with what the learner told them last, when there is something. The learner isn't told the aim. Aama and Buwa never get ready for the same one.
2. **Noticing.** `TalkCourse.matches` looks at each line the learner says. Alone: neither the app nor the person had shown it in this talk (`Noticing`). Learned: alone in two places, so with another person, another aim or another topic. Talks are counted, never days. What a button says for them, and what's taken back, doesn't count.
3. **One sentence afterwards**, on the first page under the person they talked with: what they managed for the first time, and what to try next. Nothing when nothing was new (`Household.afterTalk`).
4. **Stuck.** Two lines in a row that didn't come through (one for a beginner), and under the talk stands "You could say", with one or two checked lines to hear and say: the one that answers what the person just asked, else the aim's, else "say it again" (`FreeTalk.offers`, `to` and `offer` in `abilities.json`). It's an offer, the talk goes on. Said after that, it counts as said with help.
5. **One little word** after a talk in which nothing was new: है, नि, न, पनि, अलि or ल, if the person said it, each once (`small` in `abilities.json`, `Growth.explains`). The example is a checked line, never the person's own, since nobody checked that one.

**Slips.** `teacher.SLIP` holds seven more that textbooks warn English speakers of (मैले गएँ, मको, दुईवटा छोरी, मसँग दाइ छ, उहाँ आयो, म भोको छु, कहिल्यै without a no). In 15,231 real spoken lines they find two. The learner sees how it's usually said only when a checked line says just that.

**Two to four words (30 December).** Amuse marks our answers blind, and until now about 12 of 30 sounded like home whatever we changed. Real family talk mixed in got 14 of 15 from the same reader, so the marks are fair. Of our own marked answers those of two or three Nepali words sound like home in 33 of 50, those of six and more in 9 of 36. So the person answers in one line of two to four words now, asks more and orders less (`THINK` in `tools/talk/one.py`). On 30 new lines, blind:

| | Build 25 | Now |
| --- | --- | --- |
| fits | 20 | 21 |
| sounds like home | 10 | 17 |
| both | 9 | 15 |
| leaves the learner something to say | 7 | 24 |

The mark is 27 of 30 for "sounds like home". What's left: a question that has nothing to do with the line, and words from books (व्यवहार, दुर्भाग्य). A list of words nobody says in 15,231 real lines was tried and doesn't tell good answers from bad ones (45 of 100 either way). `one.LOOSE` puts English set phrases into plain ones before they're said in Nepali ("Good job" had become a job, जागिर). `check.opposite` holds back a sentence that forbids what the English asks for ("make sure you take medicine" had become औषधि खानु हुँदैन).

**Said so that it means the same.** The small model says each sentence four ways. When the likeliest is far from the English in meaning and another clearly nearer, that one is said (`FreeTalk.closer`, `one.pick`; EmbeddingGemma, which is on the phone for the memory anyway). "I think it's brave" came out as मलाई त साह्रै लाग्छ and is now मलाई त साहसी लाग्छ. The limits (0.82 and 0.045) were set on 60 sentences and looked at on 88 more: it speaks up in about 1 of 20. Two of the small model's habits are put right by rule in `one.straight`: घुम्नु जाऊ to घुम्न जाऊ, हरि जित्यो to हरिले जित्यो.

`tools/talk/ability.py` has the same rules and checks the file, 134 lines that show something, 43 that must not, and 192 made-up learners. `--trace` writes the learners that the Swift test goes through. Change a pattern in `abilities.json`, add a line to the test file, run it.
**How often the noticing is right:** Amuse marked 400 lines of real talk (AI4Bharat IndicVoices) without knowing the patterns' reasons: 239 of 370 right. With those marks the patterns were tightened, and of the same lines 203 are still noticed, 182 of them rightly. On new lines expect a little less. Those speakers mostly play a role, shopping or on the phone, so abilities of a home (have you eaten, how is everyone) hardly come up there. On 36 lines a learner said to Aama and Buwa in earlier tries, 18 show something. A missed one costs nothing: it's asked for again.
Left out for now: the child and the shop have abilities but nobody to talk to, so nobody is led there (`with`). The 24 new lines of the course aren't in the app: the owner reads them first.

## Understanding any answer

Since 25 December the scenes no longer ask which line it was. The plan and its targets: `design/meaning/PLAN.md`.
- The model writes down what it hears (`Trace.said`). `Meaning.swift` in `Core` turns that into a kind of answer (eaten, not yet, asks back) with the stems and rules of `Resources/meaning.json`: first as written, then with words that are
  nearly a known one, last by the sound of the ways in `ways.json`, which are never shown or said. `tools/meaning/meaning.py` does the same in Python, and `MeaningTests` compares the two. **After any change to the rules: `python3 tools/meaning/meaning.py --fixtures`.**
- What the person says back to each kind is `re` in `design/scenes/scenes.js`, with `sad`, `skip` and `as`. Any answer that makes sense counts as said alone. What nobody can place is asked again once if it was short, then the scene goes on, and the record says nothing. `asks`: they ask back and wait. Another true answer ("not yet") counts for the turn, and `Family.otherwise` keeps the line out of what they're told they say.
- **Numbers**, always on answers the rules had never seen, nearly all made up by Amuse. The rules were improved on each set after it was counted, so neither is a test any more:

  | Answers | Written words | A computer voice, quiet | With voices behind | Taken, though it makes no sense |
  | --- | --- | --- | --- | --- |
  | Build 20, on 462 of ours | | 8 of 100 | | |
  | First set, 380 (`design/meaning/heard.json`) | 95 of 100 | 85 | 76 | 5 |
  | Second set, 190 (`heard-2.json`) | 95 of 100 | 88 | 79 | 6 |

  The kind was right in 78 of 100 of the second set. Our mark was 90 and 85. **No real person has been measured yet.** Amuse's review with what's still open: `docs/REVIEW-MEANING.md`. What isn't placed still goes on, so nobody is stopped by it.
- **The end of a turn** is `Endpoint` in `Listening.swift`: 1.3 seconds of quiet (1.7 in a longer answer), up to 20 in all, relative to the room. Every recording goes to the model, which writes nothing down for noise. Build 20 waited 0.8 and stopped at 7, which cut 6 of 10 longer sentences short in `tools/meaning/pauses.py`.
- In the app, You > What I heard shows the last answers as they were written down, until the app closes.
- New recordings: `python3 tools/voice/again.py <folder>`. Every line of the mother, father, the learner's own voice and the whisper, five tries each, and the listening model picks the clearest. They lie in `design/voices/again.json`, and `tools/export.mjs` puts them over the older ones and stops when one is missing. The father's voice runs from the file as it was published: `tools/voice/father.py` writes the steps (`App/Resources/Listening/father-graph.onnx`), and every weight in them points into that file. Driver, child and shopkeeper are still the older recordings (ne_NP-chitwan-medium and others).

## Listening with a real Nepali model

The owner agreed on 25 December to adding it and linking it to the study plan. An upload needs its own yes.
- **Listener.** AI4Bharat's Nepali model (MIT, 138 MB) runs on the phone. `Catching.swift` in `Core` prepares the sound, and works out
  from the text alone which line it was. `Listener.swift` keeps the model, `Runtime.swift` calls ONNX Runtime. A new line needs no
  recording. `Microphone.hear` uses it in the old lessons too, and compares stored voices only when the model can't open.
- **It doesn't judge pronunciation, and mustn't be used for it.** It took a line with one wrong sound as right 70 times in 79.
- Two people's spellings of one sound (short and long i and u, the three s, the nasal mark) count as the same, and every way of
  cutting a line into the model's pieces counts. That took quiet recordings from 384 to 400 right of 400.
- **Numbers, from the Swift code itself**, people saying short Nepali phrases, ten lines to choose from:

  | Recordings | Stored voices, as before | The model |
  | --- | --- | --- |
  | 200 in quiet | 179 right | 200 right |
  | The same 200 with three voices behind | 84 right | 192 right |
  | The same, and the right line isn't one of the ten | 92 wrong lines taken | 0 taken |
  | 60 bits of everyday talk | 24 right | 55 right |
  | 400 others, not used to set the limits, quiet and with voices behind | not run | 400 and 390 right, 0 and 3 wrong lines taken |
  | 101 lines of the course by computer voices, all 133 to choose from | not run | 92 right. The misses are mostly single short words |

  The phrases come from a public collection that the model may have learned from. The everyday talk doesn't. Nobody here is a
  beginner or has an English accent.
- A hiss or a hum can pass for a short word, so a word of up to eight letters also has to be likelier than nobody speaking. A steady tone still gets through at times.
- On a simulator: 21 of 21 of the first call's recordings right through the iPhone's own audio code. The simulator is far too slow to say anything about speed.
- **Files that aren't in the repository**: `ci/model.sh` fetches the model and ONNX Runtime when the project is made and checks their
  hashes. **Keep ONNX Runtime at 1.28.0**: 1.30.0 and 1.32.0 for iPhones hold code that talks to a server, and the script stops a build with
  such code. Microsoft's Swift package went offline in November 2026, so it comes from their NuGet package.
- Licences and thanks: `App/Resources/Listening/LICENSES.txt`, shown under You, Licences.
- The review found that the check for network code in `ci/model.sh` could never fail: it let everything through. It's repaired, and 1.28.0 was looked
  at by hand and is clean. ONNX Runtime asks for file dates (`stat`, `fstat`), and `PrivacyInfo.xcprivacy` says so.
- **Not known**: speed, memory and heat on a real iPhone, a beginner's voice, and which scene Apple's model picks. A name that was typed in Latin
  letters is let through as any speech.
- **App Store**: Apple has no setting for "needs Apple Intelligence". The nearest is `iphone-performance-gaming-tier` in
  `UIRequiredDeviceCapabilities`: iPhone 15 Pro level and up, made for games. It has to be in the first App Store version, because an
  update may not ask for more. Not set.


### What people are called

In the scenes it's `Family.kin`: asked the first time someone turns up, one word for each person. Below is how the first version did it, which still holds for its old saves and for every new line.

Asked, never assumed: whose family it is, what they call the mother and the father (before the first knock), and the word
for a driver (when a line first needs one).

- The family is a partner's, a friend's or the learner's own (`host`: `partner`, `friend`, `own`). The app's texts are
  written for a partner. `Learner.family()` (`fam` in the mockup) turns them into the others, for `own` with the pairs in
  `OWN`. A test fails when a pair no longer finds its text, so change both together.
- At home nobody is a guest. The mother speaks to the learner with तिमी from the start (`HOME`, exported as `own.*`), and
  the evening's scale isn't तपाईं to तिमी but whether she stays in Nepali or helps in English (`SCORE`).
- Changing the family later forgets the words for the mother and the father, so they're asked again.
- The words are `TERMS` in `design/mockup/content.js`. The export carries them to `Core`, where `Terms.swift` puts the
  learner's word into every line, sound tile and hint. The course itself is written with आमा, बुबा and दाइ.
- Each of the three drivers gets his own word, because the word depends on his age: `driver0` to `driver2`, and `driver`
  is the one in front of the learner now.
- `Learner.terms` keeps an option's id, a typed word as typed, `?` for not sure yet (asked again next time) or `-` for no
  word. They were changed on a page that's gone.
- Every word on offer has its own recordings and shapes for every line. A new one needs them too, and a test checks.
- A typed word has no recording. The voice then leaves the word out and never says another one. Speech is compared with
  all families' recordings of the line and only the rest of it is checked, so there the line has to be the nearest one.
  With computer voices: 66 of 84 right at the first try, 42 of 756 wrong lines accepted. The word alone is built from
  its pieces, not spoken.
- The words come from written sources, not from a native speaker. Left out on purpose: हजुर आमा and हजुर बुबा, which mean
  the grandparents.

## Build and test

- **Every check that needs no Mac**: `node tools/check.mjs` (setup and moments tests, syntax, JSON, public-repo scan).
- **Where the course runs out**: `node tools/gaps.mjs` writes `docs/GAPS.md`. Run it again after every new scene. Today a quick learner has seen everything new after five scenes.
- **Which lines the listening gets wrong**: `tools/listening/` (the cost in Python, computer voices, the model on them) and `design/listening/` (what came out).
- **Core**, any system with Swift 6: `cd Core && swift test`.
- **App**, a Mac with Xcode 27: `bash ci/xcodegen.sh` (it also fetches the listening model), then build the scheme NepaliBhasha.
- **The short break**: `node tools/call.mjs <folder>` puts the page together, `node ci/call.mjs first 393 750 <folder>` plays it (`first`,
  `lost`, `silent`, `queue`, `mixed`; add `"my father" slow` for another person and real speed).
- **Mockup**: serve `design/mockup` and open `index.html`. `node ci/mockup.mjs quick 6 2 393 750 q` lets a pretend learner
  play it in Chrome (`npm i --no-save puppeteer-core@24`, path in `CHROME`). `tools/look` has two scripts for looking at
  one person up close and at real-time motion.
- **After changing lines or rules in the mockup**: `node tools/export.mjs`. It copies lines, voices and test cases into
  `Core`. It finds code in `app.js` by marker comments, so keep those.
- **Quick build** (`.github/workflows/quick.yml`) runs at every push that changes the app: builds it with Xcode 26 on a Mac that starts at once, runs all tests, and prints pictures of whole visits on an iPhone 17, a small and a large one, with large text and silently.
- **GitHub Actions**: `Core` and `Mockup` run in a minute or two. `App` needs a Mac runner, and those are often full: a
  job that waits 15 minutes is dropped. Run it again. It tries macos-26 and macos-15, and one is enough. Its log holds
  contact sheets as base64 between `SHEET-BEGIN` and `SHEET-END`.
- `PLAY=pages` in `ci/pictures.sh` photographs the pages about the learner, `PLAY=motion` films the first visit at its real pace.
- Load film textures with the callback version of `newTexture`. The one that waits blocks the thread that all async work
  shares, and the app froze after a scene. Only one moving picture (`FilmView`) at a time.
- The Mac compiler is stricter than Linux: split long sums, and Siri's phrases need one plain `let` per line.

## Decided so far

- English speakers first, Hindi later. Adults only: an earlier, more playful design was dropped as childish.
- No flashcards, scores or streaks. Scenes teach, and how the person reacts is the feedback.
- Realistic people instead of drawn ones.
- Apple's on-device model picks lines from the list for "how do I say". It doesn't support Nepali, so it writes none.
- Nepali voices are made in advance with Piper and shipped in the app. iOS 26 has no Nepali voice and no Nepali speech
  recognition, so the listening model works out on the phone which line was said.

## After the first TestFlight build

The owner chose on 25 December to try a small model on the iPhone, once the first build is on TestFlight and not before.

- Gemma 4 E4B (about 3.7 GB) only works out what the learner meant. Apple's model then decides, in English, what happens
  next. Every Nepali line still comes from the fixed list: no free Nepali. When the model isn't sure, the person in the
  scene asks the learner to repeat.
- A separate download that the learner chooses. Everyone else keeps today's matching.
- Build it on its own branch and report to the owner before it goes into a TestFlight build. Spend nothing.
- In tests off the phone it understood 36 of 42 learner lines. It has never run on an iPhone: check its size, memory, speed
  and license first.

## Not checked

- The lines were drafted with an AI. No native speaker has checked them, the romanisation or the voices, or whether the clothes, streets and faces look
  right for Nepal.
- Never run on a real iPhone. The listening has only heard computer-made voices.
- **VoiceOver**: it starts at the top of a new page, but their line isn't announced, and the Nepali text has no language of its own (`docs/REVIEW-SCENES.md`, 9). Nobody has listened to it.
- **Leaving the app or a phone call in the middle of a line**: the line should be said again, and the microphone gets a second chance. Only read and compiled, never seen on an iPhone.
- **How it goes with a learner.** Nobody knows yet. There's only a rough stand-in, in which no person speaks: English computer voices reading respelled words got 35 of 76 of the scenes' lines right, Nepali computer voices 224 of 228. How often a wrong line gets through is being tested on real people's recordings. Nearly every miss is "nothing" and no wrong line, and then the scene helps
  and goes on. A real learner has to show whether that's good enough. खाएँ। and चिया। are the weak lines when people talk nearby.
- **Words for things the camera finds** are weak: 283 of 420 with Nepali voices in quiet, and खाट, झोला, थाल and फूल almost never. In the scene with the child that means "that's on me", and it goes on.
- Loud rooms: in a quiet room no wrong line was accepted in 544 tries, with loud talk nearby 72 were. Try the iPhone's
  voice processing before trusting it.
- Apple's Nepali voice on a real iPhone. On 25 December a simulator with Xcode 27.1 gave apps no Nepali voice, dictation or translation, so the app keeps its own.
- Apple's model: on 27 December GitHub's Macs (macOS 26 and 27) answered "device not eligible", and its languages hold neither Nepali nor Hindi (`tools/mac`). On a Mac with macOS 27 the command `fm` asks it, once the
  owner of the Mac has accepted its licence.
- The dinner moves from तपाईं to तिमी as she warms to you. Ask a native speaker whether a partner's mother would, and a friend's,
  and whether a mother would say `HOME`'s lines to her own grown child.
- The family words, their spelling and their voices, and whether a visitor should use the family's own word at all.
- Whether listening still works with a typed word when a real person says it.

## Waiting on the owner

- Trying build 22 on a real iPhone: does the model open, how long until the first word, does the phone get hot, does the app survive a long talk.
- Trying build 21 on a real iPhone: the first visit aloud, the child scene with its camera and whether anything freezes after it, a wish in the owner's own words, leaving the app in the middle of a line.
- If an upload waits long for a Mac while later jobs get one, it's stuck: cancel the run and re-run its failed jobs.
  Uploading again: start the workflow **TestFlight** on `ios-app` from the owner's account; tick `check` to only ask Apple whether the
  setup is right. It's for the owner alone; other testers, a public link or the App Store need their yes first.
  Xcode 26's automatic signing answers 401 to the key and Xcode 27's doesn't, so the upload runs on GitHub's `xcode-27` Mac. Those
  can be busy: GitHub gives up after 15 minutes, and then `rerun-failed-jobs` signs the same build again (it took three tries).
  The input `own_certificate` (`ci/sign.py`) is a fallback that was never needed or run, and the owner hasn't said yes to it.
- Any online speech or AI service. None is used.
- Someone from Nepal to go through the lines.
