# Nepali Teacher

An iPhone app that teaches adults Nepali by putting them in situations: getting a fair taxi fare, dinner with a
partner's family. Each word turns up at the moment it's needed, and what the learner says decides what happens.
SwiftUI, iOS 26 and up.

**Picking this up?** Read `HANDOFF.md` for where it stands and `AGENTS.md` for the rules and the plan.

| Folder | What it is |
| --- | --- |
| `Core` | A Swift package with everything the app knows and decides: the lines, the learner's memory and pacing, the voices, speech matching. No screens, tested in seconds with `swift test`. |
| `App` | The iPhone app around it. The taxi, dinner and other scenes are being built. |
| `design/mockup` | The mockup that the app follows. `ci/mockup.mjs` plays it in Chrome as several kinds of learner. |
| `design/people` | The computer-made people and places, and how to make more. |
| `tools/export.mjs` | Copies the lines, voices and test cases from the mockup into `Core`. Run it after changing the mockup. |

## Rules

- **Nepali:** every line is fixed in `design/mockup/content.js`. They were drafted with an AI while building, and the
  running app writes none: Apple's on-device model may only pick a line that is already there. No native speaker has checked the lines or the voices yet.
- **Speech:** Apple has no Nepali speech recognition. The app compares the sound with stored voices saying each line, on
  the phone. Nothing is sent anywhere. So far it has only been tried with computer-made voices.
- **Growth:** new lessons are new entries, so an update adds to what a learner knows and never resets it.

## Build

    brew install xcodegen
    xcodegen generate
    open NepaliBhasha.xcodeproj

## Voices

Made with Piper. The learner, mother and passenger use the Nepali google voice, trained on OpenSLR 43 (CC BY-SA 4.0).
The driver uses the chitwan voice (CC0).
