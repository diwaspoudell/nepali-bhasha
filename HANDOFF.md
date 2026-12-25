# Handoff

Last updated: 25 December 2026. Rules and plan: `AGENTS.md`.

## Working on now

Keep this true at every push. Who, what, which branch, the very next step.

| Who | What | Branch | Next step |
| --- | --- | --- | --- |
| Claude | The setup questions and the path as native screens | `new-start`, tried out on `course-core` | All tests pass on an iOS 26 simulator, and every page was looked at in normal and very large text (`App/Views/AboutYou.swift`, `go("new-...")`). In the test pictures the last question can still show the one before it: the slow simulator skips the page in between, and answering moves on properly. Still to see: a small iPhone, answers being tapped, and Apple's model, which no simulator on GitHub has. Nothing leads to these pages yet: they join in after the first call |
| Claude | **The shape of a lesson is open again.** On 25 December the owner said that a phone call doesn't sound right as the shape of every lesson, and asked for different life experiences, each chosen for what it teaches, picked by the learner's stage of ability. A mockup of that: `design/scenes` | `new-start` | **The owner has it to play since 25 December.** Played before that as seven invented learners on small and large screens, with no errors, and every scene was looked at. No app screens for it before the owner says yes. After that: `stage.js` becomes Swift in `Core` with the same learners as its tests, then the scenes, the first visit first. Only computer voices have been heard by its listening |
| Claude | Paused: the family call in the app. Nothing is deleted | `family-call-app` | Waits. The rules (`Call.swift`), its tests and first screens are there. Two tests still fail (a word that names someone's gender, and a page with a person's word that doesn't come from the learner), and the screens have never been compiled |
| Claude | The Nepali listening model. See 7 below | `new-start`, from `listening-model` | Reviewed and merged on 25 December. 23 app tests pass with it on iOS 26. Its study plan is in the code and on hold. Later work on the listening starts from `new-start` |
| Amuse | Jobs | A branch per job, `amuse/<job>` | Job 001 (`tools/check.mjs`) is reviewed and merged. **All open work, ours and Amuse's, now starts and ends on the board in the owner's private place for both agents.** This table only says what is being touched here |
| Amuse | Jobs that are done | | 002, more invented setup conversations and a better word matcher: reviewed by Claude on 25 December and merged. Its numbers came out the same when run again. Repaired in review: "fluent in Hindi" counted as knowing some Nepali, and Tihar and Teej were weeks too late, because they move every year |

## What this is

**Nepali Teacher**, an iPhone app that teaches adults Nepali by putting them in situations: bargaining for a taxi at night in Kathmandu,
dinner with a partner's or a friend's family. A word turns up when it's needed, the learner says it or builds it from its sounds, and
the person in front of them reacts. It remembers what holds and what fades. SwiftUI, iOS 26 and up.

The owner chose the name on 24 December. `NepaliBhasha` and `nepalibhasha` remain in the code, the bundle IDs, the App Group
and the repo, and must not change. The name people see is `CFBundleDisplayName` in `project.yml`, for the app and the widget.

## Where it stands

| Part | State |
| --- | --- |
| `design/mockup` | Finished and approved as the look to build. Both scenes play through in a browser, with voices, a microphone, and realistic people who talk and blink |
| `Core` | Finished for the two scenes and the first conversation: lines, memory, pacing, speech matching, scene rules. 19 tests pass |
| `App` | Written: arrival, taxi, dinner, first conversation, how it went, Situations, Your Nepali, camera hunt (`Lens`), filmed rehearsal (`Rehearse`), Siri and a widget. Whole evenings play on simulators, on a large and a small phone and with large text. The release version builds. Camera, microphone, Siri and the widget have never been tried on an iPhone |
| `design/people` | The pictures and how to make more |

Branches: `new-start` is where the work is. `ios-app` is what TestFlight has. `main` has only the README, these notes and `jobs/`.
`course-core` is for trying Swift on GitHub without starting the slow Mac run on `new-start`. `core-check`, `camera-freeze` and
`ios-27-check` are leftovers. `small-model` waits.

## In progress

The owner tried build 15 and said that the flow feels random, that landing in Kathmandu is the wrong start, and that the app
freezes after the camera features. **The first goal is now everyday conversation with relatives and family.**

1. **The freeze.** Fixed, and in build 17 on the owner's TestFlight since 25 December, with nothing else new in it. Not yet confirmed
   on an iPhone. The likely cause, read from the code and not
   seen happening: the camera started and stopped on the queue that also received its pictures, while the main thread set up the
   session, its preview and the sound. Now `CameraRig` does all of it on its own queue, pictures arrive on another,
   `Camera` works towards the page's last wish one step at a time, `Audio` moves sound changes off the main thread, and
   `Microphone.listen` always comes back. Tests cover starts and stops that overlap. A simulator has no camera, so only a real
   iPhone can show that the freeze is gone.
2. **Xcode 27.** Merged. Apple wants the iOS 27 kit from April 2027, and the app keeps running on iOS 26. Tests pass, and every
   screen was looked at on iOS 26 (iPhone 17, a small one, very large text) and on iOS 27 (iPhone 18 Pro, very large text, and the
   folding iPhone Duo, where the tabs sit down the right side). It also holds clearer voices, how each spoken line sounds, and a
   slow replay. Uploaded as **build 18** after the owner's yes, for the owner alone. Later uploads need a new yes. Small thing left: with very large text and no camera, the title in
   Rehearse is cut off.
3. **The new course goes into the app**, on branch `new-start`. The owner said yes on 25 December to it replacing the old lessons.
   An upload still needs its own yes. The taxi moves to a later course.
   - `design/mockup/course.js` is made by `node tools/course.mjs <folder>` from the course files (12 calls, researched, not
     checked by a native speaker). Never edit lines in it by hand.
   - `design/mockup/setup.js`: the questions, a word matcher that stands in for Apple's on-device model, and the rules that order
     the path. `node design/setup/test.mjs` tries every set of answers and 200 invented conversations (`design/setup/samples.json` and `samples-2.json`),
     which are also meant for testing Apple's model later.
   - `node tools/export.mjs` hands the course, its voices and played examples to `Core` (`course.json`). `Course.swift` reads it,
     `Wish.swift` holds the setup rules and the path, and 36 tests pass. No screen uses them yet.
4. **Short moments. Turned down by the owner on 25 December, so don't build on the feed.** What stays: the course, the setup, what is
   remembered, the voices, the pictures, and at most four tries at a line with more help each time. Its day limit doesn't: nothing goes by day any more. The owner had asked for learning that is as easy to pick up in a small break as a short-video app. The mockup
   now opens on the next moment, and a swipe up brings another. Rules and reasons: `design/moments/README.md`. Screens:
   `design/mockup/family.js`. `node ci/moments.mjs some 375 667 x 0:200,1:40` plays it and takes pictures. **The app's home screen and
   the way one step leads to the next wait until the owner agrees to it.** What holds either way can be built: the setup, the path
   rules, the steps of the first call, the voices, the memory.
   - Still open: Swift for all of this, pictures of more relatives, and voices for calls 2 to 12 once the owner has read their lines.
   - **For Amuse, on your first `moments` view (a095662).** Same idea, and both were made in the same hour. Kept from yours: the app
     opens in the middle of a moment, they speak first, it resumes at the same moment, the arrow keys, and the promise that a
     break can end after any moment. The rest is replaced, for these reasons: it ran through the call in order for ever, so a
     missed line didn't come back sooner and a day had no end. Swiping past wasn't possible. Nothing led up to the whole call
     or to the next day's call without help, and those are what the research says makes it stick.
   - A line is asked for at most four times a day, with more help each time, and then waits for tomorrow. `node
     design/moments/test.mjs` lets 1,098 pretend learners swipe, and every day has to end.
   - Pictures change from moment to moment (`SHOTS` in `family.js`, pictures in `shots.js`), always the same two people or the
     learner's own side of the call.
5. **What Nepali iOS offers an app**, from Amuse's probe, run on an iPhone simulator with iOS 26 on 25 December: no Nepali voice and no
   Nepali speech recognition (Hindi has both). Apple's on-device model answers there, in 22 languages without Nepali or Hindi. Apple's
   Translation has Hindi and no Nepali. So Nepali voices and listening have to come with the app. The probe's test did its job and is
   deleted. On a real iPhone nobody has looked.
6. **Only iPhones with Apple Intelligence**, the owner's rule of 25 December. No other way round for older phones, setup choices included. "Just
   start" stays, for people who have nothing to say yet. Where a phone has it switched off or is still loading it, show how to turn it
   on (`TurnOn` in `App/Views/AboutYou.swift`).
7. **Listening with a real Nepali model, and what comes next from it.** Merged into `new-start` on 25 December, not in any upload. The old lessons listen with it, and nothing else on a screen changed. The owner said yes
   on 25 December to adding it and linking it to the study plan. An upload needs its own yes.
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
   - **What it remembers.** `Practice` in `Family`: each line that comes through, keeps being missed, or rests. Noise and doubt count
     against nobody. A line missed in three sittings running rests, because it may be the ear and not the learner.
   - **`Plan` and `Planner` are on hold: no screen may use them yet.** They hold the first call back until enough lines are practised, the third sitting for a
     quick learner and the tenth for a slow one. In the family call that the owner is trying, the call comes at once and teaches inside itself. If the owner
     agrees to it, the plan has to follow: call first, missed lines come back inside later calls, nobody practises before the family appears. `Practice`,
     what was heard, holds either way.
   - **What comes next.** `Plan` lists the steps the course allows, in the course's own order. Apple's model picks one of them
     (`Planner.swift`): it reads the learner's wants in English, gives back a step's name, and `Plan.step(named:)` looks it up. Anything else
     gets the first step. It never sees or writes Nepali. **Nothing goes by day**: lines come back by sittings, and time only counts after a
     break of a week or more. Two sittings of the same are never followed by a third.
   - **To put it on a screen**: `store.family { $0.practice.begin() }`, then `await Planner().next(store.family)` gives the warm-up lines, the step and
     `plan.reason(step, family)` to show. A step with `isChange` is asked about first. For each line, `await microphone.hear(line, among:
     course.lines(upTo: unit, word))`, then `practice.heard(result, wanted: id, helped:)`. After a call, `practice.took(unit, helped:)`.
   - **Files that aren't in the repository**: `ci/model.sh` fetches the model and ONNX Runtime when the project is made and checks their
     hashes. **Keep ONNX Runtime at 1.28.0**: 1.30.0 and 1.32.0 for iPhones hold code that talks to a server, and the script stops a build with
     such code. Microsoft's Swift package went offline in November 2026, so it comes from their NuGet package.
   - Licences and thanks: `App/Resources/Listening/LICENSES.txt`, shown under Your Nepali, Licences. That page goes when the old lessons go, so the new start needs the same link.
   - The review found that the check for network code in `ci/model.sh` could never fail: it let everything through. It's repaired, and 1.28.0 was looked
     at by hand and is clean. ONNX Runtime does ask for file dates (`stat`, `fstat`), so `PrivacyInfo.xcprivacy` has to say so before the next upload.
   - **Not known**: speed, memory and heat on a real iPhone, a beginner's voice, and which step Apple's model picks. A name that was typed in Latin
     letters is let through as any speech.
   - **App Store**: Apple has no setting for "needs Apple Intelligence". The nearest is `iphone-performance-gaming-tier` in
     `UIRequiredDeviceCapabilities`: iPhone 15 Pro level and up, made for games. It has to be in the first App Store version, because an
     update may not ask for more. Not set.

The small Nepali model (branch `small-model`) waits until the new course is agreed.

- `App/Scenes/Play.swift` is the `Stage` that `Taxi`, `Dinner` and `Seat` in `Core` drive. `Night.swift` runs one evening.
  To leave a scene, cancel its task. `SceneScreen.swift` draws it. `NepaliBhashaApp.swift` decides which screen shows.
- `App/Film` is the moving picture, the Metal twin of `design/mockup/film.js`: a print in two inks turns into a photo,
  poses crossfade, eyes blink, the mouth follows the voice. Change both together.
- `node tools/pictures.mjs` copies the pictures from the mockup into `App/Resources/Film`.
- `App/Services/Autopilot.swift` (debug builds only) plays the app by itself, and `ci/pictures.sh` photographs it.
- Texts, layout and timing follow `design/mockup/app.js` and `style.css`.

Next: look at every screen again, small phone and large text included. The simulator has no camera, so Lens and Rehearse
need an iPhone.

### What people are called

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
  word. Your Nepali changes them later.
- Every word on offer has its own recordings and shapes for every line. A new one needs them too, and a test checks.
- A typed word has no recording. The voice then leaves the word out and never says another one. Speech is compared with
  all families' recordings of the line and only the rest of it is checked, so there the line has to be the nearest one.
  With computer voices: 66 of 84 right at the first try, 42 of 756 wrong lines accepted. The word alone is built from
  its pieces, not spoken.
- The words come from written sources, not from a native speaker. Left out on purpose: हजुर आमा and हजुर बुबा, which mean
  the grandparents.

## Build and test

- **Every check that needs no Mac**: `node tools/check.mjs` (setup and moments tests, syntax, JSON, public-repo scan).
- **Core**, any system with Swift 6: `cd Core && swift test`.
- **App**, a Mac with Xcode 27: `bash ci/xcodegen.sh` (it also fetches the listening model), then build the scheme NepaliBhasha.
- **The short break**: `node tools/call.mjs <folder>` puts the page together, `node ci/call.mjs first 393 750 <folder>` plays it (`first`,
  `lost`, `silent`, `queue`, `mixed`; add `"my father" slow` for another person and real speed).
- **Mockup**: serve `design/mockup` and open `index.html`. `node ci/mockup.mjs quick 6 2 393 750 q` lets a pretend learner
  play it in Chrome (`npm i --no-save puppeteer-core@24`, path in `CHROME`). `tools/look` has two scripts for looking at
  one person up close and at real-time motion.
- **After changing lines or rules in the mockup**: `node tools/export.mjs`. It copies lines, voices and test cases into
  `Core`. It finds code in `app.js` by marker comments, so keep those.
- **Quick build** (`.github/workflows/quick.yml`) runs at a push to `course-core`: builds the app with Xcode 26 on a Mac that starts at once,
  runs all tests and prints pictures of the new setup screens. Use it before the slower `App` run.
- **GitHub Actions**: `Core` and `Mockup` run in a minute or two. `App` needs a Mac runner, and those are often full: a
  job that waits 15 minutes is dropped. Run it again. It tries macos-26 and macos-15, and one is enough. Its log holds
  contact sheets as base64 between `SHEET-BEGIN` and `SHEET-END`.
- `PLAY=pages` in `ci/pictures.sh` photographs the pages between evenings, for someone who has used the app for a few days.
- Load film textures with the callback version of `newTexture`. The one that waits blocks the thread that all async work
  shares, and the app froze after a scene. Only one moving picture (`FilmView`) at a time all the same; covers are still images.
- The Mac compiler is stricter than Linux: split long sums, and Siri's phrases need one plain `let` per line.

## Decided so far

- English speakers first, Hindi later. Adults only: an earlier, more playful design was dropped as childish.
- No flashcards, scores or streaks. Scenes teach, and a lost fare or a second helping of rice is the feedback.
- Realistic people instead of drawn ones.
- Apple's on-device model picks lines from the list for "how do I say". It doesn't support Nepali, so it writes none.
- Nepali voices are made in advance with Piper and shipped in the app. iOS 26 has no Nepali voice and no Nepali speech
  recognition, so speech is compared with stored shapes of each line, on the phone.
- The first conversation's answers are practice lines, not facts about the learner. The app says so.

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
- Loud rooms: in a quiet room no wrong line was accepted in 544 tries, with loud talk nearby 72 were. Try the iPhone's
  voice processing before trusting it.
- Apple's Nepali voice on a real iPhone. On 25 December a simulator with Xcode 27.1 gave apps no Nepali voice, dictation, translation or
  Apple Intelligence (`ci/probe.swift`, workflow Nepali support), so the app keeps its own recordings.
- The dinner moves from तपाईं to तिमी as she warms to you. Ask a native speaker whether a partner's mother would, and a friend's,
  and whether a mother would say `HOME`'s lines to her own grown child.
- The family words, their spelling and their voices, and whether a visitor should use the family's own word at all.
- Whether listening still works with a typed word when a real person says it.

## Waiting on the owner

- Trying builds 15 and 17 on a real iPhone: both are on TestFlight for the owner alone (internal group "Owner"). 17 holds the camera fix.
- If an upload waits long for a Mac while later jobs get one, it's stuck: cancel the run and re-run its failed jobs.
  Uploading again: start the workflow **TestFlight** on `ios-app` from the owner's account; tick `check` to only ask Apple whether the
  setup is right. It's for the owner alone; other testers, a public link or the App Store need their yes first.
  Xcode 26's automatic signing answers 401 to the key and Xcode 27's doesn't, so the upload runs on GitHub's `xcode-27` Mac. Those
  can be busy: GitHub gives up after 15 minutes, and then `rerun-failed-jobs` signs the same build again (it took three tries).
  The input `own_certificate` (`ci/sign.py`) is a fallback that was never needed or run, and the owner hasn't said yes to it.
- Any online speech or AI service. None is used.
- Someone from Nepal to go through the lines.
