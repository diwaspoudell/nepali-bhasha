# The family call, played and read

Cut short on 25 December 2026, when whether a lesson should be a phone call at all was opened again. So this is not the
sixty-learner run it was meant to be: one learner was played in the browser, the pictures were looked at, and the rest below
is from reading `call.js` whole. Anything not played says so. Nothing here was repaired.

## Numbers

| What | Count |
| --- | --- |
| Learners played in Chrome | 1 (`first`: says it right, microphone, partner's mother, आमा) |
| Screen | 393x750 only |
| Pictures taken and looked at | 11, all of that one learner |
| Calls finished | 1 of 2; the driver gave up at its 110-second limit on the second call's ringing screen |
| Page errors, text outside the phone, small buttons | 0 reported by `ci/call.mjs` |
| Learners at 320x568, 375x667, 430x932; silent, muted, wrong-line, microphone-refused, closing mid-call, coming back later | 0 played; read in the code only |
| Words counting days on a screen | 0 seen; one in `index.html` line 6, below |

The one run: `CHROME=<chrome> PUPPETEER=<puppeteer-core> node ci/call.mjs first 393 750 <folder>` printed the screens from
"A family call is on, on speaker." to "आमा is calling", then `ERRORS [] 11 pictures 120015 ms` and "This learner never got
to the end." That is the driver on a slow computer, not proof the learner was stuck: in `?fast` the page's own waits are
capped at 15 ms, yet its log shows 15.4 s to the first answer and 86.4 s to choosing who, and whole screens (her second
question, "She's glad to hear it.") never appeared between polls. A many-learner run needs a leaner driver than
`ci/call.mjs` — no screenshot per screen, wider polls — or it measures the computer. One picture also caught the
"Just listen." screen mid-fade, showing a dark table and no words at all.

## Problems, worst first

1. **Closing the page before the word is chosen starts the first call again.** Played: no. Read: reopening goes to the
   second call only when `S.done && S.word != null` (`call.js:132`); closing during the first call, after it ends but before
   "Who would you like to be on this call with?", or after picking who but before the word, replays from "A family call is
   on, on speaker." and `first()` wipes what was saved (`call.js:88`). Closing mid-second-call likewise restarts that call
   from the ringing screen. Hits: anyone who stops in the first minutes, which is when stopping is likeliest. See it again:
   no one command yet — open the mockup, answer once, close it, reopen. That gap is the unfinished harness.
2. **The first call is always a woman, whoever you then choose.** Played: the one learner chose partner's mother, so it
   matched. Read: before anyone is chosen, `cast()` defaults to the woman and `they()` to "She" (`call.js:10`), so every
   learner reads "She's waiting for you." and "At the end she asked you something, and someone else had to answer."
   (`call.js:93`, `99`), and only then picks "My partner's father" or "My uncle" (`call.js:106-107`) — a different person
   rings next time. "Someone else, or not sure" also lands on her. Hits: every learner whose relative is a man, and anyone
   not sure. See it: `node ci/call.mjs first 393 750 <folder>` and read screens 2 and 4 against the choices on screen 7.
3. **A refused microphone is told there isn't one.** Played: no. Read: any `getUserMedia` failure — permission refused,
   microphone busy, no microphone — sets mute and shows "There's no microphone here, so you're on mute." (`call.js:73`),
   and saves `quiet`, so the choice sticks. The sentence is untrue for the commonest case, refusing permission, and there
   is no way back offered on that screen. Hits: every microphone-refused learner. See it: no one command yet; refuse the
   microphone in a browser without the pretend one.
4. **"Nobody helped you" is said to people the tiles helped.** Played: no. Read: a muted learner builds the answer from
   word tiles, and a first-try build still earns "Nobody helped you with that." (`call.js:120`) and counts towards
   "…with nobody helping" in the summary (`call.js:124-125`), because only the whisper counts as help. The tiles are the
   help. Hits: every muted learner who does well. See it: no one command yet; play muted and build both answers first try.
5. **Praise lands even when someone else answered.** Played: no. Read: after the second exchange, "She's glad to hear it."
   shows whatever happened (`call.js:97`), including four misses and the person beside you saying it (`call.js:79`). The
   first exchange guards this ("She understood you." only when `n1 < 4`, `call.js:94`); the second doesn't. Hits: silent
   and wrong-line learners. See it: `node ci/call.mjs silent 393 750 <folder>` (not run here).
6. **A typed word reads as a name, and can't be built on mute.** Played: no. Read: typing "mum" gives the ringing screen
   "mum is calling" (`call.js:117`) and the whisper "नमस्ते mum." with "Hello, with your word" under it (`call.js:13`);
   typing a phrase is worse. And the muted tiles never include a typed word (`call.js:119`), so a muted learner can never
   build the greeting they were just shown, while a speaking one is expected to say it. Hits: the typed-word learner, most
   on mute. See it: no one command yet; type a word at `call.js:108`'s form.
7. **"It's been a while" after 100 minutes, timed from the wrong moment.** Played: no. Read: `away` is more than
   6,000,000 ms since `S.at` (`call.js:116`), and `S.at` is set when the call is handed back (`call.js:55`), not when the
   learner stops — so lingering on the summary, then returning an hour later, still earns "It's been a while, so someone
   will whisper to you." (`call.js:117`). Three weeks away gets exactly the same. Hits: returning learners. See it:
   `ci/call.mjs` with a name and `+` ages `at` by a day; the 100-minute edge is read-only.
8. **Someone answers "yes, I've eaten" for you, eaten or not.** Played: yes, screens 4-6. The learner is told "Someone
   answered खाएँ for you: yes, I've eaten. Next time it's your turn." (`call.js:101`). True about the mockup, but it puts
   a claim about the learner's day in their mouth before they've said a word of it. Hits: everyone, first call.
9. **Silence is met with a button to tap.** Played: no. Read: after two silent tries the next turn is gated behind
   "I'm here" before listening starts (`call.js:72`, `78`), and each miss repeats the same question and whisper, up to
   four tries (`call.js:76-85`). A person who has gone quiet because the room filled up must keep tapping to be rescued.
   Hits: silent learners. See it: `node ci/call.mjs silent 393 750 <folder>` (not run here).
10. **One day-counting sentence survives, off-screen.** Played: no screen counted days. Read: `index.html:6` still
    describes the mockup as ending with "how the next day opens", against the nothing-goes-by-day rule. Hits: nobody on
    the phone; anyone reading the page source.

## Where I would have put the phone away

Closing it mid-first-call and being made to start again, with no sign it remembered me.
Being told "There's no microphone here" when I had just refused it permission.
Hearing "she" all through the first call, then choosing my partner's father.
Tapping "I'm here" again and again because I couldn't speak in the room I was in.
Being congratulated with "Nobody helped you" for tapping the tiles it gave me.
