# Handoff

Last updated: 24 December 2026. Rules and plan: `AGENTS.md`.

## What this is

An iPhone app that teaches adults Nepali by putting them in situations: bargaining for a taxi at night in Kathmandu,
dinner with a partner's mother. A word turns up when it's needed, the learner says it or builds it from its sounds, and
the person in front of them reacts. It remembers what holds and what fades. SwiftUI, iOS 26 and up.

## Where it stands

| Part | State |
| --- | --- |
| `design/mockup` | Finished and approved as the look to build. Both scenes play through in a browser, with voices, a microphone, and realistic people who talk and blink |
| `Core` | Finished for the two scenes and the first conversation: lines, memory, pacing, speech matching, scene rules. 12 tests pass |
| `App` | Written: arrival, taxi, dinner, first conversation, how it went, situations, Your Nepali, with moving people in Metal and sound made in code. They run on two simulators and look like the mockup. The end of the taxi evening has not been seen yet. The camera hunt (`Lens`) and the filmed rehearsal (`Rehearse`) are tabs too. Siri is written, never tried |
| `design/people` | The pictures and how to make more |

Branches: `ios-app` has everything. `main` has only the README and these notes. `core-check` is a leftover copy.

## In progress

The taxi and dinner as native screens. The owner has approved building them with the people from the mockup.

- `App/Scenes/Play.swift` is the `Stage` that `Taxi`, `Dinner` and `Seat` in `Core` drive. `Night.swift` runs one evening.
  To leave a scene, cancel its task. `SceneScreen.swift` draws it. `NepaliBhashaApp.swift` decides which screen shows.
- `App/Film` is the moving picture, the Metal twin of `design/mockup/film.js`: a print in two inks turns into a photo,
  poses crossfade, eyes blink, the mouth follows the voice. Change both together.
- `node tools/pictures.mjs` copies the pictures from the mockup into `App/Resources/Film`.
- `App/Services/Autopilot.swift` (debug builds only) plays the app by itself, and `ci/pictures.sh` photographs it.
- Texts, layout and timing follow `design/mockup/app.js` and `style.css`.

Next: compile, look at every screen, then Siri and a widget. The simulator has no camera, so Lens and Rehearse need an iPhone.

**Being reworked right now (24 December, 21:00 UTC), please leave `terms`, `AddressTerm` and the mockup's `TERM_*` alone:** हजुर आमा
means grandmother, so it can't be an option for a mother; every option gets its own recording; words move into content.js.

Term-of-address check (owner, 24 December, first version): nothing is assumed. Before the taxi, the app asks what the
learner calls a driver (dāi, didī, uncle, aunty, no term, or their own words); before knocking at dinner it asks what
their partner calls their mother and their father (āmā/mummy/aunty/hajur āmā, bābā/daddy/uncle/hajur bābā, or typed).
Answers live in `Learner.terms` (mockup `S.terms`), are editable in Your Nepali, and every line, cue, tile, cover,
widget line and phrasebook line is adapted to them in both the mockup and `Core`. "No term" drops the word and the
name move. The course lines are still written and recorded with āmā/dāi: with another term the shown line carries
the learner's word, speech is compared with the stored line, and the voice plays the term-free line — there is no
recording of mummy/aunty/didī or a typed name yet. The father is asked and stored, but no scene uses him yet.

## Build and test

- **Core**, any system with Swift 6: `cd Core && swift test`.
- **App**, a Mac with Xcode 26: `brew install xcodegen && xcodegen generate`, then build the scheme NepaliBhasha.
- **Mockup**: serve `design/mockup` and open `index.html`. `node ci/mockup.mjs quick 6 2 393 750 q` lets a pretend learner
  play it in Chrome (`npm i --no-save puppeteer-core@24`, path in `CHROME`). `tools/look` has two scripts for looking at
  one person up close and at real-time motion.
- **After changing lines or rules in the mockup**: `node tools/export.mjs`. It copies lines, voices and test cases into
  `Core`. It finds code in `app.js` by marker comments, so keep those.
- **GitHub Actions**: `Core` and `Mockup` run in a minute or two. `App` needs a Mac runner, and those are often full: a
  job that waits 15 minutes is dropped. Run it again. It tries macos-26 and macos-15, and one is enough. Its log holds
  contact sheets as base64 between `SHEET-BEGIN` and `SHEET-END`.
- The Mac compiler is stricter than Linux: split long sums, and Siri's phrases need one plain `let` per line.

## Decided so far

- English speakers first, Hindi later. Adults only: an earlier, more playful design was dropped as childish.
- No flashcards, scores or streaks. Scenes teach, and a lost fare or a second helping of rice is the feedback.
- Realistic people instead of drawn ones.
- Apple's on-device model picks lines from the list for "how do I say". It doesn't support Nepali, so it writes none.
- Nepali voices are made in advance with Piper and shipped in the app. iOS 26 has no Nepali voice and no Nepali speech
  recognition, so speech is compared with stored shapes of each line, on the phone.
- A driver is called whatever the learner says they call a driver. The pictures still show one young driver.

## Not checked

- The lines were drafted with an AI. No native speaker has checked them, the romanisation or the voices, or whether the clothes, streets and faces look
  right for Nepal.
- Never run on a real iPhone. The listening has only heard computer-made voices.
- Loud rooms: in a quiet room no wrong line was accepted in 544 tries, with loud talk nearby 72 were. Try the iPhone's
  voice processing before trusting it.
- Whether iOS 27 gives apps a Nepali voice (`ci/probe.swift`, workflow Probe): no Mac with iOS 27 has been free yet.
- The dinner moves from तपाईं to तिमी as she warms to you. Ask a native speaker whether a mother-in-law would.
- Whether speech matching still accepts a line said with mummy/aunty/didī/a typed name in place of āmā/dāi, and
  whether the term-free voice line sounds right under the shown line. Both need a real voice and a real iPhone.

## Waiting on the owner

- TestFlight. `docs/TESTFLIGHT.md` lists what they must supply. The workflow is ready and has never been run. The owner has said yes to
  TestFlight for themselves alone. It may go up once every screen has been checked, the family words are in, and their setup is done.
- Any online speech or AI service. None is used.
- Someone from Nepal to go through the lines.
