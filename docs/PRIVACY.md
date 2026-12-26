# Privacy, line by line

Checked 25 December 2026 against the code on `new-start`. Every claim below names the
`file:line` it was read from. "Not sure" means the code alone doesn't settle it.

Short answer: the app has no network code, no account, no analytics and no tracking
(`App/PrivacyInfo.xcprivacy`, `Widget/PrivacyInfo.xcprivacy`: tracking off, no collected
data types). Three things can still take data off the iPhone, none of them the app sending
it: the iPhone's own backup, the share sheet on one test page, and whatever Siri does
before it hands the app a phrase. Each is spelled out below.

## 1. What the app touches

| What | Where in the code | When it starts and stops | What is kept, for how long, and where |
| --- | --- | --- | --- |
| Microphone, in a lesson | Permission `App/Services/Microphone.swift:28` and `:44`; tap on the input `App/Services/Microphone.swift:78`; sound collected in memory `App/Services/Microphone.swift:118` | Only after the learner taps "Say it" (`App/Scenes/Play.swift:128`). Stops on silence (3 s), at 12 s at the latest (`App/Services/Microphone.swift:23`, `:60`), or when stopped (`App/Services/Microphone.swift:67`); the engine is then torn down (`App/Services/Microphone.swift:85`) | The sound itself is never written to a file. After a line said right, a "shape" of it (numbers, not sound) is kept: the last two per line (`App/Scenes/Play.swift:133`, `App/Services/Store.swift:33`), in `learner.json` (below), until replaced by newer ones or the app is deleted |
| Camera, naming things (Lens) | Permission `App/Services/Camera.swift:101`; back camera, 640×480 `App/Services/Camera.swift:116`, `:120`; frames handed over at most every 0.15 s `App/Services/Camera.swift:149`; named by Vision on the phone `App/Services/Spotter.swift:10` | Starts when the Lens page appears, stops when it goes away or the app backgrounds (`App/Views/Lens.swift:27`, `:28`, `:29`) | No picture is kept. A frame lives only while it is being named (`App/Views/Lens.swift:94`). Only the Nepali word of a thing found is saved (`App/Views/Lens.swift:30`, `App/Services/Store.swift:32`) |
| Camera and microphone, filming a rehearsal | Front camera `App/Services/Camera.swift:116`; microphone asked for too, and the clip is silent without it `App/Services/Camera.swift:102`, `:106`, `:123`; recording `App/Services/Camera.swift:136` | Camera starts when the Rehearse page appears (`App/Views/Rehearse.swift:19`), stops when it goes away or the app backgrounds (`App/Views/Rehearse.swift:20`, `:21`). Filming only between the record button's taps (`App/Views/Rehearse.swift:63`) | Each take is a `.mov` file in `Documents/rehearsals/` (`App/Services/Camera.swift:165`, `:168`), kept until the learner deletes it (`App/Views/Rehearse.swift:57`) or deletes the app. Nothing uploads it |
| Photos and files | No photo picker, no document picker, no photo-library permission anywhere in `App`, `Widget`, `Shared` or `project.yml` (searched; the only usage descriptions are microphone and camera, `project.yml:34`, `:35`) | Never | The app reads only its own bundle (pictures, voices, course, model) and its own saved files |
| Speech recognition | There is none from Apple: no `SFSpeechRecognizer`, no speech usage description (`project.yml:34`). Lines are judged by the app's own shape matching (`App/Services/Microphone.swift:35`) and a Nepali model that runs on the phone (`App/Services/Listener.swift:5`, `:14`, `:22`) | With the microphone, above | The model's answer is a set of numbers held in memory (`App/Services/Listener.swift:24`); nothing is transcribed or kept as text |
| Siri and Shortcuts | "How do I say … in Nepali Teacher" (`App/Intents/Intents.swift:21`, `:34`); the English phrase is matched against the fixed list (`App/Intents/Intents.swift:18`) and the romanised line is spoken back (`App/Intents/Intents.swift:27`) | Only when the person asks Siri or runs the shortcut | The app keeps nothing from it. Not sure: what Siri itself does with the spoken request before the app sees the phrase is Apple's side, not in this code |
| App Group and the widget | Group `group.com.diwaspoudel.nepalibhasha` (`Shared/Glance.swift:8`, `project.yml:22`, `:47`); the app writes `glance.json` there (`Shared/Glance.swift:9`, `:11`), the widget reads it (`Widget/Widget.swift:24`) | The app rewrites it when a screen changes and the lines changed (`App/NepaliBhashaApp.swift:39`, `App/Services/Store.swift:44`) | Lines the learner has met (cue, Nepali, romanisation, due day: `Shared/Glance.swift:5`) and, in the group's defaults, which day the widget's line was shown (`Widget/Widget.swift:29`, `:30`). Kept until overwritten or the app is deleted |
| Network, links, sharing, iCloud | Since free talk: one `URLSession` in `App/Services/Talker.swift`, which only fetches the model and the two voices when the learner taps "Get it", and sends nothing about them. Otherwise no socket, `openURL`, CloudKit or iCloud container anywhere in `App`, `Widget`, `Shared` or `Core` (searched), and no iCloud entitlement (`project.yml:22`, `:47`). The listening runtime is checked at build time for network symbols and the build fails if it has any (`ci/model.sh:20`) | Never, from the app. Two exceptions that are the person's own doing: a share sheet on the model-test page, reachable only in test builds (`App/Views/Trial.swift:19`, `App/NepaliBhashaApp.swift:56`), sharing counts from invented conversations, not the learner's data; and Apple Intelligence downloading itself, which iOS does, not the app (`App/Views/AboutYou.swift:84`) | Nothing is sent. See backup, below |
| Storage: everything the app remembers | One file, `learner.json` in Application Support (`App/Services/Store.swift:21`), written whole on every change (`App/Services/Store.swift:37`); an unreadable file is renamed, not overwritten (`App/Services/Store.swift:25`) | Read at launch, written as the learner goes | Progress and memory per line, the last twenty answers, evenings, words for relatives including typed ones (`App/Services/Store.swift:9`), the voice shapes above, things found with the camera, and the family answers: who they want to talk to, how, topics, an event and its date, how much Nepali, and — when a setup answer is a long sentence about why — that sentence itself, up to about 140 characters (`Core/Sources/NepaliCore/Wish.swift:19`, `:102`). It is shown back with a Remove button (`App/Views/AboutYou.swift:149`). All kept until the app is deleted; there is no "forget everything" button |
| Apple's model (Apple Intelligence) | Setup answers read into fixed fields (`App/Services/Asker.swift:5`, `:33`, `:35`); picking a line from the fixed list (`App/Services/Finder.swift:14`, `:21`); picking the next step from a list the course made (`App/Services/Planner.swift:10`, `:20`). Availability checked on the phone (`App/Services/Asker.swift:16`) | Only while answering setup questions, searching for a line, or planning what comes next. The typed answer is capped at 600 characters (`App/Views/AboutYou.swift:58`) | The model is Apple's on-device one; the app sends it the question and the answer and keeps only the fixed fields that come back. Not sure: anything Apple Intelligence itself keeps is outside this code |
| Backup | Nothing in the code excludes any file from backup (no `isExcludedFromBackup` anywhere; searched) | Whenever the iPhone backs up | `Documents/` and Application Support are backed up by default, so rehearsal clips and `learner.json` go into the person's iCloud or computer backup like any app's data (Apple: <https://developer.apple.com/documentation/foundation/optimizing-your-app-s-data-for-icloud-backup>). The app doesn't do this; iOS does, under the person's own backup settings |

Debug builds only: a self-playing test mode writes screenshots to a folder it is told about
(`App/Services/Autopilot.swift:4`, `:61`, `:111`). It is compiled out of release builds
(`App/Services/Autopilot.swift:116`).

## 2. Promises

Every sentence shown to the person that says something about privacy, and whether the code
bears it out.

| Promise | Where | Borne out? |
| --- | --- | --- |
| "Hears you say a Nepali line, on this iPhone, to work out which line it was." | `project.yml:34` | Yes for the hearing: permission, tap, judging and the model are all on the phone (`App/Services/Microphone.swift:28`, `:78`, `:35`; `App/Services/Listener.swift:14`). Not said: a shape of a line said right is kept (above) |
| "Names things around you in Nepali and films your rehearsals. Pictures and clips stay on this iPhone." | `project.yml:35` | Yes from the app: Lens pictures are never saved (`App/Views/Lens.swift:94`), clips are local files (`App/Services/Camera.swift:165`). Not literally: clips are in `Documents/` and so enter the iPhone's backup (section 1) |
| "Your answers stay on this iPhone." | `App/Views/AboutYou.swift:36` | Yes from the app: answers are read by Apple's on-device model (`App/Services/Asker.swift:33`) and saved only in `learner.json` (`App/Services/Store.swift:37`). Same backup caveat; and a long answer's own sentence can be kept, shown back with Remove (`Core/Sources/NepaliCore/Wish.swift:102`, `App/Views/AboutYou.swift:149`) |
| "It understands your answers here on your iPhone, so that your calls fit your family." | `App/Views/AboutYou.swift:85` | Yes: `App/Services/Asker.swift:5`, `:33`. The next sentence sends the person to Settings to turn Apple Intelligence on; the app itself opens no link |
| "Your iPhone is downloading it. That goes faster on Wi-Fi and while it's charging." | `App/Views/AboutYou.swift:84` | Not sure from this code: the download is iOS's, and the app only reads availability (`App/Services/Asker.swift:16`) |
| "Pictures stay on this iPhone." | `App/Views/Lens.swift:53` | Yes, and stronger: they are not kept at all (`App/Views/Lens.swift:94`, `App/Services/Spotter.swift:10`) |
| "Your takes stay on this iPhone." | `App/Views/Rehearse.swift:53` | Yes from the app (`App/Services/Camera.swift:165`); backup caveat as above |
| "Delete this take? It can't be brought back." | `App/Views/Rehearse.swift:56` | Yes for the file on the phone (`App/Views/Rehearse.swift:57`). Not sure: a copy already in a backup stays there until that backup is replaced |
| "Turn on the camera for Nepali Teacher in Settings." | `App/Services/Camera.swift:58` | Yes: shown only when camera permission is refused (`App/Services/Camera.swift:58`, `:101`) |
| "The voices and the people are computer-made." | `App/Scenes/Arrival.swift:18` | Not a privacy promise about the learner; nothing in the app records anyone else. The voices and pictures ship in the bundle |
| "One line you've met, to say from memory." (widget) | `Widget/Widget.swift:11` | Yes: the widget only reads `glance.json` and the shown-day default (`Widget/Widget.swift:24`, `:29`) |
| "Finds the Nepali line for something you'd say in English." (Siri) | `App/Intents/Intents.swift:23` | Yes: matched against the fixed list, nothing kept (`App/Intents/Intents.swift:18`, `:27`). What Siri does before that is not sure, above |
| "Apple Intelligence isn't on or is still loading on this iPhone." (test page) | `App/Views/Trial.swift:8` | Yes: read from availability (`App/Services/Asker.swift:16`) |
| "Send the results" (test page share sheet) | `App/Views/Trial.swift:19` | The one place anything can be sent, by the person's own tap, and it is counts from invented conversations. The page is reachable only in test builds (`App/NepaliBhashaApp.swift:56`) |

Nothing else in `App`, `Widget`, `Shared` or `project.yml` tells the person anything about
privacy: no privacy page, no account, no consent screen beyond the system permission
prompts. That absence is itself worth a decision before upload.

## 3. Apple's rules: the privacy files

Apple's list of required-reason APIs and approved reasons, read 25 December 2026:
<https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype>

| Category | Used? | Where | Reason | Declared |
| --- | --- | --- | --- | --- |
| File timestamps (`stat`, `fstat`, `creationDate`, …) | Yes, by the listening runtime, which opens the model file the app hands it (`App/Services/Listener.swift:14`, `App/Services/Runtime.swift:14`): the pinned 1.28.0 package (`ci/model.sh:17`, hash checked) contains `_stat` and `_fstat` in its simulator slice, read with `strings` on 25 December 2026, and no privacy file of its own. The app's own Swift uses none of the listed APIs (searched `App`, `Widget`, `Shared`, `Core`) | The model inside the app bundle | `C617.1` — timestamps, size or other metadata of files inside the app container | Was missing; added to `App/PrivacyInfo.xcprivacy` with this document |
| System boot time (`systemUptime`, `mach_absolute_time()`) | Not in the app's own code (searched). `CACurrentMediaTime` is used for animation and playback timing (`App/Film/Film.swift:80`, `App/Services/Player.swift:40`) and is not on Apple's list | — | — | Not declared. The same `strings` read of the runtime's simulator slice found no `mach_absolute_time`, `statfs`/`statvfs`, `NSUserDefaults`, `systemUptime` or `activeInputModes` either. Not sure: the device slice was not read, so an upload refusal would still be the first full proof; if it names boot time, the reason that fits measuring elapsed time in the app is `35F9.1` |
| Disk space (`volumeAvailableCapacityKey`, `statfs`, …) | Yes: before the model for free talk is fetched, the app looks whether it fits (`App/Services/Talker.swift`) | The app writes a big file | `E174.1` — is there room to write | Declared |
| Active keyboards (`activeInputModes`) | No (searched) | — | — | Not declared |
| User defaults (`UserDefaults`) | Yes, in the widget only: the day its line was shown, in the App Group suite (`Widget/Widget.swift:29`, `:30`). The app keeps two small things of its own there: how many free talks there were, to pick who comes next, and on what the model runs (`CA92.1`, declared). | App Group defaults | `1C8F.1` — read and write information accessible only to the apps and extensions in the same App Group | Already declared in `Widget/PrivacyInfo.xcprivacy`; correct as it stands |

Both files also say: no tracking, no tracking domains, no collected data types. That
matches the code: nothing is collected because nothing is sent (section 1), apart from the
person's own backup and the test page's share sheet, which are not collection by the app.
