# nepali-bhasha

An iPhone app that teaches adults Nepali by getting them into conversations. SwiftUI, iOS 26 and up.

You answer six questions that adapt to you, see what you know drawn as a mountain ridge, then climb from
Kathmandu to Everest Base Camp. Each stop is a short lesson and a conversation. Altitude is the score.

## What runs where

| Part | Uses | On the phone? |
| --- | --- | --- |
| Level check, lessons, tea stall talk | `content/course.json` | Yes |
| Say it in English | Apple's on-device model picks a line by its id; Apple's English word matching on other iPhones | Yes |
| Word hunt | ARKit, Vision image labels, and a second look by Apple's model on iOS 27 | Yes |
| Hand signs | Vision hand pose | Yes |
| Write a letter | Your strokes compared with the letter's shape | Yes |
| Say it out loud | Loudness and length beside a recording. It doesn't judge single sounds | Yes |
| Video diary | AVFoundation, clips stay in the app's folder | Yes |
| Siri, Action button, Visual Intelligence, widget | App Intents, WidgetKit | Yes |

Apple has no Nepali speech recognition, text recognition, translation or language model support, so the app never
asks for them. Run the "Nepali support" workflow to ask the iOS runtime itself.

## The rule about Nepali

Every Nepali line is in `content/course.json`. The code holds none that a learner is graded on, and no AI writes any: it
may only choose a line that is already there. **No native speaker has checked the lines yet.** Practise, Recording booth
lets one read them in and flag mistakes. Exported recordings go in `App/Resources/Recordings`.

## Build

    brew install xcodegen
    xcodegen generate
    open NepaliBhasha.xcodeproj

With Xcode 26, take `IOS27_SDK` out of `project.yml`. Camera screens need a real iPhone.

`design/mockup` is the tappable mockup; `node design/export-art.mjs` turns its drawings into the app's images.
Font: Anek Devanagari, SIL Open Font License.
