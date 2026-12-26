# Going by the meaning, read by someone who didn't write it

Reviewed on `new-start` at `985725f`, against `699a685` (build 20): `Meaning.swift` and `meaning.json`, `Playthrough`
(`turn`, `after`), `Endpoint` in `Listening.swift`, `Microphone.swift`, and `re`/`sad`/`skip`/`as` in
`design/scenes/scenes.js`. No repairs, as asked. Each finding says how to make it happen, or that it is only from
reading. No Mac was used: the Swift was read, the rules were run through `tools/meaning/meaning.py` (the same rules,
and the tests compare the two), `Endpoint` was copied into Python and fed invented loudness, and
`node tools/check.mjs` was run (below). Nothing here was spoken to a real iPhone, so what the listening model writes
down for a real voice is unchecked throughout; every Nepali sentence below is what it would have to write down.

The centre holds: an answer that is placed is never asked again, never corrected, and the scene always goes on.
What follows is where the record, the reaction, or the end of a turn says something the learner didn't.

## The worst first

| # | Where | What a learner would notice | How to make it happen | How sure |
| --- | --- | --- | --- | --- |
| 1 | `Playthrough.swift:142` | Saying the opposite counts, alone, as the course's line. "I'm not well" marks *I'm well* as said on their own; "I can't speak it" marks *I'm learning*; "no" to "just a little!" marks *all right*; "no" to eating marks *all right*. Asking the question back, asking something else, offering care, and naming some other thing all do the same for their lines. The record then gives less help next time for a line they have never said, and "What you can do" can claim it. | Only `piro` has an `as` map. Every other kind falls back to `want[0]` or `say[0]`, and `.alone` sets `said = 2` and a place in `Standing.note`. Answer `सन्चै छैन` to "are you well?", or `बोल्न आउँदैन` in the shop, and read the record. The kinds themselves are right; it is the line they are counted for that is wrong. | Reading, and the kinds run in Python: `well`/`सन्चै छैन` is `notwell`, `speak`/`बोल्न आउँदैन` is `learning` (finding 3), `little`/`होइन पुग्यो` is `no`, `eat`/`खान्न` is `no`. |
| 2 | `Listening.swift:13` | A steady voice can be heard as nobody. The room is allowed to get louder while someone speaks — 1% a buffer, whenever the sound is above it — so a voice at a constant loudness becomes the room, never crosses 2.5 times it, and after six seconds the whole answer is thrown away as silence. The same for a voice only twice as loud as a noisy room, and for a whisper under the fixed 0.0008 floor however quiet the room is. Then the question is said again slowly, and a second silence brings the meaning question and a whispered line: a fluent speaker who simply speaks steadily or quietly is handed the line. | In the Python copy, buffers of 43 ms: a constant 0.01 from the first buffer stops at 6.0 s with no voice; 0.02 over a 0.01 room the same; 0.0005 over a 0.0001 room the same; a voice 2.5 times a television (0.05 over 0.02) the same. On a phone: start speaking the moment the turn opens, at one level, or speak quietly across a room. | Run in Python against a line-for-line copy. Real voices rise and fall, so how often this bites needs a real iPhone; that it can is plain. |
| 3 | `meaning.json`, `Meaning.swift:91` | Some answers that mean the opposite, or nothing here, are taken as a kind — and then finding 1 counts them. `बोल्न आउँदैन` ("I can't speak") is `learning`, because the `speak` rules are tried before the `no` ones reach it. `फुर्सद छैन` ("no time") is `no` to lots of work. `खाएको छु तर भोक लागेको छ` ("I've eaten but I'm hungry") is `notyet`, so he tells them to eat. `हुन्छ तर खान्न` is `ok`. `होइन अलिकति थप्नुस्` ("no — add a little") is `no`, so she asks again with "just a little!". In `did`, almost any past-tense ending is `did`: `केही गरिनँ` ("I did nothing"), `घरमै थिएँ`, and `कुकुर भुकिरहेको छ` all count as telling what they did. `फोन चार्ज छैन` is `care` in all three ill turns. `आज मौसम राम्रो छ` is `fine` to "are you well?" and `good` to "how does it taste?". | `python3 tools/meaning/meaning.py` on the written answers already says 18 of 380 that make no sense are taken; each sentence above was run through `Rules.kind(turn, text)` and gives the kind named. Most are `sure` rules: one stem anywhere settles it, whatever stands around it, and negation after the stem is mostly not looked at. | Run in Python. Whether the listening writes these down so cleanly is unchecked. |
| 4 | `scenes.js` dinner, `Playthrough.swift:188` | Refusing the food doesn't change the scene. `no` at "go on, eat" gets "all right", and then she still asks how it tastes, offers more, and insists on a little — three turns about a meal the learner said they won't eat. The same shape, smaller: asking her something else instead of how she is (`askelse`, say `खाना खानुभयो?`) is answered "I'm well"; asking about medicine one turn early (`care` in the ill turn) is answered with the headache, and then the next turn asks them to ask about medicine again; `care` at the medicine turn gets "all right", and then they are told to tell her to take some. | Answer `खान्न` at dinner and play on; answer `खाना खानुभयो?` when it's their turn to ask how she is; answer `औषधि खानुभयो?` to "I'm not so well today". Every kind of every turn was listed against `re`, `back`, `sad` and `skip`; these are the ones that don't fit what follows. | Reading, kinds run in Python. |
| 5 | `Playthrough.swift:149`, `:155`, `:162` | Nobody placed is asked more than twice, but the two tries are not the only road to being corrected. One short unplaced answer and then silence (thinking, or finding 2) falls into the silence road: the meaning question, and choosing wrong there is answered "That isn't what she asked" with a `lost` in the record — for someone who had just spoken Nepali at her. Two silences do the same and then whisper the line aloud. Tapping "Help me with this" also goes through the meaning question first, so asking for help can be answered with a correction. | Say something short the rules can't place, then say nothing; or say nothing twice; or tap "Help me with this" and pick a wrong chip. A fluent speaker is only safe while every answer is placed or long: a long unplaced answer (over three words) is never asked again, which is the good part. | Reading. |
| 6 | `Meaning.swift:101`, `Playthrough.swift:142` | Beside a whispered line, saying the opposite can count as repeating it. `repeats` is closeness of letters, so `सन्चै छैन` after a whispered `सन्चै छु।` is a repeat (0.14 of the length) and counts `helped`, not alone — the learner said their own, true thing and is marked as helped. The other way: `हजुर सन्चै छु`, `मिठो छ` after `धेरै मिठो छ!`, and `पुग्यो धन्यवाद` are all repeats, while `म सन्चै छु, तपाईं नि` and `हुन्छ, हुन्छ, खान्छु` are their own. The line between helped and alone is how many letters were added, not whether the words were theirs. | Whispered turns are the ones where help starts at `whisper` (a line not yet said with help, for anyone not yet counted quick). Say each sentence there. The numbers are `off` from `meaning.py`, the same sum as Swift. | Run in Python. |
| 7 | `Listening.swift:13`, `Microphone.swift:24`, `:49` | The end of a turn cuts in three more places. Starting to talk after about six seconds is silence, and starting at 5.9 s is cut at 6 with the start thrown away. A pause over 1.3 s ends the answer mid-sentence; the rest is spoken to a closed microphone. Fifteen seconds ends it mid-sentence too, however fluent the story. And if buffers simply stop arriving after sound was heard, the 18-second watch ends with an empty recording, so ten seconds of speech count as nothing said. | Python copy: voice from 5.9 s stops at 6.0 s, no voice; voice, 1.4 s pause, voice stops in the pause; voice from 1 s stops at 15 s. The buffer-stop case is reading `Microphone.listen`. | Run in Python; the watch is reading. |
| 8 | `Playthrough.swift:142` | An own answer after any miss counts `second`, never alone — including a miss that was the app's: an unplaced first answer, or silence while thinking. And an own answer after a line whispered because they asked, or after the meaning question, also counts `second`, while the same answer beside a line whispered from the start counts alone. Which of the two it is depends on how the whisper arrived, not on what they said. A silently built line after a whisper counts `helped` even when it is the other fitting line, not the one whispered. | Answer unplaced once, then in their own words; compare with answering in their own words beside a starting whisper. | Reading. |
| 9 | `scenes.js`, `Playthrough.swift:188` | The picture smiles at things it shouldn't, and some reactions are silence where an answer is owed. `sad` holds only `notwell`: `bad` food, refusing, and `forgot` all get the glad picture, `bad` with a flat "ए।" while `good` gets no word at all. Asking the work or yesterday question back (`back`) gets no answer at all — the empty string in `re` — and the next question follows as if they hadn't asked. `later` to "have you eaten?" is answered "go on, eat" now. Naming any other thing to the child (`other`) gets "ए।", the same as naming the right one. | Play each kind through; the full list is under point 3 below. | Reading. |
| 10 | `SceneView.swift:101`, `You.swift:16`, `Microphone.swift:93` | The words promise own words in places that can't take them, and don't promise them where they can. "Your own words are fine too" stands only beside a whispered line; on a plain turn, where a fluent speaker most needs to know, nothing says it. "I go by what you meant, in whatever words" stands in You, and is not true for silent answers, which can only build the course's lines. In "What I heard", an answer taken as the wrong kind still says "Understood", and an answer thrown away by finding 2 says "Heard nobody". The seconds and loudness there are unexplained. In the scene, "I heard …" quotes the listening's spelling as if it were the learner's words; the page that says the spelling is the app's is two screens away. | Read the screens; answer silently and look for a way to say it differently; speak quietly and open "What I heard". | Reading. |

## The six points

### 1. A fluent speaker who gets stuck or is corrected

The placed road is clean: `meant` returns at once, at any length, with no chip to pick first — even at `piro`, the
one turn with two fitting lines, a talking learner is not asked which is true before speaking. Unplaced is asked at
most twice, once if it was long, never at the greeting, and what nobody can place records nothing: no slip, no lost.
That is the promise kept.

The roads around it are findings 2, 5 and 7. A fluent speaker is handed a line they didn't ask for whenever help
starts at `whisper` and they are not yet counted quick — the line is spoken aloud before they answer, every turn
until the record says otherwise, and finding 1 can keep that record from ever saying otherwise for the line they
actually use. They are told they were wrong only through the meaning question, which silence, a mixed pair of
misses, or asking for help can all reach. And the first visit's goodbye counts any placed greeting as `helped`
unless hello is already theirs, however they said it.

### 2. Counted wrongly

Finding 1 is the large one: kinds are counted for the course's line whether or not that is what was said, and
`alone` there is the strongest mark there is. After it, finding 6 (a repeat is letter-closeness, so an opposite
counts helped and a polite addition counts helped, while a longer own sentence counts alone) and finding 8 (any
miss before it, even the app's, makes an own answer `second`; a whisper asked for makes it `second`, a whisper
given makes it alone). One more, smaller: in `moment`, every wanted line is handed to the sound-matching as the
kind of the first wanted line. At `piro` the known-ways list overwrites that for the course's own lines, so it
doesn't bite there; it is the learner's own line (hello with their word, the thing the camera found) that it is
really for, and those are the right kind. Nothing found where saying a whispered line counts as alone, as long as
what was written down is close to it; a repeat the listening writes down badly enough (over 0.45 of the length
away) would count alone, and only a real voice can show how often.

### 3. The reaction doesn't fit

Every kind of every turn, against `re`, `back`, `sad` and `skip`. Fitting: `well` (`fine`→"ए।", `back`→"I'm well",
`notwell`→"oh, what's wrong?" and the sad picture), `ate` (`yes`→"all right", `notyet`→"go on, eat",
`back`→"I've eaten"), `more` (`yes`→"all right" and the next turn skipped, `no`→she insists), `little`
(`no`→"all right", `ok`→silence and the scene ends), `speak` (`learning` and `yes`→"oh, nice!", `no`→"ah, all
right"), `piro` (all three→"ah, all right"), `ill` (`askwhat`→the headache), `med` (`ask`→"haven't taken any"),
`take` (both→"all right"), `helo`, `doing`, `playing`, and the greetings.

Not fitting: finding 4 (refusing dinner, `askelse`, care one turn early, care at the medicine turn) and finding 9
(`bad` smiled at, `good` unanswered, asking back at work/yesterday unanswered, `later` told to eat now, `other`
thing answered as the right one). `join` at dinner — inviting her to eat too — gets "all right", which fits well
enough. `hot` and `nothot` both get "ए।", which is a person listening, if not much of one.

### 4. Rules that take too much

Finding 3, with the count behind it: on the written answers, 458 of 462 that make sense are understood and 18 of
380 that don't are taken, `did` (4) and `tea` (3) the worst. The shape of it: `sure` rules need one stem anywhere
and ignore the rest of the sentence, so who it was about (`मेरो दाइ सन्चै हुनुहुन्छ` is `back`, `उसले खायो` is
`yes`), a negation that comes later, and a first word of `हुन्छ` or `होइन` all settle kinds they shouldn't. The
mending of unknown words to near stems is what lets `फोन चार्ज छैन` be `care`. The sound-matching road behind the
rules (`heard`, limit 2.0 a letter) could not be tried without the model; from reading, a long answer that sounds
near a known way of answering is taken as that kind even when the rules placed nothing, which is the same risk in
another shape. What is not taken is also worth naming: `अलि कम भए हुन्छ` at `piro` and `किन एक्लै बसेको` at
`doing` place nothing, so a fluent speaker saying those is asked again.

### 5. The end of a turn

Findings 2 and 7. In a quiet room with a voice that rises and falls and starts promptly, it behaves: voice, then
1.3 s of quiet, stop. The failures are a steady voice, a quiet voice, a noisy room where the voice is under about
2.5 times the noise, a late start, a long pause, a long answer, and buffers that stop. Two smaller things from
reading: the room and the peak move by a fixed step per buffer, not per second, so the same voice ends differently
at a different buffer length (a Bluetooth headset, say); and everything recorded from the first buffer is handed to
the listening, leading silence and all, up to fifteen seconds of it.

### 6. Words the learner reads

Finding 10. The cues are now honest — "Say how you are", "Say if you've eaten", "She wants you to eat. Answer
her." — and "I heard …, and I can't place it. That's on me" blames the right side. What overpromises is "in
whatever words" for silent answers, "Understood" for a kind that may be the opposite, and "Heard nobody" for a
voice that was there. What underpromises is the plain turn, which never says own words are fine.

## How it was tried

- Read end to end: the diff `699a685..985725f` for `Core`, `App`, `design/scenes` and `tools/meaning`, then
  `Playthrough.turn`/`after`, `Meaning`, `Endpoint`, `Microphone`, and every `re`/`sad`/`skip`/`as` against every
  kind in `meaning.json`.
- Ran `python3 tools/meaning/meaning.py`: 458/462 understood, 451 the right kind, 18/380 taken though they make
  no sense. Ran about sixty invented answers through `Rules.kind` — opposites, negations after the stem, answers
  about someone else, nonsense — and the `repeats` sum on fifteen pairs beside a whispered line.
- Copied `Endpoint` into Python and fed it invented loudness at 43 ms buffers: steady, quiet, noisy, late, pausing
  and long voices, with the stop times quoted above.
- `node tools/check.mjs` on this branch: setup, scenes, requests, moments, syntax, json, public-repo scan and
  lines all ok, exit 0.
- Not done, because there is no Mac here: building the app, the Swift tests, a simulator, and above all a real
  voice on a real iPhone — what the listening writes down, how often a repeat is written down far from the line,
  and how often a real voice is steady or quiet enough for finding 2. Those rest on reading and on invented
  loudness until someone speaks to it.
