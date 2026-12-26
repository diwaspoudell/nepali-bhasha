# Where every Nepali line comes from

Made by `node tools/lines.mjs --write`. Don't edit it by hand: change the
line, or the list it should come from, and make it again.

Every piece of Nepali writing in `App`, `Widget`, `Shared`, `Core`,
`design/call`, `design/mockup` and `design/scenes` (tracked text files), counted where it stands:
a line in a list and the same line on a screen are two pieces. A line put
together from parts keeps a `{…}` where a part is filled in at run time. What the listening may
only hear (`Meaning.swift`, `meaning.json`, `ways.json`) isn't counted: the app never says or shows it.
Nor is what a free talk is made from (`talk.json`, `words.txt`): it stands in `design/talk`, unchecked, and the model makes up its own lines from it.

| Where it comes from | Pieces |
| --- | ---: |
| course list (`course.json`) | 4959 |
| earlier lessons (`content.json`, `things.json`, `answers.json`) | 3276 |
| neither | 1227 |

Course and earlier include a line with the learner's own word for a
relative in the place the list gives for it. Spaces, commas and the full stop
don't make a line different; everything else does.

## Neither list: 338 lines

Every line that stands in neither list, once, with everywhere it stands.
"Seen or heard" is by where it stands: a screen, the app or the course code
is seen, a recording list is heard, tests, fixtures and the listening model's
pieces are neither. A line built at run time from parts (a fare, a swapped
word) can stand here and still be the one people hear.

| Line | Seen or heard | Where |
| --- | --- | --- |
| ़ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:241` |
| ँ | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:212`<br>`design/mockup/course.js:2` |
| ं | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:210`<br>`design/mockup/course.js:2` |
| ः | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:236` |
| ऀ-ॿ | seen | `design/mockup/app.js:11`<br>`design/scenes/requests.test.mjs:22`<br>`design/scenes/requests.test.mjs:42` |
| ॰ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:248` |
| ० | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:223` |
| ०१२३४५६७८९ | seen | `Core/Sources/NepaliCore/Content.swift:87`<br>`design/mockup/content.js:79` |
| १ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:95`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:219` |
| १००० | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:23` |
| २ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:113`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:221` |
| ३ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:228` |
| ४ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:230` |
| ५ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:226` |
| ५०० | seen | `Core/Sources/NepaliCore/Content.swift:86` |
| ६ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:231` |
| ७ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:232` |
| ८ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:234` |
| ९ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:233` |
| ॐ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:244` |
| अ | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:17`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:201`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2` |
| अझै | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| अब त सक्दिनँ | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| अलि नुनिलो छ। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| अलि पिरो रहेछ | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| अलि महँगो भयो राजु बुवा। | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| अलिअलि बोल्छु | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| अलिकति थप है? | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:326`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:16` |
| अलिकति दिनुस् न | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| अलिकति मात्रै दिनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| अलिकति! | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:331`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/PlaythroughTests.swift:107`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:16` |
| अहिले खान्नँ | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:106` |
| आएको | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| आज के गर्नुभयो त? | seen | `App/Services/Autopilot.swift:39` |
| आज छतमा चिसो हावा थियो। | seen | `App/Services/Autopilot.swift:29` |
| आज त बिदा हो | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| आज धेरै काम छ? | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:291`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:15` |
| आठ सय पचास। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| आठ सय पचासमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| आठ सय। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| आठ सयमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| आफैँ | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| आमा बुबा बुवा बा बाबा बाबु बाबुजी ममी मुमा माँ माई ड्याडी दाइ दाजु भाइ दिदी बहिनी काका काकी मामा माइजू फुपू फुपाजु ठूलोबुबा ठूलीआमा सानिमा सानोबुबा अङ्कल अंकल आन्टी छोरा छोरी श्रीमान श्रीमती लोग्ने स्वास्नी ससुरा सासु सम्धी सम्धिनी भाउजू देवर नन्द जेठान ज्वाइँ बुहारी भतिजा भतिजी भान्जा भान्जी नाति नातिनी हजुरआमा हजुरबुबा सर मिस म्याडम | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:271` |
| आमा, म आइपुगेँ। आज अफिसमा धेरै बिजी थिएँ | seen | `App/Services/Autopilot.swift:49` |
| उ | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:36`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:200`<br>`design/mockup/course.js:2` |
| उन | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:164` |
| ऊ | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:240` |
| ऋ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:239` |
| ॠ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:250` |
| ऎ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:251` |
| एँ | seen | `design/mockup/course.js:2` |
| ए, के भयो आमा | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| ए, राम्रो! | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:396`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:20` |
| एक | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:125`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| एक हजार | seen | `design/mockup/content.js:81` |
| एक हजार। | seen and heard | `Core/Sources/NepaliCore/Content.swift:79`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1` |
| एकदम मिठो छ आमा। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| एका | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:96` |
| एके भयो | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:85` |
| एको | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:38` |
| एपबाट सिकेँ। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| ऐ | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:238`<br>`design/mockup/course.js:2` |
| ऑ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:247` |
| ऒ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:253` |
| ओ | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:235`<br>`design/mockup/course.js:2` |
| औ | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:237`<br>`design/mockup/course.js:2` |
| औषधि खाएर आराम गर्नुस् है | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| औषधि खानुभयो | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:108` |
| औषधि खानुस् है। | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:234`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:10` |
| कस्तो | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| कस्तो छ? पिरो छ? | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:321`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:16` |
| कहिले आउ | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:102` |
| कहिले आउँछौ? | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:351`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:17` |
| का | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:5`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:43` |
| कार | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:112` |
| कारी | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:167` |
| कार्य | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:141` |
| कु | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:162` |
| कुन गेम हो यो | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| के खायौ? | seen and heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/call/call.js:15`<br>`design/call/voices.js:2`<br>`design/call/voices.js:2`<br>`design/mockup/voice-family.js:2`<br>`design/mockup/voice-family.js:2` |
| के गरेर बसेकी | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| को | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:2`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:111` |
| क् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:34` |
| क्र | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:110` |
| क्ष | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:70`<br>`design/mockup/course.js:2` |
| ग | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:10`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:188`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2` |
| गर | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:40` |
| गरि | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:128` |
| गरेको | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:137` |
| गर्न | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:127` |
| गर्ने | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:153` |
| गा | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:151` |
| गिटार? मलाई बजाएर सुनाउनु है! | seen | `App/Services/Autopilot.swift:108` |
| घरमा | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| ङ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:225` |
| चार सय पचास। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| चार सय पचासमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| चार सय। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| चार सयमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| चाहिँदैन। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| छ सय पचास। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| छ सय पचासमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| छ सयमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| छन् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:102` |
| छि | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:132` |
| छैन, अझै खाएको छैन | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| ज | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:28`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:194`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2` |
| जान्छु | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| जु | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:166`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| झ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:227` |
| ञ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:229` |
| ट | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:148`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:198`<br>`design/mockup/course.js:2` |
| टाउको दुख्यो | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:89` |
| ट्याक्सी | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| ट्याक्सीमा | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| ठिकै छु | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:92` |
| ठीक छ। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| ड | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:168`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:208` |
| डाक्टरकहाँ जाने हो | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:83` |
| डेडी ड्याड | seen | `design/mockup/content.js:59` |
| ढ | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:224`<br>`design/mockup/course.js:2` |
| ण | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:211` |
| तपाईंलाई कस्तो छ? | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| तपाईंले आज के गर्नुभयो? | seen | `App/Services/Autopilot.swift:49` |
| तर पुग्यो। | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| ता | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:35` |
| तिमी? | seen | `design/mockup/course.js:2` |
| ती | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:167` |
| त् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:76` |
| त्य | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:118` |
| त्यति धेरै पिरो मन पर्दैन | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| त्र | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:48` |
| था | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:59` |
| थाकेको देखिन्छौ। एकछिन बस न। | seen | `App/Services/Autopilot.swift:29` |
| थि | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:92` |
| द | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:29`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:192`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2` |
| दाई | seen | `Core/Sources/NepaliCore/Catching.swift:77`<br>`Core/Tests/NepaliCoreTests/CatchingTests.swift:35` |
| दि | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:81` |
| दिनभरि घरमै बसेँ | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| दुई | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| देश | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:157` |
| दै | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:105` |
| द् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:115` |
| धि | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:123` |
| धेरै मिठो छ! | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:214`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:10` |
| ध्य | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:169` |
| ऩ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:256` |
| नमस्कार हजुर | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| नमस्कार। तपाईंलाई भेटेर खुसी लाग्यो। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| नमस्ते {…}{…} | seen | `design/call/call.js:13`<br>`design/scenes/play.js:11` |
| नमस्ते {elder}। | seen | `Core/Tests/NepaliCoreTests/CourseTests.swift:48`<br>`Core/Tests/NepaliCoreTests/CourseTests.swift:50`<br>`design/mockup/family.js:174` |
| नमस्ते आमा। आमा। | neither | `Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1` |
| नमस्ते राजु बुवा। | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:189`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| नमस्ते सानु माँ। | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:259` |
| नमस्ते। तपाईंलाई कस्तो छ? | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| नमस्ते। तिमीलाई कस्तो छ? | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| ना | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:33` |
| निर् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:135` |
| नी | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:89` |
| नु | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:51` |
| नुभयो | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:248`<br>`Core/Tests/NepaliCoreTests/SceneTests.swift:113` |
| नुस् | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:248`<br>`Core/Tests/NepaliCoreTests/SceneTests.swift:113` |
| ने | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:14`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:79` |
| नेपाल | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:114` |
| नौ सय पचास। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| नौ सय पचासमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| नौ सय। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/CoreTests.swift:23`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| नौ सयमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| न् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:9` |
| न्छ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:124` |
| न्त | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:165` |
| न्त्र | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:119` |
| न्द | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:71` |
| प | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:6`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:185`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2` |
| पचास | seen | `Core/Sources/NepaliCore/Content.swift:81`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/content.js:81` |
| पचासमा | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| पा | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:107`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:126` |
| पाँच सय पचास। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| पाँच सय पचासमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| पाटन जाने। कति लिनुहुन्छ? | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| पाल | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:86` |
| पिरो मन पर्छ? | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:401`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:20` |
| पुग्यो आमा, मिठो छ। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| पुग्यो राजु बुवा। | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| पुग्यो, पुग्यो। | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:219`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/PlaythroughTests.swift:63`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:10` |
| पुग्यो, पुग्यो। कस्तो छ? पिरो छ? अलिकति थप है? अलिकति! | seen | `design/scenes/test.mjs:43` |
| प्र | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:27` |
| प्रति | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:160` |
| फ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:101`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:216` |
| फेरि भन् | seen | `design/mockup/family.js:94` |
| फोन | neither | `Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1` |
| ब | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:15`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:193`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2` |
| बता | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:149` |
| बस्छु | seen | `App/Views/Rehearse.swift:43`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| बाट | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:104` |
| बिरुवामा पानी हालेँ। गोलभेँडा पाकिसकेछ। | seen | `App/Services/Autopilot.swift:29` |
| बिस्तारै | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:85` |
| भ | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:18`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:195`<br>`design/mockup/course.js:2` |
| भएको | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:109` |
| भने | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:156` |
| भोलि म एउटा गितार किन्न जाँदै छु | seen | `App/Services/Autopilot.swift:49` |
| भोलि म गितार किन्न जान्छु | seen | `App/Services/Autopilot.swift:108` |
| म आइपुगेँ | seen | `App/Services/Autopilot.swift:39` |
| म ठिकै छु, हजुरलाई नि | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| मलाई नेपाली राम्ररी आउँछ। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| महँगो छ। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| महँगो भयो राजु बुवा। | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| मा मिलाउनुस् न। | seen | `Core/Sources/NepaliCore/Scene.swift:136`<br>`design/mockup/content.js:85` |
| मिठो छ राजु बुवा, तर पुग्यो। | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| मिठो छ राजु बुवा। | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| मेरो दाइको गाडी बाटोमा बिग्रियो नि | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:113` |
| म् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:49` |
| य | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:53`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:186`<br>`design/mockup/course.js:2` |
| यस | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:140` |
| या | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:72` |
| यो | seen | `App/Services/Autopilot.swift:49`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:41`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:129` |
| यो त मेरो चिया हो | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| र | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:11`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:175`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2` |
| ऱ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:243` |
| रण | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:130` |
| रमेश | neither | `Core/Tests/NepaliCoreTests/CourseTests.swift:37` |
| रह | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:120` |
| रा | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:67`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:69`<br>`Core/Tests/NepaliCoreTests/CoreTests.swift:166`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| राखेँ | neither | `Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1` |
| राजु | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| राजु बुवा | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:166`<br>`Core/Tests/NepaliCoreTests/CoreTests.swift:188`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/SceneTests.swift:37` |
| रि | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:100` |
| री | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:60` |
| रु | seen | `design/mockup/app.js:213`<br>`design/mockup/app.js:307` |
| रो | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:121` |
| र् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:7` |
| र्य | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:99` |
| र्ष | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:152` |
| ल | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:64`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:183`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2` |
| ल म सुत्न गएँ | seen | `App/Services/Autopilot.swift:49` |
| ल, फोन राख्छु है। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice-family.js:2`<br>`design/mockup/voice-family.js:2`<br>`design/mockup/voice-family.js:2` |
| लन्डनबाट | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| ला | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:16`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:56` |
| लाई | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:50` |
| लाग | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:84` |
| लागि | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:116` |
| ले | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:12` |
| लो | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:138` |
| ल् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:77` |
| ळ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:252` |
| व | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:19`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:191`<br>`design/mockup/course.js:2` |
| वा | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:52`<br>`Core/Tests/NepaliCoreTests/CoreTests.swift:166`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| वि | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:42`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:139` |
| व्य | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:166` |
| श | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:68`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:203`<br>`design/mockup/course.js:2` |
| श्री | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:167` |
| श्रीमती | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:167` |
| ष | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:206`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2` |
| ष् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:91` |
| ष्ट | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:136` |
| स | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:3`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:180`<br>`design/mockup/course.js:2` |
| सं | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:74` |
| सन्चै  हुनुहुन्छ | neither | `Core/Tests/NepaliCoreTests/CatchingTests.swift:35` |
| सन्चै छु राजु बुवा। | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| सन्चै छैन | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:89` |
| सम | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:85` |
| सम् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:143` |
| सयमा | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| सा | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:78`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:150` |
| सात सय पचास। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| सात सय पचासमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| सात सय। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| सात सयमा मिलाउनुस् न। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| साथीसँग घुम्न गएँ। | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:204`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:9` |
| सानु माँ | neither | `Core/Tests/NepaliCoreTests/CoreTests.swift:259` |
| सिकेँ | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| सिक्दै | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| सिटामोल खानुभयो | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| सु | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:163` |
| स् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:31`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:75` |
| स्त | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:117` |
| स्था | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:158` |
| ह | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:22`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:190`<br>`design/mockup/course.js:2`<br>`design/mockup/course.js:2` |
| हजार | neither | `Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/scenes.json:1` |
| हजुर पनि खानुस् न | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| हजुर, धेरै काम छ। | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:199`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:9` |
| हजुर, सन्चै छु। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`design/mockup/voice-family.js:2`<br>`design/mockup/voice-family.js:2` |
| हजुर। नमस्ते | neither | `Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1` |
| हजुर। नमस्ते। | neither | `Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1` |
| हजुरलाई कस्तो छ | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| हर | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:44` |
| हरु | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:98` |
| हरू | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:97` |
| हा | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:103` |
| हाई नानी | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:73` |
| हावा | neither | `Core/Tests/NepaliCoreTests/PlaythroughTests.swift:68`<br>`Core/Tests/NepaliCoreTests/PlaythroughTests.swift:96`<br>`Core/Tests/NepaliCoreTests/PlaythroughTests.swift:115`<br>`Core/Tests/NepaliCoreTests/PlaythroughTests.swift:120` |
| हि | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:88` |
| हिजो के गर् | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:296`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Tests/NepaliCoreTests/PlaythroughTests.swift:37`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:15` |
| हिजो मैले के किन्ने भनेको थिएँ, सम्झना छ? | seen | `App/Services/Autopilot.swift:49` |
| ही | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:142` |
| हु | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:58` |
| हुन्छ, जाऊँ। | heard | `Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/mockup/voice.js:1`<br>`design/mockup/voice.js:1` |
| हेलो! सन्चै छौ? | seen and heard | `Core/Sources/NepaliCore/Resources/scenes.json:239`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`Core/Sources/NepaliCore/Resources/voices.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/recorded.json:1`<br>`design/scenes/scenes.js:11` |
| है | neither | `Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1`<br>`Core/Tests/NepaliCoreTests/Fixtures/course.json:1` |
| हो, अलि महँगो पर् | seen | `App/Services/Autopilot.swift:49` |
| ऽ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:246` |
| ॽ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:255` |
| ा | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:173` |
| ाउ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:90` |
| ान | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:39` |
| ार | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:21` |
| ारी | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:155` |
| ाल | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:32` |
| ि | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:178`<br>`design/mockup/course.js:2` |
| िक | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:55` |
| ित | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:54` |
| ी | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:189` |
| ीय | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:144` |
| ु | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:187`<br>`design/mockup/course.js:2` |
| ुर | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:93` |
| ू | seen | `Core/Sources/NepaliCore/Catching.swift:80`<br>`Core/Sources/NepaliCore/Resources/pieces.txt:213`<br>`design/mockup/course.js:2` |
| ृ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:222` |
| ॅ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:245` |
| ॆ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:254` |
| े | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:179` |
| ेका | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:94` |
| ेको | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:47` |
| ेख | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:133` |
| ेखि | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:171` |
| ेर | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:87` |
| ेल | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:146` |
| ेश | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:83` |
| ै | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:199` |
| ॉ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:242` |
| ॊ | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:249` |
| ो | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:182`<br>`design/mockup/course.js:2` |
| ौ | seen | `Core/Sources/NepaliCore/Resources/pieces.txt:220`<br>`design/mockup/course.js:2` |
| ् | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:174` |
| ्च | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:159` |
| ्न | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:154` |
| ्य | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:13` |
| ्या | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:63` |
| ्र | neither | `Core/Sources/NepaliCore/Resources/pieces.txt:8` |

## Two spellings or two meanings: 16 lines

One Nepali line should have one Latin spelling and one English meaning.
These have two or more, among the structured `ne`/`ro`/`en` triples in the
lists and the screens (generated copies and test fixtures left out).
A trailing full stop or question mark in the spelling doesn't count.

| Line | Latin spellings | English meanings |
| --- | --- | --- |
| {grade}मा | {grade}mā. | in year …<br>Year …. |
| कस्तो छ? | kasto chha? | how is it?<br>how are you, how is it? |
| खाएँ। | khāẽ | I ate, yes<br>I have.<br>Yes, I've eaten |
| खाएको छैन। | khāeko chhaina. | not yet, I haven't eaten<br>Not yet. |
| खायौ? | khāyau? | did you eat? An elder to you<br>did you eat? Now yours to say |
| गएँ | gaẽ. | I went<br>Yes. |
| गर्दै छौ? | gardai chhau? | are you doing? An elder to you<br>are you doing? Now yours to say |
| थाहा छ? | thāhā chha? | guess what? Now yours to say<br>guess what? do you know? |
| नमस्ते | namaste. | hello, with respect. The younger person says it first<br>hello |
| यत्तिकै बसिरहेको। | yattikai basirāko. | just sitting here, nothing special<br>Just sitting here. |
| यो के हो? | yo ke ho? | what's this?<br>What is it? |
| ल, फोन राखेँ है। | la, phon rākhẽ hai. | right, I'll hang up now, okay?<br>Right, I'll go now, okay? |
| सन्चै छु। | sanchai chhu | I'm well<br>I'm fine. |
| सन्चै छौ? | sanchai chhau? | are you well? An elder to you<br>Are you well?<br>are you well? Now yours to say |
| हुन्छ | hunchha | Okay.<br>okay, I will. Now yours to say<br>I will.<br>okay, agreed<br>All right |
| हुन्छ। भोलि फोन गर्छु है। | hunchha. bholi phon garchhu hai. | Okay. I'll call tomorrow, okay?<br>I will. I'll call tomorrow, okay? |

## Recordings no line uses: 24

Of 594 recordings in `voices.json`, `voice-family.js` and
`design/call/voices.js` (listening shapes are not recordings), these lines
stand nowhere else as a line, with any word for a relative in the place.
A line built at run time from parts can still use one.

| Recording line | List | Voice |
| --- | --- | --- |
| अलि नुनिलो छ। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| अलिकति मात्रै दिनुस् न। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| आठ सय पचासमा मिलाउनुस् न। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| आठ सयमा मिलाउनुस् न। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| एकदम मिठो छ आमा। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| एपबाट सिकेँ। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| चार सय पचासमा मिलाउनुस् न। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| चाहिँदैन। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| छ सयमा मिलाउनुस् न। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| ठीक छ। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| नमस्कार। तपाईंलाई भेटेर खुसी लाग्यो। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| नमस्ते। तपाईंलाई कस्तो छ? | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| नमस्ते। तिमीलाई कस्तो छ? | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| नौ सय पचासमा मिलाउनुस् न। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| नौ सयमा मिलाउनुस् न। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| पाटन जाने। कति लिनुहुन्छ? | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| पुग्यो आमा, मिठो छ। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| मलाई नेपाली राम्ररी आउँछ। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| महँगो छ। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| ल, फोन राख्छु है। | `design/mockup/voice-family.js` | p |
| सात सय पचासमा मिलाउनुस् न। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| सात सयमा मिलाउनुस् न। | `Core/Sources/NepaliCore/Resources/voices.json` | you |
| हिजो के गर्‍यौ? | `Core/Sources/NepaliCore/Resources/voices.json` | father |
| हुन्छ, जाऊँ। | `Core/Sources/NepaliCore/Resources/voices.json` | you |

## Family-call lines with no recording: 1

Lines standing in `design/call/call.js` that no recording in the three
lists covers, with any word for a relative in the place.

| Line | Where |
| --- | --- |
| हुनुहुन्छ | `design/call/call.js:49` |
